//
//  LighthouseWaypoints.swift
//  Bright
//
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import Foundation

// `/lighthouse/v2/waypoints` (WP1a, WP1b, WP1.5). Every field is read leniently: a missing one never fails a list.
struct LighthouseWaypoint: Decodable, Equatable, Identifiable, Sendable {
    struct Amount: Decodable, Equatable, Sendable {
        let value: Double?
        let unit: String?
    }

    struct Heading: Decodable, Equatable, Sendable {
        // N, NW, NE, SW, SE; null while there's no judgement yet (`reason` says why).
        let bearing: String?
        let status: String?
        let direction: String?
        let progress: Double?
        // The past week's figure, in the target's unit.
        let actual: Double?
        let reason: String?
        let withheld: Bool?
    }

    let id: String
    let title: String
    let metric: String?
    let metricLabel: String?
    let category: String?
    // increase, decrease or maintain: which way from the baseline the target lies.
    let direction: String?
    let baseline: Amount?
    let target: Amount?
    let startDate: String?
    let targetDate: String?
    let status: String?
    let heading: Heading?
    let notice: String?
    // GET /waypoints/{id} only.
    let checkin: LighthouseServerCheckIn?
    let latestReview: LighthouseWaypointReview?

    var isActive: Bool { status == nil || status == "active" }
    var isAchieved: Bool { status == "achieved" }
    var isOnTrack: Bool { heading?.status == "on_track" }
    // A race goal follows its running plan and has no check-in of its own until plan offers arrive.
    var isRace: Bool { metric == Self.raceMetric }
    private static let raceMetric = "run_race"

    private enum CodingKeys: String, CodingKey {
        case id = "waypoint_id"
        case title, metric, category, direction, baseline, target, status, heading, notice, checkin
        case metricLabel = "metric_label"
        case startDate = "start_date"
        case targetDate = "target_date"
        case latestReview = "latest_review"
    }
}

struct LighthouseWaypointList: Decodable, Equatable, Sendable {
    let waypoints: [LighthouseWaypoint]
    let maxActive: Int?

    // The server lists an achieved waypoint for a week after it's achieved; it follows the active ones.
    var shown: [LighthouseWaypoint] {
        Array(waypoints.filter(\.isActive).prefix(maxActive ?? 3)) + waypoints.filter(\.isAchieved)
    }

    private enum CodingKeys: String, CodingKey {
        case waypoints
        case maxActive = "max_active"
    }
}

struct LighthouseWaypointReview: Decodable, Equatable, Identifiable, Sendable {
    struct Summary: Decodable, Equatable, Sendable {
        let text: String?
    }

    struct Finding: Decodable, Equatable, Sendable {
        let section: String?
        let text: String
        let detail: String?
        // on_track, watch or attention; null when there's no judgement.
        let status: String?
    }

    let id: String
    let threadID: String?
    let trigger: String?
    let frequency: String?
    let summary: Summary?
    let findings: [Finding]
    let adjustments: [LighthouseAdjustment]
    let createdAt: String?

    private enum CodingKeys: String, CodingKey {
        case id = "review_id"
        case threadID = "thread_id"
        case trigger, frequency, summary, findings, adjustments
        case createdAt = "created_at"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        threadID = try container.decodeIfPresent(String.self, forKey: .threadID)
        trigger = try container.decodeIfPresent(String.self, forKey: .trigger)
        frequency = try container.decodeIfPresent(String.self, forKey: .frequency)
        summary = try container.decodeIfPresent(Summary.self, forKey: .summary)
        findings = try container.decodeIfPresent([Finding].self, forKey: .findings) ?? []
        adjustments = try container.decodeIfPresent([LighthouseAdjustment].self, forKey: .adjustments) ?? []
        createdAt = try container.decodeIfPresent(String.self, forKey: .createdAt)
    }
}

struct LighthouseWaypointReviewList: Decodable, Equatable, Sendable {
    let reviews: [LighthouseWaypointReview]
}

// A proposed change from a review: in the review (`state`, `action_id`) and as an `adjustment` chat card.
// Only `target == "waypoint_target"` carries an action; the rest are suggestions.
struct LighthouseAdjustment: Decodable, Equatable, Identifiable, Sendable {
    struct Evidence: Decodable, Equatable, Sendable {
        struct Row: Decodable, Equatable, Sendable {
            let marker: String?
            let value: String?
            let tag: String?
            let status: String?

            private enum CodingKeys: String, CodingKey {
                case marker, value, tag, status
            }

            init(from decoder: Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                marker = try container.decodeLenientString(forKey: .marker)
                value = try container.decodeLenientString(forKey: .value)
                tag = try container.decodeLenientString(forKey: .tag)
                status = try container.decodeIfPresent(String.self, forKey: .status)
            }
        }

        let title: String?
        let period: String?
        let source: String?
        let rows: [Row]
        let note: String?

        private enum CodingKeys: String, CodingKey {
            case title, period, source, rows, note
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            title = try container.decodeIfPresent(String.self, forKey: .title)
            period = try container.decodeIfPresent(String.self, forKey: .period)
            source = try container.decodeIfPresent(String.self, forKey: .source)
            rows = try container.decodeIfPresent([Row].self, forKey: .rows) ?? []
            note = try container.decodeIfPresent(String.self, forKey: .note)
        }
    }

    let id: String
    let waypointID: String?
    let waypointTitle: String?
    let group: String?
    let title: String
    let kind: String?
    let target: String?
    let current: Double?
    let proposed: Double?
    let unit: String?
    // up, down or none.
    let change: String?
    let reason: String?
    let evidence: [Evidence]
    // proposed, suggestion or confirmed.
    let state: String?
    let actionID: String?
    let note: String?

    var isWaypointTarget: Bool { target == "waypoint_target" }

    private enum CodingKeys: String, CodingKey {
        case id = "adjustment_id"
        case waypointID = "waypoint_id"
        case waypointTitle = "waypoint_title"
        case actionID = "action_id"
        case group, title, kind, target, current, proposed, unit, change, reason, evidence, state, note
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        waypointID = try container.decodeIfPresent(String.self, forKey: .waypointID)
        waypointTitle = try container.decodeIfPresent(String.self, forKey: .waypointTitle)
        group = try container.decodeIfPresent(String.self, forKey: .group)
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? ""
        kind = try container.decodeIfPresent(String.self, forKey: .kind)
        target = try container.decodeIfPresent(String.self, forKey: .target)
        current = try? container.decodeIfPresent(Double.self, forKey: .current)
        proposed = try? container.decodeIfPresent(Double.self, forKey: .proposed)
        unit = try container.decodeIfPresent(String.self, forKey: .unit)
        change = try container.decodeIfPresent(String.self, forKey: .change)
        reason = try container.decodeIfPresent(String.self, forKey: .reason)
        evidence = (try? container.decodeIfPresent([Evidence].self, forKey: .evidence)) ?? []
        state = try container.decodeIfPresent(String.self, forKey: .state)
        actionID = try container.decodeIfPresent(String.self, forKey: .actionID)
        note = try container.decodeIfPresent(String.self, forKey: .note)
    }
}

// POST /waypoints/{id}/checkin: the run's thread, or `skipped` (e.g. usage_limit) with no review.
struct LighthouseCheckInRun: Decodable, Equatable, Sendable {
    let threadID: String?
    let reviewID: String?
    let skipped: String?
    let daysNeeded: Int?

    private enum CodingKeys: String, CodingKey {
        case threadID = "thread_id"
        case reviewID = "review_id"
        case skipped
        case daysNeeded = "days_needed"
    }
}

struct LighthouseWaypointDeleted: Decodable, Equatable, Sendable {
    let deleted: Int?
}

// PATCH /waypoints/{id}. `targetDate` sends null when `clearsTargetDate` is set, which ends the check-in never.
struct LighthouseWaypointChange: Encodable, Equatable, Sendable {
    var frequency: String?
    var targetDate: String?
    var clearsTargetDate = false

    private enum CodingKeys: String, CodingKey {
        case frequency
        case targetDate = "target_date"
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(frequency, forKey: .frequency)
        if clearsTargetDate {
            try container.encodeNil(forKey: .targetDate)
        } else {
            try container.encodeIfPresent(targetDate, forKey: .targetDate)
        }
    }
}

extension KeyedDecodingContainer {
    // A number or a string, as text ("7,689" stays as sent; 7689.0 becomes "7689").
    func decodeLenientString(forKey key: Key) throws -> String? {
        if let text = try? decodeIfPresent(String.self, forKey: key) { return text }
        guard let number = try? decodeIfPresent(Double.self, forKey: key) else { return nil }
        return number.rounded() == number ? String(Int(number)) : String(number)
    }
}
