//
//  Animation+Extensions.swift
//  Widgets
//
//  Created by Dom Montalto on 7/7/2026.
//

import SwiftUI

extension Animation {
    static let brightJigglePhase: Animation = .easeInOut(duration: 0.2)
    static let brightSnappy: Animation = .snappy(duration: 0.2)
    static let brightQuick: Animation = .easeOut(duration: 0.15)
    static let brightEaseInOut: Animation = .easeInOut(duration: 0.3)
    static let brightBouncy: Animation = .bouncy(duration: 0.3)
    // A quick spring that overshoots a little and settles, for things that should
    // pour in like liquid.
    static let brightLiquid: Animation = .spring(duration: 0.35, bounce: 0.25)
    // Eases in, then overshoots and settles back, so a reveal lands with a bounce.
    static let brightReveal: Animation = .timingCurve(0.65, 0, 0.35, 1.5, duration: 0.8)
    // A line drawing across: an even pace that eases into its end, given longer than a
    // reveal since it travels the whole width.
    static let brightDraw: Animation = .timingCurve(0.33, 0.33, 0.4, 1, duration: 1.3)
    static let brightSpring: Animation = .spring(response: 0.3, dampingFraction: 1.0, blendDuration: 1.0)
    static let brightRepeatForever: Animation = .linear(duration: 2.0).repeatForever(autoreverses: false)
    static let brightChartReveal: Animation = .easeInOut(duration: 0.5)
    static let brightSendFlight: Animation = .interpolatingSpring(duration: 0.2, bounce: 0, initialVelocity: 0)

    // A Health widget arriving: the grid's entrance, and a chart landing in a Lighthouse reply.
    static let brightWidgetEntrance: Animation = .spring(response: 0.5, dampingFraction: 0.82)

    static func brightStaggered(_ delay: Double) -> Animation {
        .easeInOut(duration: 0.3).delay(delay)
    }
}
