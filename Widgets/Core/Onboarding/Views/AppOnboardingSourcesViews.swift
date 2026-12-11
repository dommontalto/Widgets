//
//  AppOnboardingSourcesViews.swift
//  Widgets
//

import SwiftUI

struct AppOnboardingEnableSourcesView: View {
    @Bindable var viewModel: AppOnboardingViewModel

    var body: some View {
        VStack(spacing: .spacing0x) {
            Image(ImageNames.enableDataSourceV4)
                .padding(.top, .spacing10x * 3)

            BrightText("Enable Data Sources", size: .standout1)
                .padding(.top, .spacing3x)
            BrightText(
                "Enable data sources to incorporate existing\ndata onto Bright OS. This will be used to pre-\nfill onboarding choices.",
                size: .body1,
                color: .lightTextColor
            )
            .multilineTextAlignment(.center)
            .lineSpacing(.lineSpacingMedium)
            .padding(.top, .spacing5x)

            Spacer()

            BrightRowGroupV5 {
                BrightRowV5("Apple Health", icon: .asset(ImageNames.healthAppIconV4), trailing: .toggle($viewModel.enableAppleHealth))
                BrightRowV5("Garmin", icon: .asset(ImageNames.garmingAppIconV4), trailing: .toggle($viewModel.enableGarmin))
            }

            Spacer()
            Spacer()
        }
        .padding(.horizontal, .spacing5x)
    }
}

struct AppOnboardingManageDataSourcesView: View {
    var body: some View {
        VStack(spacing: .spacing0x) {
            Image(ImageNames.dataSourcesV4)
                .padding(.top, .spacing10x * 3)
            BrightText("Manage Data Sources", size: .standout1)
                .padding(.top, .spacing3x)
            BrightText(
                "Your health data comes from multiple sources\nlike apps, wearables, and devices. To provide\nthe best experience, select which sources\ny'd like to use for each health metric.",
                size: .body1,
                color: .lightTextColor
            )
            .multilineTextAlignment(.center)
            .lineSpacing(.lineSpacingMedium)
            .padding(.top, .spacing5x)
            Spacer()
        }
    }
}

struct AppOnboardingDataPointsView: View {
    @Bindable var viewModel: AppOnboardingViewModel

    var body: some View {
        BrightPageViewV5(title: "Select Data Sources") {
            VStack(spacing: .spacing5x) {
                ForEach($viewModel.dataPoints) { $dataPoint in
                    DataPoint(dataPoint: $dataPoint, isGarminEnabled: viewModel.enableGarmin)
                }
            }
            .padding(.bottom, .spacing5x)
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    viewModel.handleSelectDataSourcesFinished()
                } label: {
                    Label("Close", systemImage: "xmark")
                        .labelStyle(.iconOnly)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                BrightTopRightButtonV5(.tick("Done")) {
                    viewModel.handleSelectDataSourcesFinished()
                }
            }
        }
    }

    private struct DataPoint: View {
        @Binding var dataPoint: OnboardingDataPoint
        let isGarminEnabled: Bool

        @State private var showsOlder = false

        private func isRecent(_ source: OnboardingDataSource) -> Bool {
            source.id == dataPoint.selectedSourceID
                || source.lastSample >= Calendar.current.date(byAdding: .day, value: -Constants.recentDays, to: .now) ?? .now
        }

        private var visibleSources: [OnboardingDataSource] {
            dataPoint.sources.filter { showsOlder || isRecent($0) }
        }

        private var hasOlderSources: Bool {
            dataPoint.sources.contains { !isRecent($0) }
        }

        var body: some View {
            BrightRowGroupV5(header: dataPoint.title) {
                ForEach(visibleSources) { source in
                    BrightRowV5(
                        source.name,
                        subtitle: "\(source.device) · \(source.lastSample.formatted(.brightDate))",
                        icon: .symbol(source.systemImage),
                        trailing: .tick(dataPoint.selectedSourceID == source.id)
                    ) {
                        dataPoint.selectedSourceID = source.id
                    }
                }
                if isGarminEnabled {
                    BrightRowV5(
                        "Garmin",
                        subtitle: "Direct integration",
                        icon: .asset(ImageNames.garmingAppIconV4),
                        trailing: .tick(dataPoint.selectedSourceID == Constants.garminID)
                    ) {
                        dataPoint.selectedSourceID = Constants.garminID
                    }
                }
            } headerAccessory: {
                if hasOlderSources {
                    BrightRoundButton(
                        systemImage: showsOlder
                            ? "arrow.up.forward.and.arrow.down.backward"
                            : "arrow.down.backward.and.arrow.up.forward"
                    ) {
                        withAnimation(.brightEaseInOut) { showsOlder.toggle() }
                    }
                    .contentTransition(.symbolEffect(.replace))
                }
            }
        }

        private enum Constants {
            static let recentDays = 30
            static let garminID = "garmin"
        }
    }
}

struct AppOnboardingUnitPreferenceView: View {
    @Bindable var viewModel: AppOnboardingViewModel

    var body: some View {
        VStack(spacing: .spacing0x) {
            Spacer()

            TabView(selection: $viewModel.unitIndex) {
                ForEach(MeasurementUnit.allCases, id: \.self) { unit in
                    VStack(spacing: .spacing7x) {
                        Image(unit.thumbImage)
                        BrightText(unit.displayTitle, size: .standout1)
                    }
                    .tag(Optional(unit.rawValue))
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: Constants.thumbImageHeight)

            BrightPageIndicatorV5(total: MeasurementUnit.allCases.count, activeIndex: $viewModel.unitIndex)
                .padding(.top, .spacing5x)

            BrightText("Choose your unit preferences.", size: .body1, color: .lightTextColor)
                .padding(.top, .spacing10x + .spacing5x)

            Spacer()
        }
    }

    private enum Constants {
        static let thumbImageHeight: CGFloat = 230
    }
}

struct AppOnboardingNotificationsView: View {
    var body: some View {
        AppOnboardingMessageView(
            image: ImageNames.notificationsV5,
            title: "Notifications",
            description: "With notifications, Bright OS can provide timely and personalised guidance so you can reach your health goals."
        )
    }
}

struct AppOnboardingReferralsView: View {
    var body: some View {
        AppOnboardingMessageView(
            image: ImageNames.onboardingReferralsIconV4,
            title: "10 for 10",
            description: "You can earn 10% commission for every new user that redeems your referral code. Would you like to earn money on Bright?"
        )
    }
}

private struct AppOnboardingMessageView: View {
    let image: String
    let title: String
    let description: String

    var body: some View {
        VStack(spacing: .spacing0x) {
            Spacer()
            Spacer()
            Image(image)

            BrightText(title, size: .standout1)
                .padding(.top, .spacing5x)
            BrightText(description, size: .body1, color: .lightTextColor)
                .multilineTextAlignment(.center)
                .lineSpacing(.lineSpacingMedium)
                .padding(.top, .spacing4x)

            Spacer()
            Spacer()
            Spacer()
        }
        .padding(.horizontal, .spacing3x)
    }
}
