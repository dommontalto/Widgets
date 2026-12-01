//
//  LoadingScreenView.swift
//  Widgets
//

import SwiftUI

struct LoadingScreenView: View {
    var isExiting = false

    @State private var start = Date.now
    @State private var exitStart: Date?
    @State private var hasAppeared = false
    @State private var isTextShown = false

    var body: some View {
        ZStack {
            TimelineView(.animation) { context in
                let t = context.date.timeIntervalSince(start)
                let rising = Self.easeOut(t / Constants.riseDuration)
                let climbing = Self.smoother((t - Constants.climbDelay) / Constants.climbDuration)
                let headIn = Self.smooth((t - Constants.climbDelay) / Constants.headFadeIn)
                let headOut = Self.smooth((t - Constants.headFadeStart) / Constants.headFade)
                let surging = Self.easeIn(exitStart.map { context.date.timeIntervalSince($0) / Constants.exitDuration } ?? 0)
                BrightTideLightV5(
                    time: t,
                    rise: Constants.restRise + (Constants.maxRise - Constants.restRise) * rising
                        + Constants.breathe * sin(t * Constants.breatheSpeed)
                        + Constants.surge * surging,
                    pull: Constants.maxPull * rising,
                    climb: Constants.fullClimb * climbing,
                    head: headIn * (1 - headOut),
                    comet: 0
                )
            }

            ZStack {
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
            .scaleEffect(isExiting ? Constants.exitScale : 1)
            .opacity(isExiting ? 0 : 1)
            .animation(.easeIn(duration: Constants.exitDuration), value: isExiting)
        }
        .background(Color.defaultBackground)
        .opacity(hasAppeared ? 1 : 0)
        .onAppear {
            withAnimation(.smooth(duration: Constants.fadeDuration)) {
                hasAppeared = true
            }
        }
        .onChange(of: isExiting) { _, exiting in
            exitStart = exiting ? .now : nil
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

    // Slower off the mark and into the stop than `smooth`, so the beam visibly eases at both ends.
    private static func smoother(_ x: Double) -> Double {
        let c = clamp01(x)
        return c * c * c * (c * (6 * c - 15) + 10)
    }

    private static func easeOut(_ x: Double) -> Double {
        1 - pow(1 - clamp01(x), 3)
    }

    private static func easeIn(_ x: Double) -> Double {
        let c = clamp01(x)
        return c * c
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
        static let climbDuration: Double = 1.6
        // A touch past the top so the two sides meet without a gap.
        static let fullClimb: Double = 1.02
        static let headFadeIn: Double = 0.4
        static let headFadeStart: Double = 1.5
        static let headFade: Double = 0.4

        // On the way out the tide floods the screen while the logo lifts away, so the dashboard arrives through the light.
        static let exitDuration: Double = 0.5
        static let surge: Double = 1.4
        static let exitScale: CGFloat = 1.25
    }
}

#Preview {
    LoadingScreenView()
}
