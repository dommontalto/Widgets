//
//  NutritionStoryData.swift
//  Widgets
//

import SwiftUI

enum NutritionStoryScope: String, CaseIterable, Identifiable {
    case today
    case week

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: "Today"
        case .week: "This week"
        }
    }

    var closing: String {
        switch self {
        case .today: "That's your day"
        case .week: "That's your week"
        }
    }
}

enum NutritionStoryCard: Int, CaseIterable, Identifiable {
    case intake
    case balance
    case macros
    case micros
    case meals
    case finale

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .intake: "Intake"
        case .balance: "Energy balance"
        case .macros: "Macro split"
        case .micros: "Micros"
        case .meals: "Meals"
        case .finale: "Nutrition"
        }
    }

    var systemImage: String {
        switch self {
        case .intake: "fork.knife"
        case .balance: "flame.fill"
        case .macros: "chart.pie.fill"
        case .micros: "atom"
        case .meals: "carrot.fill"
        case .finale: "sparkles"
        }
    }
}

struct NutritionStoryData {
    struct Macro: Identifiable {
        let id: String
        let title: String
        let grams: Double
        let target: Double
        let energy: Double
        let color: Color

        var progress: Double { target > 0 ? grams / target : 0 }
    }

    struct Micro: Identifiable {
        let id: String
        let title: String
        let unit: String
        let value: Double
        let target: Double
        let color: Color

        var progress: Double { target > 0 ? value / target : 0 }
    }

    let scope: NutritionStoryScope
    let dayCount: Int
    let intake: Double
    let target: Double
    let burned: Double?
    let macros: [Macro]
    let micros: [Micro]
    let mealCount: Int
    let biggestMeal: String
    let biggestMealCalories: Double
    let firstMeal: Date?
    let lastMeal: Date?

    var cards: [NutritionStoryCard] {
        NutritionStoryCard.allCases.filter { card in
            switch card {
            case .intake, .finale: true
            case .balance: burned != nil
            case .macros: !macros.isEmpty
            case .micros: !micros.isEmpty
            case .meals: mealCount > 0
            }
        }
    }

    var balance: Double { intake - (burned ?? 0) }

    var isSurplus: Bool { balance >= 0 }

    var intakeShare: Double { target > 0 ? intake / target : 0 }

    var topMacro: Macro? { macros.max { $0.energy < $1.energy } }

    var topMacroShare: Double {
        let total = macros.reduce(0) { $0 + $1.energy }
        guard let topMacro, total > 0 else { return 0 }
        return topMacro.energy / total
    }

    var microCoverage: Double {
        guard !micros.isEmpty else { return 0 }
        return micros.reduce(0) { $0 + min($1.progress, 1) } / Double(micros.count)
    }

    var eatingWindow: String? {
        guard let firstMeal, let lastMeal else { return nil }
        return Date.brightTimeRange(from: firstMeal, to: lastMeal)
    }

    var firstMealHour: Double? { firstMeal.map(Self.hour) }

    var lastMealHour: Double? { lastMeal.map(Self.hour) }

    private static func hour(of date: Date) -> Double {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        return Double(parts.hour ?? 0) + Double(parts.minute ?? 0) / Constants.minutesInHour
    }

    private enum Constants {
        static let minutesInHour = 60.0
    }
}
