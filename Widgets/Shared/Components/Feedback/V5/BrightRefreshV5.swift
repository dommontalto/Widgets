//
//  BrightRefreshV5.swift
//  Widgets
//
//  Created by Dom Montalto on 11/12/2026.
//

import SwiftUI

// Pull to refresh drawn with the Bright mark. Three pieces share one model per scroll view:
// the host owns it, the gap sits first in the scroll content, and the modifier goes on the scroll view.
@MainActor
@Observable
final class BrightRefreshModelV5 {
    private(set) var pull: CGFloat = 0
    private(set) var refreshStart: Date?
    private(set) var doneText: String?
    @ObservationIgnored private var hasTriggered = false

    var isShown: Bool {
        refreshStart != nil || doneText != nil
    }

    var progress: CGFloat {
        min(pull / Constants.threshold, 1)
    }

    // Only the part of the gap the pull isn't already holding open, so the content never jumps under the
    // finger and settles at the loader's height as the pull springs back.
    var hold: CGFloat {
        isShown ? max(0, Constants.gap - pull) : 0
    }

    func pulled(to newPull: CGFloat, action: @escaping () async -> Void) {
        if pull != newPull {
            pull = newPull
        }
        if newPull == 0 {
            hasTriggered = false
        } else if newPull >= Constants.threshold, !isShown, !hasTriggered {
            hasTriggered = true
            Task { await run(action) }
        }
    }

    private func run(_ action: () async -> Void) async {
        let clock = ContinuousClock()
        let started = clock.now
        refreshStart = .now
        await action()
        // A refresh served from cache returns at once; the mark still gets one full sweep.
        try? await clock.sleep(until: started + Constants.minimumDuration)
        withAnimation(.brightSpring) {
            refreshStart = nil
            doneText = "Synced at \(Date.now.formatted(.brightTime))"
        }
        try? await Task.sleep(for: Constants.doneDuration)
        withAnimation(.brightEaseInOut) {
            doneText = nil
        }
    }

    private typealias Constants = BrightRefreshConstantsV5
}

struct BrightRefreshHostV5<Content: View>: View {
    @State private var model = BrightRefreshModelV5()
    @ViewBuilder let content: (BrightRefreshModelV5) -> Content

    var body: some View {
        content(model)
    }
}

// Reads the model itself, so a pull redraws this and the loader rather than the page around them.
struct BrightRefreshGapV5: View {
    let model: BrightRefreshModelV5

    var body: some View {
        Color.clear
            .frame(height: model.hold)
    }
}

struct BrightRefreshV5: ViewModifier {
    let model: BrightRefreshModelV5
    // How far below the scroll view's top the loader starts, for a header that overlaps it.
    var topInset: CGFloat = .spacing0x
    let action: (() async -> Void)?

    func body(content: Content) -> some View {
        if let action {
            content
                .onScrollGeometryChange(for: CGFloat.self) {
                    max(0, -($0.contentOffset.y + $0.contentInsets.top))
                } action: { _, pull in
                    model.pulled(to: pull, action: action)
                }
                // Outside the scroll content, so the scroll and the loader never both move it.
                .overlay(alignment: .top) {
                    BrightRefreshOverlayV5(model: model)
                        .padding(.top, topInset)
                }
        } else {
            content
        }
    }
}

private struct BrightRefreshOverlayV5: View {
    let model: BrightRefreshModelV5

    var body: some View {
        if model.pull > 0 || model.isShown {
            BrightRefreshLoaderV5(
                progress: model.progress,
                refreshStart: model.refreshStart,
                doneText: model.doneText
            )
            .frame(height: model.pull + model.hold)
            .allowsHitTesting(false)
            .transition(.scale.combined(with: .opacity))
        }
    }
}

// The Bright mark drawn as bars: they fill with the pull, sweep on and off while refreshing,
// then the mark shrinks into a tick at the leading end of a glass pill that spells out the result.
struct BrightRefreshLoaderV5: View {
    let progress: CGFloat
    let refreshStart: Date?
    var doneText: String?

    @State private var popScale: CGFloat = 1

    var body: some View {
        HStack(spacing: isDone ? .spacing1x : .spacing0x) {
            ZStack {
                mark
                    .scaleEffect(markScale)
                    .opacity(isDone ? .zero : .opaque)
                BrightTickV5(isTicked: isDone)
                    .opacity(isDone ? .opaque : .zero)
            }
            .frame(width: iconSlot, height: iconSlot)

            if let doneText {
                BrightText(doneText, size: .subheading, color: .defaultWhite)
                    .fixedSize()
                    .transition(.blurReplace)
            }
        }
        // The same inset on the leading side as above and below, so the tick sits concentric with the pill's end.
        .padding([.vertical, .leading], isDone ? .spacing1x : .spacing0x)
        .padding(.trailing, isDone ? .spacing2x : .spacing0x)
        .background {
            if isDone {
                Capsule()
                    .fill(.clear)
                    .modifier(BrightGlassEffectV5(tint: .toastGlassTint, interactive: false))
                    .transition(.opacity)
            }
        }
        // The pull springs back while refreshing, which would tick every bar again on the way.
        .brightHapticV5(.light, trigger: pulledBars) { _, _ in refreshStart == nil && !isDone }
        .onChange(of: refreshStart != nil) { _, isRefreshing in
            guard isRefreshing else { return }
            BrightHaptic.success.play()
            withAnimation(Constants.popAnimation) {
                popScale = Constants.popScale
            } completion: {
                withAnimation(Constants.popAnimation) {
                    popScale = 1
                }
            }
        }
    }

    private var isDone: Bool { doneText != nil }

    private var markScale: CGFloat {
        if isDone { return Constants.tickSize / Constants.size }
        return refreshStart == nil ? progress : popScale
    }

    // The pull and the pop scale the mark inside a fixed slot; only the tick shrinks the slot itself.
    private var iconSlot: CGFloat {
        isDone ? Constants.tickSize : Constants.size
    }

    private var pulledBars: Int {
        Int((Double(progress) * Double(Constants.barCount)).rounded(.up))
    }

    // One timeline for every phase, paused outside the sweep, so the mark keeps its identity as it morphs.
    private var mark: some View {
        TimelineView(.animation(paused: refreshStart == nil)) { context in
            ZStack {
                ForEach(0 ..< Constants.barCount, id: \.self) { index in
                    let position = Double(index) / Double(Constants.barCount)
                    Rectangle()
                        .fill(barColor(at: position, on: context.date))
                        .frame(width: Constants.barWidth)
                        .offset(y: -Constants.size * Constants.barReach)
                        .rotationEffect(.degrees(position * 360))
                }
            }
            .frame(width: Constants.size, height: Constants.size)
            .clipShape(RoundedRectangle(cornerRadius: .markCornerRadius))
        }
        .frame(width: Constants.size, height: Constants.size)
    }

    private func barColor(at position: Double, on date: Date) -> Color {
        let isFilled: Bool
        if let refreshStart {
            let cycles = date.timeIntervalSince(refreshStart) / Constants.sweepDuration
            let sweep = cycles - cycles.rounded(.down)
            // The pull leaves the mark full, so the first sweep empties it.
            isFilled = Int(cycles) % 2 == 1 ? position <= sweep : position > sweep
        } else {
            isFilled = position < Double(progress)
        }
        return isFilled ? .defaultWhiteBlack : .gray.opacity(.veryLowOpacity)
    }

    private typealias Constants = BrightRefreshConstantsV5
}

private enum BrightRefreshConstantsV5 {
    static let size: CGFloat = 42
    static let barCount = 28
    static let barWidth: CGFloat = 1.5
    // Bars start this far out, as a share of the size, so the rounded clip cuts them into the mark's outline.
    static let barReach: CGFloat = 0.88
    static let sweepDuration: TimeInterval = 0.9
    static let popScale: CGFloat = 1.2
    static let popAnimation: Animation = .bouncy(duration: 0.3, extraBounce: 0.4)
    static let tickSize: CGFloat = 30
    static let threshold: CGFloat = 100
    static let gap: CGFloat = size + .spacing2x
    static let minimumDuration: Duration = .milliseconds(900)
    static let doneDuration: Duration = .milliseconds(1600)
}
