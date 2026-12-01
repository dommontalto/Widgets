//
//  NutritionMealLogsWidgetV5.swift
//  Widgets
//

import SwiftUI

struct NutritionMealLogsWidgetV5: View {
    struct Meal: Identifiable {
        let id: String
        let title: String
        let meal: String
        let time: Date
        let calories: Double
    }

    let title: String
    let subtitle: String
    let meals: [Meal]
    var cardColor: Color = .defaultCards
    var onExpand: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing3x) {
            HStack(alignment: .top, spacing: .spacing2x) {
                VStack(alignment: .leading, spacing: .spacing05x) {
                    BrightText(title, size: .body1)

                    BrightText(subtitle, size: .body3, color: .lightTextColor)
                }
                .lineLimit(1)

                if let onExpand {
                    Spacer(minLength: .spacing0x)

                    BrightRoundButton(systemImage: "arrow.up.left.and.arrow.down.right", size: .medium, onTapCallback: onExpand)
                }
            }

            VStack(spacing: .spacing2x) {
                ForEach(Array(meals.enumerated()), id: \.element.id) { index, meal in
                    row(meal)

                    if index < meals.count - 1 {
                        BrightDividerV5()
                    }
                }
            }
        }
        .padding(.spacing3x)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .modifier(BrightCardModifierV5(color: cardColor))
    }

    private func row(_ meal: Meal) -> some View {
        HStack(alignment: .lastTextBaseline, spacing: .spacing2x) {
            VStack(alignment: .leading, spacing: .spacing05x) {
                BrightText(meal.title, size: .body2, color: .semiLightTextColor)

                HStack(spacing: .spacing05x) {
                    BrightText(meal.meal, size: .body3, color: .defaultCyan)

                    BrightText(meal.time.formatted(.brightTime), size: .body3, color: .defaultCyan.opacity(.lowOpacity))
                }
            }
            .lineLimit(1)

            Spacer(minLength: .spacing0x)

            HStack(alignment: .firstTextBaseline, spacing: .spacing05x) {
                BrightText(meal.calories.formatted(.number.precision(.fractionLength(0))), size: .standout3)
                    .monospacedDigit()

                BrightText("Cal", size: .body3, color: .lightTextColor)
            }
        }
    }
}

#Preview {
    NutritionMealLogsWidgetV5(title: "Today", subtitle: "12 AM – Now", meals: [
        .init(id: "oats", title: "Overnight Oats", meal: "Breakfast", time: .now, calories: 357),
        .init(id: "flat-white", title: "Flat White", meal: "Snack", time: .now, calories: 120),
    ]) {}
        .padding(.spacing3x)
        .frame(maxHeight: .infinity)
        .background(Color.defaultBackground)
}
