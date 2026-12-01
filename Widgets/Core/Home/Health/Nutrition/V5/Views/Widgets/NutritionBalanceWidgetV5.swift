//
//  NutritionBalanceWidgetV5.swift
//  Widgets
//

import SwiftUI

struct NutritionBalanceWidgetV5: View {
    let subtitle: String
    let intake: Double
    let activity: Double
    var range: Double = 1_000
    var unit = "Cal"

    @State private var isRevealed = false

    private var balance: Double { intake - activity }

    private var share: CGFloat {
        guard range > 0 else { return 0 }
        return min(abs(balance) / range, 1)
    }

    private var isSurplus: Bool { balance >= 0 }

    private var tint: Color { isSurplus ? .defaultCyan : .defaultYellow }

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing3x) {
            HStack(alignment: .top, spacing: .spacing1x) {
                VStack(alignment: .leading, spacing: .spacing05x) {
                    BrightText("Intake Balance", size: .body1)

                    BrightText(subtitle, size: .body3, color: .lightTextColor)
                }
                .lineLimit(1)

                Spacer(minLength: .spacing0x)

                HStack(spacing: .spacing2x) {
                    chip(format(intake), systemImage: "arrow.right", tint: .defaultGreen)

                    chip(format(activity), systemImage: "flame.fill", tint: .defaultOrange)
                }
            }

            VStack(alignment: .leading, spacing: .spacing05x) {
                BrightText(isSurplus ? "Surplus" : "Deficit", size: .body2, color: .semiLightTextColor)
                    .contentTransition(.interpolate)

                HStack(alignment: .firstTextBaseline, spacing: .spacing05x) {
                    BrightText("\(isSurplus ? "+" : "-")\(format(abs(balance)))", size: .standout1)
                        .monospacedDigit()
                        .contentTransition(.numericText(value: balance))

                    BrightText(unit, size: .body2, color: .lightTextColor)
                }
            }

            VStack(spacing: .spacing105x) {
                bar

                axis
            }
            .padding(.top, .spacing2x)
        }
        .padding(.spacing3x)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .modifier(BrightCardModifierV5(color: .defaultCards))
        .brightRevealV5($isRevealed)
        .animation(.brightEaseInOut, value: balance)
    }

    private func chip(_ text: String, systemImage: String, tint: Color) -> some View {
        HStack(spacing: .spacing1x) {
            Image(systemName: systemImage)
                .font(.standardSFPro(size: .body1, weight: .regular))
                .foregroundStyle(tint)

            BrightText(text, size: .body1, color: .semiLightTextColor)
                .monospacedDigit()
        }
        .lineLimit(1)
    }

    private var bar: some View {
        GeometryReader { geometry in
            let half = geometry.size.width / 2
            let width = max(half * share * (isRevealed ? 1 : 0), share > 0 && isRevealed ? Constants.barHeight : 0)
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(LinearGradient(
                        colors: [tint.opacity(.zero), tint],
                        startPoint: isSurplus ? .leading : .trailing,
                        endPoint: isSurplus ? .trailing : .leading
                    ))
                    .frame(width: width, height: Constants.barHeight)
                    .offset(x: isSurplus ? half : half - width)

                Capsule()
                    .fill(Color.textColor)
                    .frame(width: Constants.centreWidth, height: Constants.centreHeight)
                    .offset(x: half - Constants.centreWidth / 2)
            }
            .frame(maxHeight: .infinity)
        }
        .frame(height: Constants.centreHeight)
    }

    private var axis: some View {
        VStack(spacing: .spacing1x) {
            HStack(spacing: .spacing0x) {
                ForEach(0 ... Constants.ticks, id: \.self) { tick in
                    Circle()
                        .fill(Color.textColor.opacity(.veryLowOpacity))
                        .frame(width: Constants.dotSize, height: Constants.dotSize)

                    if tick < Constants.ticks {
                        Spacer(minLength: .spacing0x)
                    }
                }
            }

            HStack(spacing: .spacing0x) {
                BrightText("-\(format(range / 2))", size: .body2, color: .lightTextColor)
                    .monospacedDigit()

                Spacer(minLength: .spacing0x)

                BrightText("0", size: .body2, color: .lightTextColor)

                Spacer(minLength: .spacing0x)

                BrightText("+\(format(range / 2))", size: .body2, color: .lightTextColor)
                    .monospacedDigit()
            }
        }
    }

    private func format(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0)))
    }

    private enum Constants {
        static let barHeight: CGFloat = .spacing105x
        static let centreWidth: CGFloat = 1.5
        static let centreHeight: CGFloat = .spacing3x
        static let ticks = 24
        static let dotSize: CGFloat = .spacing05x
    }
}

#Preview {
    VStack(spacing: .spacing3x) {
        NutritionBalanceWidgetV5(subtitle: "12 AM – Now", intake: 2_210, activity: 1_998)
        NutritionBalanceWidgetV5(subtitle: "12 AM – Now", intake: 1_640, activity: 2_010)
    }
    .padding(.spacing3x)
    .frame(maxHeight: .infinity)
    .background(Color.defaultBackground)
}
