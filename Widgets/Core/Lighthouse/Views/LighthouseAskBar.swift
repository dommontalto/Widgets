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
    // Held by the screen the bar sits on, which animates the bar opening out as they change.
    @Binding var text: String
    @Binding var attachments: [BrightChatAttachment]
    let onOpen: () -> Void
    let onAsk: (String, [BrightChatAttachment]) -> Void

    @State private var attachmentSource: BrightChatAttachmentSource?
    @State private var showsTopics = false
    @State private var openTopicID: BrightSuggestionTopic.ID?
    @FocusState private var isFocused: Bool
    @State private var barHeight = BrightPromptBarMetrics.height


    var body: some View {
        VStack(spacing: .spacing1x) {
            if showsTopics {
                BrightSuggestionsV5(topics: topics, openID: $openTopicID) { prompt in
                    isFocused = false
                    showsTopics = false
                    onAsk(prompt, [])
                }
                .transition(.opacity)
            }

            bar
                .padding(.horizontal, BrightPromptBarMetrics.margin)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { barHeight = $0 }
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
        .preference(key: LighthouseAskBarHeightKey.self, value: barHeight)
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
    // It follows the bar as it grows with long text or images, so the last content stays clear.
    func lighthouseAskBarClearance() -> some View {
        modifier(LighthouseAskBarClearance())
    }
}

private struct LighthouseAskBarClearance: ViewModifier {
    @Environment(\.lighthouseAskBarHeight) private var barHeight

    func body(content: Content) -> some View {
        content
            // The bar, the gap under it, and a gap above it.
            .safeAreaPadding(.bottom, barHeight + BrightPromptBarMetrics.bottomGap + .spacing2x)
            .ignoresSafeArea(.container, edges: .bottom)
    }
}

extension EnvironmentValues {
    // How tall the ask bar stands right now, handed down from where it's drawn to the screens under it.
    @Entry var lighthouseAskBarHeight: CGFloat = BrightPromptBarMetrics.height
}

struct LighthouseAskBarHeightKey: PreferenceKey {
    static let defaultValue = BrightPromptBarMetrics.height

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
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
    @Previewable @State var text = ""
    @Previewable @State var attachments: [BrightChatAttachment] = []

    LighthouseAskBar(model: .chatGPT, topics: BrightSuggestionsDemo.topics, text: $text, attachments: $attachments, onOpen: {}, onAsk: { _, _ in })
        .frame(maxHeight: .infinity, alignment: .bottom)
        .background(Color.defaultBackground)
}
