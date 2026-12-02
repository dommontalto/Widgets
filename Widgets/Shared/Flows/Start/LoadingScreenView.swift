//
//  LoadingScreenView.swift
//  Widgets
//

import SwiftUI

struct LoadingScreenView: View {
    @State private var start = Date.now
    @State private var hasAppeared = false
    @State private var isTextShown = false

    var body: some View {
        ZStack {
            TimelineView(.animation) { context in
                let t = context.date.timeIntervalSince(start)
                let rising = Self.easeOut(t / Constants.riseDuration)
                let climbing = Self.smooth((t - Constants.climbDelay) / Constants.climbDuration)
                BrightTideLightV5(
                    time: t,
                    rise: Constants.restRise + (Constants.maxRise - Constants.restRise) * rising
                        + Constants.breathe * sin(t * Constants.breatheSpeed),
                    pull: Constants.maxPull * rising,
                    climb: Constants.fullClimb * climbing,
                    head: climbing > 0 ? 1 - Self.smooth((t - Constants.headFadeStart) / Constants.headFade) : 0,
                    comet: 0
                )
            }

            BrightLiquidGlassLogoV5(config: BrightLiquidGlassLogoConfigV5(
                transparentPage: true,
                startTime: Constants.logoStart
            ))
            .ignoresSafeArea()

            Image(ImageNames.brightTextV5)
                .resizable()
                .scaledToFit()
                .frame(height: Constants.textHeight)
                .offset(y: Constants.textOffset)
                .opacity(isTextShown ? 1 : 0)
                // Centred on the full screen like the glass logo, or the safe area's uneven insets push it down.
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()
        }
        .background(Color.defaultBackground)
        .opacity(hasAppeared ? 1 : 0)
        .onAppear {
            withAnimation(.smooth(duration: Constants.fadeDuration)) {
                hasAppeared = true
            }
        }
        .task {
            try? await Task.sleep(for: Constants.textDelay)
            withAnimation(.smooth(duration: Constants.fadeDuration)) {
                isTextShown = true
            }
        }
    }

    private static func clamp01(_ x: Double) -> Double { min(1, max(0, x)) }

    private static func smooth(_ x: Double) -> Double {
        let c = clamp01(x)
        return c * c * (3 - 2 * c)
    }

    private static func easeOut(_ x: Double) -> Double {
        1 - pow(1 - clamp01(x), 3)
    }

    private enum Constants {
        static let logoStart: Float = 0.4
        static let textDelay: Duration = .milliseconds(800)
        static let textOffset: CGFloat = .spacing10x
        static let textHeight: CGFloat = 30
        static let fadeDuration: TimeInterval = 0.5

        // The tide swells up to meet the logo as the glass forms, then breathes.
        static let restRise: Double = 0.06
        static let maxRise: Double = 0.34
        static let riseDuration: Double = 1.4
        static let breathe: Double = 0.02
        static let breatheSpeed: Double = 1.6
        static let maxPull: Double = 0.8

        // The rim beam climbs once from the bottom centre round both sides to the top, and stays lit.
        static let climbDelay: Double = 0.2
        static let climbDuration: Double = 1.2
        // A touch past the top so the two sides meet without a gap.
        static let fullClimb: Double = 1.02
        static let headFadeStart: Double = 1.3
        static let headFade: Double = 0.4
    }
}

#Preview {
    LoadingScreenView()
}
