//
//  HealthRefreshLoader.swift
//  Widgets
//

import SwiftUI

// The Bright mark drawn as bars: they fill with the pull, sweep on and off while refreshing,
// then the mark shrinks into a tick at the leading end of a glass pill that spells out the result.
struct HealthRefreshLoader: View {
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
        .padding([.vertical, .leading], isDone ? .spacing05x : .spacing0x)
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

    private typealias Constants = HealthRefreshLoaderConstants
}

enum HealthRefreshLoaderConstants {
    static let size: CGFloat = 42
    static let barCount = 28
    static let barWidth: CGFloat = 1.5
    // Bars start this far out, as a share of the size, so the rounded clip cuts them into the mark's outline.
    static let barReach: CGFloat = 0.88
    static let sweepDuration: TimeInterval = 0.9
    static let popScale: CGFloat = 1.2
    static let popAnimation: Animation = .bouncy(duration: 0.3, extraBounce: 0.4)
    static let tickSize: CGFloat = 30
}
