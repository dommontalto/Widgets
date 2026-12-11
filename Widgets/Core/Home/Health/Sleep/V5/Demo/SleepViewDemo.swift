//
//  SleepViewDemo.swift
//  Widgets
//

import Foundation

struct SleepDemoNight {
    let bedtime: Date
    let wake: Date
    let asleepMinutes: Int
    let inBedMinutes: Int
    let score: Int
    let segments: [BrightSleepWidgetV5.Segment]
}

enum SleepViewDemo {
    static let unit = SleepTemperatureUnit.celsius

    // MARK: - Night

    static var night: SleepDemoNight { night(.now) }

    static var nightSubtitle: String {
        let night = night
        return "Last night, \(Date.brightTimeRange(from: night.bedtime, to: night.wake))"
    }

    static var previousScore: Int {
        Int(value(.sleepScore, on: day(.now, back: 1)))
    }

    static var scoreChange: Double? {
        let previous = previousScore
        guard previous > 0 else { return nil }
        return Double(night.score - previous) / Double(previous)
    }

    static func night(_ date: Date) -> SleepDemoNight {
        let start = bedtime(date)
        let scale = stretch(date)
        var cursor = start
        var segments: [BrightSleepWidgetV5.Segment] = []
        var awake = 0.0
        for (stage, length) in Constants.pattern {
            let end = cursor.addingTimeInterval((Double(length) * scale).rounded() * 60)
            segments.append(BrightSleepWidgetV5.Segment(stage: stage, start: cursor, end: end))
            if stage == .awake {
                awake += end.timeIntervalSince(cursor) / 60
            }
            cursor = end
        }
        let inBed = cursor.timeIntervalSince(start) / 60
        return SleepDemoNight(
            bedtime: start,
            wake: cursor,
            asleepMinutes: Int((inBed - awake).rounded()),
            inBedMinutes: Int(inBed.rounded()),
            score: Int(value(.sleepScore, on: date)),
            segments: segments
        )
    }

    // MARK: - Heart rate dip

    static var heartRateDip: HeartRateDip {
        let onset = bedtime(.now)
        let samples = stride(from: -Constants.dipLeadMinutes, through: Constants.dipTailMinutes, by: Constants.sampleMinutes).map { minute in
            let asleep = minute >= 0
            let wave = sin(Double(minute) / Constants.dipWave) * Constants.dipSwing
            return HeartRateDip.Sample(date: onset.addingTimeInterval(Double(minute) * 60), bpm: (asleep ? Constants.asleepBpm : Constants.awakeBpm) + wave)
        }
        return HeartRateDip(samples: samples, sleepOnset: onset)
    }

    // MARK: - Vitals

    static var vitalMeasures: [BrightDottedRangeChartWidgetV5.Measure] {
        let now = Date.now
        let vitals: [(SleepVitalKind, Double, Double, Double)] = [
            (.restingHeartRate, value(.restingHeartRate, on: now), 44, 54),
            (.heartRateVariability, value(.heartRateVariability, on: now), 52, 74),
            (.respiratoryRate, value(.respiratoryRate, on: now), 13.5, 16.5),
            (.wristTemperature, 0.2, -0.5, 0.5),
            (.bloodOxygen, value(.bloodOxygen, on: now), 95, 100),
        ]
        return vitals.map { kind, raw, low, high in
            BrightDottedRangeChartWidgetV5.Measure(
                label: kind.label,
                systemImage: kind.systemImage,
                iconColor: kind.tint,
                value: kind.display(raw, unit),
                normalRange: kind.display(low, unit) ... max(kind.display(high, unit), kind.display(low, unit)),
                unit: kind.unit(unit),
                decimals: kind == .respiratoryRate || kind == .wristTemperature ? 1 : 0,
                isSigned: kind == .wristTemperature
            )
        }
    }

    // MARK: - Comparison

    static func weeklySlots(_ metric: SleepComparisonMetric) -> [BrightWeeklyComparisonSlotV5] {
        let calendar = BrightChartV5v2Period.calendar
        let today = calendar.startOfDay(for: .now)
        let monday = calendar.dateInterval(of: .weekOfYear, for: today)?.start ?? today
        let todayIndex = (calendar.component(.weekday, from: .now) + 5) % 7
        return Constants.weekdays.enumerated().map { index, label in
            let date = calendar.date(byAdding: .day, value: index, to: monday) ?? monday
            let lastWeek = calendar.date(byAdding: .day, value: index - Constants.weekLength, to: monday) ?? monday
            return BrightWeeklyComparisonSlotV5(
                id: index,
                label: label,
                previous: metric.display(value(metric.chart, on: lastWeek)),
                current: date <= today ? metric.display(value(metric.chart, on: date)) : nil,
                isCurrent: index == todayIndex
            )
        }
    }

    static func trendRows(_ metric: SleepComparisonMetric) -> [BrightTrendRowV5] {
        let periods = [("month", 30), ("threeMonths", 91), ("year", 365)].map { period, days in
            let points: [Double?] = (0 ..< Constants.trendPoints).map { step in
                value(metric.chart, on: day(.now, back: days - days * step / (Constants.trendPoints - 1)))
            }
            let change = (points.last ?? nil).flatMap { last in (points.first ?? nil).map { last - $0 } }
            return BrightTrendPeriodPayload(period: period, change: change, points: points)
        }
        return periods.trendRows { metric.display($0) }
    }

    // MARK: - Consistency

    static var quality: JournalConsistency {
        JournalConsistency(
            start: day(.now, back: Constants.consistencyDays - 1),
            levels: (0 ..< Constants.consistencyDays).map { ($0 * 7 + $0 / 3) % (JournalConsistency.maxLevel + 1) },
            currentStreak: 0,
            longestStreak: 0
        )
    }

    // MARK: - Values

    static func value(_ metric: SleepChartMetric, on date: Date) -> Double {
        let calendar = Calendar.current
        let ordinal = Double(calendar.ordinality(of: .day, in: .era, for: calendar.startOfDay(for: date)) ?? 0)
        let shape = shape(metric)
        let wave = sin(ordinal / Constants.slowPeriod) * Constants.slowShare + sin(ordinal / Constants.fastPeriod) * Constants.fastShare
        let raw = shape.base + shape.swing * wave
        return metric == .sleepScore || metric == .bloodOxygen ? min(raw.rounded(), 100) : raw
    }

    private static func bedtime(_ date: Date) -> Date {
        let calendar = Calendar.current
        let previous = day(date, back: 1)
        let ordinal = calendar.ordinality(of: .day, in: .era, for: previous) ?? 0
        let base = calendar.date(bySettingHour: Constants.bedHour, minute: Constants.bedMinute, second: 0, of: previous) ?? previous
        return base.addingTimeInterval(Double(ordinal % 5) * Constants.bedJitterMinutes * 60)
    }

    private static func stretch(_ date: Date) -> Double {
        let ordinal = Double(Calendar.current.ordinality(of: .day, in: .era, for: Calendar.current.startOfDay(for: date)) ?? 0)
        return 1 + sin(ordinal / Constants.fastPeriod) * Constants.stretchShare
    }

    private static func day(_ date: Date, back days: Int) -> Date {
        let calendar = Calendar.current
        return calendar.date(byAdding: .day, value: -days, to: calendar.startOfDay(for: date)) ?? date
    }

    private static func shape(_ metric: SleepChartMetric) -> (base: Double, swing: Double) {
        switch metric {
        case .timeAsleep: (444, 48)
        case .sleepScore: (78, 12)
        case .restingHeartRate: (49, 4)
        case .heartRateVariability: (63, 10)
        case .respiratoryRate: (15, 1.2)
        case .wristTemperature: (35.6, 0.5)
        case .bloodOxygen: (97, 2)
        }
    }

    private enum Constants {
        static let pattern: [(BrightSleepWidgetV5.Stage, Int)] = [
            (.core, 24), (.deep, 46), (.core, 30), (.rem, 18), (.awake, 4), (.core, 40), (.deep, 34), (.core, 28),
            (.rem, 30), (.awake, 6), (.core, 52), (.rem, 38), (.core, 36), (.deep, 16), (.core, 30), (.rem, 34),
        ]
        static let weekdays = ["M", "T", "W", "T", "F", "S", "S"]
        static let weekLength = 7
        static let bedHour = 22
        static let bedMinute = 30
        static let bedJitterMinutes = 9.0
        static let stretchShare = 0.07
        static let sampleMinutes = 5
        static let dipLeadMinutes = 120
        static let dipTailMinutes = 420
        static let dipWave = 38.0
        static let dipSwing = 3.0
        static let awakeBpm = 68.0
        static let asleepBpm = 52.0
        static let consistencyDays = 90
        static let trendPoints = 10
        static let slowPeriod = 9.0
        static let fastPeriod = 2.3
        static let slowShare = 0.6
        static let fastShare = 0.4
    }
}
