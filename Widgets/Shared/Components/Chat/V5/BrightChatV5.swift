//
//  BrightChatV5.swift
//  Bright
//
//  Created by Dom Montalto on 2/9/2026.
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI
import UIKit

nonisolated struct BrightChatMessage<Payload>: Identifiable, Equatable {
    enum Kind: Equatable {
        case user
        case assistant
        // A reply the caller draws itself, from the payload it carried.
        case response
        // A turn that never came back — rendered with a retry button.
        case failure
    }

    let id = UUID()
    let date = Date()
    let kind: Kind
    let text: String
    var payload: Payload?
    // How long the model worked before this reply; set, a "Thought for…" row
    // sits above the answer and opens the thought process.
    var thoughtSeconds: Int?
    // Images sent along with the text, shown above it in the bubble.
    var attachments: [BrightChatAttachment] = []
    // A failure the caller can't try again leaves Retry off its row.
    var isRetryable = true
    // A failure that retrying won't fix: the row offers a new chat (brightChatOnNewChat).
    var offersNewChat = false
    // A question sent while the last one is still being answered: it waits its turn (LH-QUEUE).
    var isQueued = false

    init(
        kind: Kind,
        text: String,
        payload: Payload? = nil,
        thoughtSeconds: Int? = nil,
        attachments: [BrightChatAttachment] = [],
        isRetryable: Bool = true
    ) {
        self.kind = kind
        self.text = text
        self.payload = payload
        self.thoughtSeconds = thoughtSeconds
        self.attachments = attachments
        self.isRetryable = isRetryable
    }

    // A queued question that's sent redraws without its "Waiting" line.
    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id && lhs.isQueued == rhs.isQueued
    }
}

// A starter prompt paired with the glyph for what it asks about.
nonisolated struct BrightChatExample {
    let symbol: String
    let prompt: String

    init(_ symbol: String, _ prompt: String) {
        self.symbol = symbol
        self.prompt = prompt
    }
}

nonisolated struct BrightChatEmptyState {
    let title: String
    let examples: [BrightChatExample]

    init(title: String, examples: [BrightChatExample]) {
        self.title = title
        self.examples = examples
    }
}

// The chips above the input bar.
struct BrightChatSuggestions {
    var prompts: [BrightChatExample] = []
    var custom: [String] = []
    var onTap: (String) -> Void
    // TODO: Decide whether to delete custom prompt creation.
//    var onAdd: ((String) -> Void)?
    var onDelete: ((String) -> Void)?

    var isEmpty: Bool {
        prompts.isEmpty && custom.isEmpty
    }
}

// The chat shell: what you send lands as an iMessage-style bubble, the orb
// spins while the answer is worked out, and a reply lands as plain text or as
// whatever the caller draws for a `.response`. The caller owns the background
// and the response design; everything else — thread, empty state, suggestion
// chips and the input bar — lives here.
struct BrightChatV5<Payload, Response: View, ModelPicker: View>: View {
    let messages: [BrightChatMessage<Payload>]
    let isThinking: Bool
    let isBusy: Bool
    var isTyping: FocusState<Bool>.Binding
    // Off when the caller draws the orb somewhere of its own — Lighthouse
    // hangs it off the Dynamic Island instead of the thread.
    var showsThinkingOrb = true
    // Off to leave the keyboard down until the field is tapped.
    var focusesOnAppear = true
    var emptyState: BrightChatEmptyState?
    var suggestions: BrightChatSuggestions?
    var onSend: (String) -> Void
    var onStop: () -> Void
    @Environment(\.brightChatOnNewChat) private var onNewChat
    var onRetry: () -> Void = {}
    // Set to make a swipe down on the card — once the keyboard is away —
    // dismiss the whole chat.
    var onSwipeDismiss: (() -> Void)?
    // Tapping a reply's "Thought for…" row; the caller presents the detail.
    var onThoughtTap: ((BrightChatMessage<Payload>) -> Void)?
    // Images queued in the input card for the next message; the caller owns
    // them so it can present the pickers from the screen root.
    var attachments: Binding<[BrightChatAttachment]> = .constant([])
    var onAttach: (BrightChatAttachmentSource) -> Void = { _ in }
    // The caller's dictation, when it wants to watch the mic itself.
    var dictation: BrightDictation?
    // Fixes the input's placeholder instead of rotating through the topics' prompts.
    var placeholder: String?
    @ViewBuilder var response: (BrightChatMessage<Payload>) -> Response
    @ViewBuilder var modelPicker: ModelPicker

    @State private var draft = ""
    @State private var flight = BrightSendFlight()
    @Namespace private var sendNamespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.brightChatShowsInput) private var showsInput
    @Environment(\.brightChatTopics) private var topics
    @State private var bottomEdgeProgress: CGFloat = 0
    @Environment(\.brightChatShowsBottomEdge) private var showsBottomEdge
    @State private var promptIndex = 0
    @State private var openTopicID: BrightSuggestionTopic.ID?
    // TODO: Decide whether to delete custom prompt creation.
//    @State private var isAddingPrompt = false
//    @State private var newPromptText = ""
//    @FocusState private var isNewPromptFocused: Bool
    // True when the drag in flight began with the keyboard up, so the swipe
    // that puts it away can't also dismiss the chat.
    @State private var dragStartedFocused = false
    // How far the card has been dragged down, so it follows the finger.
    @State private var dragOffset: CGFloat = 0
    // A swipe that starts over the card must not end as a tap on a chip or
    // a focus on the field.
    @State private var isDismissDragging = false
    // True once the thread is scrolled up past the latest message, so the
    // arrow that jumps back down has a reason to show.
    @State private var isAwayFromBottom = false
    // The tallest the scroll view has been, insets and all: the latest turn
    // is at least this tall, so its question can always scroll to the top
    // however short the answer, and the answer reads down from it.
    @State private var gapViewportHeight: CGFloat = 0
    // A question just sent or opened, kept at the top while the keyboard
    // goes away and the reply starts.
    @State private var pendingQuestionID: UUID?
    @State private var reading = BrightChatReading()

    // The message currently flying out of the input field: the newest question,
    // held back by the thread until the copy over the field hands it over —
    // the reply row the caller adds under it at once doesn't hide it.
    // Stays put through the landing animation as well as the wait, so the fit
    // it carries can't leak onto the sent bubble before it.
    private var flightID: UUID? {
        guard flight.isWaiting || flight.isFitted,
              let question = messages.last(where: { $0.kind == .user }), flight.isNew(question.id) else { return nil }
        return question.id
    }

    var body: some View {
        thread
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // An empty thread stops taking taps, so the ground behind it takes
            // the tap that puts the keyboard away.
            .background {
                if isTyping.wrappedValue {
                    Color.clear
                        .contentShape(.rect)
                        .onTapGesture { isTyping.wrappedValue = false }
                }
            }
            .overlay {
                if openTopicID != nil {
                    Color.clear
                        .contentShape(.rect)
                        .onTapGesture { openTopicID = nil }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: showsInput ? .spacing1x : .spacing0x) {
                if showsInput {
                    inputCard
                }
            }
            // The input bar hugs the true bottom edge — its own padding is the
            // gap — rather than stacking the sheet's bottom insets under it.
            .ignoresSafeArea(.container, edges: .bottom)
            // The input bar opening out as text wraps glides from here, where the screen's size is
            // fixed, so its bottom stays put and only its top moves; animated inside the bar, the bar
            // itself jumped and its buttons slid back down.
            .animation(.brightSnappy, value: draft)
            .animation(.brightSnappy, value: attachments.wrappedValue)
            .brightHapticV5(.light, trigger: readableCount)
            .preference(key: BrightChatTopicOpenKey.self, value: openTopicID != nil)
            .onAppear {
                if focusesOnAppear {
                    isTyping.wrappedValue = true
                }
            }
    }

    private var lastQuestionID: UUID? {
        messages.last { $0.kind == .user }?.id
    }

    // Where the latest turn starts: its question, or the end with none.
    private var turnStart: Int {
        messages.lastIndex { $0.kind == .user } ?? messages.endIndex
    }

    // Tall enough that, with the turn at the top, the thread still reaches
    // the bottom: nothing below it has to be scrolled into place.
    private var turnMinHeight: CGFloat {
        lastQuestionID == nil ? .spacing0x : max(.spacing0x, gapViewportHeight - .spacing3x)
    }

    private var readableCount: Int {
        messages.filter { !$0.text.isEmpty || !$0.attachments.isEmpty }.count
    }

    // MARK: - Thread

    private var thread: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: .spacing0x) {
                    VStack(spacing: .spacing3x) {
                        ForEach(messages[..<turnStart]) { message in
                            row(for: message)
                                .id(message.id)
                        }
                    }
                    .padding(.top, turnStart == 0 ? .spacing0x : .spacing3x)

                    // The latest question and its reply, scrolled to the top on send.
                    VStack(spacing: .spacing3x) {
                        ForEach(messages[turnStart...]) { message in
                            row(for: message)
                                .id(message.id)
                        }

                        if isThinking, showsThinkingOrb {
                            thinkingIndicator
                        }

                        // The end of what's written, lifted above the keyboard when it opens near it.
                        Color.clear
                            .frame(height: .spacing0x)
                            .id(Constants.endID)
                            .onGeometryChange(for: CGFloat.self) { $0.frame(in: .scrollView).maxY } action: {
                                reading.endBottom = $0
                            }
                    }
                    .padding(.top, .spacing3x)
                    .frame(minHeight: turnMinHeight, alignment: .top)
                    .id(Constants.turnID)

                    // Sits under the padding, so scrolling to it lands on the
                    // true end of the content with nothing left to drag.
                    Color.clear
                        .frame(height: .spacing3x)
                        .id(Constants.bottomID)
                }
                .padding(.horizontal, .spacing3x)
                .animation(.brightSnappy, value: messages)
                .coordinateSpace(.named(Constants.contentSpace))
                .containerRelativeFrame(.horizontal)
            }
            // A thread opens on its end, but an answer growing under the
            // reader leaves what they're reading where it is. A thread
            // shorter than the screen hangs from the top, so a first message
            // lands top right at once instead of rising from the bottom.
            .defaultScrollAnchor(.bottom, for: .initialOffset)
            .defaultScrollAnchor(.top, for: .alignment)
            .defaultScrollAnchor(.top, for: .sizeChanges)
            .onScrollGeometryChange(for: Bool.self) { geo in
                let remaining = geo.contentSize.height - geo.contentOffset.y - geo.containerSize.height
                return remaining > Constants.awayFromBottomThreshold
            } action: { _, isAway in
                isAwayFromBottom = isAway
            }
            .onScrollGeometryChange(for: CGFloat.self) { geo in
                geo.contentSize.height - geo.visibleRect.maxY
            } action: { _, remaining in
                let progress = showsBottomEdge ? BrightEdgeV5.progress(forOffset: remaining) : 0
                guard progress != bottomEdgeProgress else { return }
                bottomEdgeProgress = progress
            }
            .brightEdgeV5(progress: messages.isEmpty ? .zero : bottomEdgeProgress)
            .onScrollGeometryChange(for: CGFloat.self) { $0.containerSize.height } action: { _, height in
                gapViewportHeight = max(gapViewportHeight, height)
            }
            .onScrollGeometryChange(for: CGFloat.self) { geo in
                geo.containerSize.height - geo.contentInsets.bottom
            } action: { _, visibleBottom in
                reading.visibleBottom = visibleBottom
                // The keyboard going away after a send moves the top; follow it.
                if pendingQuestionID != nil {
                    withAnimation(.brightSnappy) { proxy.scrollTo(Constants.turnID, anchor: .top) }
                }
            }
            // Opening the keyboard with the end of the thread in view, or just
            // below it, lifts that end above the keyboard: one scroll once the
            // keyboard is up, rather than chasing it frame by frame.
            .onChange(of: isTyping.wrappedValue) { _, isTyping in
                reading.liftsOnKeyboard = isTyping && !messages.isEmpty
                    && reading.endBottom < reading.visibleBottom + Constants.nearEndThreshold
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)) { _ in
                guard reading.liftsOnKeyboard else { return }
                reading.liftsOnKeyboard = false
                guard reading.endBottom > reading.visibleBottom else { return }
                withAnimation(.brightSnappy) { proxy.scrollTo(Constants.endID, anchor: .bottom) }
            }
            // Sits just above the input card, riding the keyboard with it.
//            .overlay(alignment: .bottom) {
//                if isAwayFromBottom, !messages.isEmpty {
//                    BrightRoundButton(systemImage: "arrow.down", size: .small) {
//                        withAnimation(.brightSnappy) { proxy.scrollTo(Constants.bottomID, anchor: .bottom) }
//                    }
//                    .accessibilityLabel("Scroll to latest")
//                    .contentShape(Circle().inset(by: -.spacing2x))
//                    .offset(y: Constants.scrollButtonOffset)
//                    .transition(.scale.combined(with: .opacity))
//                }
//            }
//            .animation(.brightSnappy, value: isAwayFromBottom)
            // Dragging the thread carries the keyboard — and the input card
            // riding above it — down with the finger.
            .scrollDismissesKeyboard(.interactively)
            // The keyboard stays as it is: only the person's own send puts it
            // away. A question sent or a thread opened puts its last question
            // at the top, so the answer is read from its start; anything else
            // that lands follows the thread down only for a reader who was
            // already at the bottom.
            .onChange(of: messages) { old, messages in
                guard !messages.isEmpty else { return }
                let isOpened = !old.elementsEqual(messages.prefix(old.count))
                    || (old.isEmpty && messages.count > Constants.sentRows)
                let added = isOpened ? messages[...] : messages.dropFirst(old.count)
                if let question = added.last(where: { $0.kind == .user }) {
                    flight.land()
                    pendingQuestionID = question.id
                    // Once the keyboard is away and the reply's first rows are in,
                    // put the question at the top one last time.
                    Task { @MainActor in
                        try? await Task.sleep(for: Constants.questionSettle)
                        guard pendingQuestionID == question.id else { return }
                        withAnimation(.brightSnappy) { proxy.scrollTo(Constants.turnID, anchor: .top) }
                        pendingQuestionID = nil
                    }
                    if isOpened {
                        proxy.scrollTo(Constants.turnID, anchor: .top)
                    } else {
                        withAnimation(.brightSnappy) { proxy.scrollTo(Constants.turnID, anchor: .top) }
                    }
                } else if !added.isEmpty, !isAwayFromBottom, lastQuestionID == nil {
                    withAnimation(.brightSnappy) { proxy.scrollTo(Constants.bottomID, anchor: .bottom) }
                }
            }
            .onChange(of: isThinking) { _, isThinking in
                guard isThinking, showsThinkingOrb else { return }
                withAnimation(.brightSnappy) { proxy.scrollTo(Constants.bottomID, anchor: .bottom) }
            }
        }
        // The scroll view collapses to its content while the thread is empty,
        // so the overlay only lands full width once the frame is spelled out.
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay {
            if messages.isEmpty, let emptyState {
                emptyStateView(emptyState)
                    .padding(.spacing3x)
            }
        }
        // A tap anywhere off the card puts the keyboard away.
        .contentShape(.rect)
        .onTapGesture { isTyping.wrappedValue = false }
        // With nothing drawn the thread is invisible, so it shouldn't stand
        // between the finger and whatever the chat is floating over.
        .allowsHitTesting(!messages.isEmpty || emptyState != nil)
    }

    // MARK: - Empty state

    // Before anything is sent the thread shows what it can do: an example
    // prompt under the glyph for what it asks about, cycling together and
    // fading away with the first message.
    private func emptyStateView(_ state: BrightChatEmptyState) -> some View {
        let example = state.examples.isEmpty
            ? nil
            : state.examples[promptIndex % state.examples.count]

        return VStack(spacing: .spacing4x) {
            if let example {
                Image(systemName: example.symbol)
                    .font(.system(size: Constants.exampleIconSize, weight: .regular))
                    .foregroundStyle(Color.defaultSlateBlue)
                    .contentTransition(.symbolEffect(.replace))
                    .frame(height: Constants.exampleIconSize)
            }

            BrightText(state.title, size: .huge205, color: .defaultSlateBlue)
                .multilineTextAlignment(.center)

            if let example {
                BrightText(example.prompt, size: .body1, color: .lightTextColor)
                    .lineSpacing(.lineSpacingMedium)
                    .multilineTextAlignment(.center)
                    .contentTransition(.opacity)
            }
        }
        .frame(maxWidth: .infinity)
        .transition(.opacity)
        .task {
            guard state.examples.count > 1 else { return }
            while true {
                do {
                    try await Task.sleep(for: .seconds(Constants.exampleSwapEvery))
                } catch {
                    return
                }
                withAnimation(.brightEaseInOut) {
                    promptIndex = (promptIndex + 1) % state.examples.count
                }
            }
        }
    }

    // MARK: - Rows

    // What you send rises into place; an answer condenses out of the orb's
    // burst where it was thinking.
    @ViewBuilder
    private func row(for message: BrightChatMessage<Payload>) -> some View {
        switch message.kind {
        case .user:
            userBubble(message)
        case .assistant:
            withThought(message) { assistantText(message.text) }
                .transition(.asymmetric(insertion: answerInsertion, removal: .opacity))
        case .response:
            withThought(message) { response(message) }
                .transition(.asymmetric(insertion: answerInsertion, removal: .opacity))
        case .failure:
            failureRow(message)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    // Reduce Motion lands an answer with a fade instead of the blur.
    private var answerInsertion: AnyTransition {
        reduceMotion ? .opacity : AnyTransition(.blurReplace.animation(.brightEaseInOut))
    }

    // Only what you send sits in a bubble — the answer lands straight on the
    // background.
    private func userBubble(_ message: BrightChatMessage<Payload>) -> some View {
        HStack(spacing: .spacing0x) {
            Spacer(minLength: .spacing8x)

            VStack(alignment: .trailing, spacing: .spacing05x) {
                sentBubble(text: message.text, attachments: message.attachments)
                    .opacity(message.isQueued ? Constants.queuedOpacity : 1)
                    .brightSendDestinationV5(
                        flight,
                        isHeld: flight.isWaiting && flightID == message.id,
                        isFitted: flight.isFitted && flightID == message.id,
                        id: message.id,
                        in: sendNamespace
                    )
                    // Lift just the bubble, not the rectangle round it with the next row showing through.
                    .contentShape(.contextMenuPreview, BrightBubbleShapeV5())
                    .contextMenu {
                        if !message.text.isEmpty {
                            Button {
                                UIPasteboard.general.string = message.text
                            } label: {
                                Label("Copy", systemImage: "doc.on.doc")
                            }
                        }
                    }

                // LH-QUEUE: sent after the answer above finishes.
                if message.isQueued {
                    BrightText(Constants.queuedLabel, size: .body2, color: .lightTextColor)
                        .padding(.horizontal, .spacing1x)
                        .transition(.opacity)
                }
            }
            .animation(.brightSnappy, value: message.isQueued)
        }
    }

    // Drawn twice over: once in the thread, and once over the input field
    // while the message is in flight between the two.
    private func sentBubble(text: String, attachments: [BrightChatAttachment]) -> some View {
        VStack(alignment: .trailing, spacing: .spacing2x) {
            if !attachments.isEmpty {
                sentImages(attachments)
            }

            if !text.isEmpty {
                // A touch larger than the reply text, with the padding
                // pulled in so the bubble stays the same size.
                BrightText(text, size: .subheading, color: .white)
                    .lineSpacing(.lineSpacingMedium)
                    .multilineTextAlignment(.leading)
                    .padding(.leading, .spacing2x)
                    .padding(.trailing, .spacing2x + BrightBubbleShapeV5.tailWidth)
                    .padding(.vertical, .spacing105x)
                    .modifier(BrightGlassEffectV5(shape: .bubble, tint: .defaultSkyBlue, interactive: false))
            }
        }
    }

    private func sentImages(_ attachments: [BrightChatAttachment]) -> some View {
        HStack(spacing: .spacing1x) {
            ForEach(attachments) { attachment in
                Image(uiImage: attachment.image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: Constants.sentImageSize, height: Constants.sentImageSize)
                    .clipShape(RoundedRectangle(cornerRadius: .cardCornerRadius, style: .continuous))
            }
        }
    }

    // Mirrors the sent bubble: a reply keeps clear of the trailing edge, so
    // the thread reads as two sides of a conversation.
    private func assistantText(_ text: String) -> some View {
        HStack(spacing: .spacing0x) {
            BrightText(text, size: .body1)
                .lineSpacing(.lineSpacingMedium)
                .multilineTextAlignment(.leading)

            Spacer(minLength: .spacing8x)
        }
    }

    // A reply the model thought about first carries the row that says so.
    @ViewBuilder
    private func withThought<Content: View>(
        _ message: BrightChatMessage<Payload>,
        @ViewBuilder content: () -> Content
    ) -> some View {
        if let seconds = message.thoughtSeconds {
            VStack(alignment: .leading, spacing: .spacing2x) {
                thoughtRow(seconds: seconds, message: message)
                content()
            }
        } else {
            content()
        }
    }

    private func thoughtRow(seconds: Int, message: BrightChatMessage<Payload>) -> some View {
        Button {
            onThoughtTap?(message)
        } label: {
            HStack(spacing: .spacing105x) {
                Image(systemName: "brain")
                    .font(.standard(size: .body1, weight: .regular))

                BrightText("Thought for \(seconds) seconds", size: .body1, color: .lightTextColor)
                    .monospacedDigit()

                Image(systemName: "chevron.forward")
                    .font(.standard(size: .body4, weight: .regular))

                Spacer(minLength: .spacing0x)
            }
            .foregroundStyle(Color.lightTextColor)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func failureRow(_ message: BrightChatMessage<Payload>) -> some View {
        HStack(spacing: .spacing2x) {
            BrightText(message.text, size: .body2, color: .lightTextColor)
                .lineSpacing(.lineSpacingMedium)

            if message.isRetryable {
                BrightPillButton("Retry", buttonSize: .small) {
                    onRetry()
                }
            }

            if message.offersNewChat, let onNewChat {
                BrightPillButton("Start a new chat", buttonSize: .small) {
                    onNewChat()
                }
            }

            Spacer(minLength: .spacing0x)
        }
    }

    private var thinkingIndicator: some View {
        BrightSolvingOrbV5(size: Constants.orbSize, speed: Constants.orbSpeed)
            .frame(maxWidth: .infinity, alignment: .leading)
            .transition(.asymmetric(insertion: .opacity, removal: .brightBurstOutV5))
    }

    // MARK: - Input

    private var inputCard: some View {
        VStack(spacing: .spacing0x) {
            if let topics, topics.isShown.wrappedValue {
                BrightSuggestionsV5(
                    topics: topics.topics,
                    opensOnAppear: topics.opensOnAppear,
                    onIntroChange: topics.onIntroChange,
                    openID: $openTopicID,
                    onSelect: { prompt in
                        // Picking one sends it, so the keyboard goes down as it does for the send button.
                        isTyping.wrappedValue = false
                        topics.isShown.wrappedValue = false
                        topics.onSelect(prompt)
                    }
                )
                .padding(.bottom, .spacing1x)
                .transition(.opacity)
            } else if let suggestions, !suggestions.isEmpty {
                suggestionChips(suggestions)
                    .padding(.leading, .spacing2x)
            }

            BrightPromptInputBarV5(
                text: $draft,
                attachments: attachments,
                isBusy: isBusy,
                isFocused: isTyping,
                showsModelPicker: ModelPicker.self != EmptyView.self,
                onSend: send,
                onStop: onStop,
                onAttach: onAttach,
                dictation: dictation,
                fieldFrame: $flight.fieldFrame,
                fixedPlaceholder: placeholder,
                onSuggest: topics.map { topics in
                    {
                        openTopicID = nil
                        topics.isShown.wrappedValue.toggle()
                    }
                },
                isSuggesting: topics?.isShown.wrappedValue ?? false
            ) {
                modelPicker
            }
            .padding(.horizontal, BrightPromptBarMetrics.margin)
            .padding(.bottom, BrightPromptBarMetrics.bottomGap)
        }
        .animation(.brightEaseInOut, value: messages.isEmpty)
        .animation(.brightEaseInOut, value: topics?.isShown.wrappedValue)
        .brightSuggestionsBackdropV5(isShown: topics?.isShown.wrappedValue ?? false, isTopicOpen: openTopicID != nil) {
            if openTopicID != nil {
                openTopicID = nil
            } else {
                topics?.isShown.wrappedValue = false
            }
        }
        .coordinateSpace(.named(BrightChatSpace.input))
        .overlay(alignment: .topLeading) { sentSource }
        .disabled(isDismissDragging)
        .brightKeyboardDismissDragV5(isActive: isTyping.wrappedValue)
        .offset(y: dragOffset)
        .simultaneousGesture(dismissKeyboardDrag)
    }

    @ViewBuilder
    private var sentSource: some View {
        if flight.isWaiting, let flightID {
            sentBubble(text: flight.text, attachments: flight.attachments)
                .brightSendSourceV5(flight, id: flightID, in: sendNamespace)
        }
    }

    private var dismissKeyboardDrag: some Gesture {
        DragGesture(minimumDistance: Constants.dismissDragDistance)
            .onChanged { value in
                if isTyping.wrappedValue {
                    dragStartedFocused = true
                    return
                }
                guard onSwipeDismiss != nil, !dragStartedFocused, isDownward(value) else { return }
                isDismissDragging = true
                dragOffset = value.translation.height
            }
            .onEnded { value in
                let startedFocused = dragStartedFocused
                dragStartedFocused = false
                let shouldDismiss = onSwipeDismiss != nil && !startedFocused && isDownward(value)
                    && (value.translation.height > Constants.dismissThreshold
                        || value.velocity.height > Constants.dismissVelocity)
                if shouldDismiss {
                    onSwipeDismiss?()
                } else {
                    withAnimation(.brightBouncy) { dragOffset = 0 }
                }
                // The lift that ends the drag is still in flight, so the chips
                // come back a turn later.
                Task { @MainActor in
                    isDismissDragging = false
                }
            }
    }

    private func isDownward(_ value: DragGesture.Value) -> Bool {
        value.translation.height > 0
            && value.translation.height > abs(value.translation.width)
    }

    private func suggestionChips(_ suggestions: BrightChatSuggestions) -> some View {
        HStack(spacing: .spacing0x) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: .spacing105x) {
                    ForEach(suggestions.prompts, id: \.prompt) { prompt in
                        BrightTagV5(title: prompt.prompt, systemImage: prompt.symbol, isSelected: true) {
                            suggestions.onTap(prompt.prompt)
                        }
                        .disabled(isBusy)
                    }

                    ForEach(suggestions.custom, id: \.self) { prompt in
                        BrightTagV5(title: prompt, systemImage: "bookmark", isSelected: true) {
                            suggestions.onTap(prompt)
                        }
                        .disabled(isBusy)
                        .transition(.scale.combined(with: .opacity))
                        .contextMenu {
                            if let onDelete = suggestions.onDelete {
                                Button(role: .destructive) {
                                    withAnimation(.brightBouncy) {
                                        onDelete(prompt)
                                    }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                .tint(.defaultRed)
                            }
                        }
                    }

                    // TODO: Decide whether to delete custom prompt creation.
//                    if isAddingPrompt, let onAdd = suggestions.onAdd {
//                        newPromptField(onAdd: onAdd)
//                    }
                }
                .padding(.leading, .spacing2x)
                .padding(.trailing, .spacing3x)
                .padding(.top, .spacing3x)
                .padding(.bottom, .spacing2x)
            }
            .scrollClipDisabled()
            .brightHorizontalBlurV5()
        }
    }

    // TODO: Decide whether to delete custom prompt creation.
//    private func newPromptField(onAdd: @escaping (String) -> Void) -> some View {
//        ZStack(alignment: .leading) {
//            if newPromptText.isEmpty {
//                BrightText(
//                    String(localized: "Lighthouse.LighthouseView.NewPrompt"),
//                    size: .body1,
//                    color: .semiLightTextColor
//                )
//            }
//            TextField("", text: $newPromptText)
//                .font(.standard(size: .body1, weight: .regular))
//                .focused($isNewPromptFocused)
//        }
//        .padding(.horizontal, .spacing3x)
//        .padding(.vertical, .spacing1x + .spacing05x)
//        .modifier(BrightGlassEffectV5(shape: .capsule))
//        .frame(minWidth: Constants.newPromptMinWidth)
//        .onAppear { isNewPromptFocused = true }
//        // Tapping outside with nothing typed dismisses the new chip.
//        .onChange(of: isNewPromptFocused) { _, focused in
//            guard !focused,
//                  newPromptText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
//            else { return }
//            withAnimation(.brightBouncy) { isAddingPrompt = false }
//        }
//        .submitLabel(.done)
//        .onSubmit {
//            let trimmed = newPromptText.trimmingCharacters(in: .whitespacesAndNewlines)
//            withAnimation(.brightBouncy) {
//                if !trimmed.isEmpty {
//                    onAdd(trimmed)
//                }
//                newPromptText = ""
//                isAddingPrompt = false
//            }
//        }
//    }

    private func send() {
        send(draft)
    }

    private func send(_ prompt: String) {
        let text = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty || !attachments.wrappedValue.isEmpty else { return }

        flight.begin(text: text, attachments: attachments.wrappedValue, after: messages.last { $0.kind == .user }?.id)
        topics?.isShown.wrappedValue = false
        onSend(text)
        isTyping.wrappedValue = false
        // Clearing in the same turn as the tap can land while the field is
        // still committing pending input, leaving typed text on screen over an
        // empty draft; the next turn lets it settle first.
        Task { @MainActor in
            draft = ""
        }
    }
}

// Outside the struct: a generic type cannot hold static stored properties.

// Where the thread's end and the visible bottom sit, read without redrawing the chat.
private final class BrightChatReading {
    var endBottom: CGFloat = 0
    var visibleBottom: CGFloat = 0
    var liftsOnKeyboard = false
}

private enum Constants {
    // How far up the thread has to sit before the arrow appears: a nudge to
    // reread the last reply shouldn't summon it, only a real scroll back.
    static let awayFromBottomThreshold: CGFloat = .spacing12x * 4
    static let bottomID = "bottom"
    static let turnID = "turn"
    static let endID = "end"
    // How far below the visible area the thread's end can be and still count as near it.
    static let nearEndThreshold: CGFloat = .spacing12x * 12
    static let contentSpace = "brightChatContent"
    // A send adds the question and the reply under it.
    static let sentRows = 2
    // Long enough for the rows and the gap under them to settle, short of
    // the first words of an answer.
    static let questionSettle: Duration = .milliseconds(900)
    static let orbSize: CGFloat = 64
    static let scrollButtonOffset: CGFloat = -.spacing2x
    // The speed dialled in on orbs.jakubantalik.com — multiplies the orb's
    // preset rate.
    static let orbSpeed: Double = 1.2

    static let exampleIconSize: CGFloat = 64
    static let sentImageSize: CGFloat = .spacing12x + .spacing8x
    static let queuedOpacity = 0.6
    static let queuedLabel = "Waiting to send"
    static let exampleSwapEvery: TimeInterval = 3

//    static let newPromptMinWidth: CGFloat = 120
    static let dismissDragDistance: CGFloat = 20
    static let dismissThreshold: CGFloat = 50
    static let dismissVelocity: CGFloat = 300
}

extension BrightChatV5 where ModelPicker == EmptyView {
    init(
        messages: [BrightChatMessage<Payload>],
        isThinking: Bool,
        isBusy: Bool,
        isTyping: FocusState<Bool>.Binding,
        showsThinkingOrb: Bool = true,
        emptyState: BrightChatEmptyState? = nil,
        suggestions: BrightChatSuggestions? = nil,
        onSend: @escaping (String) -> Void,
        onStop: @escaping () -> Void,
        onRetry: @escaping () -> Void = {},
        onSwipeDismiss: (() -> Void)? = nil,
        @ViewBuilder response: @escaping (BrightChatMessage<Payload>) -> Response
    ) {
        self.init(
            messages: messages,
            isThinking: isThinking,
            isBusy: isBusy,
            isTyping: isTyping,
            showsThinkingOrb: showsThinkingOrb,
            emptyState: emptyState,
            suggestions: suggestions,
            onSend: onSend,
            onStop: onStop,
            onRetry: onRetry,
            onSwipeDismiss: onSwipeDismiss,
            response: response
        ) {
            EmptyView()
        }
    }
}

extension EnvironmentValues {
    @Entry var brightChatOnNewChat: (() -> Void)? = nil
    @Entry var brightChatShowsInput = true
    @Entry var brightChatShowsBottomEdge = false
}
