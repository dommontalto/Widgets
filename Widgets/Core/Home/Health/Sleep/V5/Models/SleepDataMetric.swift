//
//  SleepDataMetric.swift
//  Widgets
//
//  Created by Dom Montalto on 03/12/2026.
//

import SwiftUI

enum SleepChartMetric: String, CaseIterable, Identifiable {
    case timeAsleep
    case sleepScore
    case restingHeartRate
    case heartRateVariability
    case respiratoryRate
    case wristTemperature
    case bloodOxygen

    var id: String { rawValue }

    var isOvernight: Bool {
        switch self {
        case .heartRateVariability, .respiratoryRate, .bloodOxygen: true
        case .timeAsleep, .sleepScore, .restingHeartRate, .wristTemperature: false
        }
    }

    func appearance(_ unit: SleepTemperatureUnit) -> BrightWidgetAppearanceV5 {
        switch self {
        case .timeAsleep:
            BrightWidgetAppearanceV5(title: "Time Asleep", systemImage: "zzz", tint: .defaultCyan, unit: "hr", decimals: 1)
        case .sleepScore:
            BrightWidgetAppearanceV5(title: "Sleep Score", systemImage: "moon.zzz.fill", tint: .defaultCyan, unit: "%")
        case .restingHeartRate:
            BrightWidgetAppearanceV5(title: "Resting HR", systemImage: "arrow.down.heart.fill", tint: .defaultCyan, unit: "bpm")
        case .heartRateVariability:
            BrightWidgetAppearanceV5(title: "HRV", systemImage: "waveform.path.ecg.rectangle", tint: .defaultRed, unit: "ms")
        case .respiratoryRate:
            BrightWidgetAppearanceV5(title: "Respiratory Rate", systemImage: "lungs.fill", tint: .defaultCyan, unit: "brths/min", decimals: 1)
        case .wristTemperature:
            BrightWidgetAppearanceV5(title: "Wrist Temp.", systemImage: "thermometer.low", tint: .defaultOrange, unit: unit.symbol, decimals: 1)
        case .bloodOxygen:
            BrightWidgetAppearanceV5(title: "Blood Oxygen", systemImage: "drop.degreesign.fill", tint: .defaultBlue, unit: "%")
        }
    }

    func display(_ value: Double, _ unit: SleepTemperatureUnit) -> Double {
        switch self {
        case .timeAsleep: value / 60
        case .wristTemperature: unit.reading(value)
        case .sleepScore, .restingHeartRate, .heartRateVariability, .respiratoryRate, .bloodOxygen: value
        }
    }
}

enum SleepDataMetric: String, BrightReorderableSection {
    case heartRateVariability
    case respiratoryRate
    case bloodOxygen
    case restingHeartRate
    case wristTemperature

    var chart: SleepChartMetric {
        switch self {
        case .heartRateVariability: .heartRateVariability
        case .respiratoryRate: .respiratoryRate
        case .bloodOxygen: .bloodOxygen
        case .restingHeartRate: .restingHeartRate
        case .wristTemperature: .wristTemperature
        }
    }

    var appearance: BrightWidgetAppearanceV5 { chart.appearance(.celsius) }

    var isOvernight: Bool { chart.isOvernight }
}
