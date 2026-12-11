//
//  BrightTrendWidgetV5.swift
//  Widgets
//
//  Created by Dom Montalto on 1/12/2026.
//

import SwiftUI

struct BrightTrendRowV5: Identifiable, Hashable {
    let id: String
    let title: String
    let change: Double?
    let points: [Double?]

    static func title(for period: String) -> String? {
        switch period {
        case "month": String(localized: "Past 1 Month")
        case "threeMonths": String(localized: "Past 3 Months")
        case "year": String(localized: "Past 1 Year")
        default: nil
        }
    }

    static func demo(base: Double, swing: Double, seed: Int) -> [BrightTrendRowV5] {
        [("month", 30), ("threeMonths", 91), ("year", 365)].enumerated().map { index, period in
            let points = (0 ..< BrightTrendConstants.demoPoints).map { step in
                let phase = Double(step + seed * 7 + index * 3)
                return base + swing * (sin(phase / 3.1) * 0.6 + sin(phase / 1.3) * 0.25 + Double(step) / Double(BrightTrendConstants.demoPoints) * (index == 1 ? -0.5 : 0.5))
            }
            return BrightTrendRowV5(id: period.0, title: title(for: period.0) ?? "", change: (points.last ?? 0) - (points.first ?? 0), points: points)
        }
    }
}

struct BrightTrendWidgetV5: View {
    let appearance: BrightWidgetAppearanceV5
    var subtitle = String(localized: "Rolling AVG")
    let rows: [BrightTrendRowV5]
    var onSelect: ((BrightTrendRowV5) -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing3x) {
            VStack(alignment: .leading, spacing: .spacing1x) {
                HStack(spacing: .spacing1x) {
                    BrightWidgetIconV5(systemImage: "arrow.up.arrow.down", style: appearance.iconStyle)

                    BrightText(String(localized: "\(appearance.title) Trend"), size: .body1)
                        .lineLimit(1)
                        .contentTransition(.numericText())
                }

                BrightText(subtitle, size: .body2, color: .lightTextColor)
            }

            VStack(spacing: .spacing2x) {
                HStack(spacing: .spacing0x) {
                    BrightText(String(localized: "Period"), size: .body2, color: .lightTextColor)
                        .frame(width: BrightTrendConstants.periodWidth, alignment: .leading)

                    BrightText(String(localized: "Trend"), size: .body2, color: .lightTextColor)

                    Spacer(minLength: .spacing0x)
                }

                VStack(spacing: .spacing2x) {
                    ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                        if index > 0 {
                            BrightDividerV5()
                        }

                        if let onSelect {
                            Button {
                                onSelect(row)
                            } label: {
                                rowView(row)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        } else {
                            rowView(row)
                        }
                    }
                }
            }
        }
        .padding(.spacing3x)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .modifier(BrightCardModifierV5(color: .defaultCards))
        .animation(.brightEaseInOut, value: rows)
    }

    private func rowView(_ row: BrightTrendRowV5) -> some View {
        HStack(spacing: .spacing0x) {
            BrightText(row.title, size: .body1)
                .lineLimit(1)
                .frame(width: BrightTrendConstants.periodWidth, alignment: .leading)

            HStack(spacing: .spacing05x) {
                if let change = row.change {
                    Image(systemName: change >= 0 ? "arrow.up" : "arrow.down")
                        .font(.standardSFPro(size: .body1, weight: .regular))
                        .foregroundStyle(change >= 0 ? Color.defaultGreen : Color.defaultRed)

                    BrightText(signed(change), size: .body1, color: .lightTextColor)
                        .monospacedDigit()
                        .fixedSize()
                        .contentTransition(.numericText(value: change))
                } else {
                    BrightText("–", size: .body1, color: .lightTextColor)
                }
            }
            .lineLimit(1)

            Spacer(minLength: .spacing2x)

            BrightTrendSparkline(points: row.points, tint: appearance.tint)
                .frame(width: BrightTrendConstants.sparklineWidth, height: BrightTrendConstants.sparklineHeight)

            if onSelect != nil {
                Image(systemName: "chevron.right")
                    .font(.standard(size: .body3, weight: .medium))
                    .foregroundStyle(Color.lightTextColor)
                    .padding(.leading, .spacing2x)
            }
        }
    }

    private func signed(_ value: Double) -> String {
        (value >= 0 ? "+" : "-") + appearance.format(abs(value))
    }
}

private struct BrightTrendSparkline: View {
    let points: [Double?]
    let tint: Color

    var body: some View {
        GeometryReader { geometry in
            let plotted = plot(in: geometry.size)
            if plotted.count > 1 {
                ZStack {
                    area(plotted, height: geometry.size.height)
                        .fill(LinearGradient(colors: [tint.opacity(.veryLowOpacity), tint.opacity(.zero)], startPoint: .top, endPoint: .bottom))

                    line(plotted)
                        .stroke(tint, style: StrokeStyle(lineWidth: BrightTrendConstants.lineWidth, lineCap: .round, lineJoin: .round))
                }
            }
        }
    }

    private func plot(in size: CGSize) -> [CGPoint] {
        let indexed = points.enumerated().compactMap { index, value in value.map { (index, $0) } }
        guard let low = indexed.map(\.1).min(), let high = indexed.map(\.1).max(), points.count > 1 else { return [] }
        let span = max(high - low, .leastNonzeroMagnitude)
        let inset = BrightTrendConstants.lineWidth
        return indexed.map { index, value in
            CGPoint(
                x: size.width * CGFloat(index) / CGFloat(points.count - 1),
                y: inset + (size.height - inset * 2) * (1 - CGFloat((value - low) / span))
            )
        }
    }

    private func line(_ plotted: [CGPoint]) -> Path {
        Path { path in
            path.addLines(plotted)
        }
    }

    private func area(_ plotted: [CGPoint], height: CGFloat) -> Path {
        Path { path in
            guard let first = plotted.first, let last = plotted.last else { return }
            path.move(to: CGPoint(x: first.x, y: height))
            plotted.forEach { path.addLine(to: $0) }
            path.addLine(to: CGPoint(x: last.x, y: height))
            path.closeSubpath()
        }
    }
}

private enum BrightTrendConstants {
    static let periodWidth: CGFloat = .spacing12x + .spacing8x
    static let sparklineWidth: CGFloat = .spacing12x
    static let sparklineHeight: CGFloat = .spacing5x
    static let lineWidth: CGFloat = 1.5
    static let demoPoints = 30
}

#Preview {
    BrightTrendWidgetV5(
        appearance: BrightWidgetAppearanceV5(title: "Total Energy", systemImage: "flame.fill", tint: .defaultCyan, unit: "Cal", iconGradient: [.defaultOrange, .defaultCyan]),
        rows: BrightTrendRowV5.demo(base: 2_000, swing: 300, seed: 1)
    )
    .padding(.spacing3x)
    .frame(maxHeight: .infinity)
    .background(Color.defaultBackground)
}
