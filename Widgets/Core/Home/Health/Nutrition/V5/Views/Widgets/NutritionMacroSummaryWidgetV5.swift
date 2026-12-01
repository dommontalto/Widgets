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

    struct Contributor: Identifiable {
        let id: String
        let tile: String
        let macro: String
        let food: String
        let time: Date
        let grams: Double
    }

    let subtitle: String
    let macros: [Macro]
    let contributors: [Contributor]

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing3x) {
            VStack(alignment: .leading, spacing: .spacing05x) {
                BrightText("Today’s split", size: .body1)

                BrightText(subtitle, size: .body3, color: .lightTextColor)
            }
            .lineLimit(1)

            rings

            if !contributors.isEmpty {
                BrightDividerV5()

                BrightText("Top contributors", size: .body1)

                VStack(spacing: .spacing2x) {
                    ForEach(Array(contributors.enumerated()), id: \.element.id) { index, contributor in
                        row(contributor)

                        if index < contributors.count - 1 {
                            BrightDividerV5()
                        }
                    }
                }
            }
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

    private func row(_ contributor: Contributor) -> some View {
        HStack(alignment: .lastTextBaseline, spacing: .spacing2x) {
            VStack(alignment: .leading, spacing: .spacing105x) {
                HStack(spacing: .spacing1x) {
                    Image(contributor.tile)
                        .resizable()
                        .frame(width: Constants.tileSize, height: Constants.tileSize)

                    BrightText(contributor.macro, size: .body2, color: .semiLightTextColor)
                }

                VStack(alignment: .leading, spacing: .spacing025x) {
                    BrightText(contributor.food, size: .body3, color: .semiLightTextColor)

                    BrightText(contributor.time.formatted(.brightTime), size: .body3, color: .semiLightTextColor)
                }
            }
            .lineLimit(1)

            Spacer(minLength: .spacing0x)

            HStack(alignment: .firstTextBaseline, spacing: .spacing05x) {
                BrightText(contributor.grams.formatted(.number.precision(.fractionLength(0))), size: .standout1)
                    .monospacedDigit()

                BrightText("g", size: .body3, color: .lightTextColor)
            }
        }
    }

    private enum Constants {
        static let tileSize: CGFloat = 28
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
        ],
        contributors: [
            .init(id: "carb", tile: ImageNames.carbsTileV5, macro: "Carb", food: "Bahn Mi", time: .now, grams: 46),
            .init(id: "fat", tile: ImageNames.fatsTileV5, macro: "Fat", food: "Avocado Toast", time: .now, grams: 18),
        ]
    )
    .padding(.spacing3x)
    .frame(maxHeight: .infinity)
    .background(Color.defaultBackground)
}
