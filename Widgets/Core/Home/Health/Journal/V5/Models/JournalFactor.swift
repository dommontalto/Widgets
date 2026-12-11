//
//  JournalFactor.swift
//  Widgets
//

import SwiftUI

struct JournalConsistency {
    let start: Date
    let levels: [Int]
    let currentStreak: Int
    let longestStreak: Int

    static let maxLevel = 4

    static func empty(days: Int = 90, now: Date = .now) -> JournalConsistency {
        let today = Calendar.current.startOfDay(for: now)
        let start = Calendar.current.date(byAdding: .day, value: -(days - 1), to: today) ?? today
        return JournalConsistency(start: start, levels: Array(repeating: 0, count: days), currentStreak: 0, longestStreak: 0)
    }

    static let scale: [Color] = [.ultraLowOpacity, .veryLowOpacity, .lowOpacity, .mediumOpacity, .opaque].map { Color.defaultCyan.opacity($0) }

    var months: [BrightConsistencyMonth] {
        let calendar = Calendar.current
        var result: [BrightConsistencyMonth] = []
        var name = ""
        var days: [AnyShapeStyle?] = []

        func close() {
            guard !days.isEmpty else { return }
            let columns = stride(from: 0, to: days.count, by: 7).map { start in
                Array(days[start ..< min(start + 7, days.count)])
            }
            result.append(BrightConsistencyMonth(name: name, columns: columns))
        }

        for (offset, level) in levels.enumerated() {
            guard let date = calendar.date(byAdding: .day, value: offset, to: start) else { continue }
            if offset == 0 || calendar.component(.day, from: date) == 1 {
                close()
                name = date.formatted(.brightMonth)
                days = Array(repeating: nil, count: (calendar.component(.weekday, from: date) + 5) % 7)
            }
            days.append(AnyShapeStyle(Self.scale[min(max(level, 0), Self.scale.count - 1)]))
        }
        close()
        return result
    }
}
