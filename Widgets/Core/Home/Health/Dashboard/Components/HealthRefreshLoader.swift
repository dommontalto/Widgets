//
//  HealthRefreshLoader.swift
//  Widgets
//

import SwiftUI

// The Bright mark drawn as bars: they fill with the pull, then sweep on and off while refreshing.
struct HealthRefreshLoader: View {
    let progress: CGFloat
    let refreshStart: Date?

    @State private var popScale: CGFloat = 1

    var body: some View {
        loader
            .scaleEffect(popScale)
            // The pull springs back while refreshing, which would tick every bar again on the way.
            .brightHapticV5(.light, trigger: pulledBars) { _, _ in refreshStart == nil }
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

    private var pulledBars: Int {
        Int((Double(progress) * Double(Constants.barCount)).rounded(.up))
    }

    @ViewBuilder
    private var loader: some View {
        if let refreshStart {
            TimelineView(.animation) { context in
                let cycles = context.date.timeIntervalSince(refreshStart) / Constants.sweepDuration
                let sweep = cycles - cycles.rounded(.down)
                // The pull leaves the mark full, so the first sweep empties it.
                let isFilling = Int(cycles) % 2 == 1
                bars { isFilling ? $0 <= sweep : $0 > sweep }
            }
        } else {
            bars { $0 < Double(progress) }
                .scaleEffect(progress)
        }
    }

    private func bars(isFilled: @escaping (Double) -> Bool) -> some View {
        ZStack {
            ForEach(0 ..< Constants.barCount, id: \.self) { index in
                let position = Double(index) / Double(Constants.barCount)
                Rectangle()
                    .fill(isFilled(position) ? Color.defaultWhiteBlack : Color.gray.opacity(.veryLowOpacity))
                    .frame(width: Constants.barWidth)
                    .offset(y: -Constants.size * Constants.barReach)
                    .rotationEffect(.degrees(position * 360))
            }
        }
        .frame(width: Constants.size, height: Constants.size)
        .clipShape(RoundedRectangle(cornerRadius: .squareCornerRadius))
    }

    private typealias Constants = HealthRefreshLoaderConstants
}

enum HealthRefreshLoaderConstants {
    static let size: CGFloat = 56
    static let barCount = 28
    static let barWidth: CGFloat = 2
    // Bars start this far out, as a share of the size, so the rounded clip cuts them into the mark's outline.
    static let barReach: CGFloat = 0.88
    static let sweepDuration: TimeInterval = 0.9
    static let popScale: CGFloat = 1.2
    static let popAnimation: Animation = .bouncy(duration: 0.3, extraBounce: 0.4)
}
