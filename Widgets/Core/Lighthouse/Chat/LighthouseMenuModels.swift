//
//  LighthouseMenuModels.swift
//  Bright
//
//  Created by Dom Montalto on 4/9/2026.
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI

nonisolated struct LighthouseHistoryEntry: Identifiable {
    let id = UUID()
    var title: String
    let when: String
    var isPinned = false
    var threadID: String?

    static let placeholders = ["Planning this week's training", "How did I sleep last night", "Protein ideas for lunch", "Why is my resting heart rate up"].map {
        LighthouseHistoryEntry(title: $0, when: "Placeholder")
    }
}

nonisolated enum LighthouseCheckInFrequency: String, CaseIterable, Identifiable, Hashable {
    case daily = "Daily"
    case weekly = "Weekly"
    case monthly = "Monthly"

    var id: String { rawValue }
    var title: String { rawValue }
}

nonisolated enum LighthouseWeekday: Int, CaseIterable, Identifiable, Hashable {
    case sunday = 1
    case monday, tuesday, wednesday, thursday, friday, saturday

    var id: Int { rawValue }

    @MainActor var title: String { date.formatted(.brightWeekdayShort) }

    private var date: Date {
        let calendar = Calendar.autoupdatingCurrent
        let weekStart = calendar.dateInterval(of: .weekOfYear, for: .now)?.start ?? .now
        return calendar.date(bySetting: .weekday, value: rawValue, of: weekStart) ?? weekStart
    }
}

nonisolated struct LighthouseCheckIn: Identifiable, Hashable {
    let id = UUID()
    var title: String
    var frequency: LighthouseCheckInFrequency
    var weekday: LighthouseWeekday
    var dayOfMonth: Int
    var time: Date
    var detail: String
    var isOn: Bool
    // Set for a check-in the engine holds.
    var serverID: String?
    var endsAt: Date?
    var lastThreadID: String?
    var nextRunAt: Date?
    // A waypoint's check-in: daily or weekly only, its end is the waypoint's target date.
    var waypointID: String?
    var endsAtCleared = false

    static let placeholders = [
        LighthouseCheckIn(title: "Morning readiness", frequency: .daily, weekday: .monday, dayOfMonth: 1, time: .now, detail: "Every day\nSleep, recovery", isOn: true),
        LighthouseCheckIn(title: "Weekly training review", frequency: .weekly, weekday: .sunday, dayOfMonth: 1, time: .now, detail: "Every week\nExercise, nutrition", isOn: true),
    ]
}

// One step of a reply's reasoning. `depth` nests it under the step before,
// and the waypoint is the goal the chain arrives at.
nonisolated struct LighthouseThoughtStep: Identifiable {
    var id = UUID()
    let symbol: String
    let title: String
    // What the model was doing at this step, in its own words.
    let detail: String
    var tint: Color = .semiLightTextColor
    var depth = 0
    var isWaypoint = false
    var isExpandable = false
    var references: [LighthouseThoughtReference] = []
    // How long a real step took, shown after its title.
    var timing: String?
}

nonisolated struct LighthouseThoughtReference: Identifiable {
    let id = UUID()
    let title: String
    let source: String
    let url: URL
}
