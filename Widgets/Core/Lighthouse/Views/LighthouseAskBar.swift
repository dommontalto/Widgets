//
//  LighthouseAskBar.swift
//  Widgets
//

import SwiftUI

// Stands where the dock was on inner screens, running through questions to ask: a tap anywhere opens
// Lighthouse, and send asks the question showing.
struct LighthouseAskBar: View {
    let onOpen: () -> Void
    let onSend: (String) -> Void

    @AppStorage(Constants.modelKey) private var model = LighthouseModel.chatGPT
    @State private var promptIndex = 0

    // The room a screen leaves under its content so the last of it scrolls clear of the bar.
    static let clearance: CGFloat = Constants.height + .spacing2x

    private var prompt: String {
        Constants.prompts[promptIndex % Constants.prompts.count]
    }

    var body: some View {
        HStack(spacing: .spacing2x) {
            Image(model.tierImageName)
                .resizable()
                .scaledToFill()
                .frame(width: BrightButtonSizes.large.rawValue, height: BrightButtonSizes.large.rawValue)
                .clipShape(Circle())
                .lighthouseModelSheen(model.tint)

            ZStack {
                LighthouseAskBarPrompt(text: prompt) {
                    withAnimation(.brightSnappy) {
                        promptIndex = (promptIndex + 1) % Constants.prompts.count
                    }
                }
                .id(promptIndex)
                    .transition(.push(from: .bottom).combined(with: .opacity))
            }
            .frame(maxWidth: .infinity)
            .clipped()

            BrightRoundButton(systemImage: "arrow.up", size: .large) {
                onSend(prompt)
            }
            .accessibilityLabel(Constants.sendLabel)
        }
        .padding(.horizontal, (Constants.height - BrightButtonSizes.large.rawValue) / 2)
        .frame(height: Constants.height)
        .contentShape(Capsule())
        .onTapGesture {
            BrightHaptic.light.play()
            onOpen()
        }
        .modifier(BrightGlassEffectV5())
        .padding(.horizontal, Constants.margin)
    }

    private enum Constants {
        static let sendLabel = "Ask Lighthouse"
        static let modelKey = "lighthouseSelectedModel"
        static let prompts = [
            "How am I tracking this week?",
            "Compare my sleep, resting heart rate and training load over the last four weeks",
            "What should I focus on today?",
            "Why has my energy been dipping in the afternoons, and what could I change about lunch to fix it?",
            "Summarise my recent health trends",
            "Build me a three day plan to hit my protein target without going over my calories",
        ] + BrightSuggestionsDemo.topics.flatMap(\.prompts)
        // The system dock's capsule on iPhone, measured rather than documented.
        static let height: CGFloat = 62
        static let margin: CGFloat = 21
    }
}

// One question on a single line, which asks for the next once it has been read. Centred and held when
// it fits; when it doesn't, it starts at its beginning, slides the whole way to its end, then rests there.
private struct LighthouseAskBarPrompt: View {
    let text: String
    let onRead: () -> Void

    @State private var textWidth: CGFloat = 0
    @State private var boxWidth: CGFloat = 0
    @State private var isScrolled = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isLong: Bool {
        boxWidth > 0 && textWidth > boxWidth
    }

    // A long question is padded by the fade's width each side, so it rests clear of the fades at both ends.
    private var overflow: CGFloat {
        isLong ? textWidth + Constants.fade * 2 - boxWidth : 0
    }

    var body: some View {
        // Laid over a flexible space so a long question scrolls inside the bar instead of widening it.
        Color.clear
            .frame(maxWidth: .infinity)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { boxWidth = $0 }
            .overlay(alignment: isLong ? .leading : .center) {
                BrightText(text, size: .body1)
                    .lineLimit(1)
                    .fixedSize()
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { textWidth = $0 }
                    .padding(.horizontal, isLong ? Constants.fade : .spacing0x)
                    .offset(x: isScrolled ? -overflow : 0)
            }
            .clipped()
            .mask {
                HStack(spacing: .spacing0x) {
                    LinearGradient(colors: [isLong ? .clear : .black, .black], startPoint: .leading, endPoint: .trailing)
                        .frame(width: Constants.fade)
                    Color.black
                    LinearGradient(colors: [.black, isLong ? .clear : .black], startPoint: .leading, endPoint: .trailing)
                        .frame(width: Constants.fade)
                }
            }
            // Starts over once the widths are known, so a long question isn't timed as a short one.
            .task(id: overflow) {
                guard !reduceMotion else { return }
                do {
                    try await Task.sleep(for: .seconds(Constants.lead))
                    if overflow > 0 {
                        let duration = overflow / Constants.speed
                        withAnimation(.linear(duration: duration)) {
                            isScrolled = true
                        }
                        try await Task.sleep(for: .seconds(duration))
                    }
                    try await Task.sleep(for: .seconds(Constants.rest))
                } catch {
                    return
                }
                onRead()
            }
    }

    private enum Constants {
        static let fade: CGFloat = .spacing3x
        static let lead: TimeInterval = 1.5
        static let rest: TimeInterval = 2.5
        // Points a second.
        static let speed: CGFloat = 40
    }
}

#Preview {
    LighthouseAskBar(onOpen: {}, onSend: { _ in })
        .frame(maxHeight: .infinity, alignment: .bottom)
        .background(Color.defaultBackground)
}
