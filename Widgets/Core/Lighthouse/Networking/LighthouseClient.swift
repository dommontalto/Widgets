//
//  LighthouseClient.swift
//  Widgets
//

import Foundation

enum LighthouseError: Error, Equatable {
    case badURL
    case unauthorized
    case notFound(String?)
    case conflict(code: String?, message: String?)
    case tooLarge(String?)
    case unsupportedType(String?)
    case invalid(String?)
    case storageUnavailable(String?)
    case forbidden(String?)
    case expired(String?)
    // A 429 that eases with time: a waypoint check-in run twice in a day, or PRIV1's daily uploads or turns at once.
    // The weekly limit arrives as a notice, never an error.
    case tooSoon(String?)
    case writeFailed(String?)
    case http(status: Int, message: String?)
    // CX-0b: a turn that failed on the server; its plain copy says a new chat may help.
    case failedTurn(String?)
    case turn(LighthouseTurnError)
    // The stream closed without `turn.completed` or `turn.error`.
    case interrupted
    case idleTimeout
    case transport
    case decoding

    static func from(status: Int, body: Data) -> Self {
        let parsed = try? LighthouseCoding.decoder().decode(LighthouseErrorBody.self, from: body)
        let message = parsed?.text
        switch status {
        case 401: return .unauthorized
        // Only an action's confirm answers 403: its data category is switched off.
        case 403: return message == nil ? .unauthorized : .forbidden(message)
        case 404: return .notFound(message)
        case 410: return .expired(message)
        case 429: return .tooSoon(message)
        case 502: return .writeFailed(message)
        case 409: return .conflict(code: parsed?.name, message: message)
        case 413: return .tooLarge(message)
        case 415: return .unsupportedType(message)
        case 422: return .invalid(message)
        case 503 where parsed?.name == "storage_unavailable": return .storageUnavailable(message)
        case 503: return .storageUnavailable(message)
        case 500 where parsed?.newChat == true: return .failedTurn(message)
        default: return .http(status: status, message: message)
        }
    }

    var isRetryable: Bool {
        switch self {
        case let .turn(error): error.retryable
        case .unauthorized, .notFound, .tooLarge, .unsupportedType, .invalid, .badURL, .decoding, .forbidden, .expired, .tooSoon: false
        case let .conflict(code, _): code == "turn_in_progress"
        default: true
        }
    }

    // LH-QUEUE: the turn may have reached the server and still be running there (prod 2026-11-04: the app's
    // stream dropped, Cloud Run finished the turn), so its stored reply is worth waiting for before failing.
    var mayStillBeAnswering: Bool {
        switch self {
        case .transport, .interrupted, .idleTimeout: true
        default: false
        }
    }

    // Another turn holds the thread (FX4b's stop race, a dropped stream's turn, another device).
    var isTurnInProgress: Bool {
        if case let .conflict(code, _) = self { return code == "turn_in_progress" }
        return false
    }

    var offersNewChat: Bool {
        if case .failedTurn = self { return true }
        return false
    }

    // An upload turned down for what the file is, which no Retry changes.
    var refusesUpload: Bool {
        switch self {
        // PRIV1: 20 uploads a day (429) and 1 GB stored (409 attachment_storage_full; 50 MB before LH-QUEUE) refuse the file too.
        case .tooLarge, .unsupportedType, .invalid, .tooSoon: true
        case let .conflict(code, _): code == "attachment_storage_full"
        default: false
        }
    }

    // Server messages are written to be shown; the rest are ours.
    var userMessage: String {
        switch self {
        case .unauthorized: "Your session has expired. Sign in again to keep using Lighthouse."
        case let .notFound(message): message ?? "That conversation no longer exists."
        case let .conflict(code, message):
            code == "turn_in_progress"
                ? "Lighthouse is still answering your last message."
                : message ?? "That couldn't be done right now."
        case let .tooLarge(message): message ?? "Files can be up to 10 MB."
        case let .unsupportedType(message): message ?? "Attach a PDF, JPEG, PNG or HEIC file."
        case let .invalid(message): message ?? "Lighthouse couldn't read that request."
        case .storageUnavailable: "Lighthouse can't reach its storage right now. Try again in a moment."
        case let .forbidden(message): message ?? "That data is switched off in Lighthouse settings."
        case let .expired(message): message ?? "This card has expired. Ask again for a fresh one."
        case let .tooSoon(message): message ?? "That can't run again yet. Try again later."
        case let .writeFailed(message): message ?? "That didn't work just now. Try again."
        case let .http(_, message):
            // An older server's raw "Internal Server Error (T=…)" is never shown.
            message.flatMap { $0.contains("(T=") ? nil : $0 } ?? "Lighthouse didn't answer. Try again."
        case let .failedTurn(message): message ?? "Something went wrong. Try again, or start a new chat."
        case let .turn(error): error.message
        case .interrupted: "The answer was cut off. Try again."
        case .idleTimeout: "Lighthouse stopped responding. Try again."
        case .transport: "Lighthouse can't be reached. Check your connection and try again."
        case .badURL, .decoding: "Lighthouse sent something this version can't read."
        }
    }
}

// The engine's REST and turn calls, played locally from `LighthouseDemoServer`: threads, settings, keys and
// check-ins live in memory for the run, and a turn streams a canned reply picked from the question.
final class LighthouseClient {
    private let server: LighthouseDemoServer

    init(server: LighthouseDemoServer = .shared) {
        self.server = server
    }

    // MARK: - Threads

    func createThread(_ body: LighthouseCreateThread = .init()) async throws -> LighthouseThread {
        try await server.respond { try $0.createThread(model: body.model) }
    }

    func threads(query: String? = nil, cursor: String? = nil, limit: Int = 20) async throws -> LighthouseThreadList {
        try await server.respond { try $0.threadList(query: query) }
    }

    func thread(id: String) async throws -> LighthouseThreadDetail {
        try await server.respond { try $0.threadDetail(id: id) }
    }

    func models() async throws -> LighthouseModelCatalogue {
        try await server.respond { try $0.catalogue() }
    }

    func updateThread(id: String, _ change: LighthouseThreadChange) async throws -> LighthouseThread {
        try await server.respond { try $0.updateThread(id: id, change) }
    }

    func deleteThread(id: String) async throws {
        try await server.respond { $0.deleteThread(id: id) }
    }

    func deleteAllThreads() async throws {
        try await server.respond { $0.deleteAllThreads() }
    }

    func reset() async throws {
        try await server.respond { $0.reset() }
    }

    // MARK: - Settings

    func settings() async throws -> LighthouseSettings {
        try await server.respond { try $0.settings() }
    }

    func screens(model: String?) async throws -> LighthouseScreenList {
        try await server.respond { try $0.screens() }
    }

    func updateSettings(_ change: LighthouseSettingsChange) async throws -> LighthouseSettings {
        try await server.respond { try $0.updateSettings(change) }
    }

    func thumbnail(attachmentID: String) async throws -> Data {
        try await server.respond { try $0.thumbnail(attachmentID) }
    }

    func rate(messageID: String, _ rating: LighthouseRating) async throws {
        try await server.respond { $0.rate(messageID, rating) }
    }

    func unrate(messageID: String) async throws {
        try await server.respond { $0.rate(messageID, nil) }
    }

    // MARK: - Own API keys

    func ownKeys() async throws -> LighthouseOwnKeyList {
        try await server.respond { try $0.ownKeys() }
    }

    func saveOwnKey(_ body: LighthouseSaveKey) async throws -> LighthouseOwnKey {
        try await server.respond { try $0.saveOwnKey(body.key) }
    }

    func deleteOwnKey(provider: String) async throws {
        try await server.respond { $0.deleteOwnKey(provider) }
    }

    // MARK: - Waypoints

    func updateWaypoint(id: String, _ change: LighthouseWaypointChange) async throws -> LighthouseWaypoint {
        try await server.respond { try $0.updateWaypoint(id: id, change) }
    }

    func deleteWaypoint(id: String) async throws {
        try await server.respond { $0.deleteWaypoint(id: id) }
    }

    // MARK: - Actions

    func decide(actionID: String, _ decision: LighthouseDecision) async throws -> LighthouseActionResult {
        try await server.respond { try $0.decide(actionID: actionID, decision) }
    }

    // MARK: - Check-ins

    func checkIns() async throws -> [LighthouseServerCheckIn] {
        try await server.respond { try $0.checkIns() }
    }

    func createCheckIn(_ body: LighthouseCheckInChange) async throws -> LighthouseServerCheckIn {
        try await server.respond { try $0.saveCheckIn(id: nil, body) }
    }

    func updateCheckIn(id: String, _ change: LighthouseCheckInChange) async throws -> LighthouseServerCheckIn {
        try await server.respond { try $0.saveCheckIn(id: id, change) }
    }

    func deleteCheckIn(id: String) async throws {
        try await server.respond { $0.deleteCheckIn(id: id) }
    }

    // MARK: - Attachments

    static let maxAttachmentBytes = 10 * 1024 * 1024

    func upload(
        _ data: Data,
        contentType: String,
        threadID: String?,
        progress: @escaping @Sendable (Double) -> Void = { _ in }
    ) async throws -> LighthouseAttachment {
        guard data.count <= Self.maxAttachmentBytes else { throw LighthouseError.tooLarge(nil) }
        for step in 1 ... LighthouseDemoServer.uploadSteps {
            try await Task.sleep(for: LighthouseDemoServer.uploadStep)
            progress(Double(step) / Double(LighthouseDemoServer.uploadSteps))
        }
        return try server.storeAttachment(data, contentType: contentType)
    }

    // MARK: - Turns

    func turn(threadID: String, _ body: LighthouseTurnRequest) -> AsyncThrowingStream<LighthouseStreamEvent, Error> {
        server.turn(threadID: threadID, message: body.message, replyTo: body.replyTo, attachments: body.attachments)
    }

    func whisperTurn(_ body: LighthouseWhisperTurnRequest) -> AsyncThrowingStream<LighthouseStreamEvent, Error> {
        server.turn(threadID: nil, message: body.message, replyTo: nil, attachments: [])
    }
}
