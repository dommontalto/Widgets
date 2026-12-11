//
//  LighthouseCheckIns.swift
//  Bright
//
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import Foundation

// The check-ins sheet's data: the engine's check-ins, each change
// shown at once and rolled back if the server refuses it.
@MainActor @Observable
final class LighthouseCheckInsModel {
    private let client: LighthouseClient
    private(set) var checkIns: [LighthouseCheckIn] = []
    private(set) var isLoading = false
    private(set) var didLoad = false
    var errorMessage: String?

    var isFirstLoad: Bool {
        !didLoad && checkIns.isEmpty
    }

    init(client: LighthouseClient) {
        self.client = client
    }

    func load() async {
        isLoading = true
        defer {
            isLoading = false
            didLoad = true
        }
        do {
            checkIns = try await client.checkIns().map(Self.checkIn)
            errorMessage = nil
        } catch {
            errorMessage = (error as? LighthouseError ?? .transport).userMessage
        }
    }

    func setOn(_ isOn: Bool, for checkIn: LighthouseCheckIn) {
        guard let id = checkIn.serverID else { return }
        replace(checkIn.serverID) { $0.isOn = isOn }
        Task {
            do {
                let stored = try await client.updateCheckIn(id: id, .init(enabled: isOn))
                replace(id) { $0 = Self.checkIn(stored) }
            } catch {
                replace(id) { $0.isOn = !isOn }
                errorMessage = (error as? LighthouseError ?? .transport).userMessage
            }
        }
    }

    func save(_ checkIn: LighthouseCheckIn) async {
        do {
            // A waypoint's frequency and end go through the waypoint, which moves its check-in with it.
            if let waypointID = checkIn.waypointID {
                _ = try await client.updateWaypoint(id: waypointID, Self.waypointChange(checkIn))
                await load()
                return
            }
            let body = Self.change(checkIn)
            if let id = checkIn.serverID {
                let stored = try await client.updateCheckIn(id: id, body)
                replace(id) { $0 = Self.checkIn(stored) }
            } else {
                checkIns.append(Self.checkIn(try await client.createCheckIn(body)))
            }
            errorMessage = nil
        } catch {
            errorMessage = (error as? LighthouseError ?? .transport).userMessage
        }
    }

    // A waypoint's check-in goes with its waypoint: deleting it deletes the waypoint (and its reviews).
    func delete(_ checkIn: LighthouseCheckIn) async {
        guard let id = checkIn.serverID else { return }
        let before = checkIns
        checkIns.removeAll { $0.serverID == id }
        do {
            if let waypointID = checkIn.waypointID {
                try await client.deleteWaypoint(id: waypointID)
                return
            }
            try await client.deleteCheckIn(id: id)
        } catch LighthouseError.notFound {
            return
        } catch {
            checkIns = before
            errorMessage = (error as? LighthouseError ?? .transport).userMessage
        }
    }

    private func replace(_ id: String?, _ change: (inout LighthouseCheckIn) -> Void) {
        guard let index = checkIns.firstIndex(where: { $0.serverID == id }) else { return }
        change(&checkIns[index])
    }

    // MARK: - Mapping

    static func checkIn(_ stored: LighthouseServerCheckIn) -> LighthouseCheckIn {
        let schedule = stored.schedule
        let topic = [stored.topic?.categories?.map(categoryName).joined(separator: ", "), stored.topic?.focus]
            .compactMap { $0?.isEmpty == false ? $0 : nil }
            .joined(separator: " · ")
        let detail = [schedule.text, topic.isEmpty ? nil : topic.capitalizedFirstLetter(), stored.disabledReason]
            .compactMap { $0 }
            .joined(separator: "\n")
        return LighthouseCheckIn(
            title: stored.title,
            frequency: frequency(stored.frequency ?? schedule.kind),
            weekday: weekday(server: schedule.weekday ?? 0),
            dayOfMonth: schedule.day ?? 1,
            time: time(schedule.time),
            detail: detail,
            isOn: stored.enabled,
            serverID: stored.id,
            // A waypoint's check-in ends at the midnight after its target date; the row shows that date.
            endsAt: stored.endsAt.flatMap { Date(lighthouseISO: $0) }.map { stored.waypointID == nil ? $0 : $0.addingTimeInterval(-1) },
            lastThreadID: stored.lastThreadID,
            nextRunAt: stored.nextRunAt.flatMap { Date(lighthouseISO: $0) },
            waypointID: stored.waypointID
        )
    }

    // The detail line is ours (schedule and topic in words), so only the edited fields are sent.
    static func change(_ checkIn: LighthouseCheckIn) -> LighthouseCheckInChange {
        var body = LighthouseCheckInChange(
            title: checkIn.title,
            kind: checkIn.frequency.rawValue.lowercased(),
            time: hhmm(checkIn.time),
            timezone: TimeZone.autoupdatingCurrent.identifier,
            endsAt: checkIn.endsAt?.brightISOZoned,
            clearsEndsAt: checkIn.serverID != nil && checkIn.endsAt == nil && checkIn.endsAtCleared
        )
        switch checkIn.frequency {
        case .daily: break
        case .weekly: body.weekday = serverWeekday(checkIn.weekday)
        case .monthly: body.day = checkIn.dayOfMonth
        }
        if checkIn.serverID == nil {
            body.categories = []
            body.focus = checkIn.detail.isEmpty ? nil : checkIn.detail
        }
        return body
    }

    static func waypointChange(_ checkIn: LighthouseCheckIn) -> LighthouseWaypointChange {
        LighthouseWaypointChange(
            frequency: checkIn.frequency == .daily ? "daily" : "weekly",
            targetDate: checkIn.endsAt?.brightDayKey,
            clearsTargetDate: checkIn.endsAt == nil && checkIn.endsAtCleared
        )
    }

    static func frequency(_ kind: String) -> LighthouseCheckInFrequency {
        switch kind {
        case "daily": .daily
        case "monthly": .monthly
        default: .weekly
        }
    }

    // The server counts weekdays from Monday = 0; the app's follow Calendar, Sunday = 1.
    static func weekday(server: Int) -> LighthouseWeekday {
        LighthouseWeekday(rawValue: (server + 1) % 7 + 1) ?? .monday
    }

    static func serverWeekday(_ weekday: LighthouseWeekday) -> Int {
        (weekday.rawValue + 5) % 7
    }

    static func time(_ hhmm: String) -> Date {
        let parts = hhmm.split(separator: ":").compactMap { Int($0) }
        let calendar = Calendar.autoupdatingCurrent
        return calendar.date(bySettingHour: parts.first ?? 8, minute: parts.count > 1 ? parts[1] : 0, second: 0, of: .now) ?? .now
    }

    static func hhmm(_ date: Date) -> String {
        let parts = Calendar.autoupdatingCurrent.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", parts.hour ?? 0, parts.minute ?? 0)
    }

    private static func categoryName(_ category: String) -> String {
        switch category {
        case "weight_body": "weight"
        case "biomarkers_documents": "lab results"
        case "cycle_reproductive": "cycle"
        case "mental_health_medication": "mental health"
        default: category
        }
    }
}
