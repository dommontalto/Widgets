//
//  NutritionSeries.swift
//  Widgets
//
//  Created by Dom Montalto on 18/11/2026.
//

import SwiftUI

enum NutritionSection: String, BrightReorderableSection {
    case macros
    case vitamins
    case minerals
    case synthetics

    var title: String {
        switch self {
        case .macros: "Macros"
        case .vitamins: "Vitamins"
        case .minerals: "Minerals"
        case .synthetics: "Synthetics"
        }
    }

    var systemImage: String {
        switch self {
        case .macros: "chart.pie.fill"
        case .vitamins: "sparkle"
        case .minerals: "atom"
        case .synthetics: "pill.fill"
        }
    }

    var series: [NutritionSeries] {
        let metrics = NutritionMetric.all.filter { $0.section == self }.map(\.series)
        return self == .macros ? [.intake, .macros] + metrics : metrics
    }
}

enum NutritionSummarySection: String, BrightReorderableSection {
    case today
    case comparison
    case macros
    case patterns
    case micros
    case meals
    case recipes
}

enum NutritionPattern: Hashable {
    case meals
    case coffee
    case drinks
}

struct NutritionMetric: Identifiable, Hashable {
    let id: String
    let title: String
    let systemImage: String
    let tint: Color
    let unit: String
    let daily: Double
    let section: NutritionSection
    var decimals = 0
    var pattern = NutritionPattern.meals

    var series: NutritionSeries { .metric(id) }

    var appearance: BrightWidgetAppearanceV5 {
        BrightWidgetAppearanceV5(title: title, systemImage: systemImage, tint: tint, unit: unit, decimals: decimals)
    }

    static let all: [NutritionMetric] = [
        .init(id: "carbs", title: "Carbs", systemImage: "chart.pie.fill", tint: .defaultCyan, unit: "g", daily: 240, section: .macros),
        .init(id: "fats", title: "Fats", systemImage: "chart.pie.fill", tint: .defaultYellow, unit: "g", daily: 65, section: .macros),
        .init(id: "protein", title: "Protein", systemImage: "chart.pie.fill", tint: .defaultPink, unit: "g", daily: 150, section: .macros),

        vitamin("vitaminA", "Vitamin A (Retinol)", unit: "µg", daily: 900),
        vitamin("vitaminB1", "Vitamin B1 (Thiamin)", unit: "mg", daily: 1.2, decimals: 1),
        vitamin("vitaminB2", "Vitamin B2 (Riboflavin)", unit: "mg", daily: 1.3, decimals: 1),
        vitamin("vitaminB3", "Vitamin B3 (Niacin)", unit: "mg", daily: 16),
        vitamin("vitaminB5", "Vitamin B5 (Pantothenic Acid)", unit: "mg", daily: 5, decimals: 1),
        vitamin("vitaminB6", "Vitamin B6", unit: "mg", daily: 1.3, decimals: 1),
        vitamin("vitaminB7", "Vitamin B7 (Biotin)", unit: "µg", daily: 30),
        vitamin("vitaminB9", "Vitamin B9 (Folate)", unit: "µg", daily: 400),
        vitamin("vitaminB12", "Vitamin B12", unit: "µg", daily: 2.4, decimals: 1),
        vitamin("vitaminC", "Vitamin C", unit: "mg", daily: 90),
        vitamin("vitaminD", "Vitamin D", unit: "µg", daily: 15),
        vitamin("vitaminE", "Vitamin E", unit: "mg", daily: 15),
        vitamin("vitaminK", "Vitamin K", unit: "µg", daily: 120),

        mineral("calcium", "Calcium", unit: "mg", daily: 1_000),
        mineral("iron", "Iron", unit: "mg", daily: 8, decimals: 1),
        mineral("magnesium", "Magnesium", unit: "mg", daily: 400),
        mineral("phosphorus", "Phosphorus", unit: "mg", daily: 700),
        mineral("potassium", "Potassium", unit: "mg", daily: 3_400),
        mineral("sodium", "Sodium", unit: "mg", daily: 2_300),
        mineral("zinc", "Zinc", unit: "mg", daily: 11, decimals: 1),
        mineral("copper", "Copper", unit: "mg", daily: 0.9, decimals: 2),
        mineral("manganese", "Manganese", unit: "mg", daily: 2.3, decimals: 1),
        mineral("selenium", "Selenium", unit: "µg", daily: 55),
        mineral("iodine", "Iodine", unit: "µg", daily: 150),
        mineral("chromium", "Chromium", unit: "µg", daily: 35),
        mineral("molybdenum", "Molybdenum", unit: "µg", daily: 45),

        .init(id: "caffeine", title: "Caffeine", systemImage: "cup.and.saucer.fill", tint: .defaultOrange, unit: "mg", daily: 260, section: .synthetics, pattern: .coffee),
        .init(id: "alcohol", title: "Alcohol", systemImage: "wineglass.fill", tint: .defaultRed, unit: "g", daily: 14, section: .synthetics, pattern: .drinks),
    ]

    private static func vitamin(_ id: String, _ title: String, unit: String, daily: Double, decimals: Int = 0) -> NutritionMetric {
        .init(id: id, title: title, systemImage: "sparkle", tint: .defaultPurple, unit: unit, daily: daily, section: .vitamins, decimals: decimals)
    }

    private static func mineral(_ id: String, _ title: String, unit: String, daily: Double, decimals: Int = 0) -> NutritionMetric {
        .init(id: id, title: title, systemImage: "atom", tint: .defaultBlue, unit: unit, daily: daily, section: .minerals, decimals: decimals)
    }
}

enum NutritionSeries: Hashable, Identifiable {
    case intake
    case macros
    case metric(String)

    static let comparison: [NutritionSeries] = [.intake, .metric("carbs"), .metric("fats"), .metric("protein")]

    static let intakeAppearance = BrightWidgetAppearanceV5(title: "Intake view", systemImage: "arrow.right", tint: .defaultGreen, unit: "Cal")

    static let macroAppearance = BrightWidgetAppearanceV5(
        title: "Macro view",
        systemImage: "chart.pie.fill",
        tint: .defaultYellow,
        unit: "Cal",
        iconImage: ImageNames.macroViewIconV5
    )

    var id: String {
        switch self {
        case .intake: "intake"
        case .macros: "macros"
        case let .metric(id): id
        }
    }

    var metric: NutritionMetric? {
        guard case let .metric(id) = self else { return nil }
        return NutritionMetric.all.first { $0.id == id }
    }

    var appearance: BrightWidgetAppearanceV5 {
        switch self {
        case .intake: Self.intakeAppearance
        case .macros: Self.macroAppearance
        case .metric: metric?.appearance ?? Self.intakeAppearance
        }
    }

    var comparisonAppearance: BrightWidgetAppearanceV5 {
        guard self == .intake else { return appearance }
        let intake = Self.intakeAppearance
        return BrightWidgetAppearanceV5(title: "Intake", systemImage: intake.systemImage, tint: intake.tint, unit: intake.unit)
    }

    var unit: String { appearance.unit ?? "" }
}

struct NutritionMacroShare: Hashable {
    let carbs: Double
    let fats: Double
    let protein: Double
}
