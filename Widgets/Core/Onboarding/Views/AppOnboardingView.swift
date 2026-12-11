//
//  AppOnboardingView.swift
//  Widgets
//

import SwiftUI

struct AppOnboardingView: View {
    @State private var viewModel = AppOnboardingViewModel()
    @State private var showingEmailPrompt = false
    @State private var reinstateEmail = ""
    @State private var showingReinstateSuccess = false

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        BrightPageViewV5(
            horizontalPadding: .spacing0x,
            infoButton: viewModel.currentStage == .intake ? { viewModel.showingIntakeInfo = true } : nil,
            content: { content }
        )
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    viewModel.handleBackTapped { dismiss() }
                } label: {
                    Label("Back", systemImage: "chevron.left")
                        .labelStyle(.iconOnly)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                BrightTopRightButtonV5(.text("Restore Purchase")) {
                    showingEmailPrompt = true
                }
            }
        }
        .alert("Enter your email so we can match up your accounts", isPresented: $showingEmailPrompt) {
            TextField("Email", text: $reinstateEmail)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Button("Send") {
                guard !reinstateEmail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
                reinstateEmail = ""
                showingReinstateSuccess = true
            }
            Button("Cancel", role: .cancel) {
                reinstateEmail = ""
            }
        }
        .alert("Thank You", isPresented: $showingReinstateSuccess) {
            Button("OK") { dismiss() }
        } message: {
            Text("We're looking into this straight away, please check back soon.\n\nIn the mean time, for any other queries, please contact us at hello@thebrightapp.xyz.")
        }
        .dismissKeyboardOnTap()
        .brightMiniSheetV5(isPresented: $viewModel.showSkipDataSourcesPopup) {
            AppOnboardingSkipConfirmation(
                onClose: { viewModel.showSkipDataSourcesPopup = false },
                onConfirm: viewModel.handleContinueSkipDataSourcesTapped
            )
        }
        .fullScreenCover(isPresented: $viewModel.showingSelectDataSources) {
            NavigationStack {
                AppOnboardingDataPointsView(viewModel: viewModel)
            }
        }
        .sheet(isPresented: $viewModel.showingIntakeInfo) {
            AppOnboardingIntakeInfoSheet()
        }
        .brightErrorV5($viewModel.macroError)
        .brightHapticV5(.medium, trigger: viewModel.haptic)
        .onChange(of: viewModel.didFinish) { _, finished in
            if finished { dismiss() }
        }
    }

    private var content: some View {
        VStack(spacing: .spacing0x) {
            progressBar
            stages
                .overlay(alignment: .top) { issuesPanel }
            ZStack(alignment: .bottom) {
                if viewModel.currentStage != .subscription {
                    BrightPillButton(viewModel.currentStage.primaryButtonTitle, buttonSize: .large) {
                        viewModel.handleContinueTapped()
                    }
                    .padding(.bottom, .spacing8x)
                }

                if !viewModel.currentStage.secondaryButtonTitle.isEmpty {
                    Button {
                        viewModel.handleSkipTapped()
                    } label: {
                        BrightText(viewModel.currentStage.secondaryButtonTitle, size: .subheading2, color: .semiLightTextColor)
                    }
                }

                if viewModel.currentStage == .macroSplit {
                    Button {
                        viewModel.handleSetupMacroSplitLaterTapped()
                    } label: {
                        BrightText("SET UP LATER", size: .subheading2, color: .semiLightTextColor)
                    }
                }
            }
            .padding(.bottom, .spacing1x)
        }
    }

    private var progressBar: some View {
        VStack(spacing: .spacing105x) {
            HStack {
                BrightText("ONBOARDING", size: .body1, color: .lightTextColor)
                Spacer()
                BrightText("\(viewModel.currentStage.rawValue)/\(viewModel.stages.count)", size: .body1, color: .lightTextColor)
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
            ProgressView(value: Double(viewModel.currentStage.rawValue), total: Double(viewModel.stages.count))
                .tint(Color.semiLightTextColor)
        }
        .padding(.horizontal, .spacing5x)
    }

    @ViewBuilder
    private var stages: some View {
        let transition = AnyTransition.asymmetric(
            insertion: .move(edge: viewModel.insertionEdge),
            removal: .move(edge: viewModel.removalEdge)
        )

        VStack {
            switch viewModel.currentStage {
            case .enableDataSources:
                AppOnboardingEnableSourcesView(viewModel: viewModel).transition(transition)
            case .manageDataSources:
                AppOnboardingManageDataSourcesView().transition(transition)
            case .unitPreference:
                AppOnboardingUnitPreferenceView(viewModel: viewModel).transition(transition)
            case .basicInfo:
                AppOnboardingBasicInfoView(viewModel: viewModel).transition(transition)
            case .activity:
                AppOnboardingActivityView(viewModel: viewModel).transition(transition)
            case .intake:
                AppOnboardingIntakeView(viewModel: viewModel).transition(transition)
            case .usage:
                AppOnboardingUsageView(viewModel: viewModel).transition(transition)
            case .macroSplit:
                AppOnboardingMacroSplitView(viewModel: viewModel).transition(transition)
            case .notifications:
                AppOnboardingNotificationsView().transition(transition)
            case .referrals:
                AppOnboardingReferralsView().transition(transition)
            case .subscription:
                AppSubscriptionView(viewModel: viewModel).transition(transition)
            }
        }
    }

    private var issuesPanel: some View {
        AppOnboardingIssuesPanel(issues: viewModel.issues, isExpanded: $viewModel.showingIssues)
            .padding(.horizontal, .spacing3x)
            .padding(.top, .spacing2x)
    }
}

private struct AppOnboardingSkipConfirmation: View {
    let onClose: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        ZStack(alignment: .top) {
            HStack {
                Spacer()
                BrightRoundButton(systemImage: "xmark", size: .large, onTapCallback: onClose)
                    .padding(.trailing, .spacing3x)
            }
            .padding(.top, .spacing3x)

            VStack {
                Spacer()
                Image(systemName: "exclamationmark.circle")
                    .font(.standardSFPro(size: .giant, weight: .regular))
                    .foregroundStyle(Color.defaultOrange)
                Spacer()
                BrightText(
                    "Selecting no data sources means there will\nbe no biometric data in Bright OS. Are you\nsure you want to proceed?",
                    size: .body1,
                    color: .lightTextColor
                )
                .multilineTextAlignment(.center)
                .lineSpacing(.lineSpacingMedium)
                Spacer()
                BrightPillButton("Confirm", buttonSize: .large, onTapCallback: onConfirm)
                    .padding(.bottom, .spacing8x)
            }
        }
        .frame(height: Constants.height)
    }

    private enum Constants {
        static let height: CGFloat = 373
    }
}

#Preview {
    NavigationStack {
        AppOnboardingView()
    }
}
