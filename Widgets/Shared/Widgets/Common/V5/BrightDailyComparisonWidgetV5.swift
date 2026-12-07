//
//  BrightDailyComparisonWidgetV5.swift
//  Widgets
//
//  Created by Dom Montalto on 20/11/2026.
//

import SwiftUI

struct BrightComparisonPartV5: Hashable {
    let title: String
    let color: Color
}

struct BrightDailyComparisonWidgetV5<Accessory: View>: View {
    let appearance: BrightWidgetAppearanceV5
    let unit: String
    let today: Double?
    let yesterday: Double?
    let todaySubtitle: String
    let parts: [BrightComparisonPartV5]
    let todaySplit: Double?
    let yesterdaySplit: Double?
    let changeSuffix: String
    let accessory: Accessory

    @State private var isGrown = false

    init(
        appearance: BrightWidgetAppearanceV5,
        unit: String,
        today: Double?,
        yesterday: Double?,
        todaySubtitle: String,
        parts: [BrightComparisonPartV5] = [],
        todaySplit: Double? = nil,
        yesterdaySplit: Double? = nil,
        changeSuffix: String = "today",
        @ViewBuilder accessory: () -> Accessory
    ) {
        self.appearance = appearance
        self.unit = unit
        self.today = today
        self.yesterday = yesterday
        self.todaySubtitle = todaySubtitle
        self.parts = parts
        self.todaySplit = todaySplit
        self.yesterdaySplit = yesterdaySplit
        self.changeSuffix = changeSuffix
        self.accessory = accessory()
    }

    private var isSplit: Bool { parts.count == 2 }

    private var top: Double {
        let peak = max(today ?? 0, yesterday ?? 0)
        guard peak > 0 else { return 1 }
        let step = pow(10, (log10(peak)).rounded(.down))
        return (peak / step).rounded(.up) * step
    }

    private var barStyle: LinearGradient {
        guard let colors = appearance.iconGradient, colors.count > 1 else {
            return LinearGradient(colors: [appearance.tint], startPoint: .leading, endPoint: .trailing)
        }
        let ordered = Array(colors.reversed())
        let step = (1 - BrightDailyComparisonConstants.tailStart) / Double(ordered.count - 1)
        let stops = [Gradient.Stop(color: ordered[0], location: 0)] + ordered.indices.map { index in
            Gradient.Stop(color: ordered[index], location: BrightDailyComparisonConstants.tailStart + step * Double(index))
        }
        return LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing3x) {
            HStack(alignment: .top, spacing: .spacing1x) {
                VStack(alignment: .leading, spacing: .spacing1x) {
                    HStack(spacing: .spacing1x) {
                        BrightWidgetIconV5(systemImage: appearance.systemImage, style: appearance.iconStyle, image: appearance.iconImage)
                            .contentTransition(.symbolEffect(.replace.magic(fallback: .replace)))

                        BrightText(appearance.title, size: .subheading2)
                            .lineLimit(1)
                            .contentTransition(.numericText())

                        accessory
                    }
                    .animation(.brightEaseInOut, value: appearance)

                    BrightText(todaySubtitle, size: .body2, color: .lightTextColor)
                        .lineLimit(1)
                }

                Spacer(minLength: .spacing1x)

                VStack(alignment: .trailing, spacing: .spacing1x) {
                    if isSplit {
                        legend
                    }

                    change
                }
            }

            VStack(alignment: .leading, spacing: .spacing4x) {
                row(title: "Today", value: today, split: todaySplit, isCurrent: true)

                row(title: "Yesterday", value: yesterday, split: yesterdaySplit, isCurrent: false)
            }

            axis
        }
        .padding(.spacing3x)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .modifier(BrightCardModifierV5(color: .defaultCards))
        .animation(.brightEaseInOut, value: today)
        .animation(.brightEaseInOut, value: yesterday)
        .onAppear(perform: grow)
        .onChange(of: today) { grow() }
    }

    private func grow() {
        isGrown = false
        Task { @MainActor in
            withAnimation(.brightBouncy) { isGrown = true }
        }
    }

    private var legend: some View {
        HStack(spacing: .spacing2x) {
            ForEach(parts, id: \.self) { part in
                HStack(spacing: .spacing05x) {
                    Image(systemName: "circle")
                        .font(.standardSFPro(size: .body2, weight: .semibold))
                        .foregroundStyle(part.color)

                    BrightText(part.title, size: .body3, color: .lightTextColor)
                }
            }
        }
        .lineLimit(1)
    }

    private func row(title: String, value: Double?, split: Double?, isCurrent: Bool) -> some View {
        VStack(alignment: .leading, spacing: .spacing1x) {
            Group {
                BrightText(title, size: .body1)
                    .lineLimit(1)

                HStack(alignment: .firstTextBaseline, spacing: .spacing05x) {
                    BrightText(value.map(appearance.format) ?? "–", size: .huge2)
                        .monospacedDigit()
                        .contentTransition(.numericText(value: value ?? 0))

                    BrightText(unit, size: .body1, color: isCurrent ? .lightTextColor : .textColor)
                }
            }
            .opacity(isCurrent ? Double.opaque : Double.semiLowOpacity)

            GeometryReader { geometry in
                bar(value: value ?? 0, split: split, width: geometry.size.width, isCurrent: isCurrent)
            }
            .frame(height: BrightDailyComparisonConstants.barHeight)
            .opacity(value == nil ? CGFloat.zero : Double.opaque)
            .padding(.top, .spacing05x)
        }
    }

    @ViewBuilder
    private func bar(value: Double, split: Double?, width: CGFloat, isCurrent: Bool) -> some View {
        let length = isGrown ? max(width * value / top, BrightDailyComparisonConstants.barHeight) : BrightDailyComparisonConstants.barHeight
        if isSplit, let split, split > 0, value > split {
            let gap = BrightDailyComparisonConstants.gap
            let marker = BrightDailyComparisonConstants.markerWidth
            let usable = max(length - gap * 2 - marker, .zero)
            let secondary = max(usable * split / value, BrightDailyComparisonConstants.barHeight)
            HStack(spacing: gap) {
                segment(AnyShapeStyle(parts[0].color), outline: parts[0].color, isCurrent: isCurrent)
                    .frame(width: max(usable - secondary, .zero))

                Capsule()
                    .fill(Color.textColor.opacity(isCurrent ? Double.opaque : Double.lowOpacity))
                    .frame(width: marker, height: BrightDailyComparisonConstants.markerHeight)

                segment(AnyShapeStyle(parts[1].color), outline: parts[1].color, isCurrent: isCurrent)
                    .frame(width: secondary)
            }
        } else {
            segment(isSplit ? AnyShapeStyle(parts[0].color) : AnyShapeStyle(barStyle), outline: isSplit ? parts[0].color : appearance.tint, isCurrent: isCurrent)
                .frame(width: length)
        }
    }

    private func segment(_ fill: AnyShapeStyle, outline: Color, isCurrent: Bool) -> some View {
        RoundedRectangle(cornerRadius: .barCornerRadius)
            .fill(fill)
            .opacity(isCurrent ? Double.opaque : Double.veryLowOpacity)
            .overlay {
                if !isCurrent {
                    RoundedRectangle(cornerRadius: .barCornerRadius)
                        .strokeBorder(outline.opacity(Double.veryLowOpacity), lineWidth: BrightDailyComparisonConstants.outline)
                }
            }
    }

    private var axis: some View {
        VStack(spacing: .spacing1x) {
            GeometryReader { geometry in
                let count = max(Int(geometry.size.width / BrightDailyComparisonConstants.dotSpacing), 2)
                HStack(spacing: .spacing0x) {
                    ForEach(0 ... count, id: \.self) { index in
                        let isMajor = index == 0 || index == count / 2 || index == count
                        Capsule()
                            .fill(Color.textColor.opacity(isMajor ? Double.opaque : Double.semiLowOpacity))
                            .frame(width: BrightDailyComparisonConstants.dotSize, height: isMajor ? BrightDailyComparisonConstants.majorDot : BrightDailyComparisonConstants.dotSize)
                        if index < count {
                            Spacer(minLength: .spacing0x)
                        }
                    }
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: BrightDailyComparisonConstants.majorDot)

            HStack {
                BrightText("0", size: .body5, color: .semiLightTextColor)

                Spacer(minLength: .spacing1x)

                BrightText(appearance.format(top), size: .body5, color: .semiLightTextColor)
                    .monospacedDigit()
                    .contentTransition(.numericText(value: top))
            }
        }
    }

    @ViewBuilder
    private var change: some View {
        if let today, let yesterday {
            let difference = today - yesterday
            HStack(spacing: .spacing05x) {
                Image(systemName: difference >= 0 ? "arrow.up" : "arrow.down")
                    .font(.standardSFPro(size: .body2, weight: .regular))
                    .foregroundStyle(Color.semiLightTextColor)

                BrightText("\(appearance.format(abs(difference))) \(unit.uppercased()) \(changeSuffix.uppercased())", size: .body2, color: .semiLightTextColor)
                    .monospacedDigit()
                    .contentTransition(.numericText(value: difference))
            }
            .lineLimit(1)
        }
    }
}

extension BrightDailyComparisonWidgetV5 where Accessory == EmptyView {
    init(
        appearance: BrightWidgetAppearanceV5,
        unit: String,
        today: Double?,
        yesterday: Double?,
        todaySubtitle: String,
        parts: [BrightComparisonPartV5] = [],
        todaySplit: Double? = nil,
        yesterdaySplit: Double? = nil,
        changeSuffix: String = "today"
    ) {
        self.init(
            appearance: appearance,
            unit: unit,
            today: today,
            yesterday: yesterday,
            todaySubtitle: todaySubtitle,
            parts: parts,
            todaySplit: todaySplit,
            yesterdaySplit: yesterdaySplit,
            changeSuffix: changeSuffix
        ) {
            EmptyView()
        }
    }
}

private enum BrightDailyComparisonConstants {
    static let barHeight: CGFloat = .spacing4x
    static let tailStart = 0.8
    static let gap: CGFloat = .spacing05x
    static let markerWidth: CGFloat = 2
    static let markerHeight: CGFloat = .spacing3x
    static let outline: CGFloat = 0.5
    static let dotSize: CGFloat = 3
    static let majorDot: CGFloat = 7
    static let dotSpacing: CGFloat = .spacing2x + .spacing05x
}

#Preview {
    BrightDailyComparisonWidgetV5(
        appearance: BrightWidgetAppearanceV5(title: "Total energy", systemImage: "flame.fill", tint: .defaultCyan, unit: "Cal", iconGradient: [.defaultOrange, .defaultCyan]),
        unit: "Cal",
        today: 1_320,
        yesterday: 1_402,
        todaySubtitle: "Latest, 12:30 AM",
        parts: [BrightComparisonPartV5(title: "Non-active", color: .defaultCyan), BrightComparisonPartV5(title: "Active", color: .defaultOrange)],
        todaySplit: 180,
        yesterdaySplit: 120
    )
    .padding(.spacing3x)
    .frame(maxHeight: .infinity)
    .background(Color.defaultBackground)
}
