//
//  NutritionStoryCardView.swift
//  Widgets
//

import SwiftUI

struct NutritionStoryCardHost: View {
    let card: NutritionStoryCard
    let data: NutritionStoryData

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var reveal = 0.0

    var body: some View {
        NutritionStoryCardView(card: card, data: data, reveal: reduceMotion ? 1 : reveal)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.brightDraw) {
                    reveal = 1
                }
            }
    }
}

struct NutritionStoryCardView: View, Animatable {
    let card: NutritionStoryCard
    let data: NutritionStoryData
    var reveal: Double

    var animatableData: Double {
        get { reveal }
        set { reveal = newValue }
    }

    private var shown: Double { min(max(reveal, 0), 1) }

    var body: some View {
        Group {
            if card == .finale {
                finale
            } else {
                stat
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, .spacing4x)
    }

    private var stat: some View {
        VStack(alignment: .leading, spacing: .spacing5x) {
            HStack(spacing: .spacing1x) {
                Image(systemName: card.systemImage)
                    .font(.standardSFPro(size: .subheading, weight: .regular))
                    .foregroundStyle(Color.textColor)

                BrightText(card.title, size: .subheading)
            }

            VStack(alignment: .leading, spacing: .spacing1x) {
                HStack(alignment: .firstTextBaseline, spacing: .spacing1x) {
                    BrightText(number, size: .enormous)
                        .monospacedDigit()

                    if let unit {
                        BrightText(unit, size: .heading, color: .lightTextColor)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(Constants.minimumScale)

                BrightText(copy, size: .heading, color: .semiLightTextColor)
                    .fixedSize(horizontal: false, vertical: true)
            }

            graphic
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var number: String {
        switch card {
        case .intake: whole(data.intake * shown)
        case .balance: "\(data.isSurplus ? "+" : "-")\(whole(abs(data.balance) * shown))"
        case .macros: percent(data.topMacroShare * shown)
        case .micros: percent(data.microCoverage * shown)
        case .meals: whole(Double(data.mealCount) * shown)
        case .finale: ""
        }
    }

    private var unit: String? {
        switch card {
        case .intake, .balance: "Cal"
        case .meals: data.mealCount == 1 ? String(localized: "meal") : String(localized: "meals")
        case .macros, .micros, .finale: nil
        }
    }

    private var copy: String {
        switch card {
        case .intake:
            data.scope == .today
                ? String(localized: "of \(whole(data.target)) Cal, \(percent(data.intakeShare)) of your target")
                : String(localized: "of \(whole(data.target)) Cal, \(percent(data.intakeShare)) of your weekly target")
        case .balance:
            data.isSurplus
                ? String(localized: "A surplus: you ate \(whole(data.intake)) Cal and burned \(whole(data.burned ?? 0))")
                : String(localized: "A deficit: you burned \(whole(data.burned ?? 0)) Cal and ate \(whole(data.intake))")
        case .macros:
            String(localized: "of your energy came from \(data.topMacro?.title.lowercased() ?? "macros")")
        case .micros:
            data.scope == .today
                ? String(localized: "of your pinned micro targets covered")
                : String(localized: "of your pinned micro targets covered on an average day")
        case .meals:
            String(localized: "Biggest was \(data.biggestMeal) at \(whole(data.biggestMealCalories)) Cal")
        case .finale:
            ""
        }
    }

    @ViewBuilder
    private var graphic: some View {
        switch card {
        case .intake: intakeGraphic
        case .balance: balanceGraphic
        case .macros: macroGraphic
        case .micros: microGraphic
        case .meals: mealGraphic
        case .finale: EmptyView()
        }
    }

    private var intakeGraphic: some View {
        VStack(spacing: .spacing1x) {
            bar(share: min(data.intakeShare, 1) * shown, color: .textColor)

            HStack(spacing: .spacing0x) {
                BrightText("0", size: .body3, color: .lightTextColor)

                Spacer(minLength: .spacing0x)

                BrightText(whole(data.target), size: .body3, color: .lightTextColor)
            }
        }
    }

    private var balanceGraphic: some View {
        let range = Constants.balanceRange * Double(max(data.dayCount, 1))
        let share = min(abs(data.balance) / range, 1) * shown
        return VStack(spacing: .spacing1x) {
            GeometryReader { geometry in
                let half = geometry.size.width / 2
                let width = half * share
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.textColor.opacity(.minimalOpacity))
                        .frame(height: Constants.barHeight)

                    Capsule()
                        .fill(Color.textColor)
                        .frame(width: width, height: Constants.barHeight)
                        .offset(x: data.isSurplus ? half : half - width)

                    Capsule()
                        .fill(Color.textColor)
                        .frame(width: Constants.centreWidth, height: Constants.centreHeight)
                        .offset(x: half - Constants.centreWidth / 2)
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: Constants.centreHeight)

            HStack(spacing: .spacing0x) {
                BrightText(String(localized: "Burned \(whole(data.burned ?? 0))"), size: .body3, color: .lightTextColor)

                Spacer(minLength: .spacing0x)

                BrightText(String(localized: "Ate \(whole(data.intake))"), size: .body3, color: .lightTextColor)
            }
        }
    }

    private var macroGraphic: some View {
        HStack(alignment: .top, spacing: .spacing0x) {
            ForEach(data.macros) { macro in
                VStack(spacing: .spacing2x) {
                    BrightRingV5(progress: macro.progress, color: macro.color, size: .large)

                    VStack(spacing: .spacing05x) {
                        BrightText(macro.title, size: .body1)

                        BrightText("\(whole(macro.grams * shown))/\(whole(macro.target)) g", size: .body3, color: .lightTextColor)
                            .monospacedDigit()
                    }
                    .lineLimit(1)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var microGraphic: some View {
        VStack(spacing: .spacing3x) {
            ForEach(data.micros) { micro in
                VStack(spacing: .spacing1x) {
                    HStack(spacing: .spacing1x) {
                        BrightText(micro.title, size: .body1)

                        Spacer(minLength: .spacing0x)

                        BrightText("\(whole(micro.value * shown))/\(whole(micro.target)) \(micro.unit)", size: .body3, color: .lightTextColor)
                            .monospacedDigit()
                    }
                    .lineLimit(1)

                    bar(share: min(micro.progress, 1) * shown, color: micro.color)
                }
            }
        }
    }

    @ViewBuilder
    private var mealGraphic: some View {
        if let window = data.eatingWindow, let first = data.firstMealHour, let last = data.lastMealHour {
            VStack(alignment: .leading, spacing: .spacing2x) {
                VStack(alignment: .leading, spacing: .spacing05x) {
                    BrightText(data.scope == .today ? "Eating window" : "Usual eating window", size: .body2, color: .lightTextColor)

                    BrightText(window, size: .heading)
                }

                GeometryReader { geometry in
                    let start = geometry.size.width * first / Constants.hoursInDay
                    let width = geometry.size.width * (last - first) / Constants.hoursInDay * shown
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.textColor.opacity(.minimalOpacity))

                        Capsule()
                            .fill(Color.textColor)
                            .frame(width: max(width, shown > 0 ? Constants.barHeight : 0))
                            .offset(x: start)
                    }
                }
                .frame(height: Constants.barHeight)
            }
        }
    }

    private var finale: some View {
        VStack(spacing: .spacing4x) {
            Image(ImageNames.brightLogoSearchingV4)
                .resizable()
                .scaledToFit()
                .frame(width: Constants.logoSize, height: Constants.logoSize)
                .scaleEffect(Constants.logoRestScale + (1 - Constants.logoRestScale) * shown)
                .opacity(shown)

            VStack(spacing: .spacing3x) {
                BrightText(data.scope.closing, size: .standout1)

                BrightText(closingSummary, size: .body1, color: .semiLightTextColor)
            }
            .multilineTextAlignment(.center)
        }
    }

    private var closingSummary: String {
        var parts = [String(localized: "\(whole(data.intake)) Cal")]
        if data.mealCount > 0 {
            parts.append(data.mealCount == 1 ? String(localized: "1 meal") : String(localized: "\(data.mealCount) meals"))
        }
        if data.burned != nil {
            parts.append(
                data.isSurplus
                    ? String(localized: "\(whole(abs(data.balance))) Cal surplus")
                    : String(localized: "\(whole(abs(data.balance))) Cal deficit")
            )
        }
        return parts.joined(separator: " · ")
    }

    private func bar(share: Double, color: Color) -> some View {
        Capsule()
            .fill(Color.textColor.opacity(.minimalOpacity))
            .overlay(alignment: .leading) {
                GeometryReader { geometry in
                    Capsule()
                        .fill(color)
                        .frame(width: max(geometry.size.width * share, share > 0 ? Constants.barHeight : 0))
                }
            }
            .frame(height: Constants.barHeight)
    }

    private func whole(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0)))
    }

    private func percent(_ value: Double) -> String {
        value.formatted(.percent.precision(.fractionLength(0)))
    }

    private enum Constants {
        static let minimumScale = 0.6
        static let barHeight: CGFloat = .spacing2x
        static let centreWidth: CGFloat = .spacing05x
        static let centreHeight: CGFloat = .spacing4x
        static let balanceRange = 1_000.0
        static let hoursInDay = 24.0
        static let logoSize: CGFloat = .spacing12x
        static let logoRestScale = 0.6
    }
}

#Preview {
    NutritionStoryCardView(card: .macros, data: NutritionDemo.story(for: .today), reveal: 1)
        .background(Color.defaultBackground)
}
