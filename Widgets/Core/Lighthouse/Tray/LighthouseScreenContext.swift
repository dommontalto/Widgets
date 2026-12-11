//
//  LighthouseScreenContext.swift
//  Bright
//
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI

// The screens the server reads before it answers; the ids are the server's (screen_context.py SCREENS).
enum LighthouseScreenID: String, Codable, Sendable {
    case labReport = "vault.lab_report"
    case marker = "vault.marker"
    case genome
    case genomeCategory = "genome.category"
    case genomeMarker = "genome.marker"
    case sleep
    case heart
    case homeHealth = "home.health"
    case waypoint = "home.waypoint"
    case activity, intake, macros, micros, hydration, weight, scores, exercise, daily, vault, cycle, labs, settings, atlas
    case exerciseLibrary = "exercise.library"
    case labsTest = "labs.test"
    case labsOrders = "labs.orders"
    case labsOrder = "labs.order"
    // The person left the screen this chat last sent: nothing before it is theirs to ask about.
    case noScreen = "none"
}

extension LighthouseScreenID {
    static let everywhere: Set<Self> = [.labReport, .marker, .genome, .genomeCategory, .genomeMarker, .sleep, .heart, .homeHealth]
}

// What the person is looking at, sent with a question as `screen_context`: ids and days only, never a value.
struct LighthouseScreenContext: Encodable, Equatable, Sendable {
    let v = 1
    let screen: LighthouseScreenID
    var entity = Entity()
    var date: Date?
    var range: ClosedRange<Date>?
    var rangeLabel: String?
    var tab: String?
    var demo = false

    static let noScreen = LighthouseScreenContext(screen: .noScreen)

    // A chart screen: the day shown and, past one day, the period its graph tab shows.
    static func chart(_ screen: LighthouseScreenID, graph: GraphTab, tab: String? = nil, day: Date = .now) -> Self {
        var context = LighthouseScreenContext(screen: screen, date: day, tab: tab)
        let span = switch graph {
        case .daily: 0
        case .weekly: 6
        case .monthly: 29
        case .threeMonth: 89
        case .yearly: 364
        }
        if span > 0, let start = Calendar.current.date(byAdding: .day, value: -span, to: day) {
            context.range = start ... day
            context.rangeLabel = graph.rawValue
        }
        return context
    }

    struct Entity: Encodable, Equatable, Sendable {
        var documentID: String?
        var marker: String?
        var genomeCategory: String?
        var genomeMarker: String?
        var reportID: String?
        var panelID: String?
        var waypointID: String?
        var programID: String?
        var exerciseName: String?
        var orderID: String?
        var labTestID: String?

        private enum CodingKeys: String, CodingKey {
            case marker
            case waypointID = "waypoint_id"
            case programID = "program_id"
            case exerciseName = "exercise_name"
            case orderID = "order_id"
            case labTestID = "lab_test_id"
            case documentID = "document_id"
            case genomeCategory = "genome_category"
            case genomeMarker = "genome_marker"
            case reportID = "report_id"
            case panelID = "panel_id"
        }
    }

    private enum CodingKeys: String, CodingKey {
        case v, screen, entity, date, range, tab, demo
    }

    private struct DayRange: Encodable {
        let start: String
        let end: String
        let label: String?
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(v, forKey: .v)
        try container.encode(screen, forKey: .screen)
        try container.encode(entity, forKey: .entity)
        try container.encodeIfPresent(date?.brightDayKey, forKey: .date)
        try container.encodeIfPresent(range.map { DayRange(start: $0.lowerBound.brightDayKey, end: $0.upperBound.brightDayKey,
                                                          label: rangeLabel) }, forKey: .range)
        try container.encodeIfPresent(tab, forKey: .tab)
        try container.encode(demo, forKey: .demo)
    }

    // Days, not instants: a screen that only moved within its day hasn't changed.
    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.screen == rhs.screen && lhs.entity == rhs.entity && lhs.date?.brightDayKey == rhs.date?.brightDayKey
            && lhs.range?.lowerBound.brightDayKey == rhs.range?.lowerBound.brightDayKey
            && lhs.range?.upperBound.brightDayKey == rhs.range?.upperBound.brightDayKey
            && lhs.rangeLabel == rhs.rangeLabel && lhs.tab == rhs.tab && lhs.demo == rhs.demo
    }
}

// The latest screen in the selected tab wins: a tab or pager page going out of view doesn't always say so.
@MainActor @Observable
final class LighthouseScreens {
    static let shared = LighthouseScreens()

    var selectedTab: TabBarTab = .home
    // GET /screens for this person, by id: an id the server doesn't list is never sent (it would count against the cap).
    var listed: [String: LighthouseScreenInfo] = [:]
    private var published: [(id: UUID, tab: TabBarTab, context: LighthouseScreenContext)] = []

    var current: LighthouseScreenContext? {
        published.last { $0.tab == selectedTab }?.context
    }

    // Before /screens has answered, only the screens every screen_context server reads.
    func sendable(_ context: LighthouseScreenContext) -> LighthouseScreenContext? {
        if listed.isEmpty {
            return LighthouseScreenID.everywhere.contains(context.screen) ? context : nil
        }
        return listed[context.screen.rawValue] == nil ? nil : context
    }

    var starters: [String] {
        if let screen = current.flatMap({ listed[$0.screen.rawValue]?.starters }), !screen.isEmpty { return screen }
        if let home = listed[LighthouseScreenID.homeHealth.rawValue]?.starters, !home.isEmpty { return home }
        return Self.fallbackStarters
    }

    private static let fallbackStarters = [
        "How am I tracking this week?",
        "What should I focus on today?",
        "Summarise my recent health trends",
    ]

    func publish(_ id: UUID, _ context: LighthouseScreenContext?, in tab: TabBarTab) {
        if let context, let last = published.last, last.id == id, last.tab == tab, last.context == context { return }
        guard context != nil || published.contains(where: { $0.id == id }) else { return }
        published.removeAll { $0.id == id }
        if let context {
            published.append((id, tab, context))
        }
    }

    func withdraw(_ id: UUID) {
        guard published.contains(where: { $0.id == id }) else { return }
        published.removeAll { $0.id == id }
    }
}

extension View {
    // A question asked from the tray while this shows reads the screen first.
    func lighthouseScreen(_ context: LighthouseScreenContext?) -> some View {
        modifier(LighthouseScreenModifier(context: context))
    }
}

private struct LighthouseScreenModifier: ViewModifier {
    let context: LighthouseScreenContext?

    @State private var id = UUID()
    @State private var tab: TabBarTab?

    func body(content: Content) -> some View {
        content
            .onAppear {
                let screens = LighthouseScreens.shared
                tab = tab ?? screens.selectedTab
                screens.publish(id, context, in: tab ?? screens.selectedTab)
            }
            .onDisappear { LighthouseScreens.shared.withdraw(id) }
            .onChange(of: context) {
                guard let tab else { return }
                LighthouseScreens.shared.publish(id, context, in: tab)
            }
    }
}
