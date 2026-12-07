//
//  BrightRangeWidgetV5.swift
//  Bright
//
//  Created by Dom Montalto on 30/11/2026.
//

import SwiftUI

enum BrightRangeToneV5 {
    case good
    case below
    case above
    case warning
    case neutral

    var mark: (symbol: String, color: Color)? {
        switch self {
        case .good: ("checkmark.circle.fill", .defaultGreen)
        case .below: ("arrow.down.circle.fill", .defaultCyan)
        case .above: ("arrow.up.circle.fill", .defaultCyan)
        case .warning: ("exclamationmark.triangle.fill", .defaultYellow)
        case .neutral: nil
        }
    }
}

struct BrightRangeWidgetV5: View {
    let title: String
    let systemImage: String
    let tint: Color
    var subtitle: String?
    let value: String
    let unit: String
    var detail: String?
    let status: String
    var tone = BrightRangeToneV5.good
    let position: Double
    let range: ClosedRange<Double>
    let zones: [BrightBarV5.Zone]
    let lowLabel: String
    let highLabel: String
    var isOpenEnded = true
    var showsChevron = false
    var chevronFontSize: FontSizes = .body1
    var cardColor: Color = .defaultCards
    var change: Double?
    var changeSuffix = "today"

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
                BrightText(value, size: .standout1)
                    .monospacedDigit()
                    .contentTransition(.numericText())

                BrightText(unit, size: .body2, color: .lightTextColor)

                if let detail {
                    BrightText(detail, size: .body2, color: .lightTextColor)
                        .padding(.leading, .spacing05x)
                }
            }
            .lineLimit(1)

            VStack(spacing: .spacing0x) {
                BrightBarV5(.goal(position: position), range: range, zones: zones, cardColor: cardColor)

                HStack(spacing: .spacing0x) {
                    endLabel(lowLabel, systemImage: "arrow.left", isLeading: true)

                    Spacer(minLength: .spacing0x)

                    endLabel(highLabel, systemImage: "arrow.right", isLeading: false)
                }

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
        .accessibilityLabel("\(title), \(value) \(unit), \(status)")
    }

    private var header: some View {
        HStack(spacing: .spacing1x) {
            Image(systemName: systemImage)
                .font(.standard(size: .subheading, weight: .regular))
                .foregroundStyle(tint)
                .frame(width: .spacing4x, height: .spacing4x)

            BrightText(title, size: .body1)
                .lineLimit(1)

            Spacer(minLength: .spacing1x)

            BrightText(status, size: .body2, color: .semiLightTextColor)
                .lineLimit(1)

            if let mark = tone.mark {
                Image(systemName: mark.symbol)
                    .symbolRenderingMode(.palette)
                    .font(.standard(size: .subheading, weight: .regular))
                    .foregroundStyle(Color.white, mark.color)
            }

            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.standard(size: chevronFontSize, weight: .medium))
                    .foregroundStyle(Color.lightTextColor)
            }
        }
    }

    private func changeLine(_ change: Double) -> some View {
        HStack(spacing: .spacing05x) {
            Image(systemName: change >= 0 ? "arrow.up" : "arrow.down")
                .font(.standardSFPro(size: .body3, weight: .regular))
                .foregroundStyle(change >= 0 ? Color.defaultGreen : Color.defaultRed)

            BrightText("\(abs(change).formatted(.percent.precision(.fractionLength(0)))) \(changeSuffix.uppercased())", size: .body1, color: .lightTextColor)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity)
    }

    private func endLabel(_ text: String, systemImage: String, isLeading: Bool) -> some View {
        HStack(spacing: .spacing05x) {
            if isOpenEnded, isLeading {
                Image(systemName: systemImage)
                    .font(.standard(size: .body3, weight: .regular))
                    .foregroundStyle(Color.lightTextColor)
            }

            BrightText(text, size: .body2, color: .lightTextColor)
                .monospacedDigit()

            if isOpenEnded, !isLeading {
                Image(systemName: systemImage)
                    .font(.standard(size: .body3, weight: .regular))
                    .foregroundStyle(Color.lightTextColor)
            }
        }
        .lineLimit(1)
    }
}

#Preview {
    VStack(spacing: .spacing3x) {
        BrightRangeWidgetV5(
            title: "Sleep Score",
            systemImage: "moon.zzz.fill",
            tint: .defaultCyan,
            subtitle: "Last night, 11:12 PM – 8:45 AM",
            value: "68",
            unit: "%",
            status: "Below Normal",
            tone: .below,
            position: 68,
            range: 0 ... 100,
            zones: [.init(upperBound: 60, color: .defaultYellow), .init(upperBound: 80, color: .defaultCyan), .init(upperBound: 100, color: .defaultGreen)],
            lowLabel: "0",
            highLabel: "100%",
            isOpenEnded: false
        )

        BrightRangeWidgetV5(
            title: "Wrist Temp.",
            systemImage: "thermometer.medium",
            tint: .defaultOrange,
            value: "+1.2",
            unit: "°C",
            detail: "from baseline",
            status: "High",
            tone: .warning,
            position: 1.2,
            range: -1.5 ... 1.5,
            zones: [
                .init(upperBound: -1.05, color: .defaultYellow), .init(upperBound: -0.85, color: .defaultCyan), .init(upperBound: 0.85, color: .defaultGreen),
                .init(upperBound: 1.05, color: .defaultCyan), .init(upperBound: 1.5, color: .defaultYellow),
            ],
            lowLabel: "-1.5",
            highLabel: "+1.5"
        )
    }
    .padding(.spacing3x)
    .frame(maxHeight: .infinity)
    .background(Color.defaultBackground)
}
