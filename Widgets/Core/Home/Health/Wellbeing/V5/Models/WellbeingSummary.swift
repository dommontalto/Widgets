//
//  WellbeingSummary.swift
//  Widgets
//

import SwiftUI

enum WellbeingBand: String {
    case low
    case moderate
    case good
    case excellent

    var title: String {
        switch self {
        case .low: String(localized: "Low")
        case .moderate: String(localized: "Moderate")
        case .good: String(localized: "Good")
        case .excellent: String(localized: "Excellent")
        }
    }

    var color: Color {
        switch self {
        case .low: .defaultRed
        case .moderate: .defaultAmber
        case .good: .defaultCyan
        case .excellent: .defaultGreen
        }
    }

    var tone: BrightRangeToneV5 {
        switch self {
        case .low: .warning
        case .moderate: .below
        case .good: .neutral
        case .excellent: .good
        }
    }

    static let zones: [BrightBarV5.Zone] = [
        BrightBarV5.Zone(upperBound: 30, color: WellbeingBand.low.color),
        BrightBarV5.Zone(upperBound: 60, color: WellbeingBand.moderate.color),
        BrightBarV5.Zone(upperBound: 80, color: WellbeingBand.good.color),
        BrightBarV5.Zone(upperBound: 100, color: WellbeingBand.excellent.color),
    ]
}

extension WellbeingBand {
    init(score: Int) {
        switch score {
        case ..<30: self = .low
        case ..<60: self = .moderate
        case ..<80: self = .good
        default: self = .excellent
        }
    }
}
