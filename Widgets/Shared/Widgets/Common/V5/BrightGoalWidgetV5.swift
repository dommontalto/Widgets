//
//  BrightGoalWidgetV5.swift
//  Bright
//
//  Created by Dom Montalto on 7/12/2026.
//

import SwiftUI

struct BrightGoalWidgetV5: View {
    let title: String
    let systemImage: String
    let tint: Color
    var subtitle: String?
    let value: Double
    let target: Double
    let unit: String
    var headroom = 1.25
    var change: Double?
    var changeSuffix = "today"
    var cardColor: Color = .defaultCards
    var format: (Double) -> String = { $0.formatted(.number.precision(.fractionLength(0))) }

    private var top: Double { max(target * headroom, value, 1) }

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing2x) {
            HStack(alignment: .top, spacing: .spacing2x) {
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

                Spacer(minLength: .spacing0x)

                HStack(alignment: .firstTextBaseline, spacing: .spacing05x) {
                    BrightText(format(value), size: .standout1)
                        .monospacedDigit()
                        .contentTransition(.numericText())

                    BrightText(unit, size: .body2, color: .lightTextColor)
                }
                .lineLimit(1)
            }

            VStack(spacing: .spacing0x) {
                BrightBarV5(
                    .goal(position: value),
                    range: 0 ... top,
                    zones: [
                        BrightBarV5.Zone(upperBound: target, color: .defaultCyan),
                        BrightBarV5.Zone(upperBound: top, color: .defaultGreen),
                    ],
                    cardColor: cardColor
                )

                HStack(spacing: .spacing0x) {
                    BrightText(format(0), size: .body2, color: .lightTextColor)

                    Spacer(minLength: .spacing0x)

                    BrightText("\(format(target)) \(unit)", size: .body2, color: .lightTextColor)
                        .monospacedDigit()
                }
                .lineLimit(1)

                if let change {
                    changeLine(change)
                        .padding(.top, .spacing2x)
                }
            }
        }
        .padding(.spacing3x)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .modifier(BrightCardModifierV5(color: cardColor))
        .animation(.brightEaseInOut, value: value)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(format(value)) of \(format(target)) \(unit)")
    }

    private func changeLine(_ change: Double) -> some View {
        HStack(spacing: .spacing05x) {
            Image(systemName: change >= 0 ? "arrow.up" : "arrow.down")
                .font(.standardSFPro(size: .body3, weight: .regular))
                .foregroundStyle(change >= 0 ? Color.defaultGreen : Color.defaultRed)

            BrightText("\(format(abs(change))) \(unit) \(changeSuffix)".uppercased(), size: .body1, color: .lightTextColor)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    BrightGoalWidgetV5(
        title: "Move Goal",
        systemImage: "figure.walk.motion",
        tint: .defaultGreen,
        subtitle: "Latest, 12:30 AM",
        value: 258,
        target: 400,
        unit: "Cal",
        change: 10
    )
    .padding(.spacing3x)
    .frame(maxHeight: .infinity)
    .background(Color.defaultBackground)
}
