//
//  AppOnboardingModels.swift
//  Widgets
//

import SwiftUI

enum AppOnboardingStages: Int, CaseIterable {
    case enableDataSources = 1
    case manageDataSources = 2
    case unitPreference = 3
    case basicInfo = 4
    case activity = 5
    case intake = 6
    case usage = 7
    case macroSplit = 8
    case notifications = 9
    case referrals = 10
    case subscription = 11

    var primaryButtonTitle: String {
        switch self {
        case .enableDataSources: "Continue"
        case .manageDataSources: "Select data sources"
        case .unitPreference, .basicInfo, .activity, .intake, .usage, .macroSplit, .notifications: "Confirm"
        case .subscription: "START YOUR 3-DAY FREE TRIAL"
        case .referrals: "YES"
        }
    }

    var secondaryButtonTitle: String {
        switch self {
        case .manageDataSources, .usage: "SKIP"
        case .referrals: "NOT NOW"
        default: ""
        }
    }
}

enum MeasurementUnit: Int, CaseIterable {
    case metric = 0
    case imperial = 1

    var displayTitle: String {
        switch self {
        case .metric: "Metric"
        case .imperial: "Imperial"
        }
    }

    var thumbImage: String {
        switch self {
        case .metric: ImageNames.metricIconV4
        case .imperial: ImageNames.imperialIconV4
        }
    }

    var weightUnit: String {
        switch self {
        case .metric: "kg"
        case .imperial: "lbs"
        }
    }

    var heightUnit: String {
        switch self {
        case .metric: "cm"
        case .imperial: "inch"
        }
    }
}

enum OnboardingEnergyUnit: CaseIterable {
    case kilojoules
    case calories

    var displayTitle: String {
        switch self {
        case .kilojoules: "kJ"
        case .calories: "Cal"
        }
    }
}

enum OnboardingSex {
    case male
    case female

    var displayTitle: String {
        switch self {
        case .male: "Male"
        case .female: "Female"
        }
    }
}

enum ActivityLevel: Int, CaseIterable {
    case sedentary = 1
    case light = 2
    case moderate = 3
    case heavy = 4
    case athlete = 5

    init(sliderValue: Int) {
        switch sliderValue {
        case ...3: self = .sedentary
        case 4...10: self = .light
        case 11...17: self = .moderate
        case 18...24: self = .heavy
        default: self = .athlete
        }
    }

    var displayString: String {
        switch self {
        case .sedentary: "Sedentary"
        case .light: "Light"
        case .moderate: "Moderate"
        case .heavy: "Heavy"
        case .athlete: "Athlete"
        }
    }

    var descriptionString: String {
        switch self {
        case .sedentary: "Desk job sitting down all day. Short walks daily."
        case .light: "Engaging in light recreational activities such as walking or jogging 2-3 times a week"
        case .moderate: "Activities such as running, light weight lifting or pilates sessions 2-3 times a week."
        case .heavy: "Moderate to intense workouts like running, swimming, team sports, long gym sessions (2-3hrs+ sessions) 3-4 times a week."
        case .athlete: "Elite athletes training everyday or twice a day for 3-5 days per week. Intense weight training 4-6 times a week (2-3hr+ sessions). Strenuous jobs with long hours. Running 4-6 times a week."
        }
    }

    var color: Color {
        switch self {
        case .sedentary: .defaultBlue
        case .light: .defaultGreen
        case .moderate: .defaultBrightPink
        case .heavy: .defaultOrange
        case .athlete: .defaultRed
        }
    }

    var icon: String {
        switch self {
        case .sedentary: ImageNames.activitySedetaryV4
        case .light: ImageNames.activityLightV4
        case .moderate: ImageNames.activityModerateV4
        case .heavy: ImageNames.activityHeavyV4
        case .athlete: ImageNames.activityAthleteV4
        }
    }

    var multiplier: Double {
        switch self {
        case .sedentary: 1.2
        case .light: 1.375
        case .moderate: 1.55
        case .heavy: 1.725
        case .athlete: 1.9
        }
    }
}

enum MacroStyle: CaseIterable {
    case carbs
    case fats
    case protein

    var displayTitle: String {
        switch self {
        case .carbs: "CARBS"
        case .fats: "FATS"
        case .protein: "PROTEIN"
        }
    }

    var color: Color {
        switch self {
        case .carbs: .defaultBrightViolet
        case .fats: .defaultPolyUnsaturatedYellow
        case .protein: .defaultBrightPink
        }
    }

    var caloriesPerGram: Double {
        switch self {
        case .carbs, .protein: 4
        case .fats: 9
        }
    }
}

enum ProgramsMacroStyle: CaseIterable, Identifiable {
    case balanced
    case lowCarb
    case lowFat
    case keto
    case highProtein
    case custom

    var id: Self { self }

    var displayTitle: String {
        switch self {
        case .balanced: "Balanced"
        case .lowCarb: "Low Carb"
        case .lowFat: "Low Fat"
        case .keto: "Keto"
        case .highProtein: "High Protein"
        case .custom: "Custom"
        }
    }

    var description: String {
        switch self {
        case .balanced: "Standard distribution of carbs, fats and protein"
        case .lowCarb: "Biased distribution towards fats and protein"
        case .lowFat: "Biased distribution towards carbs and protein"
        case .keto: "Biased distribution towards fat"
        case .highProtein: "Biased distribution towards high protein"
        case .custom: "Select your own macro distribution"
        }
    }

    var symbol: String {
        switch self {
        case .balanced: "circle.grid.3x3"
        case .lowCarb: "leaf"
        case .lowFat: "drop"
        case .keto: "flame"
        case .highProtein: "dumbbell"
        case .custom: "slider.horizontal.3"
        }
    }

    var index: Int { Self.allCases.firstIndex(of: self) ?? 0 }
}

struct OnboardingMacroSplit: Equatable {
    var carbs: Double
    var fats: Double
    var protein: Double

    func percentage(_ macro: MacroStyle) -> Double {
        switch macro {
        case .carbs: carbs
        case .fats: fats
        case .protein: protein
        }
    }

    func grams(_ macro: MacroStyle, intake: Double) -> Int {
        Int((intake * percentage(macro) / 100 / macro.caloriesPerGram).rounded())
    }

    var total: Double { carbs + fats + protein }
}

struct OnboardingUsageType: Identifiable {
    let id: String
    let title: String
    let description: String
    let icon: String
}

struct OnboardingDataPoint: Identifiable {
    let id: String
    let title: String
    var sources: [OnboardingDataSource]
    var selectedSourceID: String?
}

struct OnboardingDataSource: Identifiable {
    let id: String
    let name: String
    let device: String
    let lastSample: Date
    let systemImage: String
}

struct OnboardingSubscriptionPlan: Identifiable, Equatable {
    let id: String
    let title: String
    let price: String
    let monthlyPrice: String
    let savesPercentage: Bool
}

struct OnboardingIssue: Identifiable {
    enum Kind {
        case notNeeded
        case bug
        case copy
        case keep

        var title: String {
            switch self {
            case .notNeeded: "Not needed"
            case .bug: "Bug"
            case .copy: "Copy"
            case .keep: "Keep"
            }
        }

        var systemImage: String {
            switch self {
            case .notNeeded: "minus.circle.fill"
            case .bug: "ladybug.fill"
            case .copy: "textformat"
            case .keep: "checkmark.circle.fill"
            }
        }

        var color: Color {
            switch self {
            case .notNeeded: .defaultOrange
            case .bug: .defaultRed
            case .copy: .defaultBrightViolet
            case .keep: .defaultGreen
            }
        }
    }

    let id = UUID()
    let kind: Kind
    let text: String
}
