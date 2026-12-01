//
//  NutritionRecipeIdea.swift
//  Widgets
//

import SwiftUI

struct NutritionRecipeIdea: Identifiable, Hashable {
    let id: String
    let name: String
    let systemImage: String
    let tint: Color
    let energy: Double

    var energyTitle: String {
        energy.formatted(.number.precision(.fractionLength(0)))
    }
}
