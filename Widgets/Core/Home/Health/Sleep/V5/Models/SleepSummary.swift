//
//  SleepSummary.swift
//  Widgets
//
//  Created by Dom Montalto on 30/11/2026.
//

import SwiftUI

enum SleepComparisonMetric: String, CaseIterable, Identifiable {
    case sleepScore
    case timeAsleep

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sleepScore: "Sleep Score"
        case .timeAsleep: "Time Asleep"
        }
    }

    var systemImage: String {
        switch self {
        case .sleepScore: "moon.zzz.fill"
        case .timeAsleep: "zzz"
        }
    }

    var unit: String {
        switch self {
        case .sleepScore: "%"
        case .timeAsleep: "hr"
        }
    }

    var chart: SleepChartMetric {
        switch self {
        case .sleepScore: .sleepScore
        case .timeAsleep: .timeAsleep
        }
    }

    var appearance: BrightWidgetAppearanceV5 {
        BrightWidgetAppearanceV5(
            title: "\(title) AVG",
            systemImage: systemImage,
            tint: .defaultCyan,
            unit: unit,
            decimals: self == .timeAsleep ? 1 : 0
        )
    }

    func display(_ value: Double) -> Double {
        self == .timeAsleep ? value / 60 : value
    }
}

enum SleepScoreBand {
    static let zones = WellbeingBand.zones

    static func status(_ score: Int) -> String {
        WellbeingBand(score: score).title
    }

    static func tone(_ score: Int) -> BrightRangeToneV5 {
        WellbeingBand(score: score).tone
    }
}

enum SleepVitalKind: String, CaseIterable, Identifiable {
    case restingHeartRate
    case heartRateVariability
    case respiratoryRate
    case wristTemperature
    case bloodOxygen

    var id: String { rawValue }

    var label: String {
        switch self {
        case .restingHeartRate: "RHR"
        case .heartRateVariability: "HRV"
        case .respiratoryRate: "Resp."
        case .wristTemperature: "Temp."
        case .bloodOxygen: "SpO2"
        }
    }

    var systemImage: String {
        switch self {
        case .restingHeartRate: "heart.fill"
        case .heartRateVariability: "waveform.path.ecg.rectangle"
        case .respiratoryRate: "lungs.fill"
        case .wristTemperature: "thermometer.medium"
        case .bloodOxygen: "drop.fill"
        }
    }

    var tint: Color {
        switch self {
        case .restingHeartRate, .respiratoryRate: .defaultCyan
        case .heartRateVariability: .defaultRed
        case .wristTemperature: .defaultOrange
        case .bloodOxygen: .defaultSkyBlue
        }
    }

    func unit(_ temperature: SleepTemperatureUnit) -> String {
        switch self {
        case .restingHeartRate: "bpm"
        case .heartRateVariability: "ms"
        case .respiratoryRate: "brths/min"
        case .wristTemperature: temperature.symbol
        case .bloodOxygen: "%"
        }
    }

    func display(_ value: Double, _ temperature: SleepTemperatureUnit) -> Double {
        self == .wristTemperature ? temperature.difference(value) : value
    }
}
