//
//  BrightWeeklyComparisonWidgetV5.swift
//  Bright
//
//  Created by Dom Montalto on 18/11/2026.
//

import SwiftUI

struct BrightWeeklyComparisonSlotV5: Identifiable {
    let id: Int
    let label: String
    let previous: Double?
    let current: Double?
    let isCurrent: Bool
}

struct BrightWeeklyComparisonWidgetV5<Accessory: View>: View {
    typealias Slot = BrightWeeklyComparisonSlotV5

    let appearance: BrightWidgetAppearanceV5
    let unit: String
    let slots: [Slot]
    let previousTitle: String
    let currentTitle: String
    let changeSuffix: String
    let accessory: Accessory

    init(
        appearance: BrightWidgetAppearanceV5,
        unit: String,
        slots: [Slot],
        previousTitle: String = "Last week",
        currentTitle: String = "This week",
        changeSuffix: String = "this week",
        @ViewBuilder accessory: () -> Accessory
    ) {
        self.appearance = appearance
        self.unit = unit
        self.slots = slots
        self.previousTitle = previousTitle
        self.currentTitle = currentTitle
        self.changeSuffix = changeSuffix
        self.accessory = accessory()
    }

    private var previousAverage: Double? { Self.average(slots.compactMap(\.previous)) }

    private var currentAverage: Double? { Self.average(slots.compactMap(\.current)) }

    private var top: Double {
        let peak = (slots.compactMap(\.previous) + slots.compactMap(\.current)).max() ?? 0
        guard peak > 0 else { return 1 }
        let step = pow(10, max(0, (log10(peak)).rounded(.down) - 1))
        return (peak / step).rounded(.up) * step
    }

    private var barStyle: LinearGradient {
        guard let colors = appearance.iconGradient, colors.count > 1 else {
            return LinearGradient(colors: [appearance.tint], startPoint: .top, endPoint: .bottom)
        }
        let span = BrightWeeklyComparisonConstants.gradientEnd - BrightWeeklyComparisonConstants.gradientStart
        let step = span / Double(colors.count - 1)
        let stops = colors.indices.map { index in
            Gradient.Stop(color: colors[index], location: BrightWeeklyComparisonConstants.gradientStart + step * Double(index))
        }
        return LinearGradient(stops: stops, startPoint: .top, endPoint: .bottom)
    }

    private var lastCurrentIndex: Int {
        slots.firstIndex(where: \.isCurrent) ?? slots.lastIndex { $0.current != nil } ?? -1
    }

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing3x) {
            HStack(spacing: .spacing1x) {
                BrightWidgetIconV5(systemImage: appearance.systemImage, style: appearance.iconStyle, image: appearance.iconImage)
                    .contentTransition(.symbolEffect(.replace.magic(fallback: .replace)))

                BrightText(appearance.title, size: .subheading2)
                    .lineLimit(1)
                    .contentTransition(.numericText())

                accessory

                Spacer(minLength: .spacing1x)

                change
            }
            .animation(.brightEaseInOut, value: appearance)

            HStack(alignment: .top, spacing: .spacing4x) {
                week(previousTitle, average: previousAverage, isCurrent: false)

                week(currentTitle, average: currentAverage, isCurrent: true)
            }
        }
        .padding(.spacing3x)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .modifier(BrightCardModifierV5(color: .defaultCards))
    }

    private func week(_ title: String, average: Double?, isCurrent: Bool) -> some View {
        VStack(spacing: .spacing3x) {
            VStack(spacing: .spacing1x) {
                HStack(alignment: .bottom, spacing: .spacing0x) {
                    ForEach(slots) { slot in
                        bar(isCurrent ? slot.current : slot.previous)
                            .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: BrightWeeklyComparisonConstants.plotHeight, alignment: .bottom)
                .overlay(alignment: .top) {
                    if let average {
                        averageLine(isCurrent: isCurrent)
                            .offset(y: y(for: average))
                    }
                }

                HStack(spacing: .spacing0x) {
                    ForEach(Array(slots.enumerated()), id: \.element.id) { index, slot in
                        marker(slot, isBright: isCurrent && index <= lastCurrentIndex)
                            .frame(maxWidth: .infinity)
                    }
                }
            }

            VStack(spacing: .spacing1x) {
                BrightText(title, size: .body1, color: isCurrent ? .textColor : .lightTextColor)
                    .lineLimit(1)

                HStack(alignment: .firstTextBaseline, spacing: .spacing05x) {
                    BrightText(average.map(appearance.format) ?? "–", size: .standout1, color: isCurrent ? .textColor : .lightTextColor)
                        .monospacedDigit()

                    BrightText("\(unit) AVG", size: .body2, color: isCurrent ? .textColor : .lightTextColor)
                }
                .lineLimit(1)
                .minimumScaleFactor(BrightWeeklyComparisonConstants.minimumScale)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func averageLine(isCurrent: Bool) -> some View {
        HStack(spacing: .spacing0x) {
            ForEach(Array(slots.enumerated()), id: \.element.id) { index, slot in
                Rectangle()
                    .fill(Color.textColor)
                    .opacity((isCurrent ? slot.current : slot.previous) != nil || (isCurrent && index < lastCurrentIndex) ? Double.opaque : CGFloat.zero)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(height: BrightWeeklyComparisonConstants.lineWidth)
    }

    private func bar(_ value: Double?) -> some View {
        ZStack(alignment: .bottom) {
            Capsule()
                .fill(Color.textColor.opacity(.minimalOpacity))
                .frame(width: BrightWeeklyComparisonConstants.barWidth, height: BrightWeeklyComparisonConstants.plotHeight)

            Capsule()
                .fill(barStyle)
                .frame(width: BrightWeeklyComparisonConstants.barWidth, height: height(for: value))
                .opacity(value == nil ? CGFloat.zero : Double.opaque)
        }
    }

    private func marker(_ slot: Slot, isBright: Bool) -> some View {
        VStack(spacing: .spacing05x) {
            Circle()
                .fill(Color.textColor.opacity(isBright ? Double.opaque : Double.semiLowOpacity))
                .frame(width: BrightWeeklyComparisonConstants.dotSize, height: BrightWeeklyComparisonConstants.dotSize)

            BrightText(slot.label, size: .body1, color: isBright ? .textColor : .textColor.opacity(.semiLowOpacity))
        }
    }

    @ViewBuilder
    private var change: some View {
        if let previousAverage, let currentAverage, previousAverage > 0 {
            let ratio = (currentAverage - previousAverage) / previousAverage
            HStack(spacing: .spacing05x) {
                BrightText("\(abs(ratio).formatted(.percent.precision(.fractionLength(0)))) \(changeSuffix.uppercased())", size: .body2, color: .lightTextColor)
                    .monospacedDigit()

                Image(systemName: ratio >= 0 ? "arrow.up" : "arrow.down")
                    .font(.standardSFPro(size: .body3, weight: .regular))
                    .foregroundStyle(Color.lightTextColor)
            }
            .lineLimit(1)
        }
    }

    private func height(for value: Double?) -> CGFloat {
        guard let value, value > 0 else { return .zero }
        return max(BrightWeeklyComparisonConstants.plotHeight * value / top, BrightWeeklyComparisonConstants.barWidth)
    }

    private func y(for value: Double) -> CGFloat {
        BrightWeeklyComparisonConstants.plotHeight * (1 - min(value, top) / top)
    }

    private static func average(_ values: [Double]) -> Double? {
        values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }
}

extension BrightWeeklyComparisonWidgetV5 where Accessory == EmptyView {
    init(
        appearance: BrightWidgetAppearanceV5,
        unit: String,
        slots: [Slot],
        previousTitle: String = "Last week",
        currentTitle: String = "This week",
        changeSuffix: String = "this week"
    ) {
        self.init(
            appearance: appearance,
            unit: unit,
            slots: slots,
            previousTitle: previousTitle,
            currentTitle: currentTitle,
            changeSuffix: changeSuffix
        ) {
            EmptyView()
        }
    }
}

private enum BrightWeeklyComparisonConstants {
    static let plotHeight: CGFloat = .spacing10x + .spacing6x
    static let barWidth: CGFloat = .spacing105x
    static let lineWidth: CGFloat = .spacing025x
    static let dotSize: CGFloat = .spacing05x
    static let minimumScale = 0.7
    static let gradientStart = 0.055
    static let gradientEnd = 0.25
}

#Preview {
    BrightWeeklyComparisonWidgetV5(
        appearance: BrightWidgetAppearanceV5(title: "Total Energy", systemImage: "flame.fill", tint: .defaultCyan, unit: "Cal", iconGradient: [.defaultOrange, .defaultCyan]),
        unit: "Cal",
        slots: zip(["M", "T", "W", "T", "F", "S", "S"].indices, ["M", "T", "W", "T", "F", "S", "S"]).map { index, label in
            BrightWeeklyComparisonSlotV5(
                id: index,
                label: label,
                previous: [1_820, 1_960, 1_900, 2_010, 1_880, 1_700, 1_500][index],
                current: index <= 4 ? [1_790, 1_840, 1_870, 1_760, 1_980][index] : nil,
                isCurrent: index == 4
            )
        }
    ) {
        BrightPillButton("Total Energy", buttonSize: .small) {}
    }
    .padding(.spacing3x)
    .frame(maxHeight: .infinity)
    .background(Color.defaultBackground)
}
