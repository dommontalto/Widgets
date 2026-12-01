//
//  NutritionViewDemo.swift
//  Widgets
//

import SwiftUI

enum NutritionDemo {
    struct Meal: Identifiable {
        let id: String
        let name: String
        let type: String
        let hour: Int
        let minute: Int
        let calories: Double
        let carbs: Double
        let fats: Double
        let protein: Double

        var time: Date { NutritionDemo.time(hour: Double(hour) + Double(minute) / 60) }
    }

    struct Day: Identifiable {
        let daysAgo: Int
        let intake: Double
        let burned: Double
        let carbs: Double
        let fats: Double
        let protein: Double
        let mealCount: Int
        let biggestMeal: String
        let biggestMealCalories: Double
        let firstMeal: Double
        let lastMeal: Double

        var id: Int { daysAgo }

        var date: Date {
            let today = Calendar.current.startOfDay(for: .now)
            return Calendar.current.date(byAdding: .day, value: -daysAgo, to: today) ?? today
        }
    }

    struct Micro: Identifiable {
        let id: String
        let title: String
        let unit: String
        let value: Double
        let target: Double
        let tint: Color
        let week: [Double]
    }

    static let intakeTarget: Double = 2_225
    static let carbsTarget: Double = 250
    static let fatsTarget: Double = 74
    static let proteinTarget: Double = 139

    static let meals: [Meal] = [
        Meal(id: "oats", name: "Overnight Oats", type: "Breakfast", hour: 7, minute: 20, calories: 420, carbs: 58, fats: 12, protein: 20),
        Meal(id: "flat-white", name: "Flat White", type: "Snack", hour: 10, minute: 5, calories: 120, carbs: 10, fats: 6, protein: 7),
        Meal(id: "banh-mi", name: "Chicken Banh Mi", type: "Lunch", hour: 12, minute: 40, calories: 560, carbs: 62, fats: 18, protein: 36),
        Meal(id: "yoghurt", name: "Greek Yoghurt & Berries", type: "Snack", hour: 15, minute: 30, calories: 180, carbs: 18, fats: 4, protein: 17),
        Meal(id: "salmon-bowl", name: "Salmon Rice Bowl", type: "Dinner", hour: 18, minute: 45, calories: 570, carbs: 50, fats: 20, protein: 38),
    ]

    static let todayIntake = meals.reduce(0) { $0 + $1.calories }
    static let todayBurned: Double = 2_140

    static let today = Day(
        daysAgo: 0,
        intake: todayIntake,
        burned: todayBurned,
        carbs: meals.reduce(0) { $0 + $1.carbs },
        fats: meals.reduce(0) { $0 + $1.fats },
        protein: meals.reduce(0) { $0 + $1.protein },
        mealCount: meals.count,
        biggestMeal: "Salmon Rice Bowl",
        biggestMealCalories: 570,
        firstMeal: 7 + 20.0 / 60,
        lastMeal: 18.75
    )

    static let days: [Day] = [
        day(13, intake: 2_140, burned: 2_260, meals: 4, biggest: "Beef Burrito Bowl", calories: 720, first: 7.5, last: 19.25),
        day(12, intake: 1_980, burned: 2_180, meals: 4, biggest: "Chicken Pesto Pasta", calories: 680, first: 8, last: 19),
        day(11, intake: 2_260, burned: 2_310, meals: 5, biggest: "Lamb Souvlaki", calories: 760, first: 7.25, last: 19.5),
        day(10, intake: 2_050, burned: 2_150, meals: 4, biggest: "Salmon Rice Bowl", calories: 570, first: 7.5, last: 18.75),
        day(9, intake: 2_310, burned: 2_420, meals: 5, biggest: "Margherita Pizza", calories: 840, first: 8.5, last: 20),
        day(8, intake: 2_480, burned: 2_390, meals: 5, biggest: "Sunday Roast", calories: 910, first: 9, last: 20.25),
        day(7, intake: 1_890, burned: 2_040, meals: 3, biggest: "Chicken Caesar Wrap", calories: 610, first: 9.5, last: 18.5),
        day(6, intake: 2_020, burned: 2_230, meals: 4, biggest: "Poke Bowl", calories: 640, first: 7.25, last: 19),
        day(5, intake: 2_190, burned: 2_280, meals: 5, biggest: "Beef Pho", calories: 690, first: 7.5, last: 19.25),
        day(4, intake: 1_940, burned: 2_160, meals: 4, biggest: "Chicken Banh Mi", calories: 560, first: 7.75, last: 18.75),
        day(3, intake: 2_240, burned: 2_350, meals: 5, biggest: "Pad Thai", calories: 780, first: 7.5, last: 19.5),
        day(2, intake: 2_380, burned: 2_300, meals: 5, biggest: "Cheeseburger & Fries", calories: 930, first: 8.25, last: 20.5),
        day(1, intake: 2_110, burned: 2_090, meals: 4, biggest: "Prawn Linguine", calories: 720, first: 9, last: 19.75),
        today,
    ]

    static var yesterday: Day { days[days.count - 2] }

    static var pastWeek: [Day] { Array(days.suffix(Constants.weekLength)) }

    static let intakePattern: [Double] = [7.4, 7.9, 10.1, 12.6, 13.1, 15.5, 18.7, 19.3]

    static let pinnedMicros: [Micro] = [
        micro("vitaminC", title: "Vit C"),
        micro("calcium", title: "Calcium"),
        micro("magnesium", title: "Magnesium"),
        micro("vitaminD", title: "Vit D"),
    ]

    static let recipes: [NutritionRecipeIdea] = [
        NutritionRecipeIdea(id: "chicken-quinoa", name: "Lemon Chicken Quinoa Bowl", systemImage: "fork.knife", tint: .defaultGreen, energy: 480),
        NutritionRecipeIdea(id: "tofu-stir-fry", name: "Sesame Tofu Stir Fry", systemImage: "leaf", tint: .defaultCyan, energy: 410),
        NutritionRecipeIdea(id: "protein-pancakes", name: "Banana Protein Pancakes", systemImage: "sunrise", tint: .defaultYellow, energy: 360),
    ]

    static let lighthouse = CycleTrackingImpactData(
        items: [
            CycleTrackingImpactItem(text: "Protein has landed within 20 g of target on 5 of the last 7 days", isPositive: true),
            CycleTrackingImpactItem(text: "Most of your energy comes in after 6 pm", isPositive: false),
            CycleTrackingImpactItem(text: "Weekend intake runs about 300 Cal higher", isPositive: false),
        ],
        description: "You're eating close to target this week, with dinner doing most of the work."
    )

    static let atlas = CycleTrackingImpactData(
        items: [
            CycleTrackingImpactItem(text: "Fibre sits in the top 25% for your age", isPositive: true),
            CycleTrackingImpactItem(text: "Vitamin D is below what most people your age get", isPositive: false),
        ],
        description: nil
    )

    static let experiments = CycleTrackingImpactData(
        items: [
            CycleTrackingImpactItem(text: "A protein-heavy breakfast cuts afternoon snacking by about 150 Cal", isPositive: true),
            CycleTrackingImpactItem(text: "Earlier dinners haven't changed your sleep score yet", isPositive: false),
        ],
        description: nil
    )

    static var todaySubtitle: String {
        "\(Calendar.current.startOfDay(for: .now).formatted(.brightHour)) – Now"
    }

    static func subtitle(on date: Date) -> String {
        guard Calendar.current.isDateInToday(date) else { return date.formatted(.brightCalendarDate) }
        let hour = Calendar.current.dateInterval(of: .hour, for: .now) ?? DateInterval(start: .now, duration: 60 * 60)
        return "Latest: \(hour.start.formatted(.brightHour)) – \(hour.end.formatted(.brightHour))"
    }

    static func time(hour: Double) -> Date {
        Calendar.current.startOfDay(for: .now).addingTimeInterval(hour * 60 * 60)
    }

    static var summaryMacros: [NutritionMacroSummaryWidgetV5.Macro] {
        [
            .init(id: "carbs", title: "Carbs", value: today.carbs, target: carbsTarget, color: .defaultCyan),
            .init(id: "fats", title: "Fats", value: today.fats, target: fatsTarget, color: .defaultYellow),
            .init(id: "protein", title: "Protein", value: today.protein, target: proteinTarget, color: .defaultPink),
        ]
    }

    static var summaryContributors: [NutritionMacroSummaryWidgetV5.Contributor] {
        let rows: [(id: String, tile: String, title: String, grams: (Meal) -> Double)] = [
            ("carb", ImageNames.carbsTileV5, "Carb", { $0.carbs }),
            ("fat", ImageNames.fatsTileV5, "Fat", { $0.fats }),
            ("protein", ImageNames.proteinTileV5, "Protein", { $0.protein }),
        ]
        return rows.compactMap { row in
            guard let meal = meals.max(by: { row.grams($0) < row.grams($1) }) else { return nil }
            return .init(id: row.id, tile: row.tile, macro: row.title, food: meal.name, time: meal.time, grams: row.grams(meal))
        }
    }

    static var summaryMicros: [NutritionMicrosWidgetV5.Micro] {
        pinnedMicros.map { .init(id: $0.id, title: $0.title, value: $0.value, target: $0.target, color: $0.tint) }
    }

    static var mealLogs: [NutritionMealLogsWidgetV5.Meal] {
        meals.map { .init(id: $0.id, title: $0.name, meal: $0.type, time: $0.time, calories: $0.calories) }
    }

    static func value(of series: NutritionSeries, on day: Day) -> Double {
        switch series.id {
        case "carbs": day.carbs
        case "fats": day.fats
        case "protein": day.protein
        default: day.intake
        }
    }

    static func weeklySlots(for series: NutritionSeries) -> [BrightWeeklyComparisonSlotV5] {
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        let today = calendar.startOfDay(for: .now)
        let weekStart = calendar.dateInterval(of: .weekOfYear, for: today)?.start ?? today
        return (0 ..< Constants.weekLength).compactMap { index in
            guard let date = calendar.date(byAdding: .day, value: index, to: weekStart),
                  let previous = calendar.date(byAdding: .day, value: -Constants.weekLength, to: date)
            else { return nil }
            return BrightWeeklyComparisonSlotV5(
                id: index,
                label: date.formatted(.brightWeekdayInitial),
                previous: day(on: previous).map { value(of: series, on: $0) },
                current: date <= today ? day(on: date).map { value(of: series, on: $0) } : nil,
                isCurrent: calendar.isDateInToday(date)
            )
        }
    }

    static func hours(for series: NutritionSeries, on date: Date) -> [Double] {
        let scale = scale(on: date)
        let decimals = series.metric?.decimals ?? 0
        let values: [Double]
        switch series.id {
        case "intake", "macros": values = hourly { $0.calories }
        case "carbs": values = hourly { $0.carbs }
        case "fats": values = hourly { $0.fats }
        case "protein": values = hourly { $0.protein }
        case "caffeine": return spike(Constants.caffeine, at: Constants.coffeeHour)
        case "alcohol":
            let weekday = Calendar.current.component(.weekday, from: date)
            return spike(Constants.drinkDays.contains(weekday) ? Constants.alcohol : 0, at: Constants.drinkHour)
        default:
            guard let metric = series.metric else { return Array(repeating: 0, count: Constants.hoursInDay) }
            let total = total(of: metric)
            values = hourly { $0.calories }.map { total * $0 / todayIntake }
        }
        return values.map { rounded($0 * scale, decimals: decimals) }
    }

    static func bars(for series: NutritionSeries, on date: Date) -> [BrightVerticalBarChartWidgetV5.Bar] {
        let values = hours(for: series, on: date)
        guard series == .macros else {
            return values.enumerated().map { BrightVerticalBarChartWidgetV5.Bar(index: $0.offset, value: $0.element) }
        }
        let carbs = hours(for: .metric("carbs"), on: date)
        let fats = hours(for: .metric("fats"), on: date)
        let protein = hours(for: .metric("protein"), on: date)
        return values.enumerated().map { index, value in
            guard value > 0 else { return BrightVerticalBarChartWidgetV5.Bar(index: index, value: value) }
            return BrightVerticalBarChartWidgetV5.Bar(index: index, value: value, segments: [
                .init(label: "C", value: carbs[index], color: .defaultCyan),
                .init(label: "F", value: fats[index], color: .defaultYellow),
                .init(label: "P", value: protein[index], color: .defaultPink),
            ])
        }
    }

    static func story(for scope: NutritionStoryScope) -> NutritionStoryData {
        let days = scope == .today ? [today] : pastWeek
        let count = Double(max(days.count, 1))
        let carbs = days.reduce(0) { $0 + $1.carbs }
        let fats = days.reduce(0) { $0 + $1.fats }
        let protein = days.reduce(0) { $0 + $1.protein }
        let biggest = days.max { $0.biggestMealCalories < $1.biggestMealCalories }
        return NutritionStoryData(
            scope: scope,
            dayCount: days.count,
            intake: days.reduce(0) { $0 + $1.intake },
            target: intakeTarget * count,
            burned: days.reduce(0) { $0 + $1.burned },
            macros: [
                .init(id: "carbs", title: "Carbs", grams: carbs, target: carbsTarget * count, energy: carbs * Constants.carbEnergy, color: .defaultCyan),
                .init(id: "fats", title: "Fats", grams: fats, target: fatsTarget * count, energy: fats * Constants.fatEnergy, color: .defaultYellow),
                .init(id: "protein", title: "Protein", grams: protein, target: proteinTarget * count, energy: protein * Constants.proteinEnergy, color: .defaultPink),
            ],
            micros: pinnedMicros.map { micro in
                let average = micro.week.isEmpty ? micro.value : micro.week.reduce(0, +) / Double(micro.week.count)
                return .init(id: micro.id, title: micro.title, unit: micro.unit, value: scope == .today ? micro.value : average, target: micro.target, color: micro.tint)
            },
            mealCount: days.reduce(0) { $0 + $1.mealCount },
            biggestMeal: biggest?.biggestMeal ?? "",
            biggestMealCalories: biggest?.biggestMealCalories ?? 0,
            firstMeal: time(hour: days.reduce(0) { $0 + $1.firstMeal } / count),
            lastMeal: time(hour: days.reduce(0) { $0 + $1.lastMeal } / count)
        )
    }

    private static func day(
        _ daysAgo: Int,
        intake: Double,
        burned: Double,
        meals: Int,
        biggest: String,
        calories: Double,
        first: Double,
        last: Double
    ) -> Day {
        Day(
            daysAgo: daysAgo,
            intake: intake,
            burned: burned,
            carbs: (intake * Constants.carbShare / Constants.carbEnergy).rounded(),
            fats: (intake * Constants.fatShare / Constants.fatEnergy).rounded(),
            protein: (intake * Constants.proteinShare / Constants.proteinEnergy).rounded(),
            mealCount: meals,
            biggestMeal: biggest,
            biggestMealCalories: calories,
            firstMeal: first,
            lastMeal: last
        )
    }

    private static func day(on date: Date) -> Day? {
        days.first { Calendar.current.isDate($0.date, inSameDayAs: date) }
    }

    private static func micro(_ id: String, title: String) -> Micro {
        let metric = NutritionMetric.all.first { $0.id == id }
        let value = metric.map(total) ?? 0
        return Micro(
            id: id,
            title: title,
            unit: metric?.unit ?? "",
            value: value,
            target: metric?.daily ?? 1,
            tint: metric?.tint ?? .defaultPurple,
            week: Constants.weekFactors.map { rounded(value * $0, decimals: metric?.decimals ?? 0) }
        )
    }

    private static func total(of metric: NutritionMetric) -> Double {
        let index = NutritionMetric.all.firstIndex(of: metric) ?? 0
        let share = Constants.pinnedShares[metric.id] ?? Constants.baseShare + Double(index % Constants.shareSteps) * Constants.shareStep
        return rounded(metric.daily * share, decimals: metric.decimals)
    }

    private static func hourly(_ amount: (Meal) -> Double) -> [Double] {
        var values = Array(repeating: 0.0, count: Constants.hoursInDay)
        for meal in meals {
            values[meal.hour] += amount(meal)
        }
        return values
    }

    private static func spike(_ amount: Double, at hour: Int) -> [Double] {
        var values = Array(repeating: 0.0, count: Constants.hoursInDay)
        values[hour] = amount
        return values
    }

    private static func scale(on date: Date) -> Double {
        if let day = day(on: date) {
            return day.intake / todayIntake
        }
        let ordinal = Calendar.current.ordinality(of: .day, in: .era, for: date) ?? 0
        return Constants.baseScale + Double(ordinal % Constants.scaleSteps) * Constants.scaleStep
    }

    private static func rounded(_ value: Double, decimals: Int) -> Double {
        let factor = pow(10, Double(decimals))
        return (value * factor).rounded() / factor
    }

    private enum Constants {
        static let weekLength = 7
        static let hoursInDay = 24
        static let carbShare = 0.44
        static let fatShare = 0.3
        static let proteinShare = 0.26
        static let carbEnergy = 4.0
        static let fatEnergy = 9.0
        static let proteinEnergy = 4.0
        static let pinnedShares = ["vitaminC": 0.76, "calcium": 0.74, "magnesium": 0.725, "vitaminD": 0.6]
        static let baseShare = 0.55
        static let shareSteps = 8
        static let shareStep = 0.06
        static let weekFactors = [0.82, 1.05, 0.9, 1.1, 0.95, 0.88, 1]
        static let baseScale = 0.85
        static let scaleSteps = 6
        static let scaleStep = 0.05
        static let caffeine = 130.0
        static let coffeeHour = 10
        static let alcohol = 20.0
        static let drinkHour = 19
        static let drinkDays: Set<Int> = [6, 7]
    }
}
