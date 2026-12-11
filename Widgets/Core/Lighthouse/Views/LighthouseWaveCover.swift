//
//  LighthouseWaveCover.swift
//  Bright
//
//  Created by Dom Montalto on 11/11/2026.
//

import SwiftUI

struct LighthouseWaveCover<Content: View>: View {
    let source: CGRect
    let onClosed: () -> Void
    @ViewBuilder let content: (_ close: @escaping () -> Void) -> Content

    @State private var isRevealed = false
    @State private var isContentShown = false
    @State private var hasClosed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            wave(Self.sweepStyle, revealed: .defaultBackground)

            content(close)
                .opacity(isContentShown ? .opaque : .zero)
                .allowsHitTesting(isContentShown)

            wave(Self.glowStyle, revealed: .clear, onFinish: finished)
        }
        .task {
            isRevealed = true
            try? await Task.sleep(for: reduceMotion ? LighthouseWaveCoverConstants.reducedContentDelay : LighthouseWaveCoverConstants.contentDelay)
            withAnimation(.brightEaseInOut) { isContentShown = true }
        }
    }

    private func close() {
        withAnimation(.brightEaseInOut) { isContentShown = false }
        isRevealed = false
        Task {
            try? await Task.sleep(for: LighthouseWaveCoverConstants.closeHandoff)
            finishClosing()
        }
    }

    private func finished() {
        if !isRevealed {
            finishClosing()
        }
    }

    private func finishClosing() {
        guard !hasClosed else { return }
        hasClosed = true
        onClosed()
    }

    private func wave(_ style: DistortionWaveStyle, revealed: Color, onFinish: (() -> Void)? = nil) -> some View {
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

    private static var sweepStyle: DistortionWaveStyle {
        var style = timing
        style.strength = .zero
        style.rimStrength = .zero
        style.hairlineOpacity = .zero
        style.particleCount = 0
        return style
    }

    private static var glowStyle: DistortionWaveStyle {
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
    static let closeHandoff: Duration = .milliseconds(650)
}
