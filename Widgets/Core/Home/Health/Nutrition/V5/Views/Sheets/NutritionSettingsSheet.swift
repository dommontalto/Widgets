//
//  NutritionSettingsSheet.swift
//  Widgets
//

import SwiftUI

struct NutritionSettingsSheet: View {
    var body: some View {
        BrightPageSheetViewV5(title: "Nutrition settings", horizontalPadding: .spacing0x) {
            ScrollView {
                VStack(alignment: .leading, spacing: .spacing3x) {
                    BrightText("Targets", size: .body1)
                        .padding(.leading, .spacing2x)

                    VStack(spacing: .spacing2x) {
                        ForEach(Array(Constants.rows.enumerated()), id: \.element.id) { index, row in
                            self.row(row)

                            if index < Constants.rows.count - 1 {
                                BrightDividerV5()
                            }
                        }
                    }
                    .padding(.spacing3x)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .modifier(BrightCardModifierV5(color: .defaultSheetModalCards))
                }
                .padding(.horizontal, .spacing3x)
                .padding(.bottom, .viewPaddingBottom)
            }
        }
    }

    private func row(_ row: Row) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: .spacing2x) {
            BrightText(row.title, size: .body1, color: .semiLightTextColor)

            Spacer(minLength: .spacing0x)

            HStack(alignment: .firstTextBaseline, spacing: .spacing05x) {
                BrightText(row.value.formatted(.number.precision(.fractionLength(0))), size: .heading)

                BrightText(row.unit, size: .body3, color: .lightTextColor)
            }
        }
        .lineLimit(1)
    }

    private struct Row: Identifiable {
        let title: String
        let value: Double
        let unit: String

        var id: String { title }
    }

    private enum Constants {
        static let rows = [
            Row(title: "Intake", value: NutritionDemo.intakeTarget, unit: "Cal"),
            Row(title: "Carbs", value: NutritionDemo.carbsTarget, unit: "g"),
            Row(title: "Fats", value: NutritionDemo.fatsTarget, unit: "g"),
            Row(title: "Protein", value: NutritionDemo.proteinTarget, unit: "g"),
        ]
    }
}

#Preview {
    Color.defaultBackground
        .sheet(isPresented: .constant(true)) {
            NutritionSettingsSheet()
        }
}
