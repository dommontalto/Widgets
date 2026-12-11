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
    // The question, its attachments, and where in the window a picked suggestion was; nil when it
    // was sent with the button.
    let onAsk: (String, [BrightChatAttachment], CGRect?) -> Void

    @State private var attachmentSource: BrightChatAttachmentSource?
    @State private var showsTopics = false
    @State private var openTopicID: BrightSuggestionTopic.ID?
    @FocusState private var isFocused: Bool
    @State private var barFrame = CGRect.zero
    @State private var pickedFrame = CGRect.zero


    var body: some View {
        VStack(spacing: .spacing1x) {
            if showsTopics {
                BrightSuggestionsV5(topics: topics, onPickFrame: { pickedFrame = $0 }, openID: $openTopicID) { prompt in
                    isFocused = false
                    showsTopics = false
                    onAsk(prompt, [], Self.square(around: pickedFrame))
                }
                .transition(.opacity)
            }

            bar
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { barFrame = $0 }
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
        .preference(key: LighthouseAskBarHeightKey.self, value: barFrame.height)
        .preference(key: LighthouseAskBarAnchorsKey.self, value: anchors)
        .animation(.brightEaseInOut, value: showsTopics)
        .animation(.brightEaseInOut, value: openTopicID)
        .lighthouseAttachmentPickers(source: $attachmentSource, attachments: $attachments)
    }

    // The orb at the bar's bottom left and the round button at its bottom right, in the window, for
    // Lighthouse's wave to open from and fold back into.
    private var anchors: LighthouseAskBarAnchors {
        let size = BrightButtonSizes.large.rawValue
        let inset = BrightPromptBarMetrics.inset
        let y = barFrame.maxY - inset - size
        return LighthouseAskBarAnchors(
            orb: CGRect(x: barFrame.minX + inset, y: y, width: size, height: size),
            button: CGRect(x: barFrame.maxX - inset - size, y: y, width: size, height: size)
        )
    }

    // A square on the picked prompt's icon, so the wave rises from a point.
    private static func square(around frame: CGRect) -> CGRect {
        let side = max(frame.width, frame.height)
        return CGRect(x: frame.midX - side / 2, y: frame.midY - side / 2, width: side, height: side)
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
        onAsk(question, sent, nil)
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
            // Going back puts the ask bar's keyboard away as the swipe starts, as Lighthouse does
            // when its side menu slides in, so it doesn't drop as the screen leaves.
            .brightBackSwipeV5 {
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            }
    }
}

extension EnvironmentValues {
    // How tall the ask bar stands right now, handed down from where it's drawn to the screens under it.
    @Entry var lighthouseAskBarHeight: CGFloat = BrightPromptBarMetrics.height
}

struct LighthouseAskBarAnchors: Equatable {
    var orb = CGRect.zero
    var button = CGRect.zero
}

struct LighthouseAskBarAnchorsKey: PreferenceKey {
    static let defaultValue = LighthouseAskBarAnchors()

    static func reduce(value: inout LighthouseAskBarAnchors, nextValue: () -> LighthouseAskBarAnchors) {
        let next = nextValue()
        if next != LighthouseAskBarAnchors() { value = next }
    }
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

    LighthouseAskBar(model: .chatGPT, topics: BrightSuggestionsDemo.topics, text: $text, attachments: $attachments, onOpen: {}, onAsk: { _, _, _ in })
        .frame(maxHeight: .infinity, alignment: .bottom)
        .background(Color.defaultBackground)
}
