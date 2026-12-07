//
//  BrightDottedLineChartWidgetV5.swift
//  Widgets
//
//  Created by Dom Montalto on 8/10/2026.
//

import Charts
import SwiftUI

// Occasional readings, such as weigh-ins, joined by a line with a dot on each and the
// day under it. The last few readings sit evenly side by side, however many days apart
// they were taken. Medium is the chart; large adds how much it's changed and a note.
struct BrightDottedLineChartWidgetV5: View {
    struct Point: Identifiable, Hashable {
        let date: Date
        let value: Double
        var hasTime = true

        var id: Date { date }
    }

    // A short headline beside the title, e.g. "↓ 0.36kg Weekly AVG".
    struct Trend: Hashable {
        let systemImage: String
        let text: String
    }

    // How far it's moved over a span, e.g. "7d" and "-0.36".
    struct Change: Identifiable, Hashable {
        let span: String
        let value: String

        var id: String { span }
    }

    let appearance: BrightWidgetAppearanceV5
    let subtitle: String
    let points: [Point]
    var trend: Trend?
    // Draws a straight best-fit line through the readings, in the trend's colour.
    var showsTrendLine = false
    var isGoalMet = false
    var changes: [Change] = []
    var note: String?
    let size: BrightWidgetSizeV5
    var allowsSelection = true
    var showsChevron = false
    // A server's chart (Lighthouse) draws every reading in its range, not just the latest few.
    var showsEveryPoint = false

    @State private var selectedIndex: Int?
    // The line draws across the first time the widget shows.
    @State private var isRevealed = false

    @Environment(\.brightWidgetIsEmpty) private var isEmpty

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing1x) {
            HStack(alignment: .top, spacing: .spacing1x) {
                header

                Spacer(minLength: .spacing0x)

                if let trend, !isEmpty {
                    HStack(spacing: .spacing025x) {
                        Image(systemName: trend.systemImage)

                        BrightText(trend.text, size: .body5, color: .defaultCyan)
                    }
                    .font(.standard(size: .body5, weight: .regular))
                    .foregroundStyle(Color.defaultCyan)
                    .lineLimit(1)
                    .padding(.top, .spacing05x)

                    Spacer(minLength: .spacing0x)
                }

                reading

                if showsChevron {
                    Image(systemName: "chevron.right")
                        .font(.standard(size: .subheading2, weight: .medium))
                        .imageScale(.small)
                        .foregroundStyle(Color.lightTextColor)
                        .frame(height: .spacing4x)
                }
            }

            plotArea
                .frame(maxHeight: .infinity)

            if size == .large {
                if !changes.isEmpty {
                    BrightDividerV5()
                        .padding(.horizontal, -.spacing205x)

                    VStack(alignment: .leading, spacing: .spacing1x) {
                        sectionLabel(systemImage: "clock")

                        HStack(alignment: .top, spacing: .spacing0x) {
                            ForEach(changes) { change in
                                changeColumn(change)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                }

                if let note {
                    BrightDividerV5()

                    VStack(alignment: .leading, spacing: .spacing05x) {
                        sectionLabel(systemImage: "arrow.up.and.down.and.sparkles", title: "Affects")

                        BrightText(note, size: .body5, color: .lightTextColor)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(.spacing205x)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .modifier(BrightCardModifierV5(color: .defaultHomeCards))
        .onChange(of: allowsSelection) { _, allows in
            if !allows {
                selectedIndex = nil
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(appearance.title), \(appearance.format(shownPoint?.value ?? 0)) \(appearance.unit ?? "")")
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: .spacing05x) {
            HStack(spacing: .spacing1x) {
                BrightWidgetIconV5(systemImage: appearance.systemImage, style: appearance.iconStyle)

                BrightText(appearance.title, size: .body1)
            }
            .lineLimit(1)

            BrightText(shownSubtitle, size: .body2, color: .lightTextColor)
                .contentTransition(.numericText())
                .animation(.brightSnappy, value: shownSubtitle)
                .lineLimit(1)
        }
    }

    private var shownSubtitle: String {
        guard let selectedIndex, shownPoints.indices.contains(selectedIndex) else { return subtitle }
        let point = shownPoints[selectedIndex]
        return point.hasTime ? point.date.formatted(.brightTimestamp) : point.date.formatted(.brightDate)
    }

    // The held reading, or the latest.
    private var reading: some View {
        HStack(alignment: .firstTextBaseline, spacing: .spacing05x) {
            if isGoalMet {
                Image(ImageNames.circleCheckmarkV5)
                    .resizable()
                    .scaledToFit()
                    .frame(width: Constants.checkmarkSize, height: Constants.checkmarkSize)
                    .alignmentGuide(.firstTextBaseline) { $0[.bottom] - Constants.checkmarkBaselineLift }
            }

            BrightText(isEmpty ? .brightEmptyValue : revealed(appearance.format(shownPoint?.value ?? 0)), size: size == .large ? .standout1 : .standout3)
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(.brightEaseInOut, value: shownPoint)

            if let unit = appearance.unit {
                BrightText(unit, size: .body1, color: .lightTextColor)
            }
        }
        .lineLimit(1)
    }

    // All zeros until revealed, so the number rolls up without changing width.
    private func revealed(_ text: String) -> String {
        isRevealed ? text : text.zeroedDigits
    }

    // MARK: - Plot

    private var plotArea: some View {
        VStack(alignment: .leading, spacing: .spacing05x) {
            HStack(spacing: .spacing1x) {
                VStack(alignment: .leading, spacing: .spacing0x) {
                    axisLabel(domain.upperBound)

                    Spacer(minLength: .spacing0x)

                    axisLabel(domain.lowerBound)
                }
                .frame(width: Constants.axisLabelWidth, alignment: .leading)
                .opacity(isEmpty ? .zero : .opaque)

                chart
            }

            dayLabels
                .padding(.leading, Constants.axisLabelWidth + .spacing1x)
                .opacity(isEmpty ? .zero : .opaque)
        }
    }

    // The readings draw across over a trend line that's already in place, the two charts
    // sharing one scale so they line up.
    private var chart: some View {
        ZStack {
            trendChart

            readings
                .brightDrawRevealV5(isRevealed, following: path)

            selector
        }
        .opacity(isEmpty ? .zero : .opaque)
        .brightRevealV5($isRevealed)
    }

    // The readings from 0 to 1 across and down the scale, for the draw to follow.
    private var path: [CGPoint] {
        let height = domain.upperBound - domain.lowerBound
        guard height > 0 else { return [] }
        return shownPoints.enumerated().map { index, point in
            CGPoint(
                x: Double(index) / Double(max(lastIndex, 1)),
                y: 1 - (point.value - domain.lowerBound) / height
            )
        }
    }

    private var trendChart: some View {
        Chart {
            if showsTrendLine, let fit = trendLine {
                ForEach([(0, fit.start), (lastIndex, fit.end)], id: \.0) { index, value in
                    LineMark(
                        x: .value("Reading", Double(index)),
                        y: .value(appearance.unit ?? "", value),
                        series: .value("Series", "Trend")
                    )
                    .foregroundStyle(Color.defaultCyan)
                    .lineStyle(StrokeStyle(lineWidth: Constants.hairline))
                }
            }
        }
        .chartXScale(domain: 0 ... Double(max(lastIndex, 1)))
        .chartYScale(domain: domain)
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartLegend(.hidden)
    }

    private var readings: some View {
        Chart {
            ForEach(Array(shownPoints.enumerated()), id: \.element) { index, point in
                AreaMark(
                    x: .value("Reading", Double(index)),
                    yStart: .value("Floor", domain.lowerBound),
                    yEnd: .value(appearance.unit ?? "", point.value),
                    series: .value("Series", "Readings")
                )
                .foregroundStyle(
                    LinearGradient(colors: [appearance.tint.opacity(.semiLowOpacity), .clear], startPoint: .top, endPoint: .bottom)
                )

                LineMark(
                    x: .value("Reading", Double(index)),
                    y: .value(appearance.unit ?? "", point.value),
                    series: .value("Series", "Readings")
                )
                .foregroundStyle(appearance.tint)
                .lineStyle(StrokeStyle(lineWidth: Constants.lineWidth))

                PointMark(x: .value("Reading", Double(index)), y: .value(appearance.unit ?? "", point.value))
                    .symbol {
                        Circle()
                            .fill(appearance.tint)
                            .frame(width: Constants.dotDiameter, height: Constants.dotDiameter)
                    }
            }
        }
        .chartXScale(domain: 0 ... Double(max(lastIndex, 1)))
        .chartYScale(domain: domain)
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartLegend(.hidden)
        .modifier(SelectionModifier(isEnabled: allowsSelection, selection: selection))
    }

    private var selector: some View {
        Chart {
            if let markedIndex, let marked = shownPoint {
                BrightSelectorV5(x: Double(markedIndex), value: marked.value)
            }
        }
        .chartXScale(domain: 0 ... Double(max(lastIndex, 1)))
        .chartYScale(domain: domain)
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartLegend(.hidden)
        .opacity(isRevealed ? .opaque : .zero)
        .allowsHitTesting(false)
    }

    private func axisLabel(_ value: Double) -> some View {
        BrightText(appearance.format(value), size: .body5, color: .lightTextColor)
            .monospacedDigit()
            .lineLimit(1)
            .fixedSize()
    }

    // Each reading's day of the month, under its dot.
    private var dayLabels: some View {
        GeometryReader { geometry in
            ForEach(Array(shownPoints.enumerated()), id: \.element) { index, point in
                BrightText(point.date.formatted(.brightDay), size: .body6, color: shownPoint == point ? .textColor : .semiLightTextColor)
                    .monospacedDigit()
                    .fixedSize()
                    .position(x: xPosition(of: index, width: geometry.size.width), y: geometry.size.height / 2)
            }
        }
        .frame(height: Constants.dayLabelHeight)
        .animation(.brightEaseInOut, value: shownPoint)
    }

    private func sectionLabel(systemImage: String, title: String? = nil) -> some View {
        HStack(spacing: .spacing05x) {
            Image(systemName: systemImage)
                .font(.standard(size: .body4, weight: .regular))
                .foregroundStyle(Color.defaultCyan)

            if let title {
                BrightText(title, size: .body5, color: .lightTextColor)
            }
        }
        .lineLimit(1)
    }

    private func changeColumn(_ change: Change) -> some View {
        VStack(alignment: .leading, spacing: .spacing1x) {
            BrightText(change.span, size: .body5, color: .lightTextColor)
                .padding(.horizontal, .spacing1x)
                .padding(.vertical, .spacing025x)
                .background(Capsule().fill(Color.textColor.opacity(.ultraLowOpacity)))

            BrightText(isEmpty ? .brightEmptyValue : change.value, size: .standout3)
                .monospacedDigit()
        }
    }

    // MARK: - Values

    private var shownPoints: [Point] {
        showsEveryPoint ? points : Array(points.suffix(BrightWidgetRangeV5.readingCount))
    }

    private var lastIndex: Int {
        max(shownPoints.count - 1, 0)
    }

    // The held reading's place in line, or the latest's.
    private var markedIndex: Int? {
        shownPoints.isEmpty ? nil : selectedIndex ?? lastIndex
    }

    private var shownPoint: Point? {
        markedIndex.map { shownPoints[$0] }
    }

    // Rounded out to tidy numbers either side, so the readings never touch the edge.
    private var domain: ClosedRange<Double> {
        let values = shownPoints.map(\.value)
        let low = values.min() ?? 0
        let high = values.max() ?? 1
        let spread = max(high - low, 1)
        let magnitude = pow(10, floor(log10(spread)))
        let step = magnitude * Constants.domainStepRatio
        let lower = (low / step).rounded(.down) * step
        let upper = max((high / step).rounded(.up) * step, lower + step)
        return lower ... upper
    }

    // The least-squares line through the readings as they're spaced on the chart, as the
    // values at its two ends.
    private var trendLine: (start: Double, end: Double)? {
        guard shownPoints.count > 1 else { return nil }
        let xs = shownPoints.indices.map(Double.init)
        let ys = shownPoints.map(\.value)
        let count = Double(shownPoints.count)
        let meanX = xs.reduce(0, +) / count
        let meanY = ys.reduce(0, +) / count
        let spread = xs.reduce(0) { $0 + ($1 - meanX) * ($1 - meanX) }
        guard spread > 0 else { return nil }
        let slope = zip(xs, ys).reduce(0) { $0 + ($1.0 - meanX) * ($1.1 - meanY) } / spread
        return (meanY - slope * meanX, meanY + slope * (Double(lastIndex) - meanX))
    }

    private func xPosition(of index: Int, width: CGFloat) -> CGFloat {
        guard lastIndex > 0 else { return 0 }
        return width * CGFloat(index) / CGFloat(lastIndex)
    }

    private enum Constants {
        static let axisLabelWidth: CGFloat = 26
        static let lineWidth: CGFloat = 1
        static let hairline: CGFloat = 0.5
        static let dotDiameter: CGFloat = 7
        static let dayLabelHeight: CGFloat = 12
        static let domainStepRatio = 0.5
        static let checkmarkSize: CGFloat = 18
        static let checkmarkBaselineLift: CGFloat = 3
    }
}

extension BrightDottedLineChartWidgetV5 {
    // MARK: - Holding

    // Snaps the finger to the nearest reading.
    private var selection: Binding<Double?> {
        Binding {
            selectedIndex.map(Double.init)
        } set: { position in
            let index = position.map { min(max(Int($0.rounded()), 0), lastIndex) }
            guard index != selectedIndex else { return }
            selectedIndex = index
            if index != nil {
                BrightHaptic.light.play()
            }
        }
    }

    private struct SelectionModifier: ViewModifier {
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
}

#Preview {
    let now = Date.now
    let weights: [Double] = [84.1, 83.7, 83.8, 83.7, 83.9, 83.5, 83.3, 83.1, 83.0, 82.4]
    let points = weights.enumerated().map { index, value in
        BrightDottedLineChartWidgetV5.Point(date: now.addingTimeInterval(-Double(weights.count - 1 - index) * 86_400), value: value)
    }

    ScrollView {
        VStack(spacing: .spacing205x) {
            BrightDottedLineChartWidgetV5(
                appearance: BrightWidgetAppearanceV5(title: "Weight", systemImage: "scalemass.fill", tint: .defaultPurple, unit: "kg", decimals: 1),
                subtitle: "Today, 8:30 AM",
                points: points,
                trend: .init(systemImage: "arrow.down", text: "0.36kg Weekly AVG"),
                showsTrendLine: true,
                size: .medium
            )
            .frame(width: 363, height: 174)

            BrightDottedLineChartWidgetV5(
                appearance: BrightWidgetAppearanceV5(title: "Weight", systemImage: "scalemass.fill", tint: .defaultPurple, unit: "kg", decimals: 1),
                subtitle: "Today, 8:30 AM",
                points: points,
                trend: .init(systemImage: "arrow.down", text: "0.36kg Weekly AVG"),
                showsTrendLine: true,
                changes: [.init(span: "7d", value: "-0.36"), .init(span: "14d", value: "-0.71"), .init(span: "30d", value: "-1.4")],
                note: "5h sleep. Stress and poor sleep can raise water retention.",
                size: .large
            )
            .frame(width: 363, height: 363)
        }
        .padding(.spacing205x)
    }
    .background(Color.defaultBackground)
}
