//
//  BrightTideLightV5.swift
//  Widgets
//
//  Created by Dom Montalto on 23/11/2026.
//

import SwiftUI

// A tide of light rising off the bottom of the screen with a plume reaching up to `focus`,
// and a beam climbing the screen's rim, then lapping it as a comet. Every input is a plain
// value, so the caller drives the whole thing from a clock.
struct BrightTideLightV5: View {
    var time: Double
    // How far up the screen the tide reaches, as a fraction of its height.
    var rise: Double
    // How strongly the plume pulls up towards `focus`, 0 to 1.
    var pull: Double
    var focus: UnitPoint = .center
    // How far the rim beam has climbed, from the bottom centre (0) to the top centre (1).
    var climb: Double
    // The bright front on the climbing beam, 0 to 1.
    var head: Double
    // The comet lapping the rim, 0 to 1.
    var comet: Double

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            ZStack {
                Color.defaultBackground
                Rectangle()
                    .colorEffect(glow(in: size))
                Rectangle()
                    .colorEffect(border(in: size))
                    // Adding light only reads on a dark page; over a light one it would wash out to white.
                    .blendMode(colorScheme == .dark ? .plusLighter : .normal)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private func glow(in size: CGSize) -> Shader {
        ShaderLibrary.brightTideGlow(
            .float2(size),
            .float(time),
            .float(time * Constants.flowSpeed * (1 + Constants.flowPull * pull)),
            .float(rise),
            .float2(CGPoint(x: size.width * focus.x, y: size.height * focus.y)),
            .float(pull),
            .float(0),
            .float(size.width / 2),
            .float(Constants.glow),
            .float(Constants.pools),
            .float(Constants.motes),
            .float(0),
            .color(.defaultBlack),
            .color(.defaultDeepBlueSecond),
            .color(.defaultWaveBlue),
            .color(.defaultCyan),
            .color(.defaultBrightViolet),
            .color(.defaultRemBlue)
        )
    }

    private func border(in size: CGSize) -> Shader {
        ShaderLibrary.brightTideBorder(
            .float2(size),
            .float(time),
            .float(CGFloat.screenCornerRadius),
            .float(climb),
            .float(Constants.borderWidth),
            .float(Constants.border),
            .float(head),
            .float(Constants.border * comet),
            .float(Constants.cometSpeed),
            .color(.defaultCyan),
            .color(.defaultCyan),
            .color(.defaultSkyBlue),
            .color(.defaultWhite)
        )
    }

    private enum Constants {
        static let flowSpeed: Double = 1
        static let flowPull: Double = 1.2
        static let glow: Double = 1
        static let pools: Double = 1
        static let motes: Double = 1
        static let borderWidth: Double = 18
        static let border: Double = 1
        // Laps per second, bottom to top.
        static let cometSpeed: Double = 0.7
    }
}
