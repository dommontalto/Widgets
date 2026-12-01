//
//  BrightVerticalBarChartWidgetV5.swift
//  Widgets
//
//  Created by Dom Montalto on 7/10/2026.
//

import Charts
import SwiftUI

// A bar for each hour or each day of the chosen range. Any part of a bar above the
// target turns orange; the week draws a single dashed line at its average.
struct BrightVerticalBarChartWidgetV5: View {
    struct Bar: Identifiable, Hashable {
        let index: Int
        // Nil for a slot that hasn't happened yet.
        let value: Double?
        // This slot's own limit, such as the day's calorie allowance, in place of the chart's target.
        var target: Double?
        // The share spent at rest, drawn in the fill in front; the rest of the bar rises
        // behind it in orange, fading down into it. Zero makes the whole bar orange.
        var rest: Double?
        // Parts stacked from the floor up, such as the day's carbs, fat and protein. Their
        // colours blend into each other, with a mark where each one meets the next.
        var segments: [Segment] = []

        var id: Int { index }
    }

    struct Segment: Hashable {
        let label: String
        let value: Double
        let color: Color
    }

    enum Fill {
        case solid(Color)
        // Cyan at the floor rising through green to yellow at the top of the plot,
        // so a taller bar reaches further up it.
        case rising
    }

    // How values print: as numbers in the appearance's style, or minutes as a duration, "7h 25m".
    enum ValueFormat {
        case number
        case minutes

        func text(_ value: Double, appearance: BrightWidgetAppearanceV5) -> String {
            switch self {
            case .number:
                return appearance.format(value)
            case .minutes:
                let total = Int(value.rounded())
                if total < 60 {
                    return "\(total)m"
                }
                return total % 60 == 0 ? "\(total / 60)h" : "\(total / 60)h \(total % 60)m"
            }
        }
    }

    enum Headline {
        case total
        case average
        case current
        // Each segment's average in its own colour, e.g. "C:35 · F:20 · P:65 avg".
        case split
    }

    // The large size's grid of this week's days: each day's value, or how far it
    // landed from the target.
    enum Summary {
        case values([Bar])
        case targets([Bar], target: Double)
    }

    let appearance: BrightWidgetAppearanceV5
    let subtitle: String
    let range: BrightWidgetRangeV5
    let bars: [Bar]
    var fill: Fill = .solid(.defaultGreen)
    var target: Double?
    var headline: Headline = .total
    var comparison: String?
    var summary: Summary?
    let size: BrightWidgetSizeV5
    var allowsSelection = true
    // A server's chart (Lighthouse): each slot's own start, its whole range, and the figures it
    // prints, used as they are rather than worked out here.
    var slotStarts: [Date]?
    var slotRange: DateInterval?
    var headlineFigure: Double?
    var splitFigures: [Segment]?
    var valueFormat = ValueFormat.number

    @State private var plotWidth: CGFloat = 0
    @State private var selectedIndex: Int?
    // The bars rise from the floor the first time the widget shows.
    @State private var isRevealed = false
    @Namespace private var namespace
    @Environment(\.brightWidgetIsEmpty) private var isEmpty

    private var title: String { appearance.title }
    private var systemImage: String { appearance.systemImage }
    private var tint: Color { appearance.tint }
    // Minutes print as a duration, which carries its own units.
    private var unit: String? { valueFormat == .minutes ? nil : appearance.unit }

    var body: some View {
        layout
            .padding(.spacing205x)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .modifier(BrightCardModifierV5(color: .defaultHomeCards))
            .onChange(of: allowsSelection) { _, allows in
                if !allows {
                    selectedIndex = nil
                }
            }
            .brightRevealV5($isRevealed)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(title), \(display(headlineValue)) \(unitLabel)")
    }

    // MARK: - Layout

    // One layout for every size, so resizing stretches the header and plot in place
    // rather than swapping them out. Small reads big under the plot; medium and large
    // read in the top corner.
    private var layout: some View {
        VStack(alignment: .leading, spacing: .spacing1x) {
            // Stacked rather than side by side, so the subtitle can run under the reading
            // instead of being cut short by it.
            ZStack(alignment: .top) {
                header
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .brightDebugBackgroundV5(.red)

                if size != .small {
                    VStack(alignment: .trailing, spacing: .spacing05x) {
                        reading(valueSize: size == .large ? .standout1 : .standout3)
                            .matchedGeometryEffect(id: Constants.readingID, in: namespace, properties: .position)
                            .brightDebugBackgroundV5(.yellow)

                        if let comparison {
                            comparisonText(comparison)
                                .brightDebugBackgroundV5(.cyan)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }

            plotArea(showsGuides: size != .small && !isSegmented)
                .frame(maxHeight: .infinity)

            if size == .small {
                reading(valueSize: .huge205)
                    // Digits never use the room every line keeps below its baseline, so
                    // it's pulled into the padding rather than lifting the number.
                    .padding(.bottom, Font.standardUIFont(size: .huge205, weight: .regular)?.descender ?? 0)
                    .matchedGeometryEffect(id: Constants.readingID, in: namespace, properties: .position)
                    .brightDebugBackgroundV5(.yellow)
            }

            if size == .large, let summary {
                BrightDividerV5()
                    .padding(.horizontal, -.spacing205x)

                summaryGrid(summary)
                    .brightDebugBackgroundV5(.pink)
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: .spacing05x) {
            HStack(spacing: .spacing1x) {
                BrightWidgetIconV5(systemImage: systemImage, style: appearance.iconStyle, image: appearance.iconImage)

                BrightText(title, size: .body1)
            }
            .lineLimit(1)

            BrightText(selectedIndex.map(slotTitle) ?? subtitle, size: .body2, color: .lightTextColor)
                .contentTransition(.numericText())
                .animation(.brightSnappy, value: selectedIndex)
                .lineLimit(1)
        }
    }

    private func comparisonText(_ text: String) -> some View {
        BrightText(text, size: .body5, color: .defaultCyan.opacity(.lowOpacity))
            .monospacedDigit()
            .contentTransition(.numericText())
            .lineLimit(1)
    }

    @ViewBuilder
    private func reading(valueSize: FontSizes) -> some View {
        if headline == .split, !isEmpty {
            splitReading
        } else {
            numberReading(valueSize: valueSize)
        }
    }

    private func numberReading(valueSize: FontSizes) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: .spacing05x) {
            BrightText(revealed(display(headlineValue)), size: valueSize, weight: size == .small ? .light : .regular)
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(.brightEaseInOut, value: display(headlineValue))

            if !unitLabel.isEmpty {
                BrightText(unitLabel, size: .body1, color: .lightTextColor, weight: size == .small ? .light : .regular)
                    .contentTransition(.numericText())
            }
        }
        .lineLimit(1)
    }

    // All zeros until revealed, so the number rolls up without changing width.
    private func revealed(_ text: String) -> String {
        isRevealed ? text : text.zeroedDigits
    }

    // The held day's split, or the average of every day with readings.
    private var splitReading: some View {
        HStack(alignment: .firstTextBaseline, spacing: .spacing05x) {
            ForEach(Array(splitValues.enumerated()), id: \.offset) { offset, part in
                if offset > 0 {
                    BrightText("·", size: .body1, color: .lightTextColor)
                }

                HStack(alignment: .firstTextBaseline, spacing: .spacing0x) {
                    BrightText("\(part.label):", size: .body1, color: .lightTextColor)

                    BrightText(revealed(display(part.value)), size: .subheading, color: part.color)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                }
            }

            if selectedIndex == nil {
                BrightText("avg", size: .body1, color: .lightTextColor)
            }
        }
        .lineLimit(1)
        .animation(.brightEaseInOut, value: selectedIndex)
    }

    // MARK: - Plot

    private func plotArea(showsGuides: Bool) -> some View {
        VStack(alignment: .leading, spacing: .spacing05x) {
            HStack(spacing: .spacing1x) {
                if showsGuides {
                    guideLabelColumn
                        .frame(width: Constants.axisLabelWidth)
                        .opacity(isEmpty ? .zero : .opaque)
                        .brightDebugBackgroundV5(.purple)
                }

                barArea(showsGuides: showsGuides)
                    .overlay { selectionLayer }
                    .brightDebugBackgroundV5(.blue)
                    .onGeometryChange(for: CGFloat.self, of: \.size.width) { plotWidth = $0 }
            }

            VStack(alignment: .leading, spacing: .spacing05x) {
                slotDots
                    .brightDebugBackgroundV5(.orange)

                slotLabels
                    .brightDebugBackgroundV5(.green)
            }
            .padding(.leading, showsGuides ? Constants.axisLabelWidth + .spacing1x : .spacing0x)
        }
    }

    private func barArea(showsGuides: Bool) -> some View {
        GeometryReader { geometry in
            let height = geometry.size.height
            let width = geometry.size.width
            let barWidth = barWidth(in: width)

            ZStack(alignment: .topLeading) {
                if showsGuides, showsAverage, !isEmpty {
                    averageLine(y: yPosition(of: average, height: height))
                }

                ForEach(bars) { bar in
                    if let value = bar.value, value > 0, !isEmpty {
                        barShape(bar, value: isRevealed ? value : 0, rest: bar.rest.map { isRevealed ? $0 : 0 }, target: bar.target ?? target, width: barWidth, plotHeight: height)
                            .opacity(selectedIndex == nil || selectedIndex == bar.index ? .opaque : .ultraLowOpacity)
                            .offset(x: slotCentre(bar.index, in: width) - barWidth / 2)
                            .frame(height: height, alignment: .bottom)
                            // Rising left to right, each a beat after the one before.
                            .animation(.brightReveal.delay(Double(bar.index) * Constants.revealStagger), value: isRevealed)
                    }
                }

                if showsExtremes, selectedIndex == nil, isRevealed, !isEmpty {
                    ForEach(extremes, id: \.bar.index) { extreme in
                        extremeLabel(extreme.systemImage, value: extreme.value)
                            .position(
                                x: slotCentre(extreme.bar.index, in: width),
                                y: yPosition(of: extreme.value, height: height) - Constants.extremeOffset
                            )
                    }
                }
            }
            .animation(.brightEaseInOut, value: selectedIndex)
        }
    }

    private func averageLine(y: CGFloat) -> some View {
        BrightDashedLineV5(color: .defaultGreen.opacity(.lowOpacity))
            .offset(y: y)
    }

    @ViewBuilder
    private func barShape(_ bar: Bar, value: Double, rest: Double?, target: Double?, width: CGFloat, plotHeight: CGFloat) -> some View {
        if let rest {
            restingBar(value: value, rest: rest, width: width, plotHeight: plotHeight)
        } else if bar.segments.isEmpty {
            singleBar(value: value, target: target, width: width, plotHeight: plotHeight)
        } else {
            segmentedBar(bar.segments, value: value, width: width, plotHeight: plotHeight)
        }
    }

    // Each segment's colour peaks at its middle and blends into its neighbours, with a
    // mark where one meets the next.
    private func segmentedBar(_ segments: [Segment], value: Double, width: CGFloat, plotHeight: CGFloat) -> some View {
        let height = max(plotHeight - yPosition(of: value, height: plotHeight), width)
        let total = max(segments.reduce(0) { $0 + $1.value }, 1)
        let tops = segments.indices.map { index in
            segments[...index].reduce(0) { $0 + $1.value } / total
        }
        let stops = segments.indices.map { index in
            let bottom = index == 0 ? 0 : tops[index - 1]
            return Gradient.Stop(color: segments[index].color, location: 1 - (bottom + tops[index]) / 2)
        }

        return ZStack(alignment: .top) {
            LinearGradient(stops: Array(stops.reversed()), startPoint: .top, endPoint: .bottom)

            // Small bars are too narrow for the marks, so only the blend shows.
            ForEach(Array((size == .small ? [] : tops.dropLast()).enumerated()), id: \.offset) { _, top in
                Capsule()
                    .fill(Color.defaultHomeCards.opacity(.lowOpacity))
                    .frame(width: max(width - .spacing05x, 0), height: Constants.segmentMarkHeight)
                    .offset(y: height * (1 - top) - Constants.segmentMarkHeight / 2)
            }
        }
        .frame(width: width, height: height)
        .clipShape(barOutline)
    }

    private func restingBar(value: Double, rest: Double, width: CGFloat, plotHeight: CGFloat) -> some View {
        let height = max(plotHeight - yPosition(of: value, height: plotHeight), width)
        // Before the reveal both are zero, so the stub shows in the fill rather than orange.
        let restHeight = rest >= value ? height : rest > 0 ? min(max(plotHeight - yPosition(of: rest, height: plotHeight), width), height) : 0
        let activeHeight = height - restHeight

        return ZStack(alignment: .bottom) {
            Color.defaultOrange
                .mask(
                    LinearGradient(
                        stops: restHeight > 0
                            ? [
                                .init(color: .black, location: 0),
                                .init(color: .black, location: activeHeight * Constants.activeSolidShare / height),
                                .init(color: .clear, location: activeHeight / height),
                            ]
                            : [.init(color: .black, location: 0)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: width, height: height)
                .clipShape(barOutline)

            if restHeight > 0 {
                barFill(plotHeight: plotHeight)
                    .frame(width: width, height: restHeight, alignment: .bottom)
                    .clipShape(barOutline)
            }
        }
        .frame(width: width, height: height)
    }

    private func singleBar(value: Double, target: Double?, width: CGFloat, plotHeight: CGFloat) -> some View {
        let height = max(plotHeight - yPosition(of: value, height: plotHeight), width)
        let aboveTarget = target.map { max(height - (plotHeight - yPosition(of: $0, height: plotHeight)), 0) } ?? 0
        // The orange melts into the fill across a band centred on the target, rather than
        // stopping at a hard edge.
        let blend = min(Constants.targetBlend, aboveTarget * 2)
        let solidEnd = max(aboveTarget - blend / 2, 0) / height
        let clearStart = min(aboveTarget + blend / 2, height) / height

        return ZStack(alignment: .top) {
            barFill(plotHeight: plotHeight)
                .frame(width: width, height: height, alignment: .bottom)

            if aboveTarget > 0 {
                Color.defaultOrange
                    .mask(
                        LinearGradient(
                            stops: [
                                .init(color: .black, location: solidEnd),
                                .init(color: .clear, location: clearStart),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                // On the large week's bars, a line marks where the target fell.
                if range.isWeek, size == .large {
                    Capsule()
                        .fill(Color.defaultHomeCards.opacity(.lowOpacity))
                        .frame(width: max(width - .spacing05x, 0), height: Constants.targetMarkHeight)
                        .offset(y: aboveTarget - Constants.targetMarkHeight / 2)
                }
            }
        }
        .frame(width: width, height: height)
        .clipShape(barOutline)
    }

    // The week's wide bars are rounded rectangles; the hours' thin ones are capsules.
    private var barOutline: AnyShape {
        range.isWeek
            ? AnyShape(RoundedRectangle(cornerRadius: Constants.weekBarCornerRadius, style: .continuous))
            : AnyShape(Capsule())
    }

    @ViewBuilder
    private func barFill(plotHeight: CGFloat) -> some View {
        switch fill {
        case let .solid(color):
            color
        case .rising:
            LinearGradient(
                stops: [
                    .init(color: .defaultYellow, location: 0),
                    .init(color: .defaultGreen, location: Constants.risingGreenStop),
                    .init(color: .defaultCyan, location: 1),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: plotHeight)
        }
    }

    private func extremeLabel(_ systemImage: String, value: Double) -> some View {
        VStack(spacing: .spacing025x) {
            Image(systemName: systemImage)
                .font(.standard(size: .body4, weight: .regular))

            BrightText(display(value), size: .body6, color: .semiLightTextColor)
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .foregroundStyle(Color.semiLightTextColor)
        .fixedSize()
    }

    // The top of the scale and zero, at the column's two ends.
    private var guideLabelColumn: some View {
        VStack(alignment: .leading, spacing: .spacing0x) {
            guideLabel(domainMax)

            Spacer(minLength: .spacing0x)

            guideLabel(0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func guideLabel(_ value: Double) -> some View {
        BrightText(display(value), size: .body5, color: .lightTextColor)
            .monospacedDigit()
            .contentTransition(.numericText())
            .lineLimit(1)
            .fixedSize()
    }

    // One per slot, centred under its bar, with a taller tick at each labelled hour.
    // Placed within whatever width it's given, so it never sets the widget's width.
    private var slotDots: some View {
        GeometryReader { geometry in
            ForEach(0 ..< slotCount, id: \.self) { index in
                Capsule()
                    .fill(index == (selectedIndex ?? currentIndex) ? Color.textColor : Color.lightTextColor)
                    .frame(width: .spacing05x, height: isLabelledSlot(index) ? Constants.labelTickHeight : .spacing05x)
                    .position(x: slotCentre(index, in: geometry.size.width), y: geometry.size.height / 2)
            }
        }
        .frame(height: Constants.labelTickHeight)
        .animation(.brightEaseInOut, value: selectedIndex)
    }

    @ViewBuilder
    private var slotLabels: some View {
        if range.isWeek {
            // A hidden letter gives the row its height; the real ones sit over their bars.
            BrightText("M", size: .body2)
                .hidden()
                .frame(maxWidth: .infinity)
                .overlay {
                    GeometryReader { geometry in
                        ForEach(0 ..< slotCount, id: \.self) { index in
                            weekdayLabel(index, in: geometry.size)
                        }
                    }
                }
                .animation(.brightEaseInOut, value: selectedIndex)
        } else {
            // Rolling ranges put "Now" at the trailing edge; fixed ones put the halfway hour
            // at its bar's leading edge. One pair of labels serves both, so switching
            // between them rolls "12h ago" into "12 AM" rather than swapping the row.
            let labels = axisLabels

            ZStack(alignment: .leading) {
                BrightText(labels.leading, size: .body5, color: .semiLightTextColor)
                    .contentTransition(.numericText())

                BrightText(labels.trailing, size: .body5, color: .semiLightTextColor)
                    .contentTransition(.numericText())
                    .frame(maxWidth: .infinity, alignment: range.isRolling ? .trailing : .leading)
                    .offset(x: range.isRolling ? .zero : slotCentre(slotCount / 2, in: plotWidth) - barWidth(in: plotWidth) / 2)
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func weekdayLabel(_ index: Int, in size: CGSize) -> some View {
        BrightText(
            weekdayInitial(index),
            size: .body2,
            color: selectedIndex == index || (selectedIndex == nil && index == currentIndex) ? .textColor : .lightTextColor
        )
        .fixedSize()
        .position(x: slotCentre(index, in: size.width), y: size.height / 2)
    }

    // MARK: - Summary

    private func summaryGrid(_ summary: Summary) -> some View {
        BrightThisWeekSectionV5(days: summaryBars(summary).map(\.value), style: summaryStyle(summary)) {
            [display($0), unit].compactMap(\.self).joined(separator: " ")
        }
    }

    private func summaryStyle(_ summary: Summary) -> BrightThisWeekSectionV5.Style {
        switch summary {
        case .values: .values
        case let .targets(_, target): .targets(target)
        }
    }

    private func summaryBars(_ summary: Summary) -> [Bar] {
        switch summary {
        case let .values(bars), let .targets(bars, _): bars
        }
    }

    // MARK: - Values

    private var values: [Double] {
        bars.compactMap(\.value)
    }

    private var average: Double {
        values.isEmpty ? 0 : values.reduce(0, +) / Double(values.count)
    }

    private var headlineValue: Double {
        if let selectedIndex, let value = bars.first(where: { $0.index == selectedIndex })?.value {
            return value
        }
        if let headlineFigure {
            return headlineFigure
        }
        return switch headline {
        case .total: values.reduce(0, +)
        case .average: average
        case .current: bars.last { $0.value != nil }?.value ?? 0
        // Shown as its parts instead, so this only feeds the accessibility label.
        case .split: average
        }
    }

    private var splitValues: [Segment] {
        if let selectedIndex, let bar = bars.first(where: { $0.index == selectedIndex }), !bar.segments.isEmpty {
            return bar.segments
        }
        if let splitFigures {
            return splitFigures
        }
        let days = bars.filter { !$0.segments.isEmpty }
        guard let first = days.first else { return [] }
        return first.segments.indices.map { index in
            let average = days.reduce(0) { $0 + $1.segments[index].value } / Double(days.count)
            return Segment(label: first.segments[index].label, value: average, color: first.segments[index].color)
        }
    }

    // Small has no room for "AVG" beside its number.
    private var unitLabel: String {
        let suffix = headline == .average && selectedIndex == nil && size != .small ? "AVG" : nil
        return [unit, suffix].compactMap(\.self).joined(separator: " ")
    }

    // A server's week can start on any day (the past 7 days), so its slots name their own days.
    private func weekdayInitial(_ index: Int) -> String {
        slotStarts == nil ? Constants.weekdayInitials[index] : slotStart(index).formatted(.brightWeekdayInitial)
    }

    // The latest slot with a reading, which is now.
    private var currentIndex: Int {
        bars.last { $0.value != nil }?.index ?? 0
    }

    private var showsAverage: Bool {
        range.isWeek && !values.isEmpty && !isSegmented
    }

    // Split bars are shares of a whole, so a scale or an average line says nothing about them.
    private var isSegmented: Bool {
        bars.contains { !$0.segments.isEmpty }
    }

    private var showsExtremes: Bool {
        size == .large && !range.isWeek
    }

    // The highest and lowest hours that have readings.
    private var extremes: [(bar: Bar, value: Double, systemImage: String)] {
        let readings = bars.filter { ($0.value ?? 0) > 0 }
        guard let high = readings.max(by: { ($0.value ?? 0) < ($1.value ?? 0) }),
              let low = readings.min(by: { ($0.value ?? 0) < ($1.value ?? 0) }),
              let highValue = high.value, let lowValue = low.value,
              high.index != low.index
        else { return [] }
        return [(high, highValue, "arrow.up"), (low, lowValue, "arrow.down")]
    }

    private var barFraction: CGFloat {
        !range.isWeek ? Constants.hourBarFraction : Constants.dayBarFraction
    }

    private func barWidth(in width: CGFloat) -> CGFloat {
        max(width / CGFloat(slotCount) * barFraction, Constants.minimumBarWidth)
    }

    // The bars run edge to edge like the line chart's plot: the first starts at the
    // leading edge and the last ends at the trailing one.
    private func slotCentre(_ index: Int, in width: CGFloat) -> CGFloat {
        let bar = barWidth(in: width)
        guard slotCount > 1 else { return width / 2 }
        return bar / 2 + CGFloat(index) * (width - bar) / CGFloat(slotCount - 1)
    }

    private func distance(_ index: Int, from position: Double) -> Double {
        abs(Double(slotCentre(index, in: plotWidth)) - position)
    }

    // Rounded up to a tidy number with headroom, so the tallest bar, the target and
    // the high label above it all sit inside. Split bars are each a whole day's shares
    // with no axis to label, so they keep just a sliver above them, unrounded.
    private var domainMax: Double {
        let targets = bars.compactMap(\.target) + [target].compactMap(\.self)
        let highest = max(values.max() ?? 0, targets.max() ?? 0)
        if isSegmented {
            return max(highest * Constants.segmentedHeadroom, 1)
        }
        let peak = highest * (showsExtremes ? Constants.extremeHeadroom : Constants.headroom)
        guard peak > 0 else { return 1 }
        let magnitude = pow(10, floor(log10(peak)))
        let step = magnitude / 5
        return (peak / step).rounded(.up) * step
    }

    private func yPosition(of value: Double, height: CGFloat) -> CGFloat {
        height * (1 - min(value / domainMax, 1))
    }

    // The first hour, plus the halfway hour where it's labelled too.
    private func isLabelledSlot(_ index: Int) -> Bool {
        guard !range.isWeek else { return false }
        return index == 0 || (!range.isRolling && index == slotCount / 2)
    }

    private var interval: DateInterval {
        slotRange ?? range.interval(endingAt: .now)
    }

    private var slotCount: Int {
        slotStarts?.count ?? range.slotCount
    }

    private var axisLabels: (leading: String, trailing: String) {
        guard let slotStarts, let first = slotStarts.first, !range.isRolling else { return range.labels(for: interval) }
        return (first.formatted(.brightHour), slotStarts[slotStarts.count / 2].formatted(.brightHour))
    }

    private func display(_ value: Double) -> String {
        isEmpty ? .brightEmptyValue : appearance.format(value)
    }

    private enum Constants {
        static let revealStagger = 0.015
        static let axisLabelWidth: CGFloat = 34
        static let hourBarFraction: CGFloat = 0.6
        static let dayBarFraction: CGFloat = 0.48
        static let minimumBarWidth: CGFloat = 2
        static let labelTickHeight: CGFloat = 7
        static let headroom = 1.1
        static let extremeHeadroom = 1.4
        static let segmentedHeadroom = 1.05
        static let extremeOffset: CGFloat = .spacing3x
        static let weekBarCornerRadius: CGFloat = 6
        static let targetBlend: CGFloat = .spacing4x
        static let activeSolidShare: CGFloat = 0.35
        static let targetMarkHeight: CGFloat = .spacing05x
        static let segmentMarkHeight: CGFloat = 2
        static let risingGreenStop = 0.24
        static let weekdayInitials = ["M", "T", "W", "T", "F", "S", "S"]
        static let readingID = "reading"
    }
}

extension BrightVerticalBarChartWidgetV5 {
    // MARK: - Selection

    // An empty chart laid over the bars, so holding them selects with the same
    // gesture as the line chart and the page still scrolls.
    @ViewBuilder
    private var selectionLayer: some View {
        if allowsSelection {
            Chart {
                ForEach(0 ..< range.slotCount, id: \.self) { index in
                    PointMark(x: .value("Slot", Double(slotCentre(index, in: plotWidth))), y: .value("Floor", 0))
                        .opacity(.zero)
                }
            }
            // Measured in points, so the finger and the bars share one scale.
            .chartXScale(domain: 0 ... Double(max(plotWidth, 1)))
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .chartLegend(.hidden)
            .chartXSelection(value: selection)
        }
    }

    // Snaps to the nearest bar, so empty hours and days are passed over rather than held.
    private var selection: Binding<Double?> {
        Binding {
            selectedIndex.map { Double(slotCentre($0, in: plotWidth)) }
        } set: { position in
            let filled = bars.filter { ($0.value ?? 0) > 0 }.map(\.index)
            let index = position.flatMap { position in
                filled.min { distance($0, from: position) < distance($1, from: position) }
            }
            guard index != selectedIndex else { return }
            selectedIndex = index
            if index != nil {
                BrightHaptic.light.play()
            }
        }
    }

    private func slotTitle(_ index: Int) -> String {
        slotStart(index).formatted(range.isWeek ? .brightWeekday : .brightHour)
    }

    // Rolling slots end with the hour now running; the rest count on from the range's start.
    private func slotStart(_ index: Int) -> Date {
        if range.isWeek {
            return Calendar.current.date(byAdding: .day, value: index, to: interval.start) ?? interval.start
        }
        if range.isRolling {
            let hourStart = Calendar.current.dateInterval(of: .hour, for: .now)?.start ?? .now
            return hourStart.addingTimeInterval(-Double(range.slotCount - 1 - index) * 60 * 60)
        }
        return interval.start.addingTimeInterval(Double(index) * 60 * 60)
    }
}

#Preview {
    let hourly = [62, 58, 57, 56, 58, 60, 85, 140, 95, 110, 90, 80, 120, 95, 85, 88, 160, 210, 130, 90, 80, 75, 70, 65]
        .enumerated()
        .map { BrightVerticalBarChartWidgetV5.Bar(index: $0, value: $0 <= 17 ? Double($1) : nil) }
    let daily = [2_394, 5_345, 12_340, 2_388, 9_394, 0, 0]
        .enumerated()
        .map { BrightVerticalBarChartWidgetV5.Bar(index: $0, value: $0 <= 4 ? Double($1) : nil) }

    ScrollView {
        VStack(spacing: .spacing205x) {
            BrightVerticalBarChartWidgetV5(
                appearance: BrightWidgetAppearanceV5(title: "Total Energy", systemImage: "flame.fill", tint: .defaultOrange, unit: "Cal"),
                subtitle: "Latest: 5-6 PM",
                range: .today,
                bars: hourly,
                fill: .solid(.defaultCyan),
                target: 150,
                comparison: "Yesterday: 2,100",
                summary: .values(daily),
                size: .large
            )
            .frame(width: 363, height: 363)

            BrightVerticalBarChartWidgetV5(
                appearance: BrightWidgetAppearanceV5(title: "Steps", systemImage: "shoeprints.fill", tint: .defaultYellow),
                subtitle: "Latest: 8-9 AM",
                range: .week,
                bars: daily,
                fill: .solid(.defaultYellow),
                headline: .current,
                comparison: "Yesterday: 2,100",
                summary: .values(daily),
                size: .large
            )
            .frame(width: 363, height: 363)

            BrightVerticalBarChartWidgetV5(
                appearance: BrightWidgetAppearanceV5(title: "Total Energy", systemImage: "flame.fill", tint: .defaultOrange, unit: "Cal"),
                subtitle: "Latest: 5-6 PM",
                range: .rolling12h,
                bars: Array(hourly.prefix(12)),
                fill: .solid(.defaultCyan),
                target: 120,
                size: .small
            )
            .frame(width: 174, height: 174)
        }
        .padding(.spacing205x)
    }
    .background(Color.defaultBackground)
}
