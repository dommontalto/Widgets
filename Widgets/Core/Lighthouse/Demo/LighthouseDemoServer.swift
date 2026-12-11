//
//  LighthouseDemoServer.swift
//  Widgets
//

import Foundation

// Lighthouse's engine, played in memory so the chat runs with no backend: threads, settings, keys,
// check-ins and card actions behave as the server's do, and a turn streams the canned reply its
// question matches in `LighthouseDemoReplies`. Everything is built as the server's JSON and decoded
// through the contract, so the app reads exactly what it would from the real engine.
final class LighthouseDemoServer {
    static let shared = LighthouseDemoServer()

    static let uploadSteps = 4
    static let uploadStep: Duration = .milliseconds(150)

    private var threads: [Thread] = LighthouseDemoReplies.seededThreads()
    private var settingsJSON: [String: Any] = LighthouseDemoReplies.settings
    private var keys: [[String: Any]] = []
    private var storedCheckIns: [[String: Any]] = LighthouseDemoReplies.checkIns
    private var actions: [String: Action] = [:]
    private var attachments: [String: Data] = [:]
    private var counter = 0

    // A stored thread, newest message last.
    struct Thread {
        let id: String
        var title: String?
        var pinned = false
        var lastActive: Date
        var messages: [[String: Any]] = []
    }

    // A card's action, and the confirmation it writes back to its thread.
    private struct Action {
        let cardID: String
        let threadID: String?
        let tool: String
        let done: String
    }

    // MARK: - Plumbing

    // The answer after a short wait, as a network call would take.
    func respond<T>(_ answer: (LighthouseDemoServer) throws -> T) async throws -> T {
        try await Task.sleep(for: Constants.latency)
        return try answer(self)
    }

    static func decode<T: Decodable>(_ json: Any, as type: T.Type = T.self) throws -> T {
        do {
            let data = try JSONSerialization.data(withJSONObject: json)
            return try LighthouseCoding.decoder().decode(T.self, from: data)
        } catch {
            Log("Lighthouse demo: couldn't build a \(T.self)")
            throw LighthouseError.decoding
        }
    }

    private func nextID(_ prefix: String) -> String {
        counter += 1
        return "\(prefix)-\(counter)"
    }

    // MARK: - Threads

    func createThread(model: String?) throws -> LighthouseThread {
        let thread = Thread(id: nextID("thread"), title: nil, lastActive: .now)
        threads.insert(thread, at: 0)
        return try Self.decode(json(thread))
    }

    func threadList(query: String?) throws -> LighthouseThreadList {
        let trimmed = query?.trimmingCharacters(in: .whitespaces) ?? ""
        let listed = threads
            .filter { !$0.messages.isEmpty || $0.title != nil }
            .filter { trimmed.isEmpty || ($0.title ?? "").localizedCaseInsensitiveContains(trimmed) || text(of: $0).localizedCaseInsensitiveContains(trimmed) }
            .sorted { $0.lastActive > $1.lastActive }
        return try Self.decode(["threads": listed.map(json)])
    }

    func threadDetail(id: String) throws -> LighthouseThreadDetail {
        guard let thread = threads.first(where: { $0.id == id }) else { throw LighthouseError.notFound(nil) }
        return try Self.decode([
            "id": thread.id,
            "title": thread.title as Any,
            "messages": thread.messages,
            "answering": false,
        ])
    }

    func updateThread(id: String, _ change: LighthouseThreadChange) throws -> LighthouseThread {
        guard let index = threads.firstIndex(where: { $0.id == id }) else { throw LighthouseError.notFound(nil) }
        if let title = change.title { threads[index].title = title }
        if let pinned = change.pinned { threads[index].pinned = pinned }
        return try Self.decode(json(threads[index]))
    }

    func deleteThread(id: String) {
        threads.removeAll { $0.id == id }
    }

    func deleteAllThreads() {
        threads = []
    }

    func reset() {
        threads = []
        storedCheckIns = []
        keys = []
        settingsJSON = LighthouseDemoReplies.settings
    }

    private func json(_ thread: Thread) -> [String: Any] {
        [
            "id": thread.id,
            "title": thread.title as Any,
            "last_active_at": thread.lastActive.brightISOZoned,
            "created_at": thread.lastActive.brightISOZoned,
            "pinned": thread.pinned,
        ]
    }

    private func text(of thread: Thread) -> String {
        thread.messages.flatMap { ($0["blocks"] as? [[String: Any]]) ?? [] }
            .compactMap { $0["text"] as? String }
            .joined(separator: " ")
    }

    private func append(_ message: [String: Any], to threadID: String?) {
        guard let threadID, let index = threads.firstIndex(where: { $0.id == threadID }) else { return }
        threads[index].messages.append(message)
        threads[index].lastActive = .now
    }

    // MARK: - Settings and models

    func settings() throws -> LighthouseSettings {
        try Self.decode(settingsJSON)
    }

    func updateSettings(_ change: LighthouseSettingsChange) throws -> LighthouseSettings {
        if let whisper = change.defaultWhisper { settingsJSON["default_whisper"] = whisper }
        if let fallback = change.byokFallback { settingsJSON["byok_fallback"] = fallback }
        if let mode = change.mode { settingsJSON["mode"] = mode }
        if let model = change.model { settingsJSON["model"] = model as Any }
        if let access = change.dataAccess {
            var stored = settingsJSON["data_access"] as? [String: Any] ?? [:]
            for (category, value) in access {
                stored[category] = ["enabled": value.enabled, "needs_prompt": value.needsPrompt]
            }
            settingsJSON["data_access"] = stored
        }
        return try settings()
    }

    func catalogue() throws -> LighthouseModelCatalogue {
        try Self.decode(LighthouseDemoReplies.catalogue)
    }

    func screens() throws -> LighthouseScreenList {
        try Self.decode(["screens": []])
    }

    // MARK: - Keys

    func ownKeys() throws -> LighthouseOwnKeyList {
        try Self.decode(["keys": keys])
    }

    // The provider is read from the key's prefix, as the server does; anything too short is refused.
    func saveOwnKey(_ key: String) throws -> LighthouseOwnKey {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= Constants.minimumKeyLength else {
            throw LighthouseError.invalid("That doesn't look like an API key. Check it and try again.")
        }
        let provider: (id: String, icon: String, model: String) = switch trimmed {
        case _ where trimmed.hasPrefix("sk-ant"): ("anthropic", "claude", "claude-demo-sonnet")
        case _ where trimmed.hasPrefix("AIza"): ("google", "gemini", "gemini-demo-flash")
        case _ where trimmed.hasPrefix("xai-"): ("xai", "grok", "grok-demo-fast")
        default: ("openai", "openai", "gpt-demo-fast")
        }
        let saved: [String: Any] = [
            "provider": provider.id,
            "last4": String(trimmed.suffix(4)),
            "status": "valid",
            "added_at": Date.now.brightISOZoned,
            "icon": provider.icon,
            "models": [provider.model],
            "default_model": provider.model,
            "modes": ["fast": provider.model, "adaptive": provider.model, "thinking": provider.model],
        ]
        keys.removeAll { $0["provider"] as? String == provider.id }
        keys.append(saved)
        return try Self.decode(saved)
    }

    func deleteOwnKey(_ provider: String) {
        keys.removeAll { $0["provider"] as? String == provider }
    }

    // MARK: - Check-ins and waypoints

    func checkIns() throws -> [LighthouseServerCheckIn] {
        try Self.decode(["checkins": storedCheckIns], as: LighthouseCheckInList.self).checkins
    }

    func saveCheckIn(id: String?, _ change: LighthouseCheckInChange) throws -> LighthouseServerCheckIn {
        var stored = id.flatMap { id in storedCheckIns.first { $0["checkin_id"] as? String == id } }
            ?? LighthouseDemoReplies.checkIn(id: nextID("checkin"), title: change.title ?? "Check-in")
        if let title = change.title { stored["title"] = title }
        if let enabled = change.enabled { stored["enabled"] = enabled }
        var schedule = stored["schedule"] as? [String: Any] ?? [:]
        if let kind = change.kind { schedule["kind"] = kind }
        if let weekday = change.weekday { schedule["weekday"] = weekday }
        if let day = change.day { schedule["day"] = day }
        if let time = change.time { schedule["time"] = time }
        stored["schedule"] = schedule
        if change.categories != nil || change.focus != nil {
            stored["topic"] = ["categories": change.categories ?? [], "focus": change.focus as Any]
        }
        if change.clearsEndsAt { stored["ends_at"] = NSNull() } else if let ends = change.endsAt { stored["ends_at"] = ends }
        let checkInID = stored["checkin_id"] as? String
        if let index = storedCheckIns.firstIndex(where: { $0["checkin_id"] as? String == checkInID }) {
            storedCheckIns[index] = stored
        } else {
            storedCheckIns.append(stored)
        }
        return try Self.decode(stored)
    }

    func deleteCheckIn(id: String) {
        storedCheckIns.removeAll { $0["checkin_id"] as? String == id }
    }

    func updateWaypoint(id: String, _ change: LighthouseWaypointChange) throws -> LighthouseWaypoint {
        try Self.decode(["waypoint_id": id, "title": "Waypoint", "status": "active"])
    }

    func deleteWaypoint(id: String) {
        storedCheckIns.removeAll { $0["waypoint_id"] as? String == id }
    }

    // MARK: - Feedback, attachments, actions

    func rate(_ messageID: String, _ rating: LighthouseRating?) {
        for thread in threads.indices {
            guard let index = threads[thread].messages.firstIndex(where: { $0["id"] as? String == messageID }) else { continue }
            threads[thread].messages[index]["feedback"] = rating.map { ["rating": $0.rawValue] } ?? NSNull()
        }
    }

    func storeAttachment(_ data: Data, contentType: String) throws -> LighthouseAttachment {
        let id = nextID("attachment")
        attachments[id] = data
        return try Self.decode(["attachment_id": id, "content_type": contentType, "size": data.count])
    }

    func thumbnail(_ id: String) throws -> Data {
        guard let data = attachments[id] else { throw LighthouseError.notFound(nil) }
        return data
    }

    // A confirm writes the card's confirmation to its thread, replying to the card, as the engine does.
    func decide(actionID: String, _ decision: LighthouseDecision) throws -> LighthouseActionResult {
        guard let action = actions.removeValue(forKey: actionID) else {
            throw LighthouseError.conflict(code: nil, message: "This was already confirmed.")
        }
        let text = decision == .confirm ? action.done : "Cancelled. Nothing was changed."
        let messageID = nextID("msg")
        let blocks: [[String: Any]] = [["type": "text", "id": nextID("block"), "text": text]]
        append([
            "id": messageID,
            "role": "assistant",
            "blocks": blocks,
            "reply_to": action.cardID,
            "created_at": Date.now.brightISOZoned,
            "status": "complete",
        ], to: action.threadID)
        return try Self.decode([
            "action_id": actionID,
            "status": decision == .confirm ? "confirmed" : "cancelled",
            "tool": action.tool,
            "message_id": action.threadID == nil ? NSNull() as Any : messageID as Any,
            "blocks": action.threadID == nil ? blocks : [],
        ])
    }

    // MARK: - Turns

    // The question goes into the thread, then the reply streams as the engine's events: its steps, the
    // text a few words at a time, its other blocks, and `turn.completed` once it's stored.
    func turn(threadID: String?, message: String, replyTo: String?, attachments: [String]) -> AsyncThrowingStream<LighthouseStreamEvent, Error> {
        var reply = LighthouseDemoReplies.reply(to: message, replyTo: replyTo, hasAttachments: !attachments.isEmpty)
        // A new chat's first answer shows off a handful of Lighthouse's own cards.
        let isFirstTurn = threads.first { $0.id == threadID }?.messages.isEmpty ?? true
        if isFirstTurn, reply.error == nil {
            reply.blocks.insert(contentsOf: LighthouseDemoReplies.randomCards(Constants.firstReplyCards), at: 0)
        }
        append([
            "id": nextID("msg"),
            "role": "user",
            "blocks": [["type": "text", "id": nextID("block"), "text": message]],
            "attachments": attachments,
            "created_at": Date.now.brightISOZoned,
        ], to: threadID)

        return AsyncThrowingStream { continuation in
            let work = Task { @MainActor in
                do {
                    try await self.stream(reply, threadID: threadID, into: continuation)
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in work.cancel() }
        }
    }

    private func stream(
        _ reply: LighthouseDemoReplies.Reply,
        threadID: String?,
        into sink: AsyncThrowingStream<LighthouseStreamEvent, Error>.Continuation
    ) async throws {
        let model = LighthouseDemoReplies.defaultModel
        try emit("turn.started", ["turn_id": nextID("turn"), "thread_id": threadID as Any, "model": model], into: sink)

        for step in reply.steps {
            let id = nextID("step")
            var event: [String: Any] = ["step_id": id, "kind": step.kind, "label": step.label, "tool": step.tool as Any]
            try emit("step.started", event, into: sink)
            try await Task.sleep(for: step.duration)
            event["ms"] = Int(step.duration.components.seconds * 1000) + Int(step.duration.components.attoseconds / 1_000_000_000_000_000)
            event["detail"] = step.detail as Any
            try emit("step.finished", event, into: sink)
        }

        if let error = reply.error {
            try emit("turn.error", ["code": "demo_failure", "message": error, "retryable": true], into: sink)
            return
        }

        var blocks: [[String: Any]] = []
        if !reply.text.isEmpty {
            let id = nextID("block")
            var sent = ""
            for chunk in Self.chunks(of: reply.text) {
                try await Task.sleep(for: Constants.chunkDelay)
                sent += chunk
                try emit("block.delta", ["block_id": id, "text": chunk], into: sink)
            }
            var text: [String: Any] = ["type": "text", "id": id, "text": sent]
            if !reply.claims.isEmpty { text["claims"] = Array(reply.claims.keys) }
            blocks.append(text)
        }

        for var block in reply.blocks {
            try await Task.sleep(for: Constants.blockDelay)
            let id = nextID("block")
            block["id"] = id
            if block["type"] as? String == "card", var actions = block["actions"] as? [[String: Any]], !actions.isEmpty {
                let actionID = nextID("action")
                actions[0]["id"] = actionID
                block["actions"] = actions
                self.actions[actionID] = Action(cardID: id, threadID: threadID, tool: reply.tool ?? "log", done: reply.done ?? "Done.")
            }
            blocks.append(block)
            try emit("block", ["block": block], into: sink)
        }

        let messageID = nextID("msg")
        append([
            "id": messageID,
            "role": "assistant",
            "blocks": blocks,
            "claims": reply.claims,
            "created_at": Date.now.brightISOZoned,
            "status": "complete",
        ], to: threadID)

        var title: String?
        if let threadID, let index = threads.firstIndex(where: { $0.id == threadID }), threads[index].title == nil {
            threads[index].title = reply.title
            title = reply.title
        }
        try emit("turn.completed", ["message_id": messageID, "title": title as Any, "model": model], into: sink)
    }

    private func emit(_ name: String, _ payload: [String: Any], into sink: AsyncThrowingStream<LighthouseStreamEvent, Error>.Continuation) throws {
        try Task.checkCancellation()
        let data = try JSONSerialization.data(withJSONObject: payload)
        sink.yield(try LighthouseStreamEvent.make(event: name, data: data))
    }

    // A few words at a time, spaces kept, as the model's tokens arrive.
    private static func chunks(of text: String) -> [String] {
        var chunks: [String] = []
        var current = ""
        var words = 0
        for character in text {
            current.append(character)
            if character == " " || character == "\n" {
                words += 1
                if words == Constants.wordsPerChunk {
                    chunks.append(current)
                    current = ""
                    words = 0
                }
            }
        }
        if !current.isEmpty { chunks.append(current) }
        return chunks
    }

    private enum Constants {
        static let latency: Duration = .milliseconds(250)
        static let chunkDelay: Duration = .milliseconds(45)
        static let blockDelay: Duration = .milliseconds(250)
        static let wordsPerChunk = 3
        static let firstReplyCards = 10
        static let minimumKeyLength = 12
    }
}
