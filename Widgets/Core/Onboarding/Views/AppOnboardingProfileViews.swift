//
//  AppOnboardingProfileViews.swift
//  Widgets
//

import SwiftUI

struct AppOnboardingBasicInfoView: View {
    @Bindable var viewModel: AppOnboardingViewModel

    @State private var isWeightPickerOpen = false
    @State private var isHeightPickerOpen = false

    private let weightArray = Array(0...635).map(String.init)
    private let cmArray = Array(100...240).map(String.init)
    private let feetArray = Array(3...8).map(String.init)
    private let inchArray = Array(0...11).map(String.init)

    var body: some View {
        VStack {
            VStack(spacing: Constants.itemSpacing) {
                HStack(spacing: Constants.itemSpacing) {
                    dob
                    sex
                }
                HStack(spacing: Constants.itemSpacing) {
                    if !viewModel.weightFromHealth {
                        weight
                    }
                    height
                }
            }
            Spacer()
        }
        .padding(.top, .spacing7x)
        .padding(.horizontal, .spacing3x)
    }

    private var dob: some View {
        card(icon: ImageNames.calendarVioletIconV4, title: "DOB") {
            BrightText(viewModel.dob.formatted(.brightSlashDate), size: .standout1, scaleTextSize: 0.7)
                .monospacedDigit()
        }
        .overlay {
            DatePicker("", selection: $viewModel.dob, in: ...Date(), displayedComponents: .date)
                .tint(.textColor)
                .datePickerStyle(.compact)
                .labelsHidden()
                .blendMode(.destinationOver)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var sex: some View {
        Button {
            withTransaction(Transaction(animation: nil)) {
                viewModel.sex = viewModel.sex == .male ? .female : .male
            }
        } label: {
            card(icon: ImageNames.sexIconV4, title: "SEX") {
                if let sex = viewModel.sex {
                    BrightText(sex.displayTitle, size: .standout1)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var weight: some View {
        Button {
            isWeightPickerOpen.toggle()
        } label: {
            card(icon: ImageNames.weightIconV4, title: "WEIGHT") {
                HStack(alignment: .lastTextBaseline, spacing: .spacing05x) {
                    BrightText(viewModel.weight, size: .standout1)
                        .monospacedDigit()
                    BrightText(viewModel.measurement.weightUnit, size: .body1, color: .lightTextColor)
                }
            }
        }
        .buttonStyle(.plain)
        .popoverModifier(isPresented: $isWeightPickerOpen) {
            WheelPicker(selectedOption: $viewModel.weight, unit: "", options: weightArray)
                .frame(width: Constants.pickerWidth)
        }
    }

    private var height: some View {
        Button {
            isHeightPickerOpen.toggle()
        } label: {
            card(icon: ImageNames.heightBlueIconV4, title: "HEIGHT") {
                HStack(alignment: .lastTextBaseline, spacing: .spacing05x) {
                    BrightText(
                        viewModel.measurement == .metric
                            ? viewModel.heightInCm
                            : viewModel.heightInFeet + "'" + viewModel.heightInInch + "\"",
                        size: .standout1
                    )
                    .monospacedDigit()
                    BrightText(viewModel.measurement.heightUnit, size: .body1, color: .lightTextColor)
                }
            }
        }
        .buttonStyle(.plain)
        .popoverModifier(isPresented: $isHeightPickerOpen) {
            if viewModel.measurement == .metric {
                WheelPicker(selectedOption: $viewModel.heightInCm, unit: "", options: cmArray)
                    .frame(width: Constants.pickerWidth)
            } else {
                HStack(spacing: .spacing0x) {
                    WheelPicker(selectedOption: $viewModel.heightInFeet, unit: "'", options: feetArray)
                        .frame(width: Constants.pickerWidth)
                        .clipShape(.rect.offset(x: -Constants.heightPickerInset))
                        .padding(.trailing, -Constants.heightPickerInset)

                    WheelPicker(selectedOption: $viewModel.heightInInch, unit: "''", options: inchArray)
                        .clipShape(.rect.offset(x: Constants.heightPickerInset))
                        .frame(width: Constants.pickerWidth)
                        .padding(.leading, -Constants.heightPickerInset)
                }
            }
        }
    }

    private func card(icon: String, title: String, @ViewBuilder value: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: .spacing2x) {
            Image(icon)
            BrightText(title, size: .body2, color: .lightTextColor)
            Spacer()
            value()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(.spacing3x)
        .modifier(BrightCardModifierV5())
        .modifier(BrightResizeModifier(width: Constants.widgetSize, height: Constants.widgetSize))
    }

    private struct WheelPicker: View {
        @Binding var selectedOption: String
        let unit: String
        let options: [String]

        var body: some View {
            Picker(selection: $selectedOption, label: Text("")) {
                ForEach(options, id: \.self) { option in
                    BrightText("\(option)\(unit)", size: .subheading, color: option == selectedOption ? .defaultBlue : .textColor)
                }
            }
            .pickerStyle(.wheel)
        }
    }

    private enum Constants {
        static let itemSpacing: CGFloat = .spacing3x
        static let widgetSize: CGFloat = 160
        static let pickerWidth: CGFloat = 70
        static let heightPickerInset: CGFloat = 16
    }
}

struct AppOnboardingActivityView: View {
    @Bindable var viewModel: AppOnboardingViewModel

    private var calculatedActivity: String {
        var prefix = ""
        if viewModel.sliderValue == viewModel.sliderRange.lowerBound {
            prefix = "< "
        } else if viewModel.sliderValue == viewModel.sliderRange.upperBound {
            prefix = "> "
        }
        return prefix + "\(Int(viewModel.calculatedActivity)) cal"
    }

    var body: some View {
        VStack(spacing: .spacing0x) {
            BrightText("Active Energy", size: .standout1)
                .padding(.top, .spacing12x)

            BrightText(viewModel.activityLevel.descriptionString, size: .body1, color: .lightTextColor)
                .multilineTextAlignment(.center)
                .lineSpacing(.lineSpacingMedium)
                .frame(height: Constants.descriptionHeight, alignment: .top)
                .padding(.top, .spacing3x)
                .padding(.horizontal, .spacing3x)

            Spacer()

            VStack(spacing: .spacing7x + .spacing05x) {
                Image(viewModel.activityLevel.icon)
                    .frame(height: Constants.activityIconHeight)
                BrightText(viewModel.activityLevel.displayString.uppercased(), size: .body1, color: viewModel.activityLevel.color)
                    .padding(.vertical, .spacing1x)
                    .padding(.horizontal, .spacing105x)
                    .modifier(BrightCardModifierV5(
                        color: viewModel.activityLevel.color.opacity(.veryMinimalOpacity),
                        cornerRadius: .squareCornerRadius
                    ))
            }

            Spacer()

            BrightText(calculatedActivity, size: .heading, color: .semiLightTextColor)
                .monospacedDigit()
                .contentTransition(.numericText())
            BrightText("per day", size: .body2, color: .textColor.opacity(.semiLowOpacity))
                .padding(.top, .spacing05x)

            BrightPickerV5(value: $viewModel.sliderValue, range: viewModel.sliderRange, majorEvery: 7)
                .frame(height: Constants.pickerHeight)
                .padding(.top, .spacing3x)
                .padding(.bottom, .spacing10x)
        }
        .frame(maxWidth: .infinity)
        .animation(.brightEaseInOut, value: viewModel.activityLevel)
    }

    private enum Constants {
        static let descriptionHeight: CGFloat = 65
        static let activityIconHeight: CGFloat = 54
        static let pickerHeight: CGFloat = 50
    }
}

struct AppOnboardingIntakeView: View {
    @Bindable var viewModel: AppOnboardingViewModel

    var body: some View {
        VStack(spacing: .spacing0x) {
            BrightText("Intake", size: .standout1)
                .padding(.top, .spacing12x)
            BrightText(
                "This is our estimate on how much your intake\nis per day using the Mifflin-St Jeor equation\nand your activity level. If this is incorrect, you\ncan manually adjust.",
                size: .body1,
                color: .lightTextColor
            )
            .multilineTextAlignment(.center)
            .lineSpacing(.lineSpacingMedium)
            .padding(.top, .spacing3x)

            BrightTextFieldV5(
                "0",
                editingText: $viewModel.intake,
                keyboardType: .numberPad,
                size: .huge,
                textAlignment: .center,
                characterLimit: 5,
                width: Constants.textFieldWidth
            )
            .padding(.top, .spacing7x)

            Picker("", selection: $viewModel.energyUnit) {
                ForEach(OnboardingEnergyUnit.allCases, id: \.self) { unit in
                    Text(unit.displayTitle).tag(unit)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: viewModel.energyUnit) { old, new in
                viewModel.handleEnergyUnitChange(from: old, to: new)
            }
            .padding(.horizontal, .spacing3x)
            .padding(.top, .spacing5x)

            Spacer()
            Spacer()
        }
        .padding(.top, .spacing12x)
        .padding(.horizontal, .spacing3x)
    }

    private enum Constants {
        static let textFieldWidth: CGFloat = 150
    }
}

struct AppOnboardingIntakeInfoSheet: View {
    var body: some View {
        BrightPageSheetViewV5(title: "Intake") {
            ScrollView {
                VStack(alignment: .leading, spacing: .spacing4x) {
                    paragraph("Your Intake is an estimate of your Total Daily Energy Expenditure (TDEE). Bright OS calculates your TDEE by factoring two key components, these being Basal Metabolic Rate (BMR) and Activity Level.")

                    VStack(alignment: .leading, spacing: .spacing2x) {
                        BrightText("Calculating BMR", size: .subheading, weight: .medium)
                        paragraph("Bright OS uses the Mifflin-St Jeor equation to determine your BMR.")
                        formula("MEN", "10 x weight (kg) + 6.25 x height (cm) - 5 x age (years) + 5")
                        formula("WOMEN", "10 x weight (kg) + 6.25 x height (cm) - 5 x age (years) - 161")
                    }

                    VStack(alignment: .leading, spacing: .spacing2x) {
                        BrightText("Calculating TDEE", size: .subheading, weight: .medium)
                        paragraph("After calculating your BMR, Bright OS determines your TDEE by multiplying your BMR by an activity factor.")
                    }
                }
                .padding(.bottom, .spacing5x)
            }
        }
    }

    private func paragraph(_ text: String) -> some View {
        BrightText(text, size: .body1, color: .lightTextColor)
            .lineSpacing(.lineSpacingMedium)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func formula(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: .spacing1x) {
            BrightText(title, size: .body4, color: .lightTextColor)
            BrightText(text, size: .body2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.spacing3x)
        .modifier(BrightCardModifierV5())
    }
}
