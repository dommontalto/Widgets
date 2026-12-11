//
//  LighthouseViewModel+Chat.swift
//  Bright
//
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI

// What the chat keeps between turns.
@MainActor @Observable
final class LighthouseSession {
    let client: LighthouseClient
    var threadID: String?
    // A whisper chat (WH1): no thread, nothing in history, gone when it ends.
    var isWhisper = false
    // The settings' "Default to Whisper Mode": new chats start as whisper.
    var defaultsToWhisper = false
    var catalogue: LighthouseModelCatalogue?
    var history: [LighthouseHistoryEntry] = []
    var didLoadHistory = false
    // The server's matches for the menu's search; nil while it isn't searching.
    var searchResults: [LighthouseHistoryEntry]?
    var isLoadingThread = false
    // The thread the latest open is for, so an earlier open that answers late doesn't replace it.
    var openingThreadID: String?
    // What a Retry resends: the last turn that failed.
    var lastRequest: LighthouseTurnRequest?
    // Or the thread that failed to open, which a Retry opens again.
    var failedThreadID: String?
    // Files that failed to go up with it, so a Retry uploads them again.
    var lastUploads: [BrightChatAttachment] = []
    var streamTask: Task<Void, Never>?
    var activeReply: LighthouseReply?
    // Each card's action, by card block id; a confirmation stored in the thread decides it.
    var cardStates: [String: LighthouseCardState] = [:]
    // Replies already in the chat, so a confirmation message is appended once.
    var shownMessageIDs: Set<String> = []
    // Each reply's feedback calls, one after another; each gives back the rating the server holds.
    var ratingTasks: [String: Task<LighthouseRating?, Never>] = [:]
    // The settings' one-time model notice, read here before the settings sheet opened.
    var settingsNotice: String?
    // The server lists "screen_context" in its features; a whisper turn with it is a 422 on one that doesn't.
    var takesScreenContext = false
    // The server lists "screen_none": it takes the "no screen" marker (an older one counts it against the bar's cap).
    var takesScreenNone = false
    // The failed turn being sent again: failing twice offers a new chat.
    var isRetry = false
    // The screen this chat last sent; the server keeps it for follow-ups until another is sent.
    var sentScreen: LighthouseScreenContext?
    // Each question's screen, by message id, for a whisper turn's history.
    var screens: [UUID: LighthouseScreenContext] = [:]

    // LH-QUEUE: questions sent while one is answered, oldest first; each goes when the one before it ends.
    var queue: [LighthouseQueuedTurn] = []
    // The question the latest turn asks, so its answer (and a Retry's) lands under it, above any queued ones.
    var lastQuestionID: UUID?

    let checkIns: LighthouseCheckInsModel

    init(client: LighthouseClient = LighthouseClient()) {
        self.client = client
        checkIns = LighthouseCheckInsModel(client: client)
    }
}

// LH-QUEUE: a question waiting for the answer before it.
struct LighthouseQueuedTurn {
    let questionID: UUID
    let request: LighthouseTurnRequest
    let uploads: [BrightChatAttachment]
}

// LH-QUEUE: what a dropped turn left in its thread.
enum LighthouseStoredAnswer: Equatable {
    case answered
    // The thread is free and holds no reply to the question: it never arrived, or the server stopped it.
    case notStored
    // The thread couldn't be read, or it was still answering when the wait ran out.
    case unknown
}

extension LighthouseViewModel {

    // MARK: - Sending

    // A question sent while Lighthouse is answering waits for that answer (LH-QUEUE): one turn at a time per chat.
    func send(_ text: String, attachments: [BrightChatAttachment] = [], replyTo: String? = nil, allowOnce: [String]? = nil,
                disclosed: Bool = false) {
        // Sending puts the suggestions away, however the question was sent.
        showsSuggestions = false
        if !LighthouseConsent.hasAccepted {
            consentRequest = .init(text: text, attachments: attachments, replyTo: replyTo, allowOnce: allowOnce)
            return
        }
        if !disclosed, LighthouseMoreModels.isMoreModel(turnModelID, in: session.catalogue), !LighthouseMoreModels.hasAcceptedDisclosure {
            moreModelsDisclosure = .init(text: text, attachments: attachments, replyTo: replyTo, allowOnce: allowOnce)
            return
        }
        var trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty || !attachments.isEmpty else { return }
        if trimmed.isEmpty {
            trimmed = attachments.contains { $0.isDocument } ? Constants.documentPrompt : Constants.photoPrompt
        }
        inputText = ""
        errorMessage = nil
        var question = LighthouseChatMessage(kind: .user, text: trimmed, attachments: attachments)
        let screen = screenForTurn()
        session.screens[question.id] = screen
        let request = LighthouseTurnRequest(message: trimmed, model: turnModelID, replyTo: replyTo, allowOnce: allowOnce,
                                            screenContext: screen)
        // Behind a running answer, or behind questions a failure held: it joins the queue.
        guard !isLoading, session.queue.isEmpty else {
            question.isQueued = true
            messages.append(question)
            session.queue.append(.init(questionID: question.id, request: request, uploads: attachments))
            if !isLoading {
                removeFailures()
                sendNextQueued()
            }
            return
        }
        removeFailures()
        messages.append(question)
        startTurn(request, uploads: attachments, question: question.id)
    }

    // LH-QUEUE: the next queued question, once the answer before it has ended. A failure holds the queue
    // until Retry (or a new question) moves it on; Stop drops it.
    func sendNextQueued() {
        guard !Task.isCancelled, !isLoading, !session.queue.isEmpty,
              !messages.contains(where: { $0.kind == .failure }) else { return }
        let next = session.queue.removeFirst()
        if let index = messages.firstIndex(where: { $0.id == next.questionID }) {
            messages[index].isQueued = false
        }
        startTurn(next.request, uploads: next.uploads, question: next.questionID)
    }

    private func dropQueue() {
        guard !session.queue.isEmpty else { return }
        let queued = Set(session.queue.map(\.questionID))
        session.queue = []
        withAnimation(.brightSnappy) {
            messages.removeAll { queued.contains($0.id) }
        }
    }

    // Sent with a chat's first question and when it changes, so follow-ups don't count against the bar's daily cap.
    private func screenForTurn() -> LighthouseScreenContext? {
        guard session.takesScreenContext else { return nil }
        guard let screen = LighthouseScreens.shared.current.flatMap(LighthouseScreens.shared.sendable) else {
            // Said once, or the server answers about the screen they left.
            guard session.takesScreenNone, session.sentScreen != nil else { return nil }
            session.sentScreen = nil
            return .noScreen
        }
        guard screen != session.sentScreen else { return nil }
        session.sentScreen = screen
        return screen
    }

    func answerConsent(continue goOn: Bool) {
        guard let pending = consentRequest else { return }
        consentRequest = nil
        if goOn {
            send(pending.text, attachments: pending.attachments, replyTo: pending.replyTo, allowOnce: pending.allowOnce)
        } else {
            inputText = pending.text
        }
    }

    func answerMoreModelsDisclosure(continue goOn: Bool) {
        guard let pending = moreModelsDisclosure else { return }
        moreModelsDisclosure = nil
        if goOn {
            send(pending.text, attachments: pending.attachments, replyTo: pending.replyTo, allowOnce: pending.allowOnce, disclosed: true)
        } else {
            inputText = pending.text
        }
    }

    func retry() {
        if let id = session.failedThreadID {
            session.failedThreadID = nil
            removeFailures()
            Task { await openThread(id) }
            return
        }
        guard let request = session.lastRequest, !isLoading else { return }
        removeFailures()
        session.isRetry = true
        startTurn(request, uploads: session.lastUploads, question: session.lastQuestionID)
    }

    // A tapped next step: a prompt goes back as a turn, a Lighthouse link is followed here.
    func follow(_ step: LighthouseBlock.NextStep) {
        switch (step.action, step.category, step.prompt) {
        case let ("allow_once", category?, prompt?):
            send(prompt, allowOnce: [category])
        case let ("always_allow", category?, prompt?):
            Task {
                do {
                    _ = try await session.client.updateSettings(.init(dataAccess: [category: .on]))
                    send(prompt)
                } catch {
                    messages.append(LighthouseChatMessage(kind: .failure, text: (error as? LighthouseError ?? .transport).userMessage,
                                                          isRetryable: false))
                }
            }
        default:
            if let prompt = step.prompt {
                send(prompt)
            } else if let target = step.target {
                openTarget(target)
            } else if let url = step.url.flatMap(URL.init(string:)) {
                _ = openLink(url)
            }
        }
    }

    // The speed menu is the engine's settings.mode; a failed save puts the last pick back.
    func pickSpeed(_ picked: LighthouseSpeed) {
        let previous = speed
        speed = picked
        guard picked != previous else { return }
        Task {
            do {
                _ = try await session.client.updateSettings(.init(mode: picked.rawValue))
            } catch {
                speed = previous
            }
        }
    }

    // A BrightOS://lighthouse link, from a reply or a push: the thread it names, or settings. False for any other link.
    @discardableResult
    func openLink(_ url: URL) -> Bool {
        switch LighthouseLink(url) {
        case .home:
            return true
        case let .thread(id):
            Task { await openThread(id) }
            return true
        case .settings:
            showingSettings = true
            return true
        case .checkIns:
            showingCheckIns = true
            return true
        case let .newChat(prompt):
            startNormalChat(asking: prompt)
            return true
        case nil:
            return false
        }
    }

    // A link block or a notice step's screen. Only Lighthouse's own open here: the demo has no app router.
    func openTarget(_ target: BrightLinkTarget) {
        if target.path.hasPrefix("lighthouse"), let url = URL(string: "brightos://\(target.path)") { openLink(url) }
    }

    // MARK: - Cards

    func cardState(_ card: LighthouseBlock.Card) -> LighthouseCardState {
        session.cardStates[card.id] ?? .pending
    }

    // Confirm or cancel. A second tap while one is running, or after it's decided, does nothing;
    // the server answers a repeat confirm with the first result anyway.
    // The card flips as soon as the server answers; its confirmation's words follow once read.
    func decide(_ card: LighthouseBlock.Card, _ action: LighthouseBlock.Card.Action, _ decision: LighthouseDecision) {
        let current = cardState(card)
        guard !current.isDecided, current != .working else { return }
        session.cardStates[card.id] = .working
        Task {
            do {
                let result = try await session.client.decide(actionID: action.id, decision)
                if result.isCancelled {
                    session.cardStates[card.id] = .cancelled(Constants.cancelled)
                } else {
                    session.cardStates[card.id] = .done(Constants.done)
                }
                let message = session.isWhisper ? showWhisperConfirmation(result.blocks) : await adoptConfirmation(result.messageID)
                guard let message else { return }
                session.cardStates[card.id] = result.isCancelled ? .cancelled(message) : .done(message)
            } catch let error as LighthouseError {
                session.cardStates[card.id] = Self.state(after: error, decision: decision)
            } catch {
                session.cardStates[card.id] = .failed(LighthouseError.transport.userMessage)
            }
        }
    }

    // A refused decision: a card decided elsewhere shows that, anything else can be tried again.
    static func state(after error: LighthouseError, decision: LighthouseDecision) -> LighthouseCardState {
        switch error {
        case let .expired(message):
            return .expired(message)
        case let .conflict(_, message?) where message.localizedCaseInsensitiveContains("already confirmed"):
            return .done(Constants.alreadyDone)
        case let .conflict(_, message?) where message.localizedCaseInsensitiveContains("cancelled"):
            return .cancelled(Constants.cancelled)
        default:
            return .failed(error.userMessage)
        }
    }

    // The confirmation the server appended to the thread: its words go on the card, and only what else
    // it carries (an undo card) joins the chat, once.
    private func adoptConfirmation(_ messageID: String?) async -> String? {
        guard let messageID, let threadID = session.threadID,
              let detail = try? await session.client.thread(id: threadID),
              let message = detail.messages.first(where: { $0.id == messageID }) else { return nil }
        if !session.shownMessageIDs.contains(messageID) {
            session.shownMessageIDs.insert(messageID)
            showConfirmationExtras(message.blocks)
        }
        let text = message.plainText.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }

    // A whisper card's confirmation comes back in the response, as no thread holds it.
    private func showWhisperConfirmation(_ blocks: [LighthouseBlock]?) -> String? {
        guard let blocks, !blocks.isEmpty else { return nil }
        showConfirmationExtras(blocks)
        let text = LighthouseReply(blocks: blocks).text.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }

    private func showConfirmationExtras(_ blocks: [LighthouseBlock]) {
        let extras = Self.confirmationExtras(blocks)
        guard !extras.isEmpty else { return }
        withAnimation(.brightSnappy) {
            messages.append(LighthouseChatMessage(kind: .response, text: "", payload: LighthouseReply(blocks: extras)))
        }
    }

    // A confirmation's text is already the card's status line, so the chat shows only the rest of it.
    static func confirmationExtras(_ blocks: [LighthouseBlock]) -> [LighthouseBlock] {
        blocks.filter { block in
            if case .text = block { false } else { true }
        }
    }

    // Cards whose confirmation is already stored, keyed by card id, read back with a thread.
    static func decidedCards(in stored: [LighthouseMessage]) -> [String: LighthouseCardState] {
        let cardIDs = Set(stored.flatMap(\.blocks).compactMap { block -> String? in
            if case let .card(card) = block, card.actions?.isEmpty == false { card.id } else { nil }
        })
        var states: [String: LighthouseCardState] = [:]
        for message in stored where !message.isUser {
            guard let target = message.replyTo, cardIDs.contains(target) else { continue }
            let text = message.plainText.trimmingCharacters(in: .whitespacesAndNewlines)
            states[target] = text.hasPrefix("Cancelled") ? .cancelled(text) : .done(text.isEmpty ? Constants.done : text)
        }
        return states
    }

    func answer(_ choices: LighthouseBlock.Choices, with answer: String, in reply: LighthouseReply) {
        reply.answeredChoices.insert(choices.id)
        send(answer, replyTo: choices.id)
    }

    // Tapping the thumb already set clears it. Calls go one at a time, and only the latest tap is sent.
    func rate(_ reply: LighthouseReply, _ rating: LighthouseRating) {
        guard let messageID = reply.messageID else { return }
        let shown = reply.rating
        let next = shown == rating ? nil : rating
        reply.rating = next
        let prior = session.ratingTasks[messageID]
        let client = session.client
        session.ratingTasks[messageID] = Task {
            let saved = await prior?.value ?? shown
            guard reply.rating == next, next != saved else { return saved }
            do {
                if let next {
                    try await client.rate(messageID: messageID, next)
                } else {
                    try await client.unrate(messageID: messageID)
                }
                return next
            } catch LighthouseError.notFound where next == nil {
                return nil
            } catch {
                Log("Lighthouse: feedback failed")
                if reply.rating == next { reply.rating = saved }
                return saved
            }
        }
    }

    // Stops the answer and drops the questions queued behind it.
    func stop() {
        session.streamTask?.cancel()
        session.streamTask = nil
        dropQueue()
        guard let reply = session.activeReply else { return }
        reply.stop()
        session.activeReply = nil
        isLoading = false
    }

    func startNewThread() {
        stop()
        session.threadID = nil
        session.lastRequest = nil
        forgetScreens()
        session.isWhisper = session.defaultsToWhisper
    }

    private func forgetScreens() {
        session.sentScreen = nil
        session.screens = [:]
    }

    // "Ask in a normal chat" from a Temporary one: a chat that's kept, whatever the default, asking the question again.
    func startNormalChat(asking prompt: String?) {
        startNewChat()
        session.isWhisper = false
        if let prompt { send(prompt) }
    }

    func startWhisper() {
        stop()
        session.threadID = nil
        session.lastRequest = nil
        session.cardStates = [:]
        forgetScreens()
        session.isWhisper = true
    }

    var isWhisper: Bool { session.isWhisper }

    // The chat as shown, oldest first, up to the message being sent.
    private func whisperHistory() -> [LighthouseWhisperTurnRequest.Entry] {
        // Up to the question being sent: queued ones after it aren't history yet.
        let asked = session.lastQuestionID.flatMap { id in messages.firstIndex { $0.id == id } }
        let lastUser = asked ?? messages.lastIndex { $0.kind == .user } ?? messages.endIndex
        return messages[..<lastUser].compactMap { message in
            switch message.kind {
            case .user: message.text.isEmpty ? nil : .init(role: "user", text: message.text, screen: session.screens[message.id])
            case .response:
                message.payload.flatMap { reply in
                    reply.text.isEmpty ? nil : .init(role: "assistant", text: reply.text, model: reply.model)
                }
            default: nil
            }
        }
    }

    private var turnModelID: String? {
        guard let catalogue = session.catalogue, selectedModel.isPicked else { return nil }
        let id = selectedModel.selectedTier().modelId
        return catalogue.contains(modelID: id) ? id : nil
    }

    private func startTurn(_ request: LighthouseTurnRequest, uploads: [BrightChatAttachment] = [], question: UUID? = nil) {
        session.lastRequest = request
        session.lastUploads = uploads
        session.lastQuestionID = question
        let reply = LighthouseReply()
        session.activeReply = reply
        isLoading = true
        withAnimation(.brightSnappy) {
            let row = LighthouseChatMessage(kind: .response, text: "", payload: reply)
            // Under its question, above any queued after it.
            if let question, let index = messages.firstIndex(where: { $0.id == question }), index + 1 < messages.endIndex {
                messages.insert(row, at: index + 1)
            } else {
                messages.append(row)
            }
        }
        session.streamTask = Task { [weak self] in
            await self?.run(request, uploads: uploads, into: reply)
            self?.sendNextQueued()
        }
    }

    // Each file goes up first; the turn names them by id. A Retry resends the ids, and uploads only the files that failed.
    private func upload(_ files: [BrightChatAttachment], threadID: String, into reply: LighthouseReply) async throws -> [String] {
        var ids: [String] = []
        for (index, file) in files.enumerated() {
            guard let (data, type) = file.upload else { continue }
            let done = Double(index)
            let count = Double(files.count)
            reply.uploadProgress = done / count
            do {
                let attachment = try await session.client.upload(data, contentType: type, threadID: threadID) { fraction in
                    Task { @MainActor in reply.uploadProgress = (done + fraction) / count }
                }
                ids.append(attachment.attachmentID)
            } catch {
                session.lastRequest?.attachments += ids
                session.lastUploads = Array(files[index...])
                throw error
            }
        }
        reply.uploadProgress = nil
        return ids
    }

    private func run(_ request: LighthouseTurnRequest, uploads: [BrightChatAttachment] = [], into reply: LighthouseReply) async {
        defer {
            if session.activeReply === reply {
                session.activeReply = nil
                isLoading = false
            }
        }
        if session.isWhisper { return await runWhisper(request, uploads: uploads, into: reply) }
        // The server takes 10; checking first keeps the rest from using up the day's uploads.
        guard request.attachments.count + uploads.count <= Constants.maxFiles else {
            session.lastRequest = nil
            session.lastUploads = []
            return reply.refuse(.invalid(Constants.tooManyFiles))
        }
        var openThreadID: String?
        do {
            let threadID = try await ensureThread()
            openThreadID = threadID
            var request = request
            if !uploads.isEmpty {
                do {
                    request.attachments += try await upload(uploads, threadID: threadID, into: reply)
                } catch let error as LighthouseError where error.refusesUpload {
                    session.lastRequest = nil
                    session.lastUploads = []
                    return reply.refuse(error)
                }
                session.lastRequest = request
                session.lastUploads = []
            }
            do {
                try await stream(request, threadID: threadID, into: reply)
            } catch let error as LighthouseError where error.isTurnInProgress {
                // An earlier turn still holds the thread (a dropped stream's, or one from another device): wait
                // for it. If it was this question all along its reply is shown; otherwise this question goes now.
                switch await waitForAnswer(to: request.message, threadID: threadID, into: reply) {
                case .answered: break
                case .notStored: try await stream(request, threadID: threadID, into: reply)
                case .unknown: throw error
                }
            }
            await finish(reply, threadID: threadID)
        } catch is CancellationError {
            reply.stop()
        } catch {
            guard !Task.isCancelled else { return reply.stop() }
            let failure = error as? LighthouseError ?? .transport
            // The connection went, but the server may have the question and still be answering it (LH-QUEUE).
            if failure.mayStillBeAnswering, let threadID = openThreadID,
               await waitForAnswer(to: request.message, threadID: threadID, into: reply) == .answered {
                return await finish(reply, threadID: threadID)
            }
            guard !Task.isCancelled else { return reply.stop() }
            reply.fail(failure)
            showFailure(failure, replacing: reply)
        }
    }

    private func stream(_ request: LighthouseTurnRequest, threadID: String, into reply: LighthouseReply) async throws {
        for try await event in session.client.turn(threadID: threadID, request) {
            reply.apply(event)
            if case let .turnCompleted(completed) = event {
                if let title = completed.title { upsertHistory(id: threadID, title: title) }
            }
        }
    }

    private func finish(_ reply: LighthouseReply, threadID: String) async {
        switch reply.status {
        case .completed:
            session.lastRequest = nil
            if let messageID = reply.messageID { session.shownMessageIDs.insert(messageID) }
            announce(reply)
            await adoptStored(reply, threadID: threadID)
        case let .failed(error):
            showFailure(error, replacing: reply)
        default:
            break
        }
    }

    // LH-QUEUE: a turn whose stream dropped may still be running on the server (prod 2026-11-04: Cloud Run
    // finished turns the app had lost, and Retry met 409). Re-read the thread while it says it's answering,
    // then show the reply stored after the question instead of asking it again.
    func waitForAnswer(to question: String, threadID: String, into reply: LighthouseReply) async -> LighthouseStoredAnswer {
        reply.showReconnecting()
        let deadline = Date.now.addingTimeInterval(Constants.answerWait)
        var misses = 0
        while !Task.isCancelled {
            let detail: LighthouseThreadDetail
            do {
                detail = try await session.client.thread(id: threadID)
                misses = 0
            } catch {
                misses += 1
                guard misses < Constants.answerReadTries, Date.now < deadline else { return .unknown }
                try? await Task.sleep(for: Constants.answerPoll)
                continue
            }
            if detail.answering == true {
                guard Date.now < deadline else { return .unknown }
                try? await Task.sleep(for: Constants.answerPoll)
                continue
            }
            guard let stored = Self.storedAnswer(to: question, in: detail.messages, shown: session.shownMessageIDs) else {
                return .notStored
            }
            reply.recover(from: stored)
            return .answered
        }
        return .unknown
    }

    // The reply stored right after the latest asking of `question`; none when it's already in the chat, the turn
    // was stopped, or the question isn't there.
    static func storedAnswer(to question: String, in stored: [LighthouseMessage], shown: Set<String>) -> LighthouseMessage? {
        let asked = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let index = stored.lastIndex(where: { $0.isUser && $0.plainText.trimmingCharacters(in: .whitespacesAndNewlines) == asked }),
              stored.indices.contains(index + 1) else { return nil }
        let answer = stored[index + 1]
        guard !answer.isUser, answer.status != "stopped", !shown.contains(answer.id) else { return nil }
        return answer
    }

    // A thread opened while its turn still runs (the app was closed mid-answer): its last question waits for the
    // answer rather than reading "Stopped".
    private func resumeAnswer(in detail: LighthouseThreadDetail) {
        guard detail.answering == true, let question = detail.messages.last, question.isUser,
              let index = messages.indices.last, messages[index].kind == .response,
              messages[index].payload?.status == .stopped else { return }
        let reply = LighthouseReply()
        messages[index] = LighthouseChatMessage(kind: .response, text: "", payload: reply)
        session.activeReply = reply
        isLoading = true
        let threadID = detail.id
        session.streamTask = Task { [weak self] in
            guard let self else { return }
            if await waitForAnswer(to: question.plainText, threadID: threadID, into: reply) == .answered {
                await finish(reply, threadID: threadID)
            } else {
                reply.stop()
            }
            if session.activeReply === reply {
                session.activeReply = nil
                isLoading = false
            }
            sendNextQueued()
        }
    }

    private func runWhisper(_ request: LighthouseTurnRequest, uploads: [BrightChatAttachment], into reply: LighthouseReply) async {
        guard uploads.isEmpty else {
            session.lastRequest = nil
            session.lastUploads = []
            return reply.refuse(.invalid(Constants.whisperFiles))
        }
        do {
            for try await event in session.client.whisperTurn(.init(request, history: whisperHistory())) {
                reply.apply(event)
            }
            switch reply.status {
            case .completed:
                session.lastRequest = nil
                announce(reply)
            case let .failed(error): showFailure(error, replacing: reply)
            default: break
            }
            } catch is CancellationError {
            reply.stop()
        } catch {
            guard !Task.isCancelled else { return reply.stop() }
            let failure = error as? LighthouseError ?? .transport
            reply.fail(failure)
            showFailure(failure, replacing: reply)
        }
    }

    private func ensureThread() async throws -> String {
        if let threadID = session.threadID { return threadID }
        let thread = try await session.client.createThread(.init(model: turnModelID))
        session.threadID = thread.id
        upsertHistory(id: thread.id, title: thread.title)
        return thread.id
    }

    private func adoptStored(_ reply: LighthouseReply, threadID: String) async {
        guard let messageID = reply.messageID,
              let detail = try? await session.client.thread(id: threadID),
              let stored = detail.messages.first(where: { $0.id == messageID }) else { return }
        reply.adopt(stored)
    }

    // VoiceOver hears the answer once it's in; the rows changing under it say nothing on their own.
    private func announce(_ reply: LighthouseReply) {
        guard UIAccessibility.isVoiceOverRunning else { return }
        let text = reply.text.trimmingCharacters(in: .whitespacesAndNewlines)
        AccessibilityNotification.Announcement(text.isEmpty ? Constants.answered : text).post()
    }

    // A reply that produced nothing becomes the shell's failure row, with Retry.
    private func showFailure(_ error: LighthouseError, replacing reply: LighthouseReply) {
        Log("Lighthouse: turn failed (\(error.isRetryable ? "retryable" : "final"))")
        if UIAccessibility.isVoiceOverRunning { AccessibilityNotification.Announcement(error.userMessage).post() }
        withAnimation(.brightSnappy) {
            if reply.blocks.isEmpty {
                messages.removeAll { $0.payload === reply }
            }
            var failure = LighthouseChatMessage(kind: .failure, text: error.userMessage,
                                                isRetryable: error.isRetryable && session.lastRequest != nil)
            // A retry that failed again, or a failure the server says a new chat would fix, offers one.
            failure.offersNewChat = error.offersNewChat || session.isRetry
            messages.append(failure)
        }
        session.isRetry = false
        if session.activeReply === reply {
            session.activeReply = nil
            isLoading = false
        }
    }

    private func removeFailures() {
        messages.removeAll { $0.kind == .failure }
    }

    // MARK: - Threads

    // Everything it reads goes out at once, so the chat is up after the slowest call rather than all of them in turn.
    func prepare() async {
        let client = session.client
        async let catalogue: Void = loadCatalogueIfNeeded()
        // The menus and cards mark what runs on the person's own key.
        async let keys: Void = ownKeys.load()
        async let settings = try? client.settings()
        async let history: Void = refreshHistory()
        if let settings = await settings {
            applySettings(settings)
            if let notice = settings.notice?.text { session.settingsNotice = notice }
        }
        _ = await (catalogue, keys, history)
    }

    // A thread on its way in keeps the welcome away rather than showing it and swapping it out.
    var isOpeningThread: Bool {
        messages.isEmpty && session.isLoadingThread
    }

    // Saved or read settings reach the open chat at once: an untouched new chat follows "Default to Whisper Mode".
    func applySettings(_ settings: LighthouseSettings) {
        session.defaultsToWhisper = settings.defaultWhisper
        session.takesScreenContext = settings.features.contains(Constants.screenContextFeature)
        session.takesScreenNone = settings.features.contains(Constants.screenNoneFeature)
        if session.takesScreenContext {
            Task { await refreshScreens() }
        }
        if let mode = settings.mode.flatMap(LighthouseSpeed.init(rawValue:)) { speed = mode }
        if messages.isEmpty, session.threadID == nil { session.isWhisper = settings.defaultWhisper }
    }

    // Cached for the session; a settings change (data access, model) reads it again.
    func refreshScreens() async {
        guard let list = try? await session.client.screens(model: turnModelID) else { return }
        LighthouseScreens.shared.listed = Dictionary(list.screens.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    func openThread(_ id: String) async {
        guard id != session.threadID || messages.isEmpty else { return }
        session.failedThreadID = nil
        stop()
        session.isWhisper = false
        forgetScreens()
        session.isLoadingThread = true
        session.openingThreadID = id
        defer {
            if session.openingThreadID == id {
                session.isLoadingThread = false
                session.openingThreadID = nil
            }
        }
        do {
            let detail = try await session.client.thread(id: id)
            guard session.openingThreadID == id else { return }
            session.threadID = detail.id
            session.shownMessageIDs = Set(detail.messages.map(\.id))
            session.cardStates.merge(Self.decidedCards(in: detail.messages)) { _, stored in stored }
            withAnimation(.brightSnappy) {
                messages = Self.chatMessages(from: detail.messages)
            }
            resumeAnswer(in: detail)
            await showThumbnails(for: detail.messages, in: detail.id)
        } catch LighthouseError.notFound {
            session.history.removeAll { $0.threadID == id }
        } catch {
            guard session.openingThreadID == id else { return }
            session.failedThreadID = id
            messages = [LighthouseChatMessage(kind: .failure, text: (error as? LighthouseError ?? .transport).userMessage)]
        }
    }

    // The photos sent in a reopened thread come back as thumbnails; one with none (a PDF, an expired file) is left out.
    private func showThumbnails(for stored: [LighthouseMessage], in threadID: String) async {
        let ids = Set(stored.filter(\.isUser).flatMap { $0.attachments ?? [] })
        guard !ids.isEmpty else { return }
        let client = session.client
        let thumbnails = await withTaskGroup(of: (String, UIImage?).self) { group in
            for id in ids {
                group.addTask { (id, (try? await client.thumbnail(attachmentID: id)).flatMap(UIImage.init(data:))) }
            }
            var images: [String: UIImage] = [:]
            for await (id, image) in group { images[id] = image }
            return images
        }
        guard !thumbnails.isEmpty, session.threadID == threadID else { return }
        let rebuilt = Self.chatMessages(from: stored, thumbnails: thumbnails)
        // Only the bubbles that gained photos are replaced, so the rest of the chat keeps its place.
        guard rebuilt.count == messages.count else { return }
        for index in rebuilt.indices where !rebuilt[index].attachments.isEmpty && messages[index].kind == .user {
            messages[index] = rebuilt[index]
        }
    }

    // A question with no stored answer was stopped or lost, so it reads "Stopped". A card's confirmation
    // shows on the card, so only what else it carries gets a row.
    static func chatMessages(from stored: [LighthouseMessage], thumbnails: [String: UIImage] = [:]) -> [LighthouseChatMessage] {
        let decided = decidedCards(in: stored)
        var result: [LighthouseChatMessage] = []
        for (index, message) in stored.enumerated() {
            if message.isUser {
                let photos = (message.attachments ?? []).compactMap { thumbnails[$0] }.map { BrightChatAttachment(image: $0) }
                result.append(LighthouseChatMessage(kind: .user, text: message.plainText, attachments: photos))
                let next = stored.indices.contains(index + 1) ? stored[index + 1] : nil
                if next == nil || next?.isUser == true {
                    result.append(LighthouseChatMessage(kind: .response, text: "", payload: LighthouseReply.stopped()))
                }
            } else if let card = message.replyTo, decided[card] != nil {
                let extras = confirmationExtras(message.blocks)
                guard !extras.isEmpty else { continue }
                result.append(LighthouseChatMessage(kind: .response, text: "", payload: LighthouseReply(blocks: extras)))
            } else {
                result.append(LighthouseChatMessage(kind: .response, text: "", payload: LighthouseReply(message: message)))
            }
        }
        return result
    }

    func refreshHistory() async {
        defer { session.didLoadHistory = true }
        guard let list = try? await session.client.threads(limit: 50) else { return }
        session.history = list.threads.map(Self.historyEntry)
    }

    func search(_ query: String) async {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            session.searchResults = nil
            return
        }
        guard let list = try? await session.client.threads(query: trimmed, limit: 50), !Task.isCancelled else { return }
        session.searchResults = list.threads.map(Self.historyEntry)
    }

    func togglePin(_ entry: LighthouseHistoryEntry) {
        guard let id = entry.threadID else { return }
        let pinned = !entry.isPinned
        updateHistory(id) { $0.isPinned = pinned }
        Task {
            do {
                _ = try await session.client.updateThread(id: id, .init(pinned: pinned))
            } catch {
                Log("Lighthouse: pin failed")
                updateHistory(id) { $0.isPinned = !pinned }
            }
        }
    }

    func rename(_ entry: LighthouseHistoryEntry, to title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let id = entry.threadID, !trimmed.isEmpty, trimmed != entry.title else { return }
        let previous = entry.title
        updateHistory(id) { $0.title = trimmed }
        Task {
            do {
                _ = try await session.client.updateThread(id: id, .init(title: String(trimmed.prefix(Self.maxTitleLength))))
            } catch {
                Log("Lighthouse: rename failed")
                updateHistory(id) { $0.title = previous }
            }
        }
    }

    func delete(_ entry: LighthouseHistoryEntry) {
        guard let id = entry.threadID else { return }
        let removed = session.history
        withAnimation(.brightSnappy) {
            session.history.removeAll { $0.threadID == id }
            session.searchResults?.removeAll { $0.threadID == id }
        }
        if session.threadID == id { startNewChat() }
        Task {
            do {
                try await session.client.deleteThread(id: id)
            } catch LighthouseError.notFound {
                return
            } catch {
                Log("Lighthouse: delete failed")
                session.history = removed
            }
        }
    }

    // "Delete chats": check-ins and settings stay.
    func deleteAll() async -> LighthouseError? {
        do {
            try await session.client.deleteAllThreads()
        } catch {
            return error as? LighthouseError ?? .transport
        }
        forgetThreads()
        return nil
    }

    // "Reset Lighthouse": everything, check-ins and settings included.
    func reset() async -> LighthouseError? {
        do {
            try await session.client.reset()
        } catch {
            return error as? LighthouseError ?? .transport
        }
        forgetThreads()
        return nil
    }

    private func forgetThreads() {
        startNewChat()
        withAnimation(.brightSnappy) {
            session.history = []
            session.searchResults = nil
        }
    }

    private func updateHistory(_ id: String, _ change: (inout LighthouseHistoryEntry) -> Void) {
        withAnimation(.brightSnappy) {
            if let index = session.history.firstIndex(where: { $0.threadID == id }) { change(&session.history[index]) }
            if let index = session.searchResults?.firstIndex(where: { $0.threadID == id }) { change(&session.searchResults![index]) }
        }
    }

    private static func historyEntry(_ thread: LighthouseThread) -> LighthouseHistoryEntry {
        LighthouseHistoryEntry(
            title: thread.title ?? untitled,
            when: thread.lastActiveAt.flatMap { Date(lighthouseISO: $0) }?.formatted(.brightTimestamp) ?? "",
            isPinned: thread.pinned ?? false,
            threadID: thread.id
        )
    }

    // The server refuses longer titles.
    private static let maxTitleLength = 200

    private func upsertHistory(id: String, title: String?) {
        let entry = LighthouseHistoryEntry(
            title: title ?? Self.untitled,
            when: Date.now.formatted(.brightTimestamp),
            threadID: id
        )
        session.history.removeAll { $0.threadID == id }
        session.history.insert(entry, at: 0)
    }

    private static let untitled = "New chat"

    private enum Constants {
        static let photoPrompt = "What's in this photo?"
        static let documentPrompt = "What does this report show?"
        static let done = "Done."
        static let answered = "Lighthouse answered."
        static let alreadyDone = "This was already confirmed."
        static let cancelled = "Cancelled. Nothing was changed."
        static let maxFiles = 10
        static let tooManyFiles = "Up to 10 photos or files can go in one message. Send the rest in another."
        static let whisperFiles = "Photos and files can't be sent in a private chat, as nothing in it is kept."
        static let screenContextFeature = "screen_context"
        static let screenNoneFeature = "screen_none"
        // LH-QUEUE: how long a dropped turn's answer is waited for (the server frees a turn's slot after 150 s),
        // how often the thread is re-read, and how many failed reads in a row end the wait.
        static let answerWait: TimeInterval = 150
        static let answerPoll: Duration = .milliseconds(1500)
        static let answerReadTries = 5
    }

    // MARK: - Models

    func loadCatalogueIfNeeded() async {
        guard session.catalogue == nil else { return }
        session.catalogue = try? await session.client.models()
        LighthouseCatalogue.shared.catalogue = session.catalogue
        if !LighthouseModel.hasPick {
            followServerDefault()
        }
    }
}

// The served catalogue, read by the model picker while the switch is on.
final class LighthouseCatalogue: @unchecked Sendable {
    static let shared = LighthouseCatalogue()

    private let lock = NSLock()
    private var stored: LighthouseModelCatalogue?

    var catalogue: LighthouseModelCatalogue? {
        get { lock.withLock { stored } }
        set { lock.withLock { stored = newValue } }
    }
}
