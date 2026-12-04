//
//  LighthouseChatView.swift
//  Widgets
//
//  Created by Dom Montalto on 3/9/2026.
//

import SwiftUI

typealias LighthouseChatMessage = BrightChatMessage<LighthouseResponsePayload>

enum LighthouseAction {
    case checkIn
    case ask(String)

    var prompt: String {
        switch self {
        case .checkIn: "Check In"
        case let .ask(question): question
        }
    }
}

// A demo of Lighthouse as a chat: the shared thread over a frosted wash, the
// suggestion chips above the input, and canned replies after a beat.
struct LighthouseChatView: View {
    @Binding var isThinking: Bool
    @Binding var selectedModel: LighthouseModel
    var usesApiKey = false
    @Binding var showingModelSelector: Bool
    var isTyping: FocusState<Bool>.Binding
    @Binding var attachments: [BrightChatAttachment]
    let dictation: BrightDictation
    // Each change clears the thread for a new chat.
    var resetCount = 0
    var action: LighthouseAction?
    let onDismiss: () -> Void
    let onAttach: (BrightChatAttachmentSource) -> Void
    // The welcome beacon's centre in global coordinates, for the opening burst.
    var onBeaconCentre: (CGPoint) -> Void = { _ in }
    // A prompt typed somewhere other than the chat's own input; it's sent, then cleared.
    var externalPrompt: Binding<String?> = .constant(nil)
    // Held back by the tray until it has settled at its new height.
    var showsWelcome = true
    var isWhispering = false

    @State private var messages = [LighthouseChatMessage]()
    @State private var isTopicOpen = false
    @AppStorage("lighthouseSpeed") private var speed = LighthouseSpeed.adaptive
    @State private var customPrompts = [String]()
    @State private var replyIndex = 0
    @State private var replyTask: Task<Void, Never>?

    var body: some View {
        BrightChatV5(
            messages: messages,
            isThinking: isThinking,
            isBusy: isThinking,
            isTyping: isTyping,
            showsThinkingOrb: false,
            focusesOnAppear: false,
            suggestions: isWhispering ? nil : BrightChatSuggestions(
                prompts: Constants.quickActions,
                custom: customPrompts,
                onTap: send,
                // TODO: Decide whether to delete custom prompt creation.
//                onAdd: { customPrompts.append($0) },
                onDelete: { prompt in customPrompts.removeAll { $0 == prompt } }
            ),
            onSend: send,
            onStop: stopThinking,
            onSwipeDismiss: onDismiss,
            attachments: $attachments,
            onAttach: onAttach,
            dictation: dictation,
            response: { message in
                if let payload = message.payload, payload.isThoughtProcess {
                    LighthouseThinkingInline(steps: LighthouseDemo.thoughtSteps, thoughtSeconds: payload.thoughtSeconds)
                } else {
                    LighthouseChatResponse(text: message.text, items: message.payload?.items ?? [], checkIn: message.payload?.checkIn, date: message.date, onSubmit: send)
                }
            },
            modelPicker: {
                HStack(spacing: .spacing1x) {
                    modelPickerButton
                    speedMenu
                }
                .padding(.leading, .spacing1x)
            }
        )
        // Shown as is: no fade or rise, so it's simply there when the tray is pulled up.
        .onPreferenceChange(BrightChatTopicOpenKey.self) { isTopicOpen = $0 }
        .overlay {
            if messages.isEmpty, showsWelcome, !isWhispering {
                welcome
                    .opacity(isTopicOpen && isTyping.wrappedValue ? .zero : .opaque)
                    .animation(.brightEaseInOut, value: isTopicOpen)
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }
        }
        .animation(.brightEaseInOut, value: messages.isEmpty)
        .animation(.brightEaseInOut, value: isWhispering)
        .safeAreaInset(edge: .top, spacing: .spacing0x) {
            Color.clear.frame(height: .spacing2x)
        }
        .onDisappear { replyTask?.cancel() }
        .task {
            run(action)
            sendExternalPrompt()
        }
        .onChange(of: externalPrompt.wrappedValue) { _, _ in sendExternalPrompt() }
        .onChange(of: resetCount) { _, _ in
            replyTask?.cancel()
            replyTask = nil
            messages = []
            replyIndex = 0
            isThinking = false
        }
    }

    private var welcome: some View {
        VStack(spacing: .spacing2x) {
            Spacer(minLength: .spacing0x)

            VStack(spacing: .spacing3x) {
                BrightSolvingGalaxyV5(state: .idle, size: Constants.welcomeOrbSize)
                    .onGeometryChange(for: CGPoint.self) { proxy in
                        let frame = proxy.frame(in: .global)
                        return CGPoint(x: frame.midX, y: frame.midY)
                    } action: { onBeaconCentre($0) }

                BrightText(Constants.welcomeTitle, size: .subheading, color: .semiLightTextColor)
                    .multilineTextAlignment(.center)
                    .brightShimmerV5(duration: Constants.welcomeShimmer)
            }

            Spacer(minLength: .spacing0x)
            Spacer(minLength: .spacing0x)
            Spacer(minLength: .spacing0x)
        }
        .frame(maxHeight: .infinity)
        .padding(.horizontal, .spacing6x)
        .offset(y: isTyping.wrappedValue ? -Constants.typingLift : .spacing0x)
        .animation(.brightEaseInOut, value: isTyping.wrappedValue)
    }

    private var modelPickerButton: some View {
        Button {
            guard !isThinking else { return }
            isTyping.wrappedValue = false
            showingModelSelector = true
        } label: {
            modelGlyph
                .frame(height: BrightButtonSizes.large.rawValue)
                // The glyph is narrow, so the target reaches past it without
                // widening the gap to the pill.
                .contentShape(Rectangle().inset(by: -.spacing105x))
        }
    }

    // The key stands in for the model logo while a bring-your-own key is in use.
    @ViewBuilder
    private var modelGlyph: some View {
        if usesApiKey {
            LighthouseApiKeyGlyph(size: BrightButtonSizes.small.rawValue)
        } else {
            Image(selectedModel.tierImageName)
                .resizable()
                .scaledToFill()
                .frame(width: BrightButtonSizes.small.rawValue, height: BrightButtonSizes.small.rawValue)
                .clipShape(Circle())
                .lighthouseModelSheen(selectedModel.tint)
        }
    }

    private var speedMenu: some View {
        Menu {
            Picker("Speed", selection: $speed) {
                ForEach(LighthouseSpeed.allCases) { speed in
                    Label {
                        Text(speed.title)
                        Text(speed.subtitle)
                    } icon: {
                        Image(systemName: speed.symbol)
                    }
                    .tag(speed)
                }
            }
        } label: {
            speedPill
        }
        .buttonStyle(.plain)
        .modifier(BrightGlassEffectV5(shape: .capsule))
        .brightHapticV5(.light, trigger: speed)
    }

    private var speedPill: some View {
        HStack(spacing: .spacing1x) {
            Image(systemName: speed.symbol)
                .font(.standard(size: BrightButtonSizes.small.defaultFontSize, weight: .regular))
                .foregroundStyle(Color.textColor)
                .contentTransition(.symbolEffect(.replace))

            BrightText(speed.title, size: BrightButtonSizes.small.defaultFontSize)
        }
        .fixedSize()
        .animation(.brightSnappy, value: speed)
        .padding(.horizontal, .spacing105x)
        .frame(height: BrightButtonSizes.small.rawValue)
        .compositingGroup()
    }

    // Also run on appear: the prompt can be set before the chat is on screen.
    private func sendExternalPrompt() {
        guard let prompt = externalPrompt.wrappedValue else { return }
        externalPrompt.wrappedValue = nil
        send(prompt)
    }

    private func send(_ text: String) {
        let sent = attachments
        withAnimation(.brightSnappy) {
            messages.append(LighthouseChatMessage(kind: .user, text: text, attachments: sent))
            attachments = []
            isThinking = true
        }
        let isCheckIn = text.trimmingCharacters(in: .whitespacesAndNewlines) == LighthouseAction.checkIn.prompt
        replyTask = Task {
            if isCheckIn {
                await replyToCheckIn()
            } else {
                await reply()
            }
        }
    }

    private func reply() async {
        let thinkingSeconds = Constants.thinkingSeconds
        guard await think(for: thinkingSeconds) else { return }
        // The first answer is the demo story with its widgets; later ones are
        // plain text.
        let message: LighthouseChatMessage = if replyIndex == 0 {
            LighthouseChatMessage(
                kind: .response,
                text: LighthouseDemo.sleepPartOne,
                payload: LighthouseResponsePayload(items: LighthouseDemo.sleepItems)
            )
        } else {
            LighthouseChatMessage(
                kind: .assistant,
                text: LighthouseDemo.replies[(replyIndex - 1) % LighthouseDemo.replies.count]
            )
        }
        replyIndex += 1
        withAnimation(.brightSnappy) {
            isThinking = false
            finishThinking(after: thinkingSeconds)
            messages.append(message)
        }
    }

    // The thinking row lands a beat after the sent message, so the send
    // flight still sees the user's bubble as the newest arrival.
    private func think(for seconds: TimeInterval) async -> Bool {
        do {
            try await Task.sleep(for: .seconds(Constants.thinkingDelay))
            withAnimation(.brightSnappy) {
                messages.append(LighthouseChatMessage(kind: .response, text: "", payload: LighthouseResponsePayload(isThoughtProcess: true)))
            }
            try await Task.sleep(for: .seconds(seconds - Constants.thinkingDelay))
            return true
        } catch {
            return false
        }
    }

    private func finishThinking(after seconds: TimeInterval) {
        guard let index = messages.lastIndex(where: isStillThinking) else { return }
        messages[index].payload?.thoughtSeconds = Int(seconds.rounded())
    }

    private func removeThinking() {
        messages.removeAll(where: isStillThinking)
    }

    private func isStillThinking(_ message: LighthouseChatMessage) -> Bool {
        guard let payload = message.payload else { return false }
        return payload.isThoughtProcess && payload.thoughtSeconds == nil
    }

    private func run(_ action: LighthouseAction?) {
        guard let action, messages.isEmpty else { return }
        send(action.prompt)
    }

    private func replyToCheckIn() async {
        let thinkingSeconds = Constants.thinkingSeconds
        guard await think(for: thinkingSeconds) else { return }
        let review = LighthouseDemo.weeklyClimbingReview
        withAnimation(.brightSnappy) {
            isThinking = false
            finishThinking(after: thinkingSeconds)
            messages.append(LighthouseChatMessage(
                kind: .response,
                text: review.title,
                payload: LighthouseResponsePayload(checkIn: review)
            ))
        }
    }

    private func stopThinking() {
        replyTask?.cancel()
        replyTask = nil
        withAnimation(.brightSnappy) {
            isThinking = false
            removeThinking()
        }
    }

    private enum Constants {
        static let welcomeOrbSize: CGFloat = 100
        static let welcomeShimmer: TimeInterval = 3
        static let typingLift: CGFloat = .spacing4x
        static let welcomeTitle = "Ask Lighthouse anything"
        static let quickActions = [
            BrightChatExample("bell.badge.waveform", "Create alerts"),
            BrightChatExample("person.fill.checkmark.and.xmark", "Check In"),
            BrightChatExample("figure.indoor.cycle", "Create workout program"),
            BrightChatExample(
                "chevron.compact.up.chevron.compact.right.chevron.compact.down.chevron.compact.left",
                "Create waypoint"
            ),
            BrightChatExample("graph.3d", "Trend analysis"),
            BrightChatExample("graph.2d", "Forecast metrics"),
            BrightChatExample("fork.knife", "Log food"),
        ]
        static let thinkingSeconds: TimeInterval = 10
        static let thinkingDelay: TimeInterval = 0.4
    }
}

#Preview {
    @Previewable @State var isThinking = false
    @Previewable @State var selectedModel = LighthouseModel.chatGPT
    @Previewable @State var showingModelSelector = false
    @Previewable @FocusState var isTyping: Bool
    @Previewable @State var attachments = [BrightChatAttachment]()

    Color.defaultBackground
        .ignoresSafeArea()
        .overlay(alignment: .bottom) {
            LighthouseChatView(
                isThinking: $isThinking,
                selectedModel: $selectedModel,
                showingModelSelector: $showingModelSelector,
                isTyping: $isTyping,
                attachments: $attachments,
                dictation: BrightDictation(),
                onDismiss: {},
                onAttach: { _ in }
            )
            .background { LighthouseChatBackground() }
        }
}
