//
//  SleepStageTouchLayerV5.swift
//  Widgets
//
//  Created by Dom Montalto on 03/12/2026.
//

import Charts
import SwiftUI

struct SleepStageTouchLayerV5: View {
    let segments: [BrightSleepWidgetV5.Segment]
    @Binding var selected: BrightSleepWidgetV5.Segment?

    var body: some View {
        if let first = segments.first, let last = segments.last {
            Chart {
                PointMark(x: .value("Time", first.start), y: .value("Floor", 0))
                    .opacity(.zero)
            }
            .chartXScale(domain: first.start ... max(last.end, first.start.addingTimeInterval(1)))
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .chartLegend(.hidden)
            .chartXSelection(value: selection)
        }
    }

    private var selection: Binding<Date?> {
        Binding {
            selected?.start
        } set: { date in
            let segment = date.flatMap { date in
                segments.last { $0.start <= date } ?? segments.first
            }
            guard segment != selected else { return }
            selected = segment
            if segment != nil {
                BrightHaptic.light.play()
            }
        }
    }
}

struct SleepHeldStageV5: View {
    let segment: BrightSleepWidgetV5.Segment

    var body: some View {
        HStack(spacing: .spacing0x) {
            HStack(spacing: .spacing05x) {
                BrightText(segment.stage.title, size: .body2, color: segment.stage.color)
                    .contentTransition(.numericText())

                BrightText(duration, size: .body2, color: segment.stage.color)
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }

            Spacer(minLength: .spacing1x)

            BrightText(Date.brightTimeRange(from: segment.start, to: segment.end), size: .body2, color: .semiLightTextColor)
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .lineLimit(1)
    }

    private var duration: String {
        let minutes = Int((segment.end.timeIntervalSince(segment.start) / 60).rounded())
        return minutes < 60 ? "\(minutes) m" : "\(minutes / 60) h \(minutes % 60) m"
    }
}
