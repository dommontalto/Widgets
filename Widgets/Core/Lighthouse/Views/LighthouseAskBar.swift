//
//  LighthouseAskBar.swift
//  Bright
//
//  Created by Dom Montalto on 1/12/2026.
//

import SwiftUI

// Stands where the dock was on inner screens: Lighthouse's own input bar, so it types, attaches and
// shows suggestions the same way. What's sent here, or picked from the topics, is asked in
// Lighthouse with its attachments, and the orb opens Lighthouse.
struct LighthouseAskBar: View {
    let model: LighthouseModel
    let topics: [BrightSuggestionTopic]
    let onOpen: () -> Void
    let onAsk: (String, [BrightChatAttachment]) -> Void

    @State private var text = ""
    @State private var attachments: [BrightChatAttachment] = []
    @State private var attachmentSource: BrightChatAttachmentSource?
    @State private var showsTopics = false
    @State private var openTopicID: BrightSuggestionTopic.ID?
    @State private var contentHeight: CGFloat = 0
    @FocusState private var isFocused: Bool

    // The room a screen leaves under its content so the last of it scrolls clear of the bar.
    static let clearance: CGFloat = BrightPromptBarMetrics.height + .spacing2x

    var body: some View {
        VStack(spacing: .spacing1x) {
            if showsTopics {
                BrightSuggestionsV5(topics: topics, openID: $openTopicID) { prompt in
                    showsTopics = false
                    onAsk(prompt, [])
                }
                .transition(.opacity)
            }

            bar
                .padding(.horizontal, BrightPromptBarMetrics.margin)
        }
        .padding(.bottom, BrightPromptBarMetrics.bottomGap)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        .background(alignment: .bottom) { backdrop }
        // Measured from the screen's bottom edge, as in Lighthouse, not from above the home indicator.
        .ignoresSafeArea(.container, edges: .bottom)
        .preference(key: LighthouseAskBarTypingKey.self, value: isFocused)
        .animation(.brightEaseInOut, value: showsTopics)
        .animation(.brightEaseInOut, value: openTopicID)
        .lighthouseAttachmentPickers(source: $attachmentSource, attachments: $attachments)
    }

    // Frosts the screen under the suggestions so they read over it, fading out above them; an open
    // topic's prompts stack higher, so the frost reaches further up with them. A tap on it puts
    // the open topic away, then the suggestions.
    private var backdrop: some View {
        let fade = openTopicID == nil ? Constants.backdropFade : Constants.backdropOpenFade
        let height = contentHeight + fade
        return ZStack {
            Rectangle().fill(.ultraThinMaterial)
            Color.defaultBackground.opacity(.lowOpacity)
        }
        .frame(height: height)
        .mask {
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .black, location: height > 0 ? fade / height : 0),
                    .init(color: .black, location: 1),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .opacity(showsTopics ? .opaque : .zero)
        .allowsHitTesting(showsTopics)
        .onTapGesture {
            if openTopicID != nil {
                openTopicID = nil
            } else {
                showsTopics = false
            }
        }
    }

    private var bar: some View {
        BrightPromptInputBarV5(
            text: $text,
            attachments: $attachments,
            isBusy: false,
            isFocused: $isFocused,
            showsModelPicker: true,
            onSend: ask,
            onStop: {},
            onAttach: { source in
                isFocused = false
                attachmentSource = source
            },
            onSuggest: {
                openTopicID = nil
                showsTopics.toggle()
            },
            isSuggesting: showsTopics
        ) {
            Button {
                BrightHaptic.light.play()
                isFocused = false
                onOpen()
            } label: {
                Image(model.tierImageName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: BrightButtonSizes.large.rawValue, height: BrightButtonSizes.large.rawValue)
                    .clipShape(Circle())
                    .lighthouseModelSheen(model.tint)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Constants.openLabel)
        }
    }

    private func ask() {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let sent = attachments
        isFocused = false
        showsTopics = false
        onAsk(question, sent)
        Task { @MainActor in
            text = ""
            attachments = []
        }
    }

    private enum Constants {
        static let openLabel = "Open Lighthouse"
        static let backdropFade: CGFloat = .spacing12x
        static let backdropOpenFade: CGFloat = .spacing12x * 2
    }
}

// Whether the ask bar has the keyboard, so the screen around it can take the swipe that puts it away.
struct LighthouseAskBarTypingKey: PreferenceKey {
    static let defaultValue = false

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

#Preview {
    LighthouseAskBar(model: .chatGPT, topics: BrightSuggestionsDemo.topics, onOpen: {}, onAsk: { _, _ in })
        .frame(maxHeight: .infinity, alignment: .bottom)
        .background(Color.defaultBackground)
}
