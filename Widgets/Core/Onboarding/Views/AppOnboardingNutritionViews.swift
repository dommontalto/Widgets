//
//  AppOnboardingNutritionViews.swift
//  Widgets
//

import SwiftUI

struct AppOnboardingUsageView: View {
    @Bindable var viewModel: AppOnboardingViewModel

    var body: some View {
        ScrollView {
            VStack(spacing: .spacing0x) {
                BrightText("Usage", size: .standout1)
                BrightText("How would you like to use Bright?", size: .body1, color: .lightTextColor)
                    .padding(.top, .spacing3x)

                VStack(spacing: .spacing6x) {
                    ForEach(AppOnboardingDemo.usageTypes) { type in
                        usageRow(type)
                    }
                }
                .padding(.top, .spacing9x)
            }
            .padding(.top, .spacing5x)
            .padding(.horizontal, .spacing3x)
            .padding(.bottom, .spacing12x)
        }
        .scrollIndicators(.hidden)
        .padding(.top, .spacing4x)
        .brightHapticV5(.light, trigger: viewModel.selectedUsage)
    }

    private func usageRow(_ type: OnboardingUsageType) -> some View {
        let isSelected = viewModel.selectedUsage.contains(type.id)

        return Button {
            if isSelected {
                viewModel.selectedUsage.remove(type.id)
            } else {
                viewModel.selectedUsage.insert(type.id)
            }
        } label: {
            HStack(spacing: .spacing0x) {
                Image(type.icon)
                    .frame(width: Constants.iconSize, height: Constants.iconSize)
                VStack(alignment: .leading, spacing: .spacing1x) {
                    BrightText(type.title, size: .body1, color: .semiLightTextColor)
                    BrightText(type.description, size: .body2, color: .textColor.opacity(.veryLowOpacity))
                        .multilineTextAlignment(.leading)
                        .lineSpacing(.lineSpacingMedium)
                }
                .padding(.leading, .spacing4x)

                Spacer(minLength: .spacing2x + .spacing05x)

                BrightTickV5(isTicked: isSelected)
                    .padding(.trailing, .spacing05x)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private enum Constants {
        static let iconSize: CGFloat = 30
    }
}

struct AppOnboardingMacroSplitView: View {
    @Bindable var viewModel: AppOnboardingViewModel

    private var split: OnboardingMacroSplit { viewModel.currentSplit }
    private var isCustom: Bool { viewModel.macroStyle == .custom }

    var body: some View {
        VStack(spacing: .spacing0x) {
            BrightText("Macro Split", size: .standout1)
                .padding(.top, .spacing11x)
            BrightText("How would you like to distribute your macros?", size: .body1, color: .lightTextColor)
                .padding(.top, .spacing3x)

            Spacer()

            VStack(spacing: .spacing4x) {
                HStack(spacing: .spacing2x) {
                    ForEach(MacroStyle.allCases, id: \.self) { macro in
                        legend(macro)
                    }
                }
                VStack(spacing: .spacing05x) {
                    progress(.carbs, start: 0, text: $viewModel.customCarbs)
                    progress(.fats, start: split.carbs, text: $viewModel.customFats)
                    progress(.protein, start: split.carbs + split.fats, text: $viewModel.customProtein)
                }
            }
            .padding(.top, .spacing12x)
            .padding(.horizontal, .spacing5x)
            .animation(.brightSpring, value: split)

            Spacer()
            Spacer()

            BrightCarouselV5(
                items: ProgramsMacroStyle.allCases,
                activeIndex: $viewModel.macroIndex,
                cardWidthRatio: Constants.cardWidthRatio
            ) { style, width in
                MacroStyleCard(style: style, split: viewModel.split(for: style), width: width)
            }
            .onChange(of: viewModel.macroIndex) {
                viewModel.handleMacroStyleChanged()
            }

            Spacer()
        }
        .containerRelativeFrame(.horizontal)
        .clipped()
    }

    private func legend(_ macro: MacroStyle) -> some View {
        HStack(spacing: .spacing2x) {
            Circle()
                .fill(macro.color.opacity(.veryMinimalOpacity))
                .frame(width: Constants.legendDotSize, height: Constants.legendDotSize)
                .overlay(Circle().stroke(macro.color, lineWidth: 1))
            BrightText(macro.displayTitle, size: .body2, color: .lightTextColor)
        }
    }

    private func progress(_ macro: MacroStyle, start: Double, text: Binding<String>) -> some View {
        HStack(spacing: .spacing105x) {
            BrightText("\(split.grams(macro, intake: viewModel.intakeCalories))g", size: .subheading1, color: .lightTextColor)
                .monospacedDigit()
                .contentTransition(.numericText())
                .frame(width: Constants.valueWidth, alignment: .trailing)

            GeometryReader { geo in
                RoundedRectangle(cornerRadius: .squareCornerRadius)
                    .fill(macro.color)
                    .frame(width: min(geo.size.width * CGFloat(split.percentage(macro) / 100), geo.size.width))
                    .offset(x: min(geo.size.width * CGFloat(start / 100), geo.size.width))
            }
            .frame(height: Constants.barHeight)
            .background(Color.textColor.opacity(.veryMinimalOpacity))
            .clipShape(RoundedRectangle(cornerRadius: .squareCornerRadius))

            if isCustom {
                BrightTextFieldV5(
                    "0 %",
                    editingText: text,
                    style: .inline,
                    keyboardType: .decimalPad,
                    size: .subheading2,
                    color: .semiLightTextColor,
                    textAlignment: .center
                )
                .frame(width: Constants.percentageWidth, height: Constants.percentageHeight)
                .addBorder(Color.textColor.opacity(.semiLowOpacity), width: 0.5, cornerRadius: .squareCornerRadius)
            } else {
                BrightText("\(Int(split.percentage(macro)))%", size: .subheading2, color: .semiLightTextColor)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .frame(width: Constants.percentageWidth, height: Constants.percentageHeight)
            }
        }
        .frame(height: Constants.rowHeight)
    }

    private enum Constants {
        static let cardWidthRatio: CGFloat = 0.5
        static let legendDotSize: CGFloat = 8
        static let valueWidth: CGFloat = 70
        static let barHeight: CGFloat = 11
        static let percentageWidth: CGFloat = 56
        static let percentageHeight: CGFloat = 24
        static let rowHeight: CGFloat = 27
    }
}

private struct MacroStyleCard: View {
    let style: ProgramsMacroStyle
    let split: OnboardingMacroSplit
    let width: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing0x) {
            Image(systemName: style.symbol)
                .font(.standardSFPro(size: .huge3, weight: .regular))
                .foregroundStyle(Color.textColor)
                .frame(height: Constants.symbolSize)

            Spacer(minLength: .spacing3x)

            BrightText(style.displayTitle, size: .subheading)

            BrightText(style.description, size: .body4, color: .lightTextColor)
                .lineSpacing(.lineSpacingMedium)
                .lineLimit(2, reservesSpace: true)
                .padding(.top, .spacing05x)

            splitBar
                .padding(.top, .spacing3x)

            VStack(spacing: .spacing1x) {
                ForEach(MacroStyle.allCases, id: \.self) { macro in
                    HStack(spacing: .spacing1x) {
                        Circle()
                            .fill(macro.color)
                            .frame(width: Constants.dotSize, height: Constants.dotSize)
                        BrightText(macro.displayTitle.capitalized, size: .body5, color: .lightTextColor)
                        Spacer(minLength: .spacing0x)
                        BrightText(split.total > 0 ? "\(Int(split.percentage(macro).rounded()))%" : "–", size: .body5)
                            .monospacedDigit()
                            .contentTransition(.numericText())
                    }
                }
            }
            .padding(.top, .spacing2x)
        }
        .padding(.spacing3x)
        .frame(width: width, height: width * Constants.aspect, alignment: .topLeading)
        .modifier(BrightCardModifierV5())
    }

    private var splitBar: some View {
        let inner = width - .spacing3x * 2 - .spacing05x * 2
        return HStack(spacing: .spacing05x) {
            ForEach(MacroStyle.allCases, id: \.self) { macro in
                Capsule()
                    .fill(split.total > 0 ? macro.color : Color.textColor.opacity(.veryLowOpacity))
                    .frame(width: max(0, inner * CGFloat(split.total > 0 ? split.percentage(macro) / split.total : 1.0 / 3)))
            }
        }
        .frame(height: Constants.barHeight)
        .animation(.brightSpring, value: split)
    }

    private enum Constants {
        static let aspect: CGFloat = 1.36
        static let symbolSize: CGFloat = 28
        static let barHeight: CGFloat = 9
        static let dotSize: CGFloat = 7
    }
}

struct AppSubscriptionView: View {
    @Bindable var viewModel: AppOnboardingViewModel
    @State private var showingHelpAlert = false

    var body: some View {
        VStack(spacing: .spacing0x) {
            ScrollView {
                VStack(spacing: .spacing0x) {
                    BrightText("Begin your free trial", size: .standout1)
                        .padding(.top, .spacing4x)
                    BrightText(
                        "You will not be charged for your subscription\nuntil after your trial concludes. FSA/HSA\npayment options included at checkout.",
                        size: .body2,
                        color: .lightTextColor
                    )
                    .multilineTextAlignment(.center)
                    .lineSpacing(.lineSpacingMedium)
                    .padding(.top, .spacing3x)
                    .padding(.bottom, .spacing1x)

                    VStack(spacing: .spacing4x) {
                        ForEach(AppOnboardingDemo.subscriptionPlans) { plan in
                            planRow(plan)
                        }
                    }
                    .padding(.top, .spacing10x)
                    .padding(.horizontal, .spacing3x)

                    Button {
                        showingHelpAlert = true
                    } label: {
                        BrightText("RESTORE PURCHASE", size: .body1, color: .semiLightTextColor)
                    }
                    .padding(.top, .spacing5x)
                    .padding(.bottom, .spacing4x)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)

            VStack(spacing: .spacing1x) {
                BrightDividerV5()
                BrightPillButton("START YOUR 3-DAY FREE TRIAL", buttonSize: .large) {
                    viewModel.handleCurrentStageEditingFinished()
                }
                .padding(.top, .spacing2x)
                BrightText(
                    "Your subscription will automatically renew unless cancelled at least 24 hours prior to the end of your trial.",
                    size: .body2,
                    color: .lightTextColor
                )
                .multilineTextAlignment(.center)
                .lineSpacing(.lineSpacingMedium)
            }
            .padding(.horizontal, .spacing3x)
            .background(Color.defaultBackground)
        }
        .overlay(alignment: .topTrailing) {
            Button {
                showingHelpAlert = true
            } label: {
                BrightText("Restore Purchase", size: .body5, color: .semiLightTextColor)
            }
            .padding(.trailing, .spacing3x)
            .padding(.top, .spacing3x)
        }
        .alert("Need Help?", isPresented: $showingHelpAlert) {
            Button("Email Us") {}
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Get in touch at hello@thebrightbrightapp.xyz. If you signed up with an email address, please send your message from that account so we can assist you faster.")
        }
        .brightHapticV5(.light, trigger: viewModel.selectedPlan)
    }

    private func planRow(_ plan: OnboardingSubscriptionPlan) -> some View {
        ZStack(alignment: .topTrailing) {
            HStack(spacing: .spacing105x) {
                BrightTickV5(isTicked: viewModel.selectedPlan == plan)
                BrightText("\(plan.title) \(plan.price)", size: .body1)
                Spacer()
                BrightText("\(plan.monthlyPrice) / month", size: .body2, color: .semiLightTextColor)
            }
            .padding(.spacing3x)
            .modifier(BrightCardModifierV5())
            .addBorder(Color.textColor.opacity(.veryMinimalOpacity), width: 0.5, cornerRadius: .cardCornerRadius)

            if plan.savesPercentage {
                BrightText("SAVE 37% ", size: .body3, color: .defaultBlack)
                    .padding(.vertical, .spacing05x)
                    .padding(.horizontal, .spacing1x)
                    .modifier(BrightCardModifierV5(color: .defaultBrightViolet, cornerRadius: .squareCornerRadius))
                    .offset(y: -.spacing2x)
                    .padding(.trailing, .spacing2x + .spacing05x)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            viewModel.selectedPlan = plan
        }
    }
}
