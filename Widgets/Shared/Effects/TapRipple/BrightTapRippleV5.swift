//
//  BrightTapRippleV5.swift
//  Bright
//
//  Created by Dom Montalto on 10/12/2026.
//

import SwiftUI

struct BrightTapRippleV5: ViewModifier {
    var origin: CGPoint
    var trigger: Int
    var amplitude: Double = 12
    var speed: Double = 400

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if reduceMotion {
            content
        } else {
            content.keyframeAnimator(initialValue: 0, trigger: trigger) { view, elapsed in
                view.visualEffect { effect, _ in
                    effect.layerEffect(
                        ShaderLibrary.brightTapRipple(
                            .float2(origin),
                            .float(elapsed),
                            .float(amplitude),
                            .float(BrightTapRippleConstants.frequency),
                            .float(BrightTapRippleConstants.decay),
                            .float(speed)
                        ),
                        maxSampleOffset: CGSize(width: amplitude, height: amplitude),
                        isEnabled: elapsed > 0 && elapsed < BrightTapRippleConstants.duration
                    )
                }
            } keyframes: { _ in
                MoveKeyframe(0)
                LinearKeyframe(BrightTapRippleConstants.duration, duration: BrightTapRippleConstants.duration)
            }
        }
    }
}

private enum BrightTapRippleConstants {
    static let frequency: Double = 15
    static let decay: Double = 6
    static let duration: Double = 1.6
}

extension View {
    func brightTapRippleV5(origin: CGPoint, trigger: Int, amplitude: Double = 12, speed: Double = 400) -> some View {
        modifier(BrightTapRippleV5(origin: origin, trigger: trigger, amplitude: amplitude, speed: speed))
    }
}

#Preview {
    @Previewable @State var origin = CGPoint.zero
    @Previewable @State var taps = 0

    BrightSolvingGalaxyV5(size: 200)
        .brightTapRippleV5(origin: origin, trigger: taps)
        .onTapGesture { location in
            origin = location
            taps += 1
        }
}
