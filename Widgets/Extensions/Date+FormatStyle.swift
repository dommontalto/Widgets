//
//  Date+FormatStyle.swift
//  Widgets
//
//  Created by Dom Montalto on 1/8/2026.
//

import Foundation

extension Locale {
    static let bright = Locale(identifier: "en_NZ")
    private static let brightMonthFirst = Locale(identifier: "en_US")

    static var brightDates: Locale {
        BrightDateOrder.current == .monthDayYear ? brightMonthFirst : bright
    }
}

enum BrightDateOrder: String, CaseIterable, Codable {
    case dayMonthYear
    case monthDayYear

    static let storageKey = "dateOrder"

    static var current: BrightDateOrder {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let order = try? JSONDecoder().decode(BrightDateOrder.self, from: data)
        else { return .dayMonthYear }
        return order
    }

    var title: String {
        switch self {
        case .dayMonthYear: "DD/MM/YYYY"
        case .monthDayYear: "MM/DD/YYYY"
        }
    }
}

extension FormatStyle where Self == Date.FormatStyle {
    static var brightTime: Self { bright.hour(.defaultDigits(amPM: .abbreviated)).minute() }
    static var brightHour: Self { bright.hour(.defaultDigits(amPM: .abbreviated)) }
    static var brightDay: Self { bright.day(.defaultDigits) }
    static var brightWeekday: Self { bright.weekday(.wide) }
    static var brightWeekdayShort: Self { bright.weekday(.abbreviated) }
    static var brightWeekdayInitial: Self { bright.weekday(.narrow) }
    static var brightMonthInitial: Self { bright.month(.narrow) }

    private static var bright: Self { Date.FormatStyle(locale: .bright) }
}

extension FormatStyle where Self == Date.VerbatimFormatStyle {
    static var brightTime24: Self {
        Date.VerbatimFormatStyle(
            format: "\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)",
            timeZone: .current,
            calendar: Calendar(identifier: .gregorian)
        )
    }
}

extension Date {
    static func brightDateRange(_ start: String?, _ end: String?) -> String? {
        guard let start, let end,
              let from = Date(brightDayKey: start) ?? Date(brightISOZoned: start),
              let to = Date(brightDayKey: end) ?? Date(brightISOZoned: end)
        else { return nil }
        return "\(from.formatted(.brightDate)) – \(max(from, to).formatted(.brightDate))"
    }

    static func brightTimeRange(_ start: String?, _ end: String?) -> String? {
        guard let start, let end,
              let from = Date(brightISOZoned: start),
              let to = Date(brightISOZoned: end)
        else { return nil }
        return brightTimeRange(from: from, to: to)
    }

    static func brightTimeRange(from: Date, to: Date) -> String {
        "\(from.formatted(.brightTime)) – \(max(from, to).formatted(.brightTime))"
    }
}

struct BrightSlashDateStyle: FormatStyle {
    func format(_ value: Date) -> String {
        let style: Date.FormatString = switch BrightDateOrder.current {
        case .dayMonthYear: "\(day: .twoDigits)/\(month: .twoDigits)/\(year: .defaultDigits)"
        case .monthDayYear: "\(month: .twoDigits)/\(day: .twoDigits)/\(year: .defaultDigits)"
        }
        return value.formatted(
            Date.VerbatimFormatStyle(format: style, timeZone: .current, calendar: Calendar(identifier: .gregorian))
        )
    }
}

struct BrightDateStyle: FormatStyle {
    func format(_ value: Date) -> String {
        let calendar = Calendar.autoupdatingCurrent
        if calendar.isDateInToday(value) { return "Today" }
        if calendar.isDateInYesterday(value) { return "Yesterday" }
        if calendar.isDateInTomorrow(value) { return "Tomorrow" }

        let base = Date.FormatStyle(locale: .brightDates).day().month(.abbreviated)
        if calendar.isDate(value, equalTo: .now, toGranularity: .year) {
            return value.formatted(base)
        }
        return value.formatted(base.year())
    }
}

struct BrightCalendarDateStyle: FormatStyle {
    func format(_ value: Date) -> String {
        let calendar = Calendar.autoupdatingCurrent
        let day = value.formatted(Date.FormatStyle(locale: .brightDates).day().month(.abbreviated))
        if calendar.isDateInToday(value) { return "Today, \(day)" }
        if calendar.isDateInYesterday(value) { return "Yesterday, \(day)" }
        if calendar.isDateInTomorrow(value) { return "Tomorrow, \(day)" }
        return value.formatted(.brightDate)
    }
}

struct BrightMonthStyle: FormatStyle {
    func format(_ value: Date) -> String {
        let base = Date.FormatStyle(locale: .bright).month(.abbreviated)
        if Calendar.autoupdatingCurrent.isDate(value, equalTo: .now, toGranularity: .year) {
            return value.formatted(base)
        }
        return value.formatted(base.year())
    }
}

struct BrightTimestampStyle: FormatStyle {
    func format(_ value: Date) -> String {
        guard Calendar.autoupdatingCurrent.isDate(value, equalTo: .now, toGranularity: .year) else {
            return value.formatted(.brightDate)
        }
        return "\(value.formatted(.brightDate)), \(value.formatted(.brightTime))"
    }
}

extension FormatStyle where Self == BrightSlashDateStyle {
    static var brightSlashDate: Self { .init() }
}

extension FormatStyle where Self == BrightDateStyle {
    static var brightDate: Self { .init() }
}

extension FormatStyle where Self == BrightCalendarDateStyle {
    static var brightCalendarDate: Self { .init() }
}

extension FormatStyle where Self == BrightMonthStyle {
    static var brightMonth: Self { .init() }
}

extension FormatStyle where Self == BrightTimestampStyle {
    static var brightTimestamp: Self { .init() }
}

extension Date {
    var brightDayKey: String { formatted(Date.dayKeyStyle) }
    var brightISOZoned: String { formatted(Date.isoZonedStyle) }
    var brightISOZonedPrecise: String { formatted(Date.isoZonedPreciseStyle) }
    var brightYearKey: String { String(Calendar.autoupdatingCurrent.component(.year, from: self)) }
    var brightMonthNumber: String { String(format: "%02d", Calendar.autoupdatingCurrent.component(.month, from: self)) }
    var brightLogStamp: String { formatted(Date.logStampStyle) }

    init?(brightDayKey: String) {
        guard let date = try? Date.dayKeyStyle.parse(brightDayKey) else { return nil }
        self = date
    }

    init?(brightISOZoned: String) {
        for style in Date.isoZonedParseStyles {
            if let date = try? style.parse(brightISOZoned) {
                self = date
                return
            }
        }
        return nil
    }

    // Lighthouse also sends minute precision (`isoformat(timespec="minutes")`), with or without an offset.
    init?(lighthouseISO text: String) {
        let seconds = text.replacing(#/^(\d{4}-\d{2}-\d{2}T\d{2}:\d{2})(?=$|Z|[+-])/#) { "\($0.1):00" }
        guard let date = Date(brightISOZoned: seconds) ?? (try? Date.isoStyle.parse(seconds)) else { return nil }
        self = date
    }

    private static var dayKeyStyle: Date.ISO8601FormatStyle {
        Date.ISO8601FormatStyle(timeZone: .current).year().month().day().dateSeparator(.dash)
    }

    private static var isoStyle: Date.ISO8601FormatStyle {
        Date.ISO8601FormatStyle(timeZone: .current)
            .year().month().day()
            .dateSeparator(.dash)
            .dateTimeSeparator(.standard)
            .time(includingFractionalSeconds: false)
    }

    private static var isoZonedStyle: Date.ISO8601FormatStyle {
        isoStyle.timeZone(separator: .colon)
    }

    private static var isoZonedPreciseStyle: Date.ISO8601FormatStyle {
        isoFractionalStyle.timeZone(separator: .colon)
    }

    private static var isoZonedParseStyles: [Date.ISO8601FormatStyle] {
        [
            isoStyle.timeZone(separator: .colon),
            isoStyle.timeZone(separator: .omitted),
            isoFractionalStyle.timeZone(separator: .colon),
            isoFractionalStyle.timeZone(separator: .omitted),
        ]
    }

    private static var isoFractionalStyle: Date.ISO8601FormatStyle {
        Date.ISO8601FormatStyle(timeZone: .current)
            .year().month().day()
            .dateSeparator(.dash)
            .dateTimeSeparator(.standard)
            .time(includingFractionalSeconds: true)
    }

    private static var logStampStyle: Date.VerbatimFormatStyle {
        Date.VerbatimFormatStyle(
            format: "\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits):\(second: .twoDigits) \(day: .twoDigits)/\(month: .twoDigits)/\(year: .defaultDigits)",
            timeZone: .current,
            calendar: Calendar(identifier: .gregorian)
        )
    }
}
