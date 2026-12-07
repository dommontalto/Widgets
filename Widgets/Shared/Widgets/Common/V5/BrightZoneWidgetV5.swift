//
//  BrightZoneWidgetV5.swift
//  Widgets
//
//  Created by Dom Montalto on 7/12/2026.
//

import SwiftUI

struct BrightZoneSplitV5: Identifiable, Hashable {
    let title: String
    let color: Color
    let minutes: Double

    var id: String { title }
}

struct BrightZoneWidgetV5: View {
    var title = "Zone splits"
    var systemImage = "heart.circle"
    var tint: Color = .defaultRed
    var subtitle: String? = "Past 7 days"
    let splits: [BrightZoneSplitV5]
    var cardColor: Color = .defaultCards

    private var total: Double { splits.reduce(0) { $0 + max($1.minutes, 0) } }

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing3x) {
            VStack(alignment: .leading, spacing: .spacing05x) {
                HStack(spacing: .spacing1x) {
                    Image(systemName: systemImage)
                        .font(.standard(size: .subheading, weight: .regular))
                        .foregroundStyle(tint)
                        .frame(width: .spacing4x, height: .spacing4x)

                    BrightText(title, size: .body1)
                        .lineLimit(1)
                }

                if let subtitle {
                    BrightText(subtitle, size: .body2, color: .lightTextColor)
                        .lineLimit(1)
                }
            }

            BrightBarV5(.split(opacity: .lowOpacity, dividers: false), shares: splits.map { ($0.minutes, $0.color) }, cardColor: cardColor)

            VStack(spacing: .spacing0x) {
                ForEach(Array(splits.enumerated()), id: \.element.id) { index, split in
                    if index > 0 {
                        BrightDividerV5()
                    }

                    BrightRowV5(split.title, icon: .key(split.color), color: cardColor, horizontalPadding: .spacing0x) {
                        values(split)
                    }
                }
            }
            .environment(\.isInBrightRowGroup, true)
        }
        .padding([.top, .horizontal], .spacing3x)
        .padding(.bottom, .spacing105x)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .modifier(BrightCardModifierV5(color: cardColor))
        .animation(.brightEaseInOut, value: splits)
    }

    private func values(_ split: BrightZoneSplitV5) -> some View {
        let share = total > 0 ? split.minutes / total : 0
        return HStack(spacing: .spacing105x) {
            number(share.formatted(.number.scale(100).precision(.fractionLength(0))), unit: "%")

            BrightDividerV5(.vertical)
                .frame(height: .spacing4x)

            number(split.minutes.formatted(.number.precision(.fractionLength(0))), unit: "m")
        }
    }

    private func number(_ value: String, unit: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: .spacing05x) {
            BrightText(value, size: .standout3)
                .monospacedDigit()
                .contentTransition(.numericText())

            BrightText(unit, size: .body3, color: .lightTextColor)
        }
        .lineLimit(1)
    }
}

extension BrightZoneSplitV5 {
    static let demo: [BrightZoneSplitV5] = [
        .init(title: "Zone 1", color: .defaultBlue, minutes: 8),
        .init(title: "Zone 2", color: .defaultGreen, minutes: 22),
        .init(title: "Zone 3", color: .defaultYellow, minutes: 30),
        .init(title: "Zone 4", color: .defaultOrange, minutes: 50),
        .init(title: "Zone 5", color: .defaultRed, minutes: 15),
    ]
}

#Preview {
    BrightZoneWidgetV5(splits: BrightZoneSplitV5.demo)
        .padding(.spacing3x)
        .frame(maxHeight: .infinity)
        .background(Color.defaultBackground)
}
