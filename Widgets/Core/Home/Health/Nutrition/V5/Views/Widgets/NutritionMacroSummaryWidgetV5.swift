//
//  NutritionMacroSummaryWidgetV5.swift
//  Widgets
//

import SwiftUI

struct NutritionMacroSummaryWidgetV5: View {
    struct Macro: Identifiable {
        let id: String
        let title: String
        let value: Double
        let target: Double
        let color: Color
        var status: Color?
    }

    let subtitle: String
    let macros: [Macro]

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing3x) {
            VStack(alignment: .leading, spacing: .spacing05x) {
                BrightText("Macro Totals", size: .body1)

                BrightText(subtitle, size: .body3, color: .lightTextColor)
            }
            .lineLimit(1)

            rings

            BrightDividerV5()

            BrightText("Split", size: .body1)

            split
        }
        .padding(.spacing3x)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .modifier(BrightCardModifierV5(color: .defaultCards))
    }

    private var rings: some View {
        HStack(spacing: .spacing0x) {
            ForEach(Array(macros.enumerated()), id: \.element.id) { index, macro in
                NutritionTargetRingV5(title: macro.title, value: macro.value, target: macro.target, color: macro.color, status: macro.status)
                    .fixedSize()

                if index < macros.count - 1 {
                    Rectangle()
                        .fill(Color.textColor.opacity(.minimalOpacity))
                        .frame(width: Constants.linkLength, height: Constants.linkWidth)
                        .padding(.horizontal, .spacing1x)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var total: Double { macros.reduce(0) { $0 + max($1.value, 0) } }

    private func share(_ macro: Macro) -> Double {
        total > 0 ? max(macro.value, 0) / total : 1 / Double(max(macros.count, 1))
    }

    private var split: some View {
        VStack(spacing: .spacing2x) {
            BrightBarV5(.split(opacity: .lowOpacity, dividers: true), shares: macros.map { (share($0), $0.color) })

            GeometryReader { geometry in
                HStack(spacing: .spacing0x) {
                    ForEach(macros) { macro in
                        HStack(alignment: .firstTextBaseline, spacing: .spacing05x) {
                            BrightText(share(macro).formatted(.number.scale(100).precision(.fractionLength(0))), size: .standout3)
                                .monospacedDigit()
                                .contentTransition(.numericText())

                            BrightText("%", size: .body3, color: .lightTextColor)
                        }
                        .lineLimit(1)
                        .fixedSize()
                        .frame(width: geometry.size.width * share(macro))
                    }
                }
            }
            .frame(height: Constants.labelHeight)
        }
        .animation(.brightEaseInOut, value: total)
    }

    private enum Constants {
        static let labelHeight: CGFloat = .spacing4x
        static let linkWidth: CGFloat = 1
        static let linkLength: CGFloat = .spacing5x
    }
}

#Preview {
    NutritionMacroSummaryWidgetV5(
        subtitle: "12 AM – Now",
        macros: [
            .init(id: "carbs", title: "Carbs", value: 75, target: 222, color: .defaultCyan, status: .defaultOrange),
            .init(id: "fats", title: "Fats", value: 27, target: 74, color: .defaultYellow),
            .init(id: "protein", title: "Protein", value: 102, target: 167, color: .defaultPink, status: .defaultGreen),
        ]
    )
    .padding(.spacing3x)
    .frame(maxHeight: .infinity)
    .background(Color.defaultBackground)
}
