//
//  BrightScoreWidgetV5.swift
//  Widgets
//
//  Created by Dom Montalto on 11/12/2026.
//

import SwiftUI

struct BrightScoreWidgetV5: View {
    let title: String
    let systemImage: String
    let tint: Color
    let subtitle: String
    let score: Int?
    var emptyStatus = String(localized: "Not enough data yet")
    var showsInsight = false
    var change: Double?
    var showsChevron = false
    var chevronFontSize: FontSizes = .body1
    var cardColor: Color = .defaultCards
    var allowsSelection = true

    @State private var touch: UnitPoint?
    @Environment(\.brightWidgetIsEmpty) private var isEmpty

    private var shownScore: Int? {
        isEmpty ? nil : score
    }

    private var band: WellbeingBand? {
        shownScore.map(WellbeingBand.init(score:))
    }

    private var isHeld: Bool {
        touch != nil && band != nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: showsInsight ? .spacing2x : .spacing0x) {
            VStack(alignment: .leading, spacing: .spacing05x) {
                header

                BrightText(isHeld ? bandRange : subtitle, size: .body2, color: .lightTextColor)
                    .lineLimit(1)
                    .contentTransition(.numericText())
            }

            if !showsInsight {
                Spacer(minLength: .spacing1x)
            }

            reading
                .padding(.top, showsInsight ? .spacing1x : .spacing0x)
                .opacity(isHeld ? .ultraLowOpacity : 1)

            if !showsInsight {
                Spacer(minLength: .spacing1x)
            }

            VStack(spacing: .spacing0x) {
                BrightBarV5(.goal(position: Double(shownScore ?? 0)), range: 0 ... 100, zones: WellbeingBand.zones, cardColor: cardColor)

                HStack(spacing: .spacing0x) {
                    BrightText("0", size: .body2, color: .lightTextColor)

                    Spacer(minLength: .spacing0x)

                    BrightText("100%", size: .body2, color: .lightTextColor)
                }
                .monospacedDigit()
                .lineLimit(1)

                if showsInsight, let change {
                    changeLine(change)
                        .padding(.top, .spacing2x)
                }
            }
            .opacity(isHeld ? .ultraLowOpacity : 1)
        }
        .padding(.spacing3x)
        .frame(maxWidth: .infinity, maxHeight: showsInsight ? nil : .infinity, alignment: .topLeading)
        .overlay {
            if allowsSelection && band != nil {
                BrightWidgetTouchLayerV5(touch: $touch)
            }
        }
        .animation(.brightEaseInOut, value: isHeld)
        .animation(.brightEaseInOut, value: shownScore)
        .brightHapticV5(.light, trigger: isHeld)
        .modifier(BrightCardModifierV5(color: cardColor))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(display)%, \(band?.title ?? emptyStatus)")
    }

    private var header: some View {
        HStack(spacing: .spacing1x) {
            BrightWidgetIconV5(systemImage: systemImage, style: tint)

            BrightText(title, size: .body1)
                .lineLimit(1)

            Spacer(minLength: .spacing1x)

            if let band {
                BrightStatusV5(status: band.title, scale: .score)
                    .lineLimit(1)
            } else {
                BrightText(emptyStatus, size: .body4, color: .lightTextColor)
                    .lineLimit(1)
            }

            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.standard(size: chevronFontSize, weight: .medium))
                    .foregroundStyle(Color.lightTextColor)
            }
        }
    }

    private var reading: some View {
        HStack(alignment: .firstTextBaseline, spacing: .spacing05x) {
            BrightText(display, size: .standout1)
                .monospacedDigit()
                .contentTransition(.numericText())

            BrightText("%", size: .body2, color: .lightTextColor)
        }
        .lineLimit(1)
    }

    private var display: String {
        shownScore.map { "\($0)" } ?? .brightEmptyValue
    }

    private var bandRange: String {
        let bands: [WellbeingBand] = [.low, .moderate, .good, .excellent]
        guard let band, let index = bands.firstIndex(of: band), WellbeingBand.zones.indices.contains(index) else { return subtitle }
        let low = index == 0 ? 0 : Int(WellbeingBand.zones[index - 1].upperBound)
        let high = Int(WellbeingBand.zones[index].upperBound)
        return "\(band.title): \(low)–\(high)%"
    }

    private func changeLine(_ change: Double) -> some View {
        HStack(spacing: .spacing05x) {
            Image(systemName: change >= 0 ? "arrow.up" : "arrow.down")
                .font(.standardSFPro(size: .body3, weight: .regular))
                .foregroundStyle(change >= 0 ? Color.defaultGreen : Color.defaultRed)

            BrightText("\(abs(change).formatted(.percent.precision(.fractionLength(0)))) TODAY", size: .body1, color: .lightTextColor)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    VStack(spacing: .spacing205x) {
        BrightScoreWidgetV5(
            title: "Sleep Score",
            systemImage: "moon.zzz.fill",
            tint: .defaultCyan,
            subtitle: "Last night, 10:45 PM – 6:52 AM",
            score: 82
        )
        .frame(width: 363, height: 174)

        BrightScoreWidgetV5(
            title: "Heart Score",
            systemImage: "heart.fill",
            tint: .defaultRed,
            subtitle: "Today",
            score: 64,
            showsInsight: true,
            change: 0.2,
            showsChevron: true
        )
    }
    .padding(.spacing3x)
    .frame(maxHeight: .infinity)
    .background(Color.defaultBackground)
}
