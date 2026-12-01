//
//  NutritionStoryView.swift
//  Widgets
//

import SwiftUI

@Observable
final class NutritionStoryPlayback {
    var index = 0
    var progress = 0.0
}

struct NutritionStoryView: View {
    let today: NutritionStoryData
    let week: NutritionStoryData?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    @State private var scope = NutritionStoryScope.today
    @State private var index = 0
    @State private var playback = NutritionStoryPlayback()
    @State private var isSharing = false
    @State private var touchStart: Date?
    @State private var settledOffset: CGFloat?
    @State private var images: [NutritionStoryCard: Image] = [:]
    @GestureState(resetTransaction: Transaction(animation: .brightSpring)) private var drag: CGSize?

    private var data: NutritionStoryData { scope == .week ? week ?? today : today }

    private var cards: [NutritionStoryCard] { data.cards }

    private var card: NutritionStoryCard { cards[min(index, cards.count - 1)] }

    private var isPaused: Bool { drag != nil || isSharing || reduceMotion }

    private var offset: CGFloat { max(settledOffset ?? drag?.height ?? 0, 0) }

    var body: some View {
        ZStack {
            NutritionStoryBackground()
                .clipShape(RoundedRectangle(cornerRadius: .screenCornerRadius, style: .continuous))
                .ignoresSafeArea()

            NutritionStoryCardHost(card: card, data: data)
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
            show(0)
        }
        .onChange(of: drag == nil) { _, isIdle in
            if isIdle {
                touchStart = nil
            }
        }
        .task(id: PlayKey(scope: scope, index: index, isPaused: isPaused)) {
            await play()
        }
        .task(id: RenderKey(scope: scope, colorScheme: colorScheme, intake: data.intake, cards: cards)) {
            await render()
        }
    }

    private var chrome: some View {
        VStack(spacing: .spacing2x) {
            NutritionStoryProgressBars(count: cards.count, playback: playback, fillsCurrent: reduceMotion)

            HStack(spacing: .spacing1x) {
                ForEach(NutritionStoryScope.allCases) { option in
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
            if let image = images[card] {
                ShareLink(item: image, preview: SharePreview(shareTitle, image: image)) {
                    shareLabel("Share", systemImage: "square.and.arrow.up")
                }
                .simultaneousGesture(TapGesture().onEnded { isSharing = true })
            }

            if card == .finale, images.count == cards.count {
                ShareLink(items: cards.compactMap { images[$0] }) { image in
                    SharePreview(shareTitle, image: image)
                } label: {
                    shareLabel("Share all", systemImage: "square.stack")
                }
                .simultaneousGesture(TapGesture().onEnded { isSharing = true })
            }
        }
        .buttonStyle(.plain)
        .frame(height: BrightButtonSizes.large.rawValue)
    }

    private var shareTitle: String {
        scope == .today ? "My nutrition today on Bright" : "My nutrition this week on Bright"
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
                if value.translation.height > Constants.dismissDistance {
                    settledOffset = value.translation.height
                    dismiss()
                    return
                }
                guard held < Constants.tapDuration,
                      abs(value.translation.width) < Constants.tapSlop,
                      abs(value.translation.height) < Constants.tapSlop
                else { return }
                if value.startLocation.x < width * Constants.backZone {
                    back()
                } else {
                    forward()
                }
            }
    }

    private func forward() {
        guard index < cards.count - 1 else {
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
            try? await Task.sleep(for: Constants.barSettle)
            guard !Task.isCancelled else { return }
        }
        let clock = ContinuousClock()
        var last = clock.now
        while playback.progress < 1 {
            try? await Task.sleep(for: Constants.tick)
            guard !Task.isCancelled else { return }
            let now = clock.now
            playback.progress = min(playback.progress + (now - last) / Constants.cardDuration, 1)
            last = now
        }
        guard !Task.isCancelled, index < cards.count - 1 else { return }
        forward()
    }

    private func render() async {
        images = [:]
        let data = data
        for card in cards {
            await Task.yield()
            guard !Task.isCancelled else { return }
            images[card] = NutritionStoryRenderer.image(card: card, data: data, colorScheme: colorScheme)
        }
    }

    private struct CardKey: Hashable {
        let scope: NutritionStoryScope
        let index: Int
    }

    private struct PlayKey: Hashable {
        let scope: NutritionStoryScope
        let index: Int
        let isPaused: Bool
    }

    private struct RenderKey: Hashable {
        let scope: NutritionStoryScope
        let colorScheme: ColorScheme
        let intake: Double
        let cards: [NutritionStoryCard]
    }

    private enum Constants {
        static let cardDuration: Duration = .seconds(5)
        static let tick: Duration = .milliseconds(33)
        static let barSettle: Duration = .milliseconds(300)
        static let tapDuration: TimeInterval = 0.3
        static let tapSlop: CGFloat = 10
        static let dismissDistance: CGFloat = 120
        static let backZone = 0.33
    }
}

private struct NutritionStoryProgressBars: View {
    let count: Int
    let playback: NutritionStoryPlayback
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

#Preview {
    Color.defaultBackground
        .fullScreenCover(isPresented: .constant(true)) {
            NutritionStoryView(today: NutritionDemo.story(for: .today), week: NutritionDemo.story(for: .week))
        }
}
