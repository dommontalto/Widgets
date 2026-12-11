//
//  LighthouseAskBar.swift
//  Bright
//
//  Created by Dom Montalto on 1/12/2026.
//

import SwiftUI

// Stands where the dock was on inner screens: a question typed here, or picked from the topics the
// sparkles open above it, is asked in Lighthouse, and the orb opens Lighthouse as it is.
struct LighthouseAskBar: View {
    let model: LighthouseModel
    let topics: [BrightSuggestionTopic]
    let onOpen: () -> Void
    let onAsk: (String) -> Void
    let onAttach: (BrightChatAttachmentSource) -> Void

    @State private var text = ""
    @State private var showsTopics = false
    @State private var openTopicID: BrightSuggestionTopic.ID?
    @FocusState private var isFocused: Bool

    // The room a screen leaves under its content so the last of it scrolls clear of the bar.
    static let clearance: CGFloat = BrightPromptBarMetrics.height + .spacing2x

    private var hasText: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(spacing: .spacing1x) {
            if showsTopics {
                BrightSuggestionsV5(topics: topics, openID: $openTopicID) { prompt in
                    showsTopics = false
                    onAsk(prompt)
                }
                .transition(.opacity)
            }

            bar
                .padding(.horizontal, BrightPromptBarMetrics.margin)
        }
        .padding(.bottom, isFocused ? BrightPromptBarMetrics.typingGap : BrightPromptBarMetrics.margin)
        // Measured from the screen's bottom edge, as in Lighthouse, not from above the home indicator.
        .ignoresSafeArea(.container, edges: .bottom)
        .preference(key: LighthouseAskBarTypingKey.self, value: isFocused)
        .animation(.brightEaseInOut, value: showsTopics)
        .animation(.brightSnappy, value: isFocused)
        .animation(.brightSnappy, value: hasText)
    }

    private var bar: some View {
        HStack(alignment: .bottom, spacing: .spacing1x) {
            Button {
                BrightHaptic.light.play()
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

            field

            attachMenu

            actionButton
        }
        .padding(BrightPromptBarMetrics.inset)
        .frame(minHeight: BrightPromptBarMetrics.height)
        .contentShape(Capsule())
        .onTapGesture { isFocused = true }
        .modifier(BrightGlassEffectV5())
    }

    private var field: some View {
        ZStack(alignment: .leading) {
            if text.isEmpty {
                BrightText(Constants.placeholder, size: .body1, color: .lightTextColor)
                    .lineLimit(1)
                    .allowsHitTesting(false)
            }

            TextField("", text: $text, axis: .vertical)
                .accessibilityLabel(Constants.placeholder)
                .font(.standard(size: .body1, weight: .regular))
                .foregroundStyle(Color.textColor)
                .lineLimit(1 ... Constants.maxLines)
                .focused($isFocused)
                .submitLabel(.send)
                .onSubmit(ask)
        }
        .padding(.vertical, .spacing105x)
        .padding(.leading, .spacing05x)
        .frame(maxWidth: .infinity, minHeight: BrightButtonSizes.large.rawValue, alignment: .leading)
    }

    // As in Lighthouse's own bar; the picked source opens Lighthouse with its picker.
    private var attachMenu: some View {
        Menu {
            ForEach(BrightChatAttachmentSource.allCases.filter(\.isAvailable).reversed()) { source in
                Button {
                    isFocused = false
                    onAttach(source)
                } label: {
                    Label(source.title, systemImage: source.symbol)
                }
            }
        } label: {
            Image(systemName: "plus")
                .font(.standard(size: .subheading1, weight: .regular))
                .foregroundStyle(Color.textColor)
                .frame(width: BrightButtonSizes.medium.rawValue, height: BrightButtonSizes.large.rawValue)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(Constants.attachLabel)
    }

    @ViewBuilder
    private var actionButton: some View {
        if hasText {
            BrightRoundButton(systemImage: "arrow.up", size: .large, color: .defaultWhiteBlack, imageColor: .defaultBlackWhite) {
                ask()
            }
            .accessibilityLabel(Constants.sendLabel)
            .transition(.scale.combined(with: .opacity))
        } else {
            BrightRoundButton(systemImage: "sparkles", size: .large) {
                openTopicID = nil
                showsTopics.toggle()
            }
            .accessibilityLabel(showsTopics ? Constants.hideLabel : Constants.showLabel)
            .brightHapticV5(.light, trigger: showsTopics)
            .transition(.scale.combined(with: .opacity))
        }
    }

    private func ask() {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty else { return }
        isFocused = false
        showsTopics = false
        onAsk(question)
        Task { @MainActor in
            text = ""
        }
    }

    private enum Constants {
        static let placeholder = "Ask Lighthouse Anything"
        static let openLabel = "Open Lighthouse"
        static let sendLabel = "Ask Lighthouse"
        static let showLabel = "Show suggestions"
        static let hideLabel = "Hide suggestions"
        static let attachLabel = "Add a photo or file"
        static let maxLines = 5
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
    LighthouseAskBar(model: .chatGPT, topics: BrightSuggestionsDemo.topics, onOpen: {}, onAsk: { _ in }, onAttach: { _ in })
        .frame(maxHeight: .infinity, alignment: .bottom)
        .background(Color.defaultBackground)
}
