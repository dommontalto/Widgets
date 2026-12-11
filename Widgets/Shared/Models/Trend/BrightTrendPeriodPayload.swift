//
//  BrightTrendPeriodPayload.swift
//  Widgets
//
//  Created by Dom Montalto on 1/12/2026.
//

import Foundation

struct BrightTrendPeriodPayload: Codable, Equatable, Hashable {
    let period: String
    let change: Double?
    let points: [Double?]?
}

extension Array where Element == BrightTrendPeriodPayload {
    func trendRows(scale: (Double) -> Double = { $0 }) -> [BrightTrendRowV5] {
        compactMap { payload in
            guard let title = BrightTrendRowV5.title(for: payload.period) else { return nil }
            return BrightTrendRowV5(
                id: payload.period,
                title: title,
                change: payload.change.map(scale),
                points: (payload.points ?? []).map { $0.map(scale) }
            )
        }
    }
}
