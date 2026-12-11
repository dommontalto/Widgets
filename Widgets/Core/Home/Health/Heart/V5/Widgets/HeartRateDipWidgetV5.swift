//
//  HeartRateDipWidgetV5.swift
//  Widgets
//
//  Created by Dom Montalto on 03/12/2026.
//

import Charts
import SwiftUI

struct HeartRateDipWidgetV5: View {
    let dip: HeartRateDip
    var subtitle: String?
    var cardColor: Color = .defaultCards
    var allowsSelection = true

    @Environment(\.brightWidgetIsEmpty) private var isEmpty
    @State private var isRevealed = false
    @State private var selectedPosition: Double?

    private var lowest: Double { (dip.samples.map(\.bpm).min() ?? 0) - Constants.padding }

    private var highest: Double { (dip.samples.map(\.bpm).max() ?? 0) + Constants.padding }

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing2x) {
            VStack(alignment: .leading, spacing: .spacing05x) {
                header

                if let subtitle {
                    BrightText(subtitle, size: .body2, color: .lightTextColor)
                        .lineLimit(1)
                }
            }

            HStack(alignment: .firstTextBaseline, spacing: .spacing05x) {
                BrightText(selectedSample.map { "\(Int($0.bpm.rounded()))" } ?? (isEmpty ? .brightEmptyValue : percent(dip.dip)), size: .standout1)
                    .monospacedDigit()
                    .contentTransition(.numericText())

                BrightText(selectedSample == nil ? "%" : "bpm", size: .body2, color: .lightTextColor)

                if let selectedSample {
                    BrightText(selectedSample.date.formatted(.brightTime), size: .body4, color: .lightTextColor)
                        .padding(.leading, .spacing05x)
                        .monospacedDigit()
                }
            }
            .animation(.brightSnappy, value: selectedSample?.date)

            chart
                .frame(height: Constants.chartHeight)
                .opacity(isEmpty ? .zero : .opaque)
                .allowsHitTesting(!isEmpty)

            labels
        }
        .padding(.spacing3x)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .modifier(BrightCardModifierV5(color: cardColor))
        .brightRevealV5($isRevealed)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isEmpty ? "Heart Rate Dip, \(status)" : "Heart Rate Dip, \(percent(dip.dip)) percent, \(status)")
    }

    private var header: some View {
        HStack(spacing: .spacing1x) {
            Image(systemName: "arrow.down.heart.fill")
                .font(.standard(size: .subheading, weight: .regular))
                .foregroundStyle(Color.defaultRed)
                .frame(width: .spacing4x, height: .spacing4x)

            BrightText("Heart Rate Dip", size: .body1)
                .lineLimit(1)

            Spacer(minLength: .spacing1x)

            BrightText(status, size: .body2, color: .semiLightTextColor)
                .lineLimit(1)

            if !isEmpty, let mark = dip.tone.mark {
                Image(systemName: mark.symbol)
                    .symbolRenderingMode(.palette)
                    .font(.standard(size: .subheading, weight: .regular))
                    .foregroundStyle(Color.white, mark.color)
            }
        }
    }

    private var chart: some View {
        Chart {
            ForEach([0, Constants.middle, 1], id: \.self) { position in
                RuleMark(x: .value("Time", position))
                    .foregroundStyle(Color.textColor.opacity(.minimalOpacity))
                    .lineStyle(StrokeStyle(lineWidth: Constants.gridWidth))
            }

            RuleMark(y: .value("Middle", (lowest + highest) / 2))
                .foregroundStyle(Color.textColor.opacity(.minimalOpacity))
                .lineStyle(StrokeStyle(lineWidth: Constants.gridWidth, dash: [Constants.dash, Constants.dash]))

            shading(dip.awake, average: dip.awakeAverage)
            shading(dip.asleep, average: dip.asleepAverage)

            ForEach(dip.samples) { sample in
                LineMark(x: .value("Time", position(sample.date)), y: .value("BPM", isRevealed ? sample.bpm : lowest))
                    .foregroundStyle(Color.defaultRed)
                    .lineStyle(StrokeStyle(lineWidth: Constants.lineWidth))
            }

            averageLine(dip.awake, average: dip.awakeAverage)
            averageLine(dip.asleep, average: dip.asleepAverage)

            if let selectedSample {
                RuleMark(x: .value("Held", position(selectedSample.date)))
                    .foregroundStyle(Color.textColor.opacity(.semiLowOpacity))
                    .lineStyle(StrokeStyle(lineWidth: Constants.gridWidth))

                PointMark(x: .value("Held", position(selectedSample.date)), y: .value("BPM", selectedSample.bpm))
                    .foregroundStyle(Color.defaultRed)
                    .symbolSize(Constants.pointSize)
            }
        }
        .chartXScale(domain: 0.0 ... 1.0)
        .chartYScale(domain: lowest ... highest)
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .modifier(HoldModifier(isEnabled: allowsSelection, selection: selection))
        .onChange(of: allowsSelection) { _, allows in
            if !allows { selectedPosition = nil }
        }
        .animation(.brightDraw, value: isRevealed)
    }

    @ChartContentBuilder
    private func shading(_ samples: [HeartRateDip.Sample], average: Double) -> some ChartContent {
        if let first = samples.first, let last = samples.last {
            RectangleMark(
                xStart: .value("Start", position(first.date)),
                xEnd: .value("End", position(last.date)),
                yStart: .value("Low", lowest),
                yEnd: .value("Average", isRevealed ? average : lowest)
            )
            .foregroundStyle(
                LinearGradient(
                    colors: [Color.defaultRed.opacity(.veryLowOpacity), Color.defaultRed.opacity(.zero)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
    }

    @ChartContentBuilder
    private func averageLine(_ samples: [HeartRateDip.Sample], average: Double) -> some ChartContent {
        if let first = samples.first, let last = samples.last {
            RuleMark(
                xStart: .value("Start", position(first.date)),
                xEnd: .value("End", position(last.date)),
                y: .value("Average", average)
            )
            .foregroundStyle(Color.defaultRed)
            .lineStyle(StrokeStyle(lineWidth: Constants.gridWidth))
            .opacity(isRevealed ? .opaque : .zero)
            .annotation(position: .top, alignment: .center, spacing: .spacing0x) {
                BrightText("\(Int(average.rounded())) BPM AVG", size: .subheading2)
                    .monospacedDigit()
                    .opacity(isRevealed ? .opaque : .zero)
            }
        }
    }

    private var labels: some View {
        HStack(alignment: .top, spacing: .spacing0x) {
            label(dip.start, phase: "Awake", alignment: .leading)

            Spacer(minLength: .spacing0x)

            label(dip.end, phase: "Asleep +1hr", alignment: .trailing)
        }
        .overlay(alignment: .top) {
            label(dip.sleepOnset, phase: "Asleep", alignment: .center)
        }
    }

    private func label(_ date: Date, phase: String, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: .spacing05x) {
            BrightText(isEmpty ? .brightEmptyValue : date.formatted(.brightTime), size: .body4)
                .monospacedDigit()

            BrightText(phase.uppercased(), size: .body4, color: .lightTextColor)
        }
        .lineLimit(1)
    }

    private var status: String {
        isEmpty ? String(localized: "Not enough data yet") : dip.status
    }

    private var selectedSample: HeartRateDip.Sample? {
        guard !isEmpty, let selectedPosition else { return nil }
        let selectedDate = date(at: selectedPosition)
        return dip.samples.min {
            abs($0.date.timeIntervalSince(selectedDate)) < abs($1.date.timeIntervalSince(selectedDate))
        }
    }

    private func position(_ date: Date) -> Double {
        let awake = dip.sleepOnset.timeIntervalSince(dip.start)
        let asleep = dip.end.timeIntervalSince(dip.sleepOnset)
        let offset = date.timeIntervalSince(dip.sleepOnset)
        if offset < 0 {
            return awake > 0 ? Constants.middle + Constants.middle * offset / awake : 0
        }
        return asleep > 0 ? Constants.middle + Constants.middle * offset / asleep : 1
    }

    private func date(at position: Double) -> Date {
        let span = position < Constants.middle
            ? dip.sleepOnset.timeIntervalSince(dip.start)
            : dip.end.timeIntervalSince(dip.sleepOnset)
        return dip.sleepOnset.addingTimeInterval(span * (position - Constants.middle) / Constants.middle)
    }

    private var selection: Binding<Double?> {
        Binding {
            selectedPosition
        } set: { newPosition in
            let previous = selectedSample?.date
            selectedPosition = newPosition
            if let current = selectedSample?.date, current != previous {
                BrightHaptic.light.play()
            }
        }
    }

    private struct HoldModifier: ViewModifier {
        let isEnabled: Bool
        let selection: Binding<Double?>

        func body(content: Content) -> some View {
            if isEnabled {
                content.chartXSelection(value: selection)
            } else {
                content
            }
        }
    }

    private func percent(_ share: Double) -> String {
        (share * 100).formatted(.number.precision(.fractionLength(0)))
    }

    private enum Constants {
        static let chartHeight: CGFloat = 150
        static let padding = 4.0
        static let lineWidth: CGFloat = 1
        static let gridWidth: CGFloat = 1
        static let dash: CGFloat = 3
        static let pointSize: CGFloat = 40
        static let middle = 0.5
    }
}

#Preview {
    HeartRateDipWidgetV5(dip: .placeholder)
        .padding(.spacing3x)
        .background(Color.defaultBackground)
}
