//
//  NutritionMealLogsSheet.swift
//  Widgets
//

import SwiftUI

struct NutritionMealLogsSheet: View {
    var body: some View {
        BrightPageSheetViewV5(title: "Meal logs", horizontalPadding: .spacing0x) {
            ScrollView {
                NutritionMealLogsWidgetV5(
                    title: "Today",
                    subtitle: "\(NutritionDemo.todayIntake.formatted(.number.precision(.fractionLength(0)))) Cal",
                    meals: NutritionDemo.mealLogs,
                    cardColor: .defaultSheetModalCards
                )
                .padding(.horizontal, .spacing3x)
                .padding(.bottom, .viewPaddingBottom)
            }
        }
    }
}

#Preview {
    Color.defaultBackground
        .sheet(isPresented: .constant(true)) {
            NutritionMealLogsSheet()
        }
}
