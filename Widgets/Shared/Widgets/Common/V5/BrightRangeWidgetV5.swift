//
//  BrightRangeWidgetV5.swift
//  Bright
//
//  Created by Dom Montalto on 30/11/2026.
//

import SwiftUI

struct BrightRangeZoneV5: Hashable {
    let upperBound: Double
    let color: Color
}

enum BrightRangeToneV5 {
    case good
    case warning
    case neutral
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
    let zones: [BrightRangeZoneV5]
    let lowLabel: String
    let highLabel: String
    var isOpenEnded = true
    var showsChevron = false
    var cardColor: Color = .defaultCards
    var change: Double?
    var changeSuffix = "today"

    @State private var isRevealed = false

    private var span: Double { max(range.upperBound - range.lowerBound, .leastNonzeroMagnitude) }

    private var clamped: Double { min(max(position, range.lowerBound), range.upperBound) }

    private var activeIndex: Int {
        zones.firstIndex { clamped <= $0.upperBound } ?? max(zones.count - 1, 0)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing2x) {
            VStack(alignment: .leading, spacing: .spacing05x) {
                header

                if subtitle != nil || change != nil {
                    HStack(spacing: .spacing1x) {
                        if let subtitle {
                            BrightText(subtitle, size: .body2, color: .lightTextColor)
                                .lineLimit(1)
                        }

                        Spacer(minLength: .spacing0x)

                        if let change {
                            changeLine(change)
                        }
                    }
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
                bar

                HStack(spacing: .spacing0x) {
                    endLabel(lowLabel, systemImage: "arrow.left", isLeading: true)

                    Spacer(minLength: .spacing0x)

                    endLabel(highLabel, systemImage: "arrow.right", isLeading: false)
                }
            }
        }
        .padding(.spacing3x)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .modifier(BrightCardModifierV5(color: cardColor))
        .animation(.brightEaseInOut, value: value)
        .brightRevealV5($isRevealed)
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

            if tone != .neutral {
                Image(systemName: tone == .warning ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                    .font(.standard(size: .subheading, weight: .regular))
                    .foregroundStyle(tone == .warning ? Color.defaultYellow : Color.defaultGreen)
            }

            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.standard(size: .body1, weight: .medium))
                    .foregroundStyle(Color.lightTextColor)
            }
        }
    }

    private var bar: some View {
        GeometryReader { geometry in
            let widths = zoneWidths(in: geometry.size.width)

            ZStack(alignment: .leading) {
                HStack(spacing: BrightRangeWidgetConstants.zoneGap) {
                    ForEach(Array(zones.enumerated()), id: \.offset) { index, zone in
                        RoundedRectangle(cornerRadius: .squareCornerRadius, style: .continuous)
                            .fill(zone.color.opacity(index == activeIndex ? Double.opaque : Double.minimalOpacity))
                            .overlay {
                                RoundedRectangle(cornerRadius: .squareCornerRadius, style: .continuous)
                                    .strokeBorder(zone.color.opacity(index == activeIndex ? Double.zero : Double.semiLowOpacity), lineWidth: BrightRangeWidgetConstants.strokeWidth)
                            }
                            .frame(width: index < widths.count ? widths[index] : .zero)
                    }
                }
                .padding(.vertical, BrightRangeWidgetConstants.markerOverhang)

                marker
                    .offset(x: (isRevealed ? markerX(widths: widths) : .zero) - BrightRangeWidgetConstants.markerWidth / 2)
                    .animation(.brightReveal, value: isRevealed)
                    .animation(.brightEaseInOut, value: position)
            }
        }
        .frame(height: BrightRangeWidgetConstants.barHeight + BrightRangeWidgetConstants.markerOverhang * 2)
    }

    private var marker: some View {
        VStack(spacing: .spacing0x) {
            pointer(pointsDown: true)

            Spacer(minLength: .spacing0x)

            Capsule()
                .fill(Color.defaultBlack)
                .frame(width: BrightRangeWidgetConstants.lineWidth, height: BrightRangeWidgetConstants.lineHeight)

            Spacer(minLength: .spacing0x)

            pointer(pointsDown: false)
        }
        .padding(.vertical, BrightRangeWidgetConstants.pointerInset)
        .frame(width: BrightRangeWidgetConstants.markerWidth)
    }

    private func pointer(pointsDown: Bool) -> some View {
        BrightRangePointerShape(pointsDown: pointsDown)
            .fill(Color.textColor)
            .background {
                BrightRangePointerShape(pointsDown: pointsDown)
                    .stroke(cardColor, style: StrokeStyle(lineWidth: BrightRangeWidgetConstants.pointerGap * 2, lineJoin: .round))
            }
            .frame(width: BrightRangeWidgetConstants.pointerWidth, height: BrightRangeWidgetConstants.pointerHeight)
    }

    private func changeLine(_ change: Double) -> some View {
        HStack(spacing: .spacing05x) {
            Image(systemName: change >= 0 ? "arrow.up" : "arrow.down")
                .font(.standardSFPro(size: .body3, weight: .regular))
                .foregroundStyle(change >= 0 ? Color.defaultGreen : Color.defaultRed)

            BrightText("\(abs(change).formatted(.percent.precision(.fractionLength(0)))) \(changeSuffix.uppercased())", size: .body2, color: .lightTextColor)
                .monospacedDigit()
        }
        .lineLimit(1)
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

    private func zoneWidths(in width: CGFloat) -> [CGFloat] {
        let usable = max(width - BrightRangeWidgetConstants.zoneGap * CGFloat(max(zones.count - 1, 0)), 0)
        var lower = range.lowerBound
        return zones.map { zone in
            let upper = min(max(zone.upperBound, lower), range.upperBound)
            defer { lower = upper }
            return usable * (upper - lower) / span
        }
    }

    private func markerX(widths: [CGFloat]) -> CGFloat {
        guard activeIndex < widths.count else { return .zero }
        let lower = activeIndex == 0 ? range.lowerBound : zones[activeIndex - 1].upperBound
        let upper = min(zones[activeIndex].upperBound, range.upperBound)
        let share = upper > lower ? (clamped - lower) / (upper - lower) : 0
        let before = widths.prefix(activeIndex).reduce(0, +) + BrightRangeWidgetConstants.zoneGap * CGFloat(activeIndex)
        return before + widths[activeIndex] * share
    }
}

struct BrightRangePointerShape: Shape {
    let pointsDown: Bool

    func path(in rect: CGRect) -> Path {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + rect.width * x, y: rect.minY + rect.height * (pointsDown ? y : 1 - y))
        }
        var path = Path()
        path.move(to: point(0.62, 0.92))
        path.addCurve(to: point(0.38, 0.92), control1: point(0.567, 1.025), control2: point(0.433, 1.025))
        path.addLine(to: point(0.02, 0.23))
        path.addCurve(to: point(0.14, 0), control1: point(-0.034, 0.128), control2: point(0.033, 0))
        path.addLine(to: point(0.86, 0))
        path.addCurve(to: point(0.98, 0.23), control1: point(0.967, 0), control2: point(1.034, 0.128))
        path.closeSubpath()
        return path
    }
}

private enum BrightRangeWidgetConstants {
    static let barHeight: CGFloat = .spacing6x
    static let markerOverhang: CGFloat = .spacing2x - .spacing025x
    static let markerWidth: CGFloat = .spacing3x
    static let pointerWidth: CGFloat = .spacing2x - .spacing025x
    static let pointerHeight: CGFloat = .spacing105x
    static let pointerInset: CGFloat = .spacing05x
    static let pointerGap: CGFloat = .spacing05x
    static let lineWidth: CGFloat = .spacing05x + .spacing025x
    static let lineHeight: CGFloat = .spacing3x
    static let zoneGap: CGFloat = .spacing05x
    static let strokeWidth: CGFloat = 1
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
            status: "Average",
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
            status: "Out of range",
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
