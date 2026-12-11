//
//  HeartRateDip.swift
//  Widgets
//
//  Created by Dom Montalto on 03/12/2026.
//

import Foundation

struct HeartRateDip {
    struct Sample: Identifiable {
        let date: Date
        let bpm: Double

        var id: Date { date }
    }

    let samples: [Sample]
    let sleepOnset: Date

    var start: Date { samples.first?.date ?? sleepOnset }

    var end: Date { samples.last?.date ?? sleepOnset }

    var awake: [Sample] { samples.filter { $0.date <= sleepOnset } }

    var asleep: [Sample] { samples.filter { $0.date >= sleepOnset } }

    var awakeAverage: Double { Self.average(awake) }

    var asleepAverage: Double { Self.average(asleep) }

    var dip: Double {
        awakeAverage > 0 ? (awakeAverage - asleepAverage) / awakeAverage : 0
    }

    var status: String {
        dip >= Constants.normalDip ? "Normal" : "Low"
    }

    var tone: BrightRangeToneV5 {
        dip >= Constants.normalDip ? .good : .warning
    }

    private static func average(_ samples: [Sample]) -> Double {
        samples.isEmpty ? 0 : samples.map(\.bpm).reduce(0, +) / Double(samples.count)
    }

    private enum Constants {
        static let normalDip = 0.1
    }

    static var placeholder: HeartRateDip {
        let midnight = Calendar.current.startOfDay(for: .now)
        let start = midnight.addingTimeInterval(-(2 * 60 + 17) * 60)
        let onset = start.addingTimeInterval(60 * 60)
        let samples = (0 ... 120).map { minute -> Sample in
            let t = Double(minute)
            let wobble = sin(t * 1.7) * 4 + sin(t * 0.61) * 5 + sin(t * 3.3) * 2.5
            let bpm = minute <= 60
                ? 76 + wobble
                : 67 - (t - 60) * 0.16 + wobble * 0.55
            return Sample(date: start.addingTimeInterval(t * 60), bpm: bpm)
        }
        return HeartRateDip(samples: samples, sleepOnset: onset)
    }
}
