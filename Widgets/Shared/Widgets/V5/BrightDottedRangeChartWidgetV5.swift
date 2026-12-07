//
//  BrightDottedRangeChartWidgetV5.swift
//  Widgets
//
//  Created by Dom Montalto on 9/10/2026.
//

import Charts
import SwiftUI

struct BrightDottedRangeChartWidgetV5: View {
    struct Measure: Identifiable, Hashable {
        let label: String
        let systemImage: String
        let iconColor: Color
        let value: Double
        let normalRange: ClosedRange<Double>
        var unit: String?
        var decimals = 0
        var isSigned = false

        var id: String { label }

        var isAbnormal: Bool {
            level != .normal
        }

        var outside: Double {
            let span = max(normalRange.upperBound - normalRange.lowerBound, .leastNonzeroMagnitude)
            if value > normalRange.upperBound { return (value - normalRange.upperBound) / span }
            if value < normalRange.lowerBound { return (normalRange.lowerBound - value) / span }
            return 0
        }

        var level: Level {
            if value > normalRange.upperBound { return .high }
            if value < normalRange.lowerBound { return .low }
            return .normal
        }

        var reading: String {
            let number = value.formatted(.number.precision(.fractionLength(0 ... decimals)))
            let signed = isSigned && value > 0 ? "+\(number)" : number
            return [signed, unit].compactMap(\.self).joined(separator: " ")
        }
    }

    enum Level: CaseIterable {
        case high
        case normal
        case low

        static let fullShare = 0.5

        var title: String {
            switch self {
            case .high: String(localized: "High")
            case .normal: String(localized: "Normal")
            case .low: String(localized: "Low")
            }
        }

        var color: Color {
            switch self {
            case .high: .defaultYellow
            case .normal: .defaultGreen
            case .low: .defaultCyan
            }
        }
    }

    let appearance: BrightWidgetAppearanceV5
    let measures: [Measure]
    let size: BrightWidgetSizeV5
    var allowsSelection = true

    @State private var selectedID: String?
    @State private var isRevealed = false
    @Environment(\.brightWidgetIsEmpty) private var isEmpty

    private var isLarge: Bool { size == .large }

    var body: some View {
        VStack(alignment: .leading, spacing: isLarge ? .spacing3x : .spacing1x) {
            if isLarge {
                outOfRangeHeader
            } else {
                HStack(alignment: .top, spacing: .spacing1x) {
                    header

                    Spacer(minLength: .spacing0x)

                    if size != .small, abnormalCount > 0, !isEmpty {
                        abnormalBadge
                    }
                }
            }

            VStack(spacing: isLarge ? .spacing2x : .spacing05x) {
                plot
                    .frame(minHeight: isLarge ? Constants.largePlotHeight : nil, maxHeight: .infinity)

                columns
                    .padding(.trailing, isLarge ? Constants.labelWidth : .zero)
            }
        }
        .padding(.spacing3x)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .modifier(BrightCardModifierV5(color: .defaultCards))
        .onChange(of: allowsSelection) { _, allows in
            if !allows {
                selectedID = nil
            }
        }
        .animation(.brightEaseInOut, value: selectedID)
        .brightRevealV5($isRevealed)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "\(appearance.title), " + measures.map { "\($0.label) \($0.reading), \($0.level.title)" }.joined(separator: ", ")
        )
    }

    private var header: some View {
        HStack(spacing: .spacing05x) {
            Image(systemName: appearance.systemImage)
                .font(.standard(size: .subheading, weight: .regular))
                .foregroundStyle(appearance.iconStyle)

            BrightText(size == .small ? selectedMeasure.map { "\($0.label) \($0.reading)" } ?? appearance.title : appearance.title, size: .body1)
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .lineLimit(1)
    }

    private var abnormalBadge: some View {
        HStack(spacing: .spacing05x) {
            BrightText("\(abnormalCount) OUT OF RANGE", size: .body5, color: Level.high.color.opacity(.mediumOpacity))
                .monospacedDigit()

            Image(systemName: "exclamationmark.triangle.fill")
                .font(.standard(size: .subheading, weight: .regular))
                .foregroundStyle(Level.high.color)
        }
        .lineLimit(1)
    }

    private var outOfRangeHeader: some View {
        HStack(alignment: .lastTextBaseline, spacing: .spacing105x) {
            Image(systemName: abnormalCount > 0 ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .symbolRenderingMode(.palette)
                .foregroundStyle(
                    abnormalCount > 0 ? Level.high.color : Color.defaultCards,
                    abnormalCount > 0 ? Level.high.color.opacity(.semiLowOpacity) : Level.normal.color
                )
                .font(.standard(size: .standout2, weight: .regular))

            HStack(alignment: .lastTextBaseline, spacing: .spacing1x) {
                BrightText("\(abnormalCount)", size: .huge3)
                    .monospacedDigit()
                    .contentTransition(.numericText())

                BrightText(abnormalCount == 1 ? String(localized: "Vital out of range") : String(localized: "Vitals out of range"), size: .body1, color: .lightTextColor)
            }
        }
        .lineLimit(1)
        .animation(.brightEaseInOut, value: abnormalCount)
    }

    private var plot: some View {
        GeometryReader { geometry in
            let layout = PlotLayout(height: geometry.size.height)
            let columnsWidth = max(geometry.size.width - (isLarge ? Constants.labelWidth : .zero), .zero)

            ZStack(alignment: .topLeading) {
                ForEach(Level.allCases, id: \.self) { level in
                    line(level, y: layout.lineY(level), width: geometry.size.width)
                }

                ForEach(Array(measures.enumerated()), id: \.element) { index, measure in
                    let y = isRevealed ? layout.dotY(for: measure) : layout.lineY(.low)
                    lollipop(for: measure, from: y, to: layout.lineY(.low))
                        .opacity((isEmpty ? .zero : 1) * opacity(of: measure))
                        .position(x: columnCentre(index, in: columnsWidth), y: (y + layout.lineY(.low)) / 2)
                        .animation(.brightReveal.delay(Double(index) * Constants.revealStagger), value: isRevealed)
                }
            }
            .overlay { touchLayer.padding(.trailing, isLarge ? Constants.labelWidth : .zero) }
        }
    }

    private func line(_ level: Level, y: CGFloat, width: CGFloat) -> some View {
        Line()
            .stroke(Color.textColor.opacity(.minimalOpacity), style: StrokeStyle(lineWidth: Constants.lineWidth, dash: Constants.dash))
            .frame(width: width, height: Constants.lineWidth)
            .overlay(alignment: .bottomTrailing) {
                if isLarge {
                    BrightText(level.title, size: .body2, color: .lightTextColor)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.bottom, .spacing1x)
                }
            }
            .offset(y: y)
    }

    private func lollipop(for measure: Measure, from top: CGFloat, to bottom: CGFloat) -> some View {
        let color = measure.level.color
        let diameter = isLarge ? Constants.largeDotDiameter : Constants.dotDiameter
        return ZStack(alignment: .top) {
            LinearGradient(colors: [color.opacity(.semiLowOpacity), color.opacity(.zero)], startPoint: .top, endPoint: .bottom)
                .clipShape(.rect(cornerRadius: .barCornerRadius))
                .padding(.top, diameter / 2)

            Circle()
                .fill(Color.defaultCards)
                .overlay {
                    Circle()
                        .strokeBorder(color, lineWidth: diameter * Constants.ringShare)
                }
                .frame(width: diameter, height: diameter)
                .shadow(color: color.opacity(.lowOpacity), radius: Constants.dotGlowRadius)
        }
        .frame(width: diameter, height: max(bottom - top, .zero) + diameter / 2)
        .offset(y: -diameter / 4)
    }

    private var columns: some View {
        HStack(spacing: .spacing0x) {
            ForEach(measures) { measure in
                VStack(spacing: isLarge ? .spacing1x : .spacing05x) {
                    Image(systemName: measure.systemImage)
                        .font(.standard(size: isLarge ? .subheading1 : .body1, weight: .regular))
                        .foregroundStyle(measure.iconColor)
                        .frame(height: isLarge ? Constants.largeIconHeight : Constants.iconHeight)

                    if size != .small {
                        BrightText(
                            selectedID == measure.id ? measure.reading : measure.label,
                            size: isLarge ? .body2 : .body3,
                            color: selectedID == measure.id ? .textColor : .lightTextColor
                        )
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .lineLimit(1)
                    }
                }
                .opacity(opacity(of: measure))
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var selectedMeasure: Measure? {
        measures.first { $0.id == selectedID }
    }

    private var selectedIndex: Int? {
        measures.firstIndex { $0.id == selectedID }
    }

    private var abnormalCount: Int {
        measures.filter(\.isAbnormal).count
    }

    private func opacity(of measure: Measure) -> Double {
        selectedID == nil || selectedID == measure.id ? .opaque : .ultraLowOpacity
    }

    private func columnCentre(_ index: Int, in width: CGFloat) -> CGFloat {
        width * (CGFloat(index) + 0.5) / CGFloat(max(measures.count, 1))
    }

    private struct PlotLayout {
        let height: CGFloat

        func lineY(_ level: Level) -> CGFloat {
            switch level {
            case .high: height * Constants.highLine
            case .normal: height * Constants.normalLine
            case .low: height * Constants.lowLine
            }
        }

        func dotY(for measure: Measure) -> CGFloat {
            let outside = min(measure.outside / Level.fullShare, 1)
            switch measure.level {
            case .high:
                return between(lineY(.high), .zero, share: outside)
            case .low:
                return between(lineY(.low), lineY(.normal), share: 1 - outside)
            case .normal:
                let range = measure.normalRange
                let span = range.upperBound - range.lowerBound
                let share = span > 0 ? (measure.value - range.lowerBound) / span : 0.5
                return between(lineY(.normal), lineY(.high), share: share)
            }
        }

        private func between(_ bottom: CGFloat, _ top: CGFloat, share: Double) -> CGFloat {
            let low = Constants.bandInset
            let high = 1 - Constants.bandInset
            return bottom - (bottom - top) * (low + (high - low) * min(max(share, 0), 1))
        }
    }

    private struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            return path
        }
    }

    private enum Constants {
        static let revealStagger = 0.05
        static let highLine: CGFloat = 0.3
        static let normalLine: CGFloat = 0.62
        static let lowLine: CGFloat = 0.94
        static let bandInset = 0.2
        static let lineWidth: CGFloat = 1
        static let dash: [CGFloat] = [2, 3]
        static let dotDiameter: CGFloat = 12
        static let largeDotDiameter: CGFloat = 16
        static let ringShare: CGFloat = 0.28
        static let dotGlowRadius: CGFloat = 3
        static let iconHeight: CGFloat = 20
        static let largeIconHeight: CGFloat = 24
        static let labelWidth: CGFloat = .spacing12x
        static let largePlotHeight: CGFloat = .spacing6x * 4
    }
}

extension BrightDottedRangeChartWidgetV5 {
    @ViewBuilder
    private var touchLayer: some View {
        if allowsSelection, !isEmpty {
            Chart {
                PointMark(x: .value("Column", 0.5), y: .value("Floor", 0))
                    .opacity(.zero)
            }
            .chartXScale(domain: 0 ... 1)
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .chartLegend(.hidden)
            .chartXSelection(value: selection)
        }
    }

    private var selection: Binding<Double?> {
        Binding {
            selectedIndex.map { (Double($0) + 0.5) / Double(measures.count) }
        } set: { position in
            let id = position.map { position in
                measures[min(max(Int(position * Double(measures.count)), 0), measures.count - 1)].id
            }
            guard id != selectedID else { return }
            selectedID = id
            if id != nil {
                BrightHaptic.light.play()
            }
        }
    }
}

#Preview {
    let appearance = BrightWidgetAppearanceV5(title: "Sleep Vitals", systemImage: "moon.fill", tint: .defaultCyan)
    let measures: [BrightDottedRangeChartWidgetV5.Measure] = [
        .init(label: "RHR", systemImage: "heart.fill", iconColor: .defaultCyan, value: 50, normalRange: 45 ... 62, unit: "BPM"),
        .init(label: "HRV", systemImage: "waveform.path.ecg.rectangle", iconColor: .defaultRed, value: 38, normalRange: 30 ... 70, unit: "ms"),
        .init(label: "Resp.", systemImage: "lungs.fill", iconColor: .defaultCyan, value: 15.5, normalRange: 12 ... 17, unit: "br/min", decimals: 1),
        .init(label: "Temp.", systemImage: "thermometer.medium", iconColor: .defaultOrange, value: 0.7, normalRange: -0.5 ... 0.5, unit: "°C", decimals: 1, isSigned: true),
        .init(label: "SpO2", systemImage: "drop.fill", iconColor: .defaultSkyBlue, value: 88, normalRange: 95 ... 100, unit: "%"),
    ]

    ScrollView {
        VStack(spacing: .spacing205x) {
            BrightDottedRangeChartWidgetV5(appearance: appearance, measures: measures, size: .large)

            BrightDottedRangeChartWidgetV5(appearance: appearance, measures: measures, size: .medium)
                .frame(width: 363, height: 174)

            BrightDottedRangeChartWidgetV5(appearance: appearance, measures: measures, size: .small)
                .frame(width: 174, height: 174)
        }
        .padding(.spacing3x)
    }
    .background(Color.defaultBackground)
}
