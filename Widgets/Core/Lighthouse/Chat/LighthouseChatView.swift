//
//  LighthouseChatView.swift
//  Bright
//
//  Created by Dom Montalto on 2/9/2026.
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI

typealias LighthouseChatMessage = BrightChatMessage<LighthouseReply>

enum LighthouseAction: Equatable {
    case checkIn
    // Opens Lighthouse on its settings, from a data-access notice outside the chat.
    case settings
    // Opens a thread, from a BrightOS://lighthouse/threads/<id> link.
    case thread(String)
    // A new normal chat asking the question, from a BrightOS://lighthouse/new?prompt= link.
    case newChat(String?)

    var prompt: String {
        switch self {
        case .checkIn: "Check In"
        case .settings: "Settings"
        case .thread, .newChat: ""
        }
    }
}

// Lighthouse as a chat: the shared thread over the story's frosted background,
// with the tier glyph and pill beside the field opening the model picker.
struct LighthouseChatView: View {
    @Bindable var viewModel: LighthouseViewModel
    // Owned by the layer, which puts the keyboard away when the menu slides in.
    var isTyping: FocusState<Bool>.Binding
    // Images queued for the next message and the mic, both owned by the layer
    // so the pickers and the island can be presented from the screen root.
    @Binding var attachments: [BrightChatAttachment]
    let dictation: BrightDictation
    let onDismiss: () -> Void
    let onAttach: (BrightChatAttachmentSource) -> Void
    var onBeaconCentre: (CGPoint) -> Void = { _ in }
    var showsWelcome = true
    @State private var isTopicOpen = false

    // The tier picked from the pill; nil falls back to the stored choice, and
    // it clears whenever the model or the selector sheet changes so the pill
    // rereads what was saved there.

    var body: some View {
        BrightChatV5(
            messages: viewModel.messages,
            isThinking: viewModel.isLoading,
            isBusy: viewModel.isLoading,
            isTyping: isTyping,
            showsThinkingOrb: false,
            focusesOnAppear: false,
            suggestions: viewModel.isWhisper ? nil : BrightChatSuggestions(
                prompts: quickActions,
                custom: viewModel.customPrompts,
                onTap: tapQuickAction,
                // TODO: Decide whether to delete custom prompt creation.
//                onAdd: { viewModel.addCustomPrompt($0) },
                onDelete: { viewModel.deleteCustomPrompt($0) }
            ),
            onSend: send,
            onStop: { viewModel.cancelActiveTask() },
            onRetry: { viewModel.retry() },
            onSwipeDismiss: onDismiss,
            attachments: $attachments,
            onAttach: onAttach,
            dictation: dictation,
            placeholder: viewModel.placeholder,
            response: { message in
                if let reply = message.payload {
                    LighthouseResponseView(
                        reply: reply,
                        onSend: { viewModel.send($0) },
                        onAnswer: { viewModel.answer($0, with: $1, in: reply) },
                        onNextStep: { viewModel.follow($0) },
                        onRate: { viewModel.rate(reply, $0) },
                        cardState: { viewModel.cardState($0) },
                        onDecide: { viewModel.decide($0, $1, $2) },
                        onChartTap: { viewModel.chartFeature = $0 },
                        onLink: { viewModel.openTarget($0) }
                    )
                    .environment(\.openURL, OpenURLAction { url in
                        viewModel.openLink(url) ? .handled : .systemAction
                    })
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
        .environment(\.brightChatOnNewChat, { viewModel.startNewChat() })
        .onPreferenceChange(BrightChatTopicOpenKey.self) { isTopicOpen = $0 }
        .overlay {
            if isWelcomeShown {
                welcome
                    .opacity(isTopicOpen && isTyping.wrappedValue ? .zero : .opaque)
                    .animation(.brightEaseInOut, value: isTopicOpen)
                    .allowsHitTesting(!(isTopicOpen && isTyping.wrappedValue))
                    .transition(.opacity)
            }
        }
        .animation(.brightEaseInOut, value: isWelcomeShown)
        .task { await viewModel.prepare() }
        .safeAreaInset(edge: .top, spacing: .spacing0x) {
            Color.clear.frame(height: .spacing2x)
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.height
        } action: { height in
            viewModel.viewHeight = height
        }
        .onChange(of: isTyping.wrappedValue) { _, focused in
            viewModel.isComposing = focused
        }
    }

    private var isWelcomeShown: Bool {
        showsWelcome && viewModel.messages.isEmpty && !viewModel.isOpeningThread
    }

    private var welcome: some View {
        VStack(spacing: .spacing2x) {
            Spacer(minLength: .spacing0x)

            VStack(spacing: .spacing3x) {
                LighthouseWelcomeOrb(size: Constants.welcomeOrbSize, isWhisper: viewModel.isWhisper)
                    .onGeometryChange(for: CGPoint.self) { proxy in
                        let frame = proxy.frame(in: .global)
                        return CGPoint(x: frame.midX, y: frame.midY)
                    } action: { onBeaconCentre($0) }

                BrightText(Constants.welcomeTitle, size: .subheading, color: .semiLightTextColor)
                    .multilineTextAlignment(.center)
                    .brightShimmerV5(duration: Constants.welcomeShimmer)
                    .allowsHitTesting(false)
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
            guard !viewModel.isLoading else { return }
            isTyping.wrappedValue = false
            viewModel.showingModelSelector = true
        } label: {
            modelGlyph
                .frame(height: BrightButtonSizes.large.rawValue)
                // The glyph is narrow, so the target reaches past it without
                // widening the gap to the pill.
                .contentShape(Rectangle().inset(by: -.spacing105x))
        }
        .accessibilityLabel(Constants.modelLabel)
        .accessibilityValue(viewModel.selectedModel.displayName)
    }

    @ViewBuilder
    private var modelGlyph: some View {
        if !viewModel.selectedModel.hasArtwork {
            LighthouseMoreModelsGlyph(size: BrightButtonSizes.small.rawValue, maker: viewModel.selectedModel.selectedTier().label)
        } else {
            Image(viewModel.selectedModel.tierImageName)
                .resizable()
                .scaledToFill()
                .frame(width: BrightButtonSizes.small.rawValue, height: BrightButtonSizes.small.rawValue)
                .clipShape(Circle())
                .lighthouseModelSheen(viewModel.selectedModel.tint)
                .overlay(alignment: .bottomTrailing) {
                    if onOwnKey {
                        Image(systemName: Constants.keySymbol)
                            .font(.system(size: Constants.keyBadgeGlyph, weight: .semibold))
                            .foregroundStyle(Color.textColor)
                            .frame(width: Constants.keyBadgeSize, height: Constants.keyBadgeSize)
                            .modifier(BrightGlassEffectV5(shape: .circle))
                            .offset(x: Constants.keyBadgeOffset, y: Constants.keyBadgeOffset)
                    }
                }
                .accessibilityValue(onOwnKey ? Constants.ownKeyValue : "")
        }
    }

    // The selected tier runs on the person's own key, not Bright's.
    private var onOwnKey: Bool {
        viewModel.ownKeyCovers(modelID: tier.modelId)
    }

    private var tier: LighthouseModelTier {
        viewModel.selectedModel.selectedTier()
    }

    private var speedMenu: some View {
        Menu {
            Picker(Constants.speedTitle, selection: Binding(get: { viewModel.speed }, set: { viewModel.pickSpeed($0) })) {
                ForEach(LighthouseSpeed.allCases) { speed in
                    Label {
                        Text(viewModel.ownKeyCovers(speed: speed) ? "\(speed.title) \(Constants.yourKeySuffix)" : speed.title)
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
        .brightHapticV5(.light, trigger: viewModel.speed)
    }

    private var speedPill: some View {
        HStack(spacing: .spacing1x) {
            Image(systemName: viewModel.speed.symbol)
                .font(.standard(size: BrightButtonSizes.small.defaultFontSize, weight: .regular))
                .foregroundStyle(Color.textColor)
                .contentTransition(.symbolEffect(.replace))

            BrightText(viewModel.speed.title, size: BrightButtonSizes.small.defaultFontSize)
        }
        .fixedSize()
        .animation(.brightSnappy, value: viewModel.speed)
        .padding(.horizontal, .spacing105x)
        .frame(height: BrightButtonSizes.small.rawValue)
        .compositingGroup()
    }

    // Chips for features the engine doesn't have yet stay hidden.
    private var quickActions: [BrightChatExample] {
         Constants.quickActions.filter { !Constants.unservedActions.contains($0.prompt) }
    }

    private func tapQuickAction(_ prompt: String) {
        if prompt == LighthouseAction.checkIn.prompt {
            viewModel.showingCheckIns = true
        } else {
            viewModel.send(prompt)
        }
    }

    private func send(_ text: String) {
        let sent = attachments
        withAnimation(.brightSnappy) {
            attachments = []
            viewModel.send(text, attachments: sent)
        }
    }

    private enum Constants {
        static let welcomeOrbSize: CGFloat = 140
        static let welcomeShimmer: TimeInterval = 3
        static let typingLift: CGFloat = .spacing4x
        static let welcomeTitle = "Ask about the full picture of your health"
        static let speedTitle = "Speed"
        static let keySymbol = "key.fill"
        static let keyBadgeSize: CGFloat = 16
        static let keyBadgeGlyph: CGFloat = 8
        static let keyBadgeOffset: CGFloat = .spacing05x
        static let ownKeyValue = "On your API key"
        static let modelLabel = "Model"
        static let yourKeySuffix = "· your key"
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
        static let unservedActions: Set<String> = ["Create alerts"]
    }
}

private struct LighthouseWelcomeOrb: View {
    let size: CGFloat
    let isWhisper: Bool

    @State private var origin = CGPoint.zero
    @State private var taps = 0
    @State private var boost = 0.0
    @State private var isPressed = false

    var body: some View {
        BrightSolvingGalaxyV5(state: .idle, size: size, audioLevel: boost)
            .overlay {
                Image(ImageNames.lighthouseWhisperV5)
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(Color.white)
                    .frame(width: size * LighthouseWelcomeOrbConstants.whisperIconScale, height: size * LighthouseWelcomeOrbConstants.whisperIconScale)
                    .opacity(isWhisper ? .opaque : .zero)
                    .scaleEffect(isWhisper ? 1 : LighthouseWelcomeOrbConstants.pressedScale)
                    .animation(.brightEaseInOut, value: isWhisper)
                    .allowsHitTesting(false)
            }
            .brightTapRippleV5(origin: origin, trigger: taps)
            .scaleEffect(isPressed ? LighthouseWelcomeOrbConstants.pressedScale : 1)
            .animation(.brightBouncy, value: isPressed)
            .contentShape(Circle())
            .onTapGesture { location in
                origin = location
                taps += 1
            }
            .brightHapticV5(.medium, trigger: taps)
            .task(id: taps) {
                guard taps > 0 else { return }
                isPressed = true
                boost = 1
                try? await Task.sleep(for: LighthouseWelcomeOrbConstants.pressDuration)
                isPressed = false
                try? await Task.sleep(for: LighthouseWelcomeOrbConstants.boostDuration)
                boost = 0
            }
    }
}

private enum LighthouseWelcomeOrbConstants {
    static let pressedScale: CGFloat = 0.92
    static let whisperIconScale: CGFloat = 0.4
    static let pressDuration: Duration = .milliseconds(120)
    static let boostDuration: Duration = .milliseconds(450)
}
