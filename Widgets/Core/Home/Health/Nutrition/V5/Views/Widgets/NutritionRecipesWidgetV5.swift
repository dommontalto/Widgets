//
//  NutritionRecipesWidgetV5.swift
//  Widgets
//
//  Created by Dom Montalto on 25/11/2026.
//

import SwiftUI

struct NutritionRecipesWidgetV5: View {
    let recipes: [NutritionRecipeIdea]
    var cardColor: Color = .defaultCards
    let onRecipeTapped: (NutritionRecipeIdea) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing3x) {
            VStack(alignment: .leading, spacing: .spacing05x) {
                BrightText("Recommended today", size: .body1)

                BrightText("Picked to fit your macros", size: .body3, color: .lightTextColor)
            }
            .lineLimit(1)

            HStack(alignment: .top, spacing: .spacing105x) {
                ForEach(recipes) { recipe in
                    tile(recipe)
                }
            }
        }
        .padding(.spacing3x)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .modifier(BrightCardModifierV5(color: cardColor))
    }

    private func tile(_ recipe: NutritionRecipeIdea) -> some View {
        Button {
            onRecipeTapped(recipe)
        } label: {
            VStack(alignment: .leading, spacing: .spacing1x) {
                NutritionRecipeImage(recipe: recipe, height: Constants.imageHeight, symbolSize: .standout3)

                BrightText(recipe.name, size: .body3, color: .semiLightTextColor)
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)

                HStack(alignment: .firstTextBaseline, spacing: .spacing05x) {
                    BrightText(recipe.energyTitle, size: .body1)
                        .monospacedDigit()

                    BrightText("Cal", size: .body5, color: .lightTextColor)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private enum Constants {
        static let imageHeight: CGFloat = 84
    }
}

#Preview {
    NutritionRecipesWidgetV5(recipes: NutritionDemo.recipes, onRecipeTapped: { _ in })
        .padding(.spacing3x)
        .frame(maxHeight: .infinity)
        .background(Color.defaultBackground)
}
