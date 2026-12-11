//
//  SleepBarRingsV5.swift
//  Widgets
//
//  Created by Dom Montalto on 30/11/2026.
//

import SwiftUI

struct SleepBarRingsV5: View {
    let segments: [BrightSleepWidgetV5.Segment]
    let asleepMinutes: Int
    let inBedMinutes: Int
    var bedtime: Date?
    var wake: Date?
    var status: String?
    var showsChevron = true
    var cardColor: Color = .defaultCards

    @Environment(\.brightWidgetIsEmpty) private var isEmpty

    private var start: Date { bedtime ?? segments.first?.start ?? .now }
    private var end: Date { wake ?? segments.last?.end ?? .now }

    @State private var selectedSegment: BrightSleepWidgetV5.Segment?

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing3x) {
            HStack(alignment: .top, spacing: .spacing5x) {
                total("Time asleep", systemImage: "zzz", color: .defaultBrightViolet, minutes: asleepMinutes)

                total("Time in bed", systemImage: "bed.double", color: .defaultCyan, minutes: inBedMinutes)

                Spacer(minLength: .spacing0x)

                if showsChevron, !isEmpty {
                    Image(systemName: "chevron.right")
                        .font(.standard(size: .body1, weight: .medium))
                        .foregroundStyle(Color.lightTextColor)
                }
            }

            if let status {
                BrightText(status, size: .body2, color: .lightTextColor)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: .spacing1x) {
                SleepStageBarV5(segments: segments, selected: selectedSegment)
                    .overlay { SleepStageTouchLayerV5(segments: segments, selected: $selectedSegment) }
                    .frame(height: Constants.barHeight)

                ZStack(alignment: .top) {
                    SleepTimelineV5(start: start, end: end)
                        .opacity(selectedSegment == nil ? .opaque : .zero)

                    if let selectedSegment {
                        SleepHeldStageV5(segment: selectedSegment)
                    }
                }
            }
            .animation(.brightEaseInOut, value: selectedSegment)
            .opacity(segments.isEmpty ? .zero : .opaque)
            .frame(height: segments.isEmpty ? .spacing0x : nil)
            .clipped()

            BrightDividerV5()

            HStack(alignment: .top, spacing: .spacing0x) {
                ForEach(Constants.stages, id: \.self) { stage in
                    ring(stage)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(.spacing3x)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .modifier(BrightCardModifierV5(color: cardColor))
    }

    private func total(_ title: String, systemImage: String, color: Color, minutes: Int) -> some View {
        VStack(alignment: .leading, spacing: .spacing1x) {
            BrightText(title, size: .subheading2)

            HStack(alignment: .firstTextBaseline, spacing: .spacing05x) {
                Image(systemName: systemImage)
                    .font(.standard(size: .subheading, weight: .regular))
                    .foregroundStyle(color)
                    .padding(.trailing, .spacing05x)

                BrightText(isEmpty ? .brightEmptyValue : "\(minutes / 60)", size: .standout3)
                    .monospacedDigit()
                BrightText("hr", size: .body2, color: .lightTextColor)
                BrightText(isEmpty ? .brightEmptyValue : "\(minutes % 60)", size: .standout3)
                    .monospacedDigit()
                BrightText("m", size: .body2, color: .lightTextColor)
            }
        }
        .lineLimit(1)
    }

    private func ring(_ stage: BrightSleepWidgetV5.Stage) -> some View {
        let minutes = minutes(in: stage)
        let share = inBedMinutes > 0 ? Double(minutes) / Double(inBedMinutes) : 0
        return VStack(spacing: .spacing1x) {
            BrightText(stage.title, size: .body2, color: .lightTextColor)

            BrightRingV5(progress: share, color: stage.color, size: .small)

            BrightText(minutes < 60 ? "\(minutes)m" : "\(minutes / 60)h \(minutes % 60)m", size: .body2)
                .monospacedDigit()

            BrightText(share.formatted(.percent.precision(.fractionLength(0))), size: .body2, color: .lightTextColor)
                .monospacedDigit()
        }
        .lineLimit(1)
    }

    private func minutes(in stage: BrightSleepWidgetV5.Stage) -> Int {
        let seconds = segments.filter { $0.stage == stage }.reduce(0) { $0 + $1.end.timeIntervalSince($1.start) }
        return Int((seconds / 60).rounded())
    }

    private enum Constants {
        static let barHeight: CGFloat = .spacing7x
        static let stages: [BrightSleepWidgetV5.Stage] = [.awake, .rem, .core, .deep]
    }
}

#Preview {
    let night = SleepViewDemo.night
    SleepBarRingsV5(segments: night.segments, asleepMinutes: night.asleepMinutes, inBedMinutes: night.inBedMinutes)
        .padding(.spacing3x)
        .frame(maxHeight: .infinity)
        .background(Color.defaultBackground)
}
