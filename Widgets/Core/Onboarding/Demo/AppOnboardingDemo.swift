//
//  AppOnboardingDemo.swift
//  Widgets
//

import Foundation

enum AppOnboardingDemo {
    // What Apple Health hands over for About you.
    static let healthDateOfBirth = Calendar.current.date(from: DateComponents(year: 1994, month: 8, day: 4)) ?? .now
    static let healthSex = OnboardingSex.male
    static let healthHeightCm = 181
    static let healthWeightKg = 78.4

    // What the calculate-intake endpoint returns for the person above: their BMR, in calories.
    static let baseIntake = 1_780.0

    static let macroSplits: [ProgramsMacroStyle: OnboardingMacroSplit] = [
        .balanced: OnboardingMacroSplit(carbs: 45, fats: 30, protein: 25),
        .lowCarb: OnboardingMacroSplit(carbs: 25, fats: 45, protein: 30),
        .lowFat: OnboardingMacroSplit(carbs: 55, fats: 15, protein: 30),
        .keto: OnboardingMacroSplit(carbs: 5, fats: 75, protein: 20),
        .highProtein: OnboardingMacroSplit(carbs: 35, fats: 25, protein: 40),
    ]

    static let usageTypes = [
        OnboardingUsageType(
            id: "meal_logging",
            title: "Meal Logging",
            description: "Intake tracking, meal plans, food tab macro/micro tracking, image & barcode scanning  and describe.",
            icon: ImageNames.mealLoggingUsageV4
        ),
        OnboardingUsageType(
            id: "sleep_tracking",
            title: "Sleep",
            description: "Monitor Sleep Score and other sleep metrics like Sleep Stages, Sleep Debt, Sleep Consistency, and more.",
            icon: ImageNames.sleepTrackingUsageV4
        ),
        OnboardingUsageType(
            id: "bio_monitoring",
            title: "Bio-monitoring",
            description: "Recovery, Stress and Strain scores, sleep score. Tracking metrics like heart rate, HRV, VO2 max.",
            icon: ImageNames.bioMonitoringUsageV4
        ),
        OnboardingUsageType(
            id: "lifestyle_changes",
            title: "Lifestyle Changes",
            description: "Using the app for Journal, Custom Alerts, Meal plans, Water Tracking and Weight Tracking.",
            icon: ImageNames.lifestyleChangesUsageV4
        ),
        OnboardingUsageType(
            id: "body_recomposition",
            title: "Body Recomposition",
            description: "Go on a Program to lose weight, gain muscle, or maintain weight. Track progress with Intake and Activity.",
            icon: ImageNames.bodyRecompositionUsageV4
        ),
        OnboardingUsageType(
            id: "cooking",
            title: "Cooking",
            description: "Discover and log meals from a food database of 300K recipes. Track Intake and Macros after every meal.",
            icon: ImageNames.cookingUsageV4
        ),
    ]

    static var dataPoints: [OnboardingDataPoint] {
        let titles = [
            "Resting Energy", "Active Energy", "Sleep", "Heart Rate", "HRV", "Blood Oxygen", "Respiratory Rate",
            "VO2 Max", "Wrist Temperature", "Resting Heart Rate", "Workouts", "Water", "Weight",
        ]
        let watch = OnboardingDataSource(id: "watch", name: "Apple Watch", device: "Watch Series 10", lastSample: daysAgo(0), systemImage: "applewatch")
        let phone = OnboardingDataSource(id: "phone", name: "iPhone", device: "iPhone 17 Pro", lastSample: daysAgo(0), systemImage: "iphone")
        let oldWatch = OnboardingDataSource(id: "old-watch", name: "Apple Watch", device: "Watch Series 6", lastSample: daysAgo(400), systemImage: "applewatch")
        let scale = OnboardingDataSource(id: "scale", name: "Withings", device: "Body+", lastSample: daysAgo(2), systemImage: "scalemass")
        let waterApp = OnboardingDataSource(id: "water", name: "WaterMinder", device: "iPhone 17 Pro", lastSample: daysAgo(1), systemImage: "drop")

        return titles.map { title in
            let sources: [OnboardingDataSource] = switch title {
            case "Weight": [scale, phone]
            case "Water": [waterApp]
            case "Wrist Temperature", "HRV", "Blood Oxygen", "VO2 Max": [watch, oldWatch]
            default: [watch, phone, oldWatch]
            }
            return OnboardingDataPoint(id: title, title: title, sources: sources, selectedSourceID: sources.first?.id)
        }
    }

    static let subscriptionPlans = [
        OnboardingSubscriptionPlan(id: "monthly", title: "Monthly", price: "$14.99", monthlyPrice: "$14.99", savesPercentage: false),
        OnboardingSubscriptionPlan(id: "yearly", title: "Yearly", price: "$112.99", monthlyPrice: "$9.42", savesPercentage: true),
    ]

    // Across the whole flow, shown on every step.
    static let flowIssues = [
        OnboardingIssue(kind: .bug, text: "The step counter shows the step's raw number, so skipping Manage Data Sources jumps from 1/11 to 3/11, and lifetime members (no paywall) end on 10/10 having seen 9."),
        OnboardingIssue(kind: .bug, text: "Back on the first step signs you out, with no warning."),
        OnboardingIssue(kind: .notNeeded, text: "The backend's complete-onboarding call still requires activityLevel, dailyIntake, macroStyle and macroSplit. It has to make them optional (or the app sends defaults) before those steps can go."),
    ]

    static func issues(for stage: AppOnboardingStages) -> [OnboardingIssue] {
        switch stage {
        case .enableDataSources:
            [
                OnboardingIssue(kind: .keep, text: "Every V5 widget reads from Apple Health or Garmin."),
                OnboardingIssue(kind: .copy, text: "The description has hard line breaks, including one mid-word (\"pre-\\nfill\")."),
                OnboardingIssue(kind: .bug, text: "Turning on Garmin opens a web sign-in and then a date range sheet in the middle of onboarding."),
            ]
        case .manageDataSources:
            [
                OnboardingIssue(kind: .notNeeded, text: "Per-metric sources can default to Apple Health and be changed later in Profile › Data streams."),
                OnboardingIssue(kind: .copy, text: "\"select which sources y'd like to use\": \"y'd\" should be \"you'd\"."),
                OnboardingIssue(kind: .bug, text: "Opens a full-screen list of 13 metrics before the person has seen the app."),
            ]
        case .unitPreference:
            [
                OnboardingIssue(kind: .keep, text: "Every V5 settings screen reads these units."),
                OnboardingIssue(kind: .bug, text: "Only metric or imperial. Energy is asked separately on Intake, and water and distance aren't asked at all."),
            ]
        case .basicInfo:
            [
                OnboardingIssue(kind: .keep, text: "Date of birth, sex, height and weight feed the BMR, the Insights cohort and cycle tracking."),
                OnboardingIssue(kind: .bug, text: "With no Health data, date of birth falls back to 21 years in the future (byAdding .year 21, not -21)."),
                OnboardingIssue(kind: .bug, text: "The weight card disappears when Apple Health has a weight, so it can't be checked or corrected."),
                OnboardingIssue(kind: .bug, text: "Sex flips on tap with no visible choice, and shows blank until it's set."),
                OnboardingIssue(kind: .bug, text: "Weight runs 0–635 in whole numbers only. Decimals are kept only when they come from Health."),
                OnboardingIssue(kind: .bug, text: "The date picker allows today, so a 0-year-old passes."),
            ]
        case .activity:
            [
                OnboardingIssue(kind: .notNeeded, text: "V5 TDEE is Smart dynamic or Wearable. Activity level only feeds the old V4 Programs."),
                OnboardingIssue(kind: .bug, text: "Calls the server just to label the slider, which reads 0 until it answers."),
            ]
        case .intake:
            [
                OnboardingIssue(kind: .notNeeded, text: "Nutrition V5 starts on Adjust to TDEE and is changed in Intake settings."),
                OnboardingIssue(kind: .bug, text: "The estimate depends on the activity level guessed one step earlier."),
                OnboardingIssue(kind: .bug, text: "The energy unit is picked here, not on Units."),
            ]
        case .usage:
            [
                OnboardingIssue(kind: .notNeeded, text: "usage_preference isn't read anywhere in the app."),
                OnboardingIssue(kind: .bug, text: "Skip saves [\"just_browsing\"]."),
            ]
        case .macroSplit:
            [
                OnboardingIssue(kind: .notNeeded, text: "Nutrition V5 starts on Balanced and is changed in Macro settings."),
                OnboardingIssue(kind: .bug, text: "Fetches every style from the server; the bars are empty until it answers."),
                OnboardingIssue(kind: .bug, text: "A custom split that doesn't add up to 100% only errors on Confirm."),
            ]
        case .notifications:
            [
                OnboardingIssue(kind: .keep, text: "Reminders and the daily check-in need permission."),
            ]
        case .referrals:
            [
                OnboardingIssue(kind: .notNeeded, text: "Collects no health data. It could move to Profile."),
                OnboardingIssue(kind: .copy, text: "\"10 for 10\" doesn't say what it is until you read the body."),
            ]
        case .subscription:
            [
                OnboardingIssue(kind: .keep, text: "The paywall stays."),
                OnboardingIssue(kind: .bug, text: "Restore Purchase shows three times: top right, the overlay on the paywall, and the button under the plans."),
                OnboardingIssue(kind: .copy, text: "The help email is hello@thebrightbrightapp.xyz (\"bright\" twice)."),
            ]
        }
    }

    private static func daysAgo(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -days, to: .now) ?? .now
    }
}
