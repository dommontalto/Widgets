//
//  AppOnboardingViewModel.swift
//  Widgets
//

import SwiftUI

// One demo model for the whole flow: each step's state lives here instead of in a
// view model per step, and every server call is answered from AppOnboardingDemo.
@MainActor @Observable
final class AppOnboardingViewModel {
    var currentStage: AppOnboardingStages = .enableDataSources
    let stages = AppOnboardingStages.allCases
    var insertionEdge: Edge = .trailing
    var removalEdge: Edge = .leading
    var haptic = false
    var didFinish = false

    var showSkipDataSourcesPopup = false
    var showingSelectDataSources = false
    var showingIntakeInfo = false
    var showingIssues = false

    // Enable data sources
    var enableAppleHealth = false
    var enableGarmin = false

    // Manage data sources
    var dataPoints = AppOnboardingDemo.dataPoints

    // Unit preference
    var unitIndex: Int? = 0
    var measurement: MeasurementUnit { MeasurementUnit(rawValue: unitIndex ?? 0) ?? .metric }

    // Basic info
    var dob = Date.now
    var sex: OnboardingSex?
    var weight = ""
    var decimalWeight = ""
    var weightFromHealth = false
    var heightInCm = ""
    var heightInFeet = ""
    var heightInInch = ""

    // Activity
    var sliderValue = 0
    let sliderRange = 0...28
    var activityLevel: ActivityLevel { ActivityLevel(sliderValue: sliderValue) }
    var calculatedIntake: Double { AppOnboardingDemo.baseIntake * (ActivityLevel.sedentary.multiplier + Double(sliderValue) * Constants.sliderStep) }
    var calculatedActivity: Double { calculatedIntake - AppOnboardingDemo.baseIntake }

    // Intake
    var intake = ""
    var energyUnit: OnboardingEnergyUnit = .calories

    // Usage
    var selectedUsage: Set<String> = []

    // Macro split
    var macroIndex: Int? = 0
    var customCarbs = ""
    var customFats = ""
    var customProtein = ""
    var macroError: (any BrightError)?

    // Subscription
    var selectedPlan: OnboardingSubscriptionPlan? = AppOnboardingDemo.subscriptionPlans.last

    var issues: [OnboardingIssue] {
        AppOnboardingDemo.issues(for: currentStage) + AppOnboardingDemo.flowIssues
    }

    func setCurrentStage(_ stage: AppOnboardingStages) {
        withAnimation(.brightEaseInOut) {
            showingIssues = false
            currentStage = stage
        }
    }

    func handleBackTapped(dismiss: () -> Void) {
        insertionEdge = .leading
        removalEdge = .trailing

        switch currentStage {
        case .enableDataSources:
            dismiss()
        case .unitPreference:
            setCurrentStage(enableAppleHealth ? .manageDataSources : .enableDataSources)
        default:
            if let previous = AppOnboardingStages(rawValue: currentStage.rawValue - 1) {
                setCurrentStage(previous)
            }
        }
    }

    func handleContinueTapped() {
        haptic.toggle()

        switch currentStage {
        case .enableDataSources:
            if enableAppleHealth || enableGarmin {
                fillFromHealth()
                handleCurrentStageEditingFinished()
            } else {
                showSkipDataSourcesPopup = true
            }
        case .manageDataSources:
            showingSelectDataSources = true
        case .intake where intake.isEmpty:
            calculateIntake()
        case .macroSplit:
            confirmMacroSplit()
        default:
            handleCurrentStageEditingFinished()
        }
    }

    func handleSkipTapped() {
        if currentStage == .usage {
            selectedUsage = ["just_browsing"]
        }
        handleCurrentStageEditingFinished()
    }

    func handleContinueSkipDataSourcesTapped() {
        showSkipDataSourcesPopup = false
        fillFromHealth()
        handleCurrentStageEditingFinished()
    }

    func handleSelectDataSourcesFinished() {
        showingSelectDataSources = false
        handleCurrentStageEditingFinished()
    }

    func handleSetupMacroSplitLaterTapped() {
        macroIndex = ProgramsMacroStyle.balanced.index
        handleCurrentStageEditingFinished()
    }

    func handleCurrentStageEditingFinished() {
        insertionEdge = .trailing
        removalEdge = .leading

        switch currentStage {
        case .enableDataSources:
            setCurrentStage(enableAppleHealth ? .manageDataSources : .unitPreference)
        case .unitPreference:
            convertBasicInfo()
            setCurrentStage(.basicInfo)
        case .activity:
            intake = ""
            calculateIntake()
            setCurrentStage(.intake)
        case .subscription:
            didFinish = true
        default:
            if let next = AppOnboardingStages(rawValue: currentStage.rawValue + 1) {
                setCurrentStage(next)
            }
        }
    }

    func handleEnergyUnitChange(from old: OnboardingEnergyUnit, to new: OnboardingEnergyUnit) {
        guard old != new, let value = Double(intake) else { return }
        intake = String(Int((new == .calories ? value / Constants.kilojoulesPerCalorie : value * Constants.kilojoulesPerCalorie).rounded()))
    }

    // MARK: - Macro split

    var macroStyle: ProgramsMacroStyle {
        ProgramsMacroStyle.allCases[macroIndex ?? 0]
    }

    var intakeCalories: Double {
        let value = Double(intake) ?? calculatedIntake
        return energyUnit == .calories ? value : value / Constants.kilojoulesPerCalorie
    }

    var currentSplit: OnboardingMacroSplit {
        split(for: macroStyle)
    }

    func split(for style: ProgramsMacroStyle) -> OnboardingMacroSplit {
        guard style == .custom else {
            return AppOnboardingDemo.macroSplits[style] ?? OnboardingMacroSplit(carbs: 0, fats: 0, protein: 0)
        }
        return OnboardingMacroSplit(carbs: percentage(customCarbs), fats: percentage(customFats), protein: percentage(customProtein))
    }

    func handleMacroStyleChanged() {
        guard macroStyle == .custom, customCarbs.isEmpty else { return }
        let start = AppOnboardingDemo.macroSplits[.highProtein] ?? OnboardingMacroSplit(carbs: 0, fats: 0, protein: 0)
        customCarbs = "\(Int(start.carbs))%"
        customFats = "\(Int(start.fats))%"
        customProtein = "\(Int(start.protein))%"
    }

    private func confirmMacroSplit() {
        if macroStyle == .custom, currentSplit.total != 100 {
            macroError = BrightErrorMessage.alert("Your macros add up to \(Int(currentSplit.total.rounded()))%. They need to add up to 100%.")
            return
        }
        handleCurrentStageEditingFinished()
    }

    private func percentage(_ text: String) -> Double {
        min(Double(text.filter { $0.isNumber || $0 == "." }) ?? 0, 100)
    }

    // MARK: - Basic info

    private func fillFromHealth() {
        weightFromHealth = enableAppleHealth
        dob = enableAppleHealth ? AppOnboardingDemo.healthDateOfBirth : (Calendar.current.date(byAdding: .year, value: 21, to: .now) ?? .now)
        sex = enableAppleHealth ? AppOnboardingDemo.healthSex : .male
        heightInCm = String(enableAppleHealth ? AppOnboardingDemo.healthHeightCm : Constants.defaultHeightCm)
        let kg = enableAppleHealth ? AppOnboardingDemo.healthWeightKg : Constants.defaultWeightKg
        let tenths = Int((kg * 10).rounded())
        weight = String(tenths / 10)
        decimalWeight = weightFromHealth ? String(tenths % 10) : ""
    }

    private func convertBasicInfo() {
        let cm = Double(heightInCm) ?? Double(Constants.defaultHeightCm)
        let inches = cm / Constants.centimetresPerInch
        heightInFeet = String(Int(inches) / 12)
        heightInInch = String(Int(inches.truncatingRemainder(dividingBy: 12).rounded()))

        let kg = weightFromHealth ? AppOnboardingDemo.healthWeightKg : Constants.defaultWeightKg
        let shown = measurement == .imperial ? kg * Constants.poundsPerKilogram : kg
        let tenths = Int((shown * 10).rounded())
        weight = String(tenths / 10)
        decimalWeight = weightFromHealth ? String(tenths % 10) : ""
    }

    // MARK: - Intake

    private func calculateIntake() {
        let calories = AppOnboardingDemo.baseIntake * activityLevel.multiplier
        let value = energyUnit == .calories ? calories : calories * Constants.kilojoulesPerCalorie
        intake = String(Int(value.rounded()))
    }

    private enum Constants {
        static let sliderStep = 0.025
        static let kilojoulesPerCalorie = 4.184
        static let centimetresPerInch = 2.54
        static let poundsPerKilogram = 2.20462
        static let defaultHeightCm = 172
        static let defaultWeightKg = 70.0
    }
}
