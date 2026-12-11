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
                    .environment(\.brightCardColorOverride, .defaultCards)
                }
            },
            modelPicker: {
                HStack(spacing: .spacing2x) {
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
                LighthouseWelcomeOrb(size: Constants.welcomeOrbSize)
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

    private func send(_ text: String) {
        let sent = attachments
        withAnimation(.brightSnappy) {
            attachments = []
            viewModel.send(text, attachments: sent)
        }
    }

    private enum Constants {
        static let welcomeOrbSize: CGFloat = 120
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
    }
}

private struct LighthouseWelcomeOrb: View {
    let size: CGFloat

    @State private var origin = CGPoint.zero
    @State private var taps = 0
    @State private var boost = 0.0
    @State private var isPressed = false
    @State private var holdStart: Date?
    @State private var isHolding = false
    @State private var hasArrived = false

    var body: some View {
        BrightSolvingGalaxyV5(state: .idle, size: size, audioLevel: boost)
            .brightTapRippleV5(origin: origin, trigger: taps)
            .scaleEffect(scale)
            .animation(isHolding ? .brightDraw : .brightBouncy, value: scale)
            .opacity(hasArrived ? .opaque : .zero)
            .blur(radius: hasArrived ? .zero : Constants.arrivalBlur)
            .contentShape(Circle())
            .gesture(press)
            .brightHapticV5(.medium, trigger: taps)
            .brightHapticV5(.light, trigger: isHolding) { _, holding in holding }
            .task(id: taps) {
                guard taps > 0 else { return }
                isPressed = true
                boost = 1
                try? await Task.sleep(for: Constants.pressDuration)
                isPressed = false
                try? await Task.sleep(for: Constants.boostDuration)
                boost = 0
            }
            // A hold squeezes the orb slowly and stirs it until the finger lifts.
            .task(id: holdStart) {
                guard holdStart != nil else { return }
                try? await Task.sleep(for: Constants.holdDelay)
                guard !Task.isCancelled, holdStart != nil else { return }
                isHolding = true
                boost = 1
            }
            // It grows in from small and soft, stirred as it lands.
            .task {
                boost = 1
                withAnimation(.brightReveal) { hasArrived = true }
                try? await Task.sleep(for: Constants.arrivalSettle)
                if !isHolding { boost = 0 }
            }
    }

    private var scale: CGFloat {
        if !hasArrived { return Constants.arrivalScale }
        if isHolding { return Constants.holdScale }
        return isPressed ? Constants.pressedScale : 1
    }

    private var press: some Gesture {
        DragGesture(minimumDistance: .zero)
            .onChanged { value in
                guard holdStart == nil else { return }
                holdStart = .now
                origin = value.startLocation
                isPressed = true
            }
            .onEnded { _ in
                holdStart = nil
                isHolding = false
                taps += 1
            }
    }

    private typealias Constants = LighthouseWelcomeOrbConstants
}

private enum LighthouseWelcomeOrbConstants {
    static let pressedScale: CGFloat = 0.92
    static let holdScale: CGFloat = 0.84
    static let arrivalScale: CGFloat = 0.6
    static let arrivalBlur: CGFloat = .spacing2x
    static let pressDuration: Duration = .milliseconds(120)
    static let boostDuration: Duration = .milliseconds(450)
    static let holdDelay: Duration = .milliseconds(250)
    static let arrivalSettle: Duration = .milliseconds(800)
}
