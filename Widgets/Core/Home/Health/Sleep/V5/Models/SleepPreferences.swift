//
//  SleepPreferences.swift
//  Widgets
//
//  Created by Dom Montalto on 08/12/2026.
//

import Foundation

enum SleepTemperatureUnit: String, Codable, CaseIterable, Identifiable {
    case celsius
    case fahrenheit

    var id: Self { self }

    var symbol: String {
        switch self {
        case .celsius: "°C"
        case .fahrenheit: "°F"
        }
    }

    var title: String {
        switch self {
        case .celsius: String(localized: "Celsius (°C)")
        case .fahrenheit: String(localized: "Fahrenheit (°F)")
        }
    }

    func reading(_ celsius: Double) -> Double {
        self == .fahrenheit ? celsius * 9 / 5 + 32 : celsius
    }

    func difference(_ celsius: Double) -> Double {
        self == .fahrenheit ? celsius * 9 / 5 : celsius
    }
}

enum SleepSource: String, Codable, CaseIterable, Identifiable {
    case appleHealth = "apple_health"
    case garmin = "garmin_connect"

    var id: Self { self }

    var title: String {
        switch self {
        case .appleHealth: String(localized: "Apple Health")
        case .garmin: String(localized: "Garmin")
        }
    }
}

struct SleepPreferences: Codable, Equatable {
    var goalMin: Double?
    var temperatureUnit: SleepTemperatureUnit?
    var sleepSource: SleepSource?

    static let empty = SleepPreferences()
    static let defaultGoalMin = 480.0
    static let goalRange = 60.0 ... 960.0
    static let goalStep = 15.0

    var goal: Double { goalMin ?? Self.defaultGoalMin }

    var unit: SleepTemperatureUnit { temperatureUnit ?? .celsius }

    var source: SleepSource { sleepSource ?? .appleHealth }

    var resolved: SleepPreferences {
        SleepPreferences(goalMin: goal, temperatureUnit: unit, sleepSource: source)
    }

    enum CodingKeys: String, CodingKey {
        case goalMin = "goal_min"
        case temperatureUnit = "temperature_unit"
        case sleepSource = "sleep_source"
    }
}
