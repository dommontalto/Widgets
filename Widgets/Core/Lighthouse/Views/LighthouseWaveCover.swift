//
//  LighthouseWaveCover.swift
//  Bright
//
//  Created by Dom Montalto on 11/11/2026.
//

import SwiftUI

// Lighthouse over the app: a wave opens from the source and Lighthouse fades in behind it. Closing
// fades Lighthouse out and hands over at once: the cover goes, so the app takes taps again, and the
// app plays the closing wave, sparkles and all, with LighthouseWaveClose.
struct LighthouseWaveCover<Content: View>: View {
    let source: CGRect
    // Called once Lighthouse has faded out; the presenter dismisses the cover and plays the close.
    let onClosed: () -> Void
    @ViewBuilder let content: (_ close: @escaping () -> Void) -> Content

    @State private var isRevealed = false
    @State private var isContentShown = false
    @State private var hasClosed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            LighthouseWave.layer(LighthouseWave.sweepStyle, isRevealed: isRevealed, source: source, revealed: .defaultBackground)

            content(close)
                .opacity(isContentShown ? .opaque : .zero)
                .allowsHitTesting(isContentShown)

            LighthouseWave.layer(LighthouseWave.glowStyle, isRevealed: isRevealed, source: source, revealed: .clear)
        }
        .task {
            isRevealed = true
            try? await Task.sleep(for: reduceMotion ? LighthouseWaveCoverConstants.reducedContentDelay : LighthouseWaveCoverConstants.contentDelay)
            withAnimation(.brightEaseInOut) { isContentShown = true }
        }
    }

    private func close() {
        guard !hasClosed else { return }
        hasClosed = true
        withAnimation(.brightEaseInOut) { isContentShown = false }
        Task {
            try? await Task.sleep(for: LighthouseWaveCoverConstants.contentFade)
            onClosed()
        }
    }
}

// Lighthouse's closing wave, played over the app once the cover has gone. It starts fully covered,
// as the cover left it, and takes no touches, so the app is usable while it and its sparkles play out.
struct LighthouseWaveClose: View {
    let source: CGRect
    let onFinished: () -> Void

    @State private var isRevealed = true

    var body: some View {
        ZStack {
            LighthouseWave.layer(LighthouseWave.sweepStyle, isRevealed: isRevealed, source: source, revealed: .defaultBackground)

            LighthouseWave.layer(LighthouseWave.glowStyle, isRevealed: isRevealed, source: source, revealed: .clear, onFinish: onFinished)
        }
        .allowsHitTesting(false)
        .task { isRevealed = false }
    }
}

enum LighthouseWave {
    static func layer(
        _ style: DistortionWaveStyle,
        isRevealed: Bool,
        source: CGRect,
        revealed: Color,
        onFinish: (() -> Void)? = nil
    ) -> some View {
        DistortionWave(
            isRevealed: isRevealed,
            source: source,
            focus: CGPoint(x: source.midX, y: source.midY),
            style: style,
            onFinish: onFinish
        ) {
            Color.clear
        } revealed: {
            revealed
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private static var timing: DistortionWaveStyle {
        var style = DistortionWaveStyle(type: .vertical)
        style.travel = LighthouseWaveCoverConstants.travel
        style.linger = LighthouseWaveCoverConstants.linger
        style.rimFade = LighthouseWaveCoverConstants.rimFade
        style.hairlineFade = LighthouseWaveCoverConstants.rimFade
        style.returnSpeed = LighthouseWaveCoverConstants.returnSpeed
        style.cornerRadius = Double(CGFloat.screenCornerRadius)
        style.strength = LighthouseWaveCoverConstants.strength
        style.rimStrength = LighthouseWaveCoverConstants.rimStrength
        style.rimUnevenness = LighthouseWaveCoverConstants.rimUnevenness
        style.hairlineOpacity = LighthouseWaveCoverConstants.hairlineOpacity
        style.palette = DistortionWavePalette(
            colors: [LighthouseWaveCoverConstants.skyBlue, LighthouseWaveCoverConstants.cyan],
            ahead: LighthouseWaveCoverConstants.cyan,
            behind: LighthouseWaveCoverConstants.skyBlue
        )
        return style
    }

    static var sweepStyle: DistortionWaveStyle {
        var style = timing
        style.strength = .zero
        style.rimStrength = .zero
        style.hairlineOpacity = .zero
        style.particleCount = 0
        return style
    }

    static var glowStyle: DistortionWaveStyle {
        timing
    }
}

private enum LighthouseWaveCoverConstants {
    static let skyBlue = DistortionWaveColor(hex: 0x3DAEFF)
    static let cyan = DistortionWaveColor(hex: 0x00EEFF)
    static let strength = 0.7
    static let rimStrength = 0.6
    static let rimUnevenness = 0.5
    static let hairlineOpacity = 0.7
    static let travel = 1.4
    static let linger = 0.6
    static let rimFade = 4.0
    static let returnSpeed = 3.5
    static let contentDelay: Duration = .milliseconds(600)
    static let reducedContentDelay: Duration = .milliseconds(300)
    // Lighthouse's own fade out, after which the cover hands the close to the app.
    static let contentFade: Duration = .milliseconds(300)
}
