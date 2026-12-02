//
//  BrightStoryV5.swift
//  Widgets
//

import SwiftUI

enum BrightStoryScopeV5: String, CaseIterable, Identifiable {
    case today
    case week

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: "Today"
        case .week: "This week"
        }
    }

    var closing: String {
        switch self {
        case .today: "That's your day"
        case .week: "That's your week"
        }
    }
}

@Observable
final class BrightStoryPlaybackV5 {
    var index = 0
    var progress = 0.0
}

struct BrightStoryV5<Card: Hashable, DataID: Hashable, CardContent: View>: View {
    let hero: BrightHeroGradientV5.Style
    let today: [Card]
    let week: [Card]?
    let dataID: DataID
    let shareTitle: (BrightStoryScopeV5) -> String
    let card: (Card, BrightStoryScopeV5, Double) -> CardContent

    init(
        hero: BrightHeroGradientV5.Style,
        today: [Card],
        week: [Card]?,
        dataID: DataID,
        shareTitle: @escaping (BrightStoryScopeV5) -> String,
        @ViewBuilder card: @escaping (Card, BrightStoryScopeV5, Double) -> CardContent
    ) {
        self.hero = hero
        self.today = today
        self.week = week
        self.dataID = dataID
        self.shareTitle = shareTitle
        self.card = card
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    @State private var scope = BrightStoryScopeV5.today
    @State private var index = 0
    @State private var playback = BrightStoryPlaybackV5()
    @State private var isSharing = false
    @State private var touchStart: Date?
    @State private var settledOffset: CGFloat?
    @State private var images: [Card: Image] = [:]
    @GestureState(resetTransaction: Transaction(animation: .brightSpring)) private var drag: CGSize?

    private var cards: [Card] { scope == .week ? week ?? today : today }

    private var current: Card { cards[min(index, cards.count - 1)] }

    private var isLast: Bool { index >= cards.count - 1 }

    private var isPaused: Bool { drag != nil || isSharing || reduceMotion }

    private var offset: CGFloat { max(settledOffset ?? drag?.height ?? 0, 0) }

    var body: some View {
        ZStack {
            BrightStoryBackgroundV5(hero: hero)
                .clipShape(RoundedRectangle(cornerRadius: .screenCornerRadius, style: .continuous))
                .ignoresSafeArea()

            BrightStoryCardHostV5 { reveal in
                card(current, scope, reveal)
            }
            .id(CardKey(scope: scope, index: index))
            .transition(.opacity)

            GeometryReader { geometry in
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(touch(width: geometry.size.width))
            }

            chrome
        }
        .offset(y: offset)
        .presentationBackground(.clear)
        .brightHapticV5(.light, trigger: index)
        .onChange(of: scope) { _, _ in
            show(min(index, cards.count - 1))
        }
        .onChange(of: drag == nil) { _, isIdle in
            if isIdle {
                touchStart = nil
            }
        }
        .task(id: PlayKey(scope: scope, index: index, isPaused: isPaused)) {
            await play()
        }
        .task(id: RenderKey(scope: scope, colorScheme: colorScheme, dataID: dataID, cards: cards)) {
            await render()
        }
    }

    private var chrome: some View {
        VStack(spacing: .spacing2x) {
            BrightStoryProgressBarsV5(count: cards.count, playback: playback, fillsCurrent: reduceMotion)

            HStack(spacing: .spacing1x) {
                ForEach(BrightStoryScopeV5.allCases) { option in
                    BrightTagV5(title: option.title, isSelected: scope == option, buttonSize: .medium) {
                        scope = option
                    }
                    .disabled(option == .week && week == nil)
                    .opacity(option == .week && week == nil ? .semiLowOpacity : .opaque)
                }

                Spacer(minLength: .spacing0x)

                BrightRoundButton(systemImage: "xmark", size: .large) {
                    dismiss()
                }
                .accessibilityLabel("Close")
            }

            Spacer(minLength: .spacing0x)

            shareButtons
        }
        .padding(.horizontal, .spacing3x)
        .padding(.top, .spacing1x)
        .padding(.bottom, .spacing3x)
    }

    private var shareButtons: some View {
        HStack(spacing: .spacing2x) {
            if let image = images[current] {
                ShareLink(item: image, preview: SharePreview(shareTitle(scope), image: image)) {
                    shareLabel("Share", systemImage: "square.and.arrow.up")
                }
                .simultaneousGesture(TapGesture().onEnded { isSharing = true })
            }

            if isLast, images.count == cards.count {
                ShareLink(items: cards.compactMap { images[$0] }) { image in
                    SharePreview(shareTitle(scope), image: image)
                } label: {
                    shareLabel("Share all", systemImage: "square.stack")
                }
                .simultaneousGesture(TapGesture().onEnded { isSharing = true })
            }
        }
        .buttonStyle(.plain)
        .frame(height: BrightButtonSizes.large.rawValue)
    }

    private func shareLabel(_ title: String, systemImage: String) -> some View {
        HStack(spacing: .spacing1x) {
            Image(systemName: systemImage)
                .font(.standardSFPro(size: .body1, weight: .medium))
                .foregroundStyle(Color.textColor)

            BrightText(title, size: .body1)
        }
        .padding(.horizontal, .spacing3x)
        .frame(height: BrightButtonSizes.large.rawValue)
        .contentShape(Capsule())
        .modifier(BrightGlassEffectV5())
    }

    private func touch(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($drag) { value, state, _ in
                state = value.translation
            }
            .onChanged { _ in
                guard touchStart == nil else { return }
                touchStart = .now
                isSharing = false
            }
            .onEnded { value in
                let held = Date.now.timeIntervalSince(touchStart ?? .now)
                touchStart = nil
                if value.translation.height > BrightStoryConstants.dismissDistance {
                    settledOffset = value.translation.height
                    dismiss()
                    return
                }
                guard held < BrightStoryConstants.tapDuration,
                      abs(value.translation.width) < BrightStoryConstants.tapSlop,
                      abs(value.translation.height) < BrightStoryConstants.tapSlop
                else { return }
                if value.startLocation.x < width * BrightStoryConstants.backZone {
                    back()
                } else {
                    forward()
                }
            }
    }

    private func forward() {
        guard !isLast else {
            dismiss()
            return
        }
        show(index + 1)
    }

    private func back() {
        show(max(index - 1, 0))
    }

    private func show(_ card: Int) {
        withAnimation(.brightEaseInOut) {
            playback.index = card
            playback.progress = 0
            index = card
        }
    }

    private func play() async {
        guard !isPaused else { return }
        if playback.progress == 0 {
            try? await Task.sleep(for: BrightStoryConstants.barSettle)
            guard !Task.isCancelled else { return }
        }
        let clock = ContinuousClock()
        var last = clock.now
        while playback.progress < 1 {
            try? await Task.sleep(for: BrightStoryConstants.tick)
            guard !Task.isCancelled else { return }
            let now = clock.now
            playback.progress = min(playback.progress + (now - last) / BrightStoryConstants.cardDuration, 1)
            last = now
        }
        guard !Task.isCancelled, !isLast else { return }
        forward()
    }

    private func render() async {
        images = [:]
        let cards = cards
        let scope = scope
        for (position, item) in cards.enumerated() {
            await Task.yield()
            guard !Task.isCancelled else { return }
            let renderer = ImageRenderer(
                content: BrightStoryExportV5(hero: hero, showsMark: position < cards.count - 1) {
                    card(item, scope, 1)
                }
                .environment(\.colorScheme, colorScheme)
                .environment(\.brightRevealIsStatic, true)
            )
            renderer.scale = BrightStoryConstants.exportScale
            renderer.isOpaque = true
            renderer.proposedSize = ProposedViewSize(BrightStoryConstants.exportSize)
            images[item] = renderer.uiImage.map { Image(uiImage: $0) }
        }
    }

    private struct CardKey: Hashable {
        let scope: BrightStoryScopeV5
        let index: Int
    }

    private struct PlayKey: Hashable {
        let scope: BrightStoryScopeV5
        let index: Int
        let isPaused: Bool
    }

    private struct RenderKey: Hashable {
        let scope: BrightStoryScopeV5
        let colorScheme: ColorScheme
        let dataID: DataID
        let cards: [Card]
    }
}

private enum BrightStoryConstants {
    static let cardDuration: Duration = .seconds(5)
    static let tick: Duration = .milliseconds(33)
    static let barSettle: Duration = .milliseconds(300)
    static let tapDuration: TimeInterval = 0.3
    static let tapSlop: CGFloat = 10
    static let dismissDistance: CGFloat = 120
    static let backZone = 0.33
    static let exportSize = CGSize(width: 360, height: 640)
    static let exportScale: CGFloat = 3
}

private struct BrightStoryCardHostV5<Content: View>: View {
    let content: (Double) -> Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var reveal = 0.0

    var body: some View {
        content(reduceMotion ? 1 : reveal)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.brightDraw) {
                    reveal = 1
                }
            }
    }
}

private struct BrightStoryBackgroundV5: View {
    let hero: BrightHeroGradientV5.Style

    var body: some View {
        GeometryReader { geometry in
            let height = geometry.size.height
            ZStack(alignment: .top) {
                Color.defaultBackground

                BrightHeroGradientV5(style: hero)
                    .visualEffect { content, proxy in
                        content.scaleEffect(y: proxy.size.height > 0 ? max(height / proxy.size.height, 1) : 1, anchor: .top)
                    }
            }
        }
    }
}

private struct BrightStoryExportV5<Content: View>: View {
    let hero: BrightHeroGradientV5.Style
    let showsMark: Bool
    @ViewBuilder let content: Content

    var body: some View {
        ZStack(alignment: .topLeading) {
            BrightStoryBackgroundV5(hero: hero)

            content

            if showsMark {
                HStack(spacing: .spacing1x) {
                    Image(ImageNames.brightMarkWhiteV5)
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(Color.textColor)
                        .frame(width: .spacing3x, height: .spacing3x)

                    BrightText("Bright", size: .body1)
                }
                .padding(.spacing4x)
            }
        }
        .frame(width: BrightStoryConstants.exportSize.width, height: BrightStoryConstants.exportSize.height)
    }
}

private struct BrightStoryProgressBarsV5: View {
    let count: Int
    let playback: BrightStoryPlaybackV5
    let fillsCurrent: Bool

    var body: some View {
        HStack(spacing: .spacing05x) {
            ForEach(0 ..< count, id: \.self) { segment in
                Capsule()
                    .fill(Color.textColor.opacity(.minimalOpacity))
                    .overlay {
                        Capsule()
                            .fill(Color.textColor)
                            .scaleEffect(x: fill(segment), y: 1, anchor: .leading)
                    }
                    .clipShape(Capsule())
                    .frame(height: .spacing05x)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Card \(playback.index + 1) of \(count)")
    }

    private func fill(_ segment: Int) -> Double {
        if segment < playback.index { return 1 }
        if segment > playback.index { return 0 }
        return fillsCurrent ? 1 : playback.progress
    }
}
