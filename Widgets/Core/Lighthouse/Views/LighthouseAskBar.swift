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
    @FocusState private var isFocused: Bool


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
        .brightSuggestionsBackdropV5(isShown: showsTopics, isTopicOpen: openTopicID != nil) {
            if openTopicID != nil {
                openTopicID = nil
            } else {
                showsTopics = false
            }
        }
        // Measured from the screen's bottom edge, as in Lighthouse, not from above the home indicator.
        .ignoresSafeArea(.container, edges: .bottom)
        .preference(key: LighthouseAskBarTypingKey.self, value: isFocused)
        .animation(.brightEaseInOut, value: showsTopics)
        .animation(.brightEaseInOut, value: openTopicID)
        .lighthouseAttachmentPickers(source: $attachmentSource, attachments: $attachments)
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
    }
}

extension View {
    // Leaves room under an inner screen's content for the ask bar, measured from the screen's
    // bottom edge as the bar is, so the gap above it is the same with the keyboard up or down.
    func lighthouseAskBarClearance() -> some View {
        safeAreaPadding(.bottom, LighthouseAskBarConstants.clearance)
            .ignoresSafeArea(.container, edges: .bottom)
    }
}

private enum LighthouseAskBarConstants {
    // The bar, the gap under it, and a gap above it.
    static let clearance = BrightPromptBarMetrics.height + BrightPromptBarMetrics.bottomGap + .spacing2x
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
