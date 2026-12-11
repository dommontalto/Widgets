//
//  BrightSuggestionsV5.swift
//  Widgets
//

import SwiftUI

struct BrightSuggestionTopic: Identifiable, Hashable {
    let title: String
    let systemImage: String
    let prompts: [String]
    var isFixed = false
    // A fixed topic shows its first few prompts unless this lists them all.
    var showsAll = false
    var sendsTitle = false

    var id: String { title }
}

struct BrightChatTopics {
    let topics: [BrightSuggestionTopic]
    // Shown above the input only when asked for, by the sparkles in the bar or by whoever opened the chat.
    var isShown: Binding<Bool>
    var opensOnAppear: BrightSuggestionTopic.ID?
    var onIntroChange: ((Bool) -> Void)?
    let onSelect: (String) -> Void
}

extension EnvironmentValues {
    @Entry var brightChatTopics: BrightChatTopics?
}

struct BrightChatTopicOpenKey: PreferenceKey {
    static let defaultValue = false

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

struct BrightSuggestionsV5: View {
    var topics: [BrightSuggestionTopic] = BrightSuggestionsDemo.topics
    var count = Constants.defaultCount
    var opensOnAppear: BrightSuggestionTopic.ID?
    var onIntroChange: ((Bool) -> Void)?
    // Where the picked prompt's icon sits in the window, told just before onSelect, so what it opens
    // can grow from there.
    var onPickFrame: ((CGRect) -> Void)?
    @Binding var openID: BrightSuggestionTopic.ID?
    let onSelect: (String) -> Void

    @State private var iconFrames: [String: CGRect] = [:]
    @State private var shown: [BrightSuggestionTopic.ID: [String]] = [:]
    @State private var deals = 0
    @State private var jiggles = 0
    @State private var position = ScrollPosition(edge: .leading)
    // Where the row sat before a topic opened, so closing it lands back there
    // instead of jumping to the first topic.
    @State private var rowOffset: CGFloat = .zero
    // Where each topic starts along the row, to slide the open one under its prompts.
    @State private var topicStarts: [BrightSuggestionTopic.ID: CGFloat] = [:]
    @State private var hasAutoOpened = false
    @State private var openShift: CGFloat = .zero
    @State private var isIntro = false

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing0x) {
            if let topic = topics.first(where: { $0.id == openID }) {
                cascade(for: topic)
                    .id("\(topic.id)-\(deals)")
                    .transition(.opacity)
            }

            ScrollView(.horizontal) {
                HStack(spacing: .spacing4x) {
                    ForEach(topics) { topic in
                        Button {
                            toggle(topic)
                        } label: {
                            HStack(spacing: .spacing1x) {
                                Image(systemName: topic.systemImage)
                                    .font(.standardSFPro(size: .body2, weight: .semibold))
                                    .frame(width: Constants.iconWidth, alignment: .trailing)
                                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { iconFrames[topic.title] = $0 }

                                BrightText(topic.title, size: .subheading2, weight: .semibold)

                                if !topic.sendsTitle {
                                    Image(systemName: "chevron.right")
                                        .font(.standardSFPro(size: .body4, weight: .semibold))
                                        .foregroundStyle(Color.lightTextColor)
                                        .rotationEffect(.degrees(openID == topic.id ? -90 : 0))
                                }
                            }
                            .foregroundStyle(Color.textColor)
                            .padding(.vertical, .spacing2x)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named(Constants.rowSpace)).minX } action: {
                            topicStarts[topic.id] = $0
                        }
                        .keyframeAnimator(initialValue: CGFloat.zero, trigger: jiggles) { content, shift in
                            content.offset(x: shift)
                        } keyframes: { _ in
                            KeyframeTrack {
                                LinearKeyframe(.zero, duration: Constants.jiggleDelay)
                                CubicKeyframe(-Constants.jiggleShift, duration: Constants.jiggleStep)
                                CubicKeyframe(.zero, duration: Constants.jiggleStep)
                            }
                        }
                        // The others fade out in place rather than leaving the row,
                        // so it never reflows and closing lands back where it was.
                        .opacity(openID == nil || openID == topic.id ? .opaque : .zero)
                        .animation(openID == nil ? .brightSnappy.delay(Constants.fadeBackDelay) : .brightSnappy, value: openID)
                        .allowsHitTesting(openID == nil || openID == topic.id)
                        .offset(x: openID == topic.id ? openShift : .zero)
                        .animation(.brightQuick, value: openShift)
                        .animation(.brightQuick, value: openID)
                        .id(topic.id)
                    }
                }
                .coordinateSpace(.named(Constants.rowSpace))
                .padding(.leading, .spacing4x - .spacing3x)
            }
            .scrollPosition($position)
            .scrollDisabled(openID != nil)
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.x + $0.contentInsets.leading } action: { _, offset in
                if openID == nil { rowOffset = offset }
            }
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, .spacing3x, for: .scrollContent)
            .brightHorizontalBlurV5()
        }
        .animation(.brightSnappy, value: openID)
        .onChange(of: openID) { old, new in
            guard old != nil, new == nil else { return }
            openShift = .zero
        }
        .brightHapticV5(.light, trigger: openID)
        .onAppear {
            for topic in topics where shown[topic.id] == nil {
                deal(from: topic)
            }
        }
        .task {
            guard let opensOnAppear, !hasAutoOpened else { return }
            try? await Task.sleep(for: .seconds(Constants.openDelay))
            guard !Task.isCancelled, openID == nil else { return }
            hasAutoOpened = true
            isIntro = true
            onIntroChange?(true)
            openID = opensOnAppear
            slideToStart(opensOnAppear)
        }
        .onChange(of: openID) {
            guard isIntro, openID != opensOnAppear else { return }
            isIntro = false
            onIntroChange?(false)
        }
    }

    private func cascade(for topic: BrightSuggestionTopic) -> some View {
        let prompts = prompts(in: topic)
        let rows = prompts.count + (topic.isFixed ? 0 : 1)
        return VStack(alignment: .leading, spacing: .spacing0x) {
            ForEach(Array(prompts.enumerated()), id: \.element) { index, prompt in
                Button {
                    openID = nil
                    pick(prompt)
                } label: {
                    row(prompt, systemImage: Constants.promptSymbol, color: .textColor)
                }
                .buttonStyle(.plain)
                .modifier(BrightSuggestionRise(order: rows - 1 - index))
            }

            if !topic.isFixed {
                Button {
                    deal(from: topic)
                    deals += 1
                } label: {
                    row(Constants.randomiseTitle, systemImage: Constants.randomiseSymbol, color: .lightTextColor)
                }
                .buttonStyle(.plain)
                .modifier(BrightSuggestionRise(order: 0))
            }
        }
        .padding(.horizontal, .spacing4x)
        .padding(.bottom, .spacing1x)
    }

    private func row(_ title: String, systemImage: String, color: Color) -> some View {
        HStack(spacing: .spacing1x) {
            Image(systemName: systemImage)
                .font(.standardSFPro(size: .body2, weight: .semibold))
                .foregroundStyle(Color.lightTextColor)
                .frame(width: Constants.iconWidth, alignment: .trailing)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { iconFrames[title] = $0 }

            BrightText(title, size: .subheading2, color: color)
                .lineLimit(1)

            Spacer(minLength: .spacing0x)
        }
        .padding(.vertical, .spacing105x)
        .contentShape(Rectangle())
    }

    private func pick(_ prompt: String) {
        if let frame = iconFrames[prompt] { onPickFrame?(frame) }
        onSelect(prompt)
    }

    private func toggle(_ topic: BrightSuggestionTopic) {
        if topic.sendsTitle {
            openID = nil
            pick(topic.title)
        } else if openID == topic.id {
            openID = nil
        } else {
            openID = topic.id
            jiggles += 1
            slideToStart(topic.id)
        }
    }

    private func slideToStart(_ id: BrightSuggestionTopic.ID) {
        var still = Transaction()
        still.disablesAnimations = true
        withTransaction(still) { position.scrollTo(x: rowOffset) }
        openShift = rowOffset - (topicStarts[id] ?? .zero)
    }

    private func prompts(in topic: BrightSuggestionTopic) -> [String] {
        if topic.isFixed, topic.showsAll { return topic.prompts }
        return topic.isFixed ? Array(topic.prompts.prefix(count)) : shown[topic.id] ?? Array(topic.prompts.prefix(count))
    }

    private func deal(from topic: BrightSuggestionTopic) {
        guard !topic.isFixed else { return }
        let current = shown[topic.id] ?? []
        let fresh = topic.prompts.filter { !current.contains($0) }
        let source = fresh.count >= count ? fresh : topic.prompts
        shown[topic.id] = Array(source.shuffled().prefix(count))
    }

    private enum Constants {
        static let defaultCount = 3
        static let rowSpace = "brightSuggestionsRow"
        static let iconWidth: CGFloat = .spacing205x
        static let openDelay: TimeInterval = 2
        static let fadeBackDelay: TimeInterval = 0.15
        static let jiggleDelay = 0.12
        static let jiggleStep = 0.05
        static let jiggleShift: CGFloat = .spacing05x
        static let promptSymbol = "arrow.turn.down.right"
        static let randomiseTitle = "Randomise"
        static let randomiseSymbol = "shuffle"
    }
}

private struct BrightSuggestionRise: ViewModifier {
    let order: Int

    @State private var isShown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(isShown ? .opaque : .zero)
            .blur(radius: isShown ? .spacing0x : .spacing1x)
            .scaleEffect(isShown || reduceMotion ? Constants.restScale : Constants.startScale, anchor: .bottomLeading)
            .offset(y: isShown || reduceMotion ? .spacing0x : Constants.rise * CGFloat(order + 1))
            .onAppear {
                withAnimation(.brightSnappy.delay(Double(order) * Constants.step)) { isShown = true }
            }
    }

    private enum Constants {
        static let step = 0.025
        static let rise: CGFloat = .spacing3x
        static let restScale: CGFloat = 1
        static let startScale: CGFloat = 0.85
    }
}

enum BrightSuggestionsDemo {
    static let topics = [
        BrightSuggestionTopic(
            title: "Create check-in",
            systemImage: "person.badge.clock.fill",
            prompts: [
                "Ask how I slept each morning",
                "Remind me to log water each evening",
                "Weekly check-in on my training load",
                "Ask how each workout felt",
                "Check in on my stress each night",
                "Monthly review of my key trends",
                "Nudge me to walk if steps are low",
                "Track my mood against my sleep",
                "Weekly check on my nutrition plan",
            ],
            sendsTitle: true
        ),
        BrightSuggestionTopic(
            title: "Create a training plan",
            systemImage: "figure.run",
            prompts: [
                "12-week sub-2 half marathon plan",
                "3-day strength plan around my runs",
                "How much Zone 2 for better HRV?",
                "4 weeks to raise my VO2 max",
                "Couch to 5 km in six weeks",
                "10-minute pre-session mobility",
                "Plan a deload week for me",
                "Lift my FTP by 10% this summer",
                "Train around my cycle",
            ],
            sendsTitle: true
        ),
    ]
}

#Preview {
    @Previewable @State var openID: BrightSuggestionTopic.ID?

    BrightSuggestionsV5(openID: $openID) { _ in }
        .padding(.vertical, .spacing3x)
        .background(Color.defaultBackground)
}

extension View {
    // Frosts what's behind the suggestions so they read over it, fading out above them; an open
    // topic's prompts stack higher, so the frost reaches further up with them. Laid behind the
    // suggestions and the bar together, from the bottom; a tap on it calls onTap.
    func brightSuggestionsBackdropV5(isShown: Bool, isTopicOpen: Bool, onTap: @escaping () -> Void) -> some View {
        modifier(BrightSuggestionsBackdrop(isShown: isShown, isTopicOpen: isTopicOpen, onTap: onTap))
    }
}

private struct BrightSuggestionsBackdrop: ViewModifier {
    let isShown: Bool
    let isTopicOpen: Bool
    let onTap: () -> Void

    @State private var contentHeight: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
            .background(alignment: .bottom) { backdrop }
            .animation(.brightEaseInOut, value: isShown)
            .animation(.brightEaseInOut, value: isTopicOpen)
    }

    private var backdrop: some View {
        let fade = isTopicOpen ? BrightSuggestionsBackdropConstants.openFade : BrightSuggestionsBackdropConstants.fade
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
        .opacity(isShown ? .opaque : .zero)
        .allowsHitTesting(isShown)
        .onTapGesture(perform: onTap)
    }
}

private enum BrightSuggestionsBackdropConstants {
    static let fade: CGFloat = .spacing12x
    static let openFade: CGFloat = .spacing12x * 2
}
