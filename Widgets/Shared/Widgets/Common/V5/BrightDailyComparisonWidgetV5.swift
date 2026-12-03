//
//  BrightDailyComparisonWidgetV5.swift
//  Bright
//
//  Created by Dom Montalto on 20/11/2026.
//

import SwiftUI

struct BrightDailyComparisonWidgetV5<Accessory: View>: View {
    let appearance: BrightWidgetAppearanceV5
    let unit: String
    let today: Double?
    let yesterday: Double?
    let todaySubtitle: String
    let accessory: Accessory

    init(
        appearance: BrightWidgetAppearanceV5,
        unit: String,
        today: Double?,
        yesterday: Double?,
        todaySubtitle: String,
        @ViewBuilder accessory: () -> Accessory
    ) {
        self.appearance = appearance
        self.unit = unit
        self.today = today
        self.yesterday = yesterday
        self.todaySubtitle = todaySubtitle
        self.accessory = accessory()
    }

    private var top: Double { max(today ?? 0, yesterday ?? 0, 1) }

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
            HStack(spacing: .spacing1x) {
                BrightWidgetIconV5(systemImage: appearance.systemImage, style: appearance.iconStyle, image: appearance.iconImage)
                    .contentTransition(.symbolEffect(.replace.magic(fallback: .replace)))

                BrightText(appearance.title, size: .subheading2)
                    .lineLimit(1)
                    .contentTransition(.numericText())

                accessory
            }
            .animation(.brightEaseInOut, value: appearance)

            VStack(alignment: .leading, spacing: .spacing4x) {
                row(title: "Today", subtitle: todaySubtitle, value: today, isCurrent: true)

                row(title: "Yesterday", subtitle: nil, value: yesterday, isCurrent: false)
            }
        }
        .padding(.spacing3x)
        .padding(.bottom, .spacing2x)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .modifier(BrightCardModifierV5(color: .defaultCards))
        .animation(.brightEaseInOut, value: today)
        .animation(.brightEaseInOut, value: yesterday)
    }

    private func row(title: String, subtitle: String?, value: Double?, isCurrent: Bool) -> some View {
        VStack(alignment: .leading, spacing: .spacing1x) {
            HStack(spacing: .spacing05x) {
                BrightText(title, size: .body4, color: isCurrent ? .textColor : .lightTextColor)

                if let subtitle {
                    BrightText(subtitle, size: .body4, color: .textColor.opacity(.semiLowOpacity))
                }
            }
            .lineLimit(1)

            HStack(alignment: .firstTextBaseline, spacing: .spacing05x) {
                BrightText(value.map(appearance.format) ?? "–", size: .standout1)
                    .monospacedDigit()
                    .contentTransition(.numericText(value: value ?? 0))

                BrightText(unit, size: .body2, color: .lightTextColor)
            }

            GeometryReader { geometry in
                Capsule()
                    .fill(barStyle)
                    .frame(width: max(geometry.size.width * (value ?? 0) / top, BrightDailyComparisonConstants.barHeight))
            }
            .frame(height: BrightDailyComparisonConstants.barHeight)
            .opacity(value == nil ? CGFloat.zero : Double.opaque)
            .padding(.top, .spacing05x)
        }
    }
}

extension BrightDailyComparisonWidgetV5 where Accessory == EmptyView {
    init(appearance: BrightWidgetAppearanceV5, unit: String, today: Double?, yesterday: Double?, todaySubtitle: String) {
        self.init(appearance: appearance, unit: unit, today: today, yesterday: yesterday, todaySubtitle: todaySubtitle) {
            EmptyView()
        }
    }
}

private enum BrightDailyComparisonConstants {
    static let barHeight: CGFloat = .spacing105x
    static let tailStart = 0.8
}

#Preview {
    BrightDailyComparisonWidgetV5(
        appearance: BrightWidgetAppearanceV5(title: "Total Energy", systemImage: "flame.fill", tint: .defaultCyan, unit: "Cal", iconGradient: [.defaultOrange, .defaultCyan]),
        unit: "Cal",
        today: 1_532,
        yesterday: 2_140,
        todaySubtitle: "12 AM – Now"
    ) {
        BrightPillButton("Total Energy", buttonSize: .small) {}
    }
    .padding(.spacing3x)
    .frame(maxHeight: .infinity)
    .background(Color.defaultBackground)
}
