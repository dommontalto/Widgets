//
//  NutritionTargetRingV5.swift
//  Widgets
//

import SwiftUI

struct NutritionTargetRingV5: View {
    let title: String
    let value: Double
    let target: Double
    let color: Color
    var status: Color?
    var format: (Double) -> String = { $0.formatted(.number.precision(.fractionLength(0))) }

    private var progress: Double {
        guard target > 0 else { return 0 }
        return max(value / target, 0)
    }

    var body: some View {
        VStack(spacing: .spacing1x) {
            HStack(alignment: .firstTextBaseline, spacing: .spacing0x) {
                BrightText(format(value), size: .heading, color: status ?? .textColor)
                    .monospacedDigit()
                    .contentTransition(.numericText(value: value))

                BrightText("/\(format(target))", size: .body3, color: .lightTextColor)
                    .monospacedDigit()
            }
            .lineLimit(1)

            BrightRingV5(progress: progress, color: color, size: .small, overColor: status)
                .padding(.vertical, .spacing05x)

            BrightText(title, size: .body3, color: .semiLightTextColor)
                .lineLimit(1)
        }
        .animation(.brightEaseInOut, value: value)
    }
}

#Preview {
    HStack(spacing: .spacing4x) {
        NutritionTargetRingV5(title: "Carbs", value: 75, target: 200, color: .defaultCyan, status: .defaultOrange)
        NutritionTargetRingV5(title: "Fats", value: 27, target: 46, color: .defaultYellow)
        NutritionTargetRingV5(title: "Protein", value: 102, target: 140, color: .defaultPink, status: .defaultGreen)
    }
    .padding(.spacing3x)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.defaultBackground)
}
