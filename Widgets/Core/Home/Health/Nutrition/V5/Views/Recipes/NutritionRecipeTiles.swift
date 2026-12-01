//
//  NutritionRecipeTiles.swift
//  Widgets
//

import SwiftUI

struct NutritionRecipeImage: View {
    let recipe: NutritionRecipeIdea
    var height: CGFloat
    var cornerRadius: CGFloat = .squareCornerRadius
    var symbolSize: FontSizes = .standout2

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [recipe.tint.opacity(.semiLowOpacity), recipe.tint.opacity(.finalBossLowOpacity)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Image(systemName: recipe.systemImage)
                .font(.standardSFPro(size: symbolSize, weight: .regular))
                .foregroundStyle(recipe.tint)
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}
