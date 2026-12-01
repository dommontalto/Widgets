//
//  BrightPatternWidgetV5.swift
//  Bright
//
//  Created by Dom Montalto on 18/11/2026.
//

import SwiftUI

struct BrightPatternWidgetV5: View {
    let title: String
    let subtitle: String
    let hours: [Double]
    let color: Color
    var trackColor: Color?

    private var track: Color { trackColor ?? color }

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing3x) {
            VStack(alignment: .leading, spacing: .spacing05x) {
                BrightText(title, size: .body1)

                BrightText(subtitle, size: .body3, color: .lightTextColor)
            }
            .lineLimit(1)

            VStack(alignment: .leading, spacing: .spacing2x) {
                strip

                axis
            }
        }
        .padding(.spacing3x)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .modifier(BrightCardModifierV5(color: .defaultCards))
    }

    private var strip: some View {
        Capsule()
            .fill(track.opacity(.ultraLowOpacity))
            .overlay(alignment: .leading) {
                GeometryReader { geometry in
                    ForEach(Array(hours.enumerated()), id: \.offset) { _, hour in
                        Rectangle()
                            .fill(LinearGradient(colors: [color.opacity(.zero), color, color.opacity(.zero)], startPoint: .leading, endPoint: .trailing))
                            .frame(width: Constants.markWidth, height: geometry.size.height)
                            .offset(x: geometry.size.width * hour / 24 - Constants.markWidth / 2)
                    }
                }
            }
            .clipShape(Capsule())
            .overlay {
                Capsule()
                    .strokeBorder(track.opacity(.semiLowOpacity), lineWidth: Constants.lineWidth)
            }
            .frame(height: Constants.stripHeight)
    }

    private var axis: some View {
        let midnight = Calendar.current.startOfDay(for: .now)
        let noon = Calendar.current.date(byAdding: .hour, value: 12, to: midnight) ?? midnight
        return VStack(alignment: .leading, spacing: .spacing1x) {
            HStack(spacing: .spacing0x) {
                ForEach(0 ..< 24, id: \.self) { hour in
                    Group {
                        if hour.isMultiple(of: 12) {
                            Capsule()
                                .fill(Color.textColor)
                                .frame(width: Constants.dotSize, height: Constants.tickHeight)
                        } else {
                            Circle()
                                .fill(Color.textColor.opacity(.veryLowOpacity))
                                .frame(width: Constants.dotSize, height: Constants.dotSize)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            HStack(spacing: .spacing0x) {
                BrightText(midnight.formatted(.brightHour), size: .body5, color: .semiLightTextColor)
                    .frame(maxWidth: .infinity, alignment: .leading)

                BrightText(noon.formatted(.brightHour), size: .body5, color: .semiLightTextColor)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private enum Constants {
        static let stripHeight: CGFloat = .spacing2x + .spacing05x
        static let markWidth: CGFloat = .spacing5x
        static let lineWidth: CGFloat = 0.5
        static let dotSize: CGFloat = .spacing05x
        static let tickHeight: CGFloat = .spacing1x + .spacing05x
    }
}

#Preview {
    VStack(spacing: .spacing3x) {
        BrightPatternWidgetV5(
            title: "Avg energy pattern",
            subtitle: "Past 14 days",
            hours: [7.2, 7.6, 10.4, 11.1, 12.3, 13.5, 14.2, 17.1, 17.6, 18.2],
            color: .defaultOrange,
            trackColor: .defaultCyan
        )

        BrightPatternWidgetV5(
            title: "Avg steps pattern",
            subtitle: "Past 14 days",
            hours: [1.5, 7.1, 8.4, 9.2, 10.6, 12.8, 13.4, 14.1, 16.2, 18.3, 19.1, 20.7, 22.4],
            color: .defaultYellow
        )
    }
    .padding(.spacing3x)
    .frame(maxHeight: .infinity)
    .background(Color.defaultBackground)
}
