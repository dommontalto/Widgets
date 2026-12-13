//
//  LighthouseModelSheen.swift
//  Bright
//

import SwiftUI

// A still glow on a model's orb: a tinted sheen across it, a bright rim and a soft halo. Drawn once,
// not animated, so it costs nothing while the chat around it scrolls.
struct LighthouseModelSheen: ViewModifier {
    let tint: Color

    func body(content: Content) -> some View {
        content
            .overlay {
                AngularGradient(
                    colors: [.clear, tint, .white.opacity(Constants.highlight), tint, .clear, .clear],
                    center: .center,
                    angle: Constants.angle
                )
                .blendMode(.overlay)
                .opacity(Constants.sheenOpacity)
                .clipShape(Circle())
                .allowsHitTesting(false)
            }
            .overlay {
                Circle()
                    .strokeBorder(
                        AngularGradient(colors: [tint, .white, tint, tint.opacity(Constants.ringFloor), tint], center: .center, angle: Constants.angle),
                        lineWidth: Constants.ringWidth
                    )
                    .opacity(Constants.ringOpacity)
                    .allowsHitTesting(false)
            }
            .shadow(color: tint.opacity(Constants.glowOpacity), radius: Constants.glowRadius)
    }

    private enum Constants {
        static let angle = Angle.degrees(-45)
        static let highlight = 0.5
        static let sheenOpacity = 0.35
        static let ringWidth: CGFloat = 1
        static let ringOpacity = 0.6
        static let ringFloor = 0.1
        static let glowOpacity = 0.25
        static let glowRadius: CGFloat = 6
    }
}

extension View {
    func lighthouseModelSheen(_ tint: Color) -> some View {
        modifier(LighthouseModelSheen(tint: tint))
    }
}
