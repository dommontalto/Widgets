//
//  HydrationViewDemo.swift
//  Widgets
//

import SwiftUI

enum HydrationViewDemo {
    static let smallUnit = "ml"
    static let largeUnit = "L"
    static let goalMl = 2_000.0
    static let showsGoal = true

    static var todaySubtitle: String {
        "\(Calendar.current.startOfDay(for: .now).formatted(.brightHour)) – Now"
    }

    static func large(_ millilitres: Double) -> Double {
        millilitres / Constants.millilitresPerLitre
    }

    static func largeAppearance(title: String) -> BrightWidgetAppearanceV5 {
        BrightWidgetAppearanceV5(title: title, systemImage: "drop.fill", tint: .defaultCyan, unit: largeUnit, decimals: Constants.largeDecimals)
    }

    // MARK: - Goal

    static var goalAppearance: BrightWidgetAppearanceV5 {
        largeAppearance(title: "Water Goal")
    }

    static var goalDrinks: [BrightWaterWidgetV5.Drink] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let water = hourValues(Constants.waterHours, on: today)
        return water.indices.compactMap { hour in
            guard hour <= self.hour(.now), water[hour] > 0 else { return nil }
            let date = calendar.date(byAdding: .hour, value: hour, to: today) ?? today
            return BrightWaterWidgetV5.Drink(date: date, litres: large(water[hour]))
        }
    }

    static var goalYesterday: Double {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today) ?? today
        return large(hourValues(Constants.waterHours, on: yesterday).reduce(0, +))
    }

    static var goalTarget: Double {
        large(goalMl)
    }

    // MARK: - Comparison

    static let comparisonParts = [
        BrightComparisonPartV5(title: "Water", color: .defaultCyan),
        BrightComparisonPartV5(title: "Other", color: .defaultPurple),
    ]

    static var comparisonAppearance: BrightWidgetAppearanceV5 {
        BrightWidgetAppearanceV5(title: "Total Hydration", systemImage: "drop.fill", tint: .defaultCyan, unit: smallUnit, decimals: Constants.smallDecimals)
    }

    static var weeklyAppearance: BrightWidgetAppearanceV5 {
        largeAppearance(title: "Total AVG Hydration")
    }

    static var trendAppearance: BrightWidgetAppearanceV5 {
        largeAppearance(title: "Total Hydration")
    }

    static var comparisonToday: Double {
        total(on: Calendar.current.startOfDay(for: .now))
    }

    static var comparisonYesterday: Double {
        sameTimeYesterday(Constants.waterHours) + sameTimeYesterday(Constants.otherHours)
    }

    static var comparisonTodayOther: Double {
        dayTotal(Constants.otherHours, on: Calendar.current.startOfDay(for: .now))
    }

    static var comparisonYesterdayOther: Double {
        sameTimeYesterday(Constants.otherHours)
    }

    static var weeklySlots: [BrightWeeklyComparisonSlotV5] {
        let calendar = BrightChartV5v2Period.calendar
        let today = calendar.startOfDay(for: .now)
        let monday = calendar.dateInterval(of: .weekOfYear, for: today)?.start ?? today
        return (0 ..< Constants.weekLength).map { index in
            let date = calendar.date(byAdding: .day, value: index, to: monday) ?? monday
            let lastWeek = calendar.date(byAdding: .day, value: -Constants.weekLength, to: date) ?? date
            return BrightWeeklyComparisonSlotV5(
                id: index,
                label: date.formatted(.brightWeekdayInitial),
                previous: large(total(on: lastWeek)),
                current: date <= today ? large(total(on: date)) : nil,
                isCurrent: calendar.isDate(date, inSameDayAs: today)
            )
        }
    }

    static var trendRows: [BrightTrendRowV5] {
        let base = Constants.waterHours.reduce(0, +) + Constants.otherHours.reduce(0, +)
        let periods = [("month", 30), ("threeMonths", 13), ("year", 12)].enumerated().map { index, entry in
            let points = (0 ..< entry.1).map { base * (Constants.trendFloor + noise(index * Constants.trendSeedStride + $0) * Constants.trendSpread) }
            return BrightTrendPeriodPayload(period: entry.0, change: (points.last ?? 0) - (points.first ?? 0), points: points)
        }
        return periods.trendRows { large($0) }
    }

    // MARK: - Values

    private static func hour(_ now: Date) -> Int {
        Calendar.current.component(.hour, from: now)
    }

    private static func hourValues(_ hours: [Double], on date: Date) -> [Double] {
        let day = BrightChartV5v2Period.calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        let scale = Constants.dayScale.lowerBound + noise(day) * (Constants.dayScale.upperBound - Constants.dayScale.lowerBound)
        return hours.map { ($0 * scale).rounded() }
    }

    private static func dayTotal(_ hours: [Double], on date: Date) -> Double {
        let values = hourValues(hours, on: date)
        guard Calendar.current.isDate(date, inSameDayAs: .now) else { return values.reduce(0, +) }
        return values.prefix(hour(.now) + 1).reduce(0, +)
    }

    private static func total(on date: Date) -> Double {
        dayTotal(Constants.waterHours, on: date) + dayTotal(Constants.otherHours, on: date)
    }

    private static func sameTimeYesterday(_ hours: [Double]) -> Double {
        let calendar = BrightChartV5v2Period.calendar
        let today = calendar.startOfDay(for: .now)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today) ?? today
        return hourValues(hours, on: yesterday).prefix(hour(.now) + 1).reduce(0, +)
    }

    private static func noise(_ seed: Int) -> Double {
        let x = sin(Double(seed) * 12.9898) * 43_758.5453
        return x - floor(x)
    }

    private enum Constants {
        static let waterHours: [Double] = [0, 0, 0, 0, 0, 0, 150, 400, 100, 250, 200, 300, 150, 450, 200, 250, 300, 150, 350, 250, 100, 200, 50, 0]
        static let otherHours: [Double] = [0, 0, 0, 0, 0, 0, 0, 250, 200, 200, 0, 0, 180, 150, 0, 250, 0, 0, 0, 0, 200, 0, 0, 0]
        static let dayScale = 0.8 ... 1.2
        static let millilitresPerLitre = 1_000.0
        static let smallDecimals = 0
        static let largeDecimals = 2
        static let weekLength = 7
        static let trendFloor = 0.85
        static let trendSpread = 0.3
        static let trendSeedStride = 100
    }
}
