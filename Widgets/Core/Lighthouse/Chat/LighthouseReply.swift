//
//  LighthouseReply.swift
//  Bright
//
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import Foundation

// One assistant turn, filled in as its events arrive. A reference type so the reply's
// view follows it directly; the chat shell only diffs its messages by id.
@MainActor @Observable
final class LighthouseReply: Identifiable {

    enum Status: Equatable {
        case streaming
        case completed
        // Stop was tapped, or the thread holds a question with no stored answer.
        case stopped
        case failed(LighthouseError)
    }

    struct Step: Identifiable, Equatable {
        // Stable across redraws, so the timeline keeps each row's state.
        let rowID = UUID()
        let id: String
        let kind: String
        let label: String
        let tool: String?
        var ms: Int?
        var detail: String?
    }

    let id = UUID()
    private(set) var messageID: String?
    private(set) var steps: [Step] = []
    private(set) var blocks: [LighthouseBlock] = []
    private(set) var claims: [String: LighthouseClaim] = [:]
    private(set) var status: Status
    private(set) var thoughtSeconds: Int?
    // The model that answered, as the server names it: turn.started's, then turn.completed's when it says.
    private(set) var model: String?
    private(set) var createdAt: Date
    // Choices blocks already answered, so their box locks.
    var answeredChoices: Set<String> = []
    // The person's thumb, shown before the server confirms it.
    var rating: LighthouseRating?
    // Attachments going up before the turn starts, 0-1; nil once they're sent.
    var uploadProgress: Double?

    private let startedAt = Date()

    init() {
        status = .streaming
        createdAt = .now
    }

    // A reply read back from the thread.
    init(message: LighthouseMessage) {
        messageID = message.id
        blocks = message.blocks
        claims = message.claims ?? [:]
        rating = message.feedback?.value
        status = .completed
        createdAt = message.createdAt.flatMap { Date(lighthouseISO: $0) } ?? .now
    }

    // Blocks with no stored message: a whisper card's confirmation.
    init(blocks: [LighthouseBlock]) {
        self.blocks = blocks
        status = .completed
        createdAt = .now
    }

    static func stopped() -> LighthouseReply {
        let reply = LighthouseReply()
        reply.status = .stopped
        return reply
    }

    var isStreaming: Bool { status == .streaming }

    var hasThinking: Bool { !steps.isEmpty || isStreaming }

    var text: String {
        blocks.compactMap { block in
            if case let .text(text) = block { text.text } else { nil }
        }
        .joined(separator: "\n\n")
    }

    func apply(_ event: LighthouseStreamEvent) {
        switch event {
        case let .turnStarted(started):
            model = started.model
        case .unknown:
            break
        case let .stepStarted(step):
            guard !steps.contains(where: { $0.id == step.stepID }) else { return }
            steps.append(Step(id: step.stepID, kind: step.kind, label: step.label, tool: step.tool, ms: nil, detail: step.detail))
        case let .stepFinished(step):
            if let index = steps.firstIndex(where: { $0.id == step.stepID }) {
                steps[index].ms = step.ms
                steps[index].detail = step.detail
            } else {
                steps.append(Step(id: step.stepID, kind: step.kind, label: step.label, tool: step.tool, ms: step.ms, detail: step.detail))
            }
        case let .blockDelta(delta):
            finishThinking()
            if let index = blocks.firstIndex(where: { $0.id == delta.blockID }),
               case var .text(text) = blocks[index] {
                text.text += delta.text
                blocks[index] = .text(text)
            } else {
                blocks.append(.text(.init(id: delta.blockID, text: delta.text, claims: nil, source: nil)))
            }
        case let .blockReplace(replace):
            finishThinking()
            if let index = blocks.firstIndex(where: { $0.id == replace.blockID }),
               case var .text(text) = blocks[index] {
                text.text = replace.text
                blocks[index] = .text(text)
            } else {
                blocks.append(.text(.init(id: replace.blockID, text: replace.text, claims: nil, source: nil)))
            }
        case let .block(block):
            finishThinking()
            if let index = blocks.firstIndex(where: { $0.id == block.id }) {
                blocks[index] = block
            } else {
                blocks.append(block)
            }
        case let .turnCompleted(completed):
            messageID = completed.messageID
            if let answered = completed.model { model = answered }
            finishThinking()
            status = .completed
        case let .turnError(error):
            // Text streamed before the error isn't a reply.
            blocks.removeAll()
            finishThinking()
            status = .failed(.turn(error))
        }
    }

    func fail(_ error: LighthouseError) {
        guard isStreaming else { return }
        finishThinking()
        status = .failed(error)
    }

    // A file the size check or the server turned down: the reason as a notice, in place of a reply.
    func refuse(_ error: LighthouseError) {
        guard isStreaming else { return }
        finishThinking()
        uploadProgress = nil
        blocks = [.notice(.init(id: "upload", kind: "error", text: error.userMessage))]
        status = .completed
    }

    func stop() {
        guard isStreaming else { return }
        finishThinking()
        status = .stopped
    }

    // LH-QUEUE: the stream dropped while the server kept answering; a step says the app is waiting for it.
    func showReconnecting() {
        guard isStreaming, !steps.contains(where: { $0.id == Self.reconnectStep }) else { return }
        steps.append(Step(id: Self.reconnectStep, kind: "context", label: Self.reconnectLabel, tool: nil, ms: nil, detail: nil))
    }

    // LH-QUEUE: the reply the server stored for this turn, in place of what the dropped stream had shown.
    func recover(from message: LighthouseMessage) {
        guard isStreaming else { return }
        if let index = steps.firstIndex(where: { $0.id == Self.reconnectStep }) {
            steps[index].ms = Int(Date().timeIntervalSince(startedAt) * 1000)
        }
        finishThinking()
        messageID = message.id
        blocks = message.blocks
        claims = message.claims ?? [:]
        if rating == nil { rating = message.feedback?.value }
        if let created = message.createdAt.flatMap({ Date(lighthouseISO: $0) }) { createdAt = created }
        status = .completed
    }

    private static let reconnectStep = "lh-reconnect"
    private static let reconnectLabel = "Reconnecting to the answer"

    // The stream carries no claims; the stored message has them.
    func adopt(_ message: LighthouseMessage) {
        claims = message.claims ?? [:]
        if blocks.isEmpty { blocks = message.blocks }
        if rating == nil { rating = message.feedback?.value }
        if let created = message.createdAt.flatMap({ Date(lighthouseISO: $0) }) { createdAt = created }
    }

    var claimsByID: [String: LighthouseClaim] { claims }

    func claims(for ids: [String]?) -> [LighthouseClaim] {
        (ids ?? []).compactMap { claims[$0] }
    }

    private func finishThinking() {
        guard thoughtSeconds == nil, isStreaming else { return }
        thoughtSeconds = max(1, Int(Date().timeIntervalSince(startedAt).rounded()))
    }
}

extension LighthouseReply: Equatable {
    nonisolated static func == (lhs: LighthouseReply, rhs: LighthouseReply) -> Bool {
        lhs === rhs
    }
}
