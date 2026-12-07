//
//  BrightSplitWidgetV5.swift
//  Widgets
//
//  Created by Dom Montalto on 7/12/2026.
//

import SwiftUI

struct BrightSplitV5: Identifiable, Hashable {
    let title: String
    let color: Color
    let value: Double

    var id: String { title }
}

struct BrightSplitWidgetV5: View {
    let title: String
    var systemImage: String?
    var tint: Color = .textColor
    var subtitle: String?
    let unit: String
    let splits: [BrightSplitV5]
    var cardColor: Color = .defaultCards

    @State private var valueWidth: CGFloat = .zero

    private var total: Double { splits.reduce(0) { $0 + max($1.value, 0) } }

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing3x) {
            VStack(alignment: .leading, spacing: .spacing05x) {
                HStack(spacing: .spacing1x) {
                    if let systemImage {
                        Image(systemName: systemImage)
                            .font(.standard(size: .subheading, weight: .regular))
                            .foregroundStyle(tint)
                            .frame(width: .spacing4x, height: .spacing4x)
                    }

                    BrightText(title, size: .body1)
                        .lineLimit(1)
                }

                if let subtitle {
                    BrightText(subtitle, size: .body2, color: .lightTextColor)
                        .lineLimit(1)
                }
            }

            BrightBarV5(.split(opacity: .lowOpacity, dividers: false), shares: splits.map { ($0.value, $0.color) }, cardColor: cardColor)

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

    private func values(_ split: BrightSplitV5) -> some View {
        let share = total > 0 ? split.value / total : 0
        return HStack(spacing: .spacing105x) {
            number(share.formatted(.number.scale(100).precision(.fractionLength(0))), unit: "%")

            BrightDividerV5(.vertical)
                .frame(height: .spacing4x)

            number(split.value.formatted(.number.precision(.fractionLength(0))), unit: unit)
                .fixedSize()
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width in
                    valueWidth = max(valueWidth, width)
                }
                .frame(minWidth: valueWidth, alignment: .trailing)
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

extension BrightSplitWidgetV5 {
    static func zones(_ splits: [BrightSplitV5] = BrightSplitV5.zonesDemo) -> Self {
        BrightSplitWidgetV5(
            title: "Zone splits",
            systemImage: "heart.circle",
            tint: .defaultRed,
            subtitle: "Past 7 days",
            unit: "m",
            splits: splits
        )
    }
}

extension BrightSplitV5 {
    static let zonesDemo: [BrightSplitV5] = [
        .init(title: "Zone 1", color: .defaultBlue, value: 8),
        .init(title: "Zone 2", color: .defaultGreen, value: 22),
        .init(title: "Zone 3", color: .defaultYellow, value: 30),
        .init(title: "Zone 4", color: .defaultOrange, value: 50),
        .init(title: "Zone 5", color: .defaultRed, value: 15),
    ]
}

#Preview {
    VStack(spacing: .spacing3x) {
        BrightSplitWidgetV5.zones()

        BrightSplitWidgetV5(
            title: "TDEE split",
            subtitle: "12 AM – Now",
            unit: "Cal",
            splits: [
                .init(title: "BMR", color: .defaultCyan, value: 792),
                .init(title: "Non Exercise", color: .defaultGreen, value: 134),
                .init(title: "Active", color: .defaultOrange, value: 342),
            ]
        )
    }
    .padding(.spacing3x)
    .frame(maxHeight: .infinity)
    .background(Color.defaultBackground)
}
