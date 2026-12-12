//
//  SleepView.swift
//  Widgets
//

import SwiftUI

enum SleepViewTab: Int, CaseIterable {
    case summary
    case data
    case insights

    var title: String {
        switch self {
        case .summary: "Summary"
        case .data: "Data"
        case .insights: "Insights"
        }
    }

    var systemImage: String {
        switch self {
        case .summary: "text.line.2.summary"
        case .data: "graph.2d"
        case .insights: "sparkles"
        }
    }
}

enum SleepSummarySection: String, BrightReorderableSection {
    case night
    case vitals
    case comparison
    case consistency
}

enum SleepNightWidget: String, BrightReorderableSection {
    case score
    case stages
    case heartRateDip
}

enum SleepComparisonWidget: String, BrightReorderableSection {
    case weekly
    case trend
}

struct SleepView: View {
    @State private var selectedTabIndex = SleepViewTab.summary.rawValue
    @State private var comparedMetric = SleepComparisonMetric.sleepScore

    var body: some View {
        BrightSwipePageViewV5(
            pages: SleepViewTab.allCases.map { SwipePage(title: $0.title, systemImage: $0.systemImage) },
            fakeLargeTitle: "Sleep",
            hero: .sleep,
            // Demo data never changes, so the refresh only shows the Bright mark sweep.
            onRefresh: {},
            usesBrightRefresh: true,
            selectedIndex: $selectedTabIndex
        ) { index in
            switch SleepViewTab(rawValue: index) ?? .summary {
            case .summary:
                summaryTab
            case .data, .insights:
                EmptyView()
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {} label: {
                    Label("Settings", systemImage: "gearshape")
                        .labelStyle(.iconOnly)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {} label: {
                    Label("Share", systemImage: "square.and.arrow.up")
                        .labelStyle(.iconOnly)
                }
            }
        }
    }

    private var summaryTab: some View {
        BrightReorderableStackV5(.sleepSummary, spacing: .spacing5x) { (section: SleepSummarySection) in
            switch section {
            case .night:
                nightSection
            case .vitals:
                vitalsSection
            case .comparison:
                comparisonSection
            case .consistency:
                consistencySection
            }
        }
        .padding(.spacing2x)
    }

    private var nightSection: some View {
        VStack(spacing: .spacing3x) {
            ForEach(SleepNightWidget.allCases) { widget in
                nightWidget(widget)
            }
        }
    }

    @ViewBuilder
    private func nightWidget(_ widget: SleepNightWidget) -> some View {
        let night = SleepViewDemo.night
        switch widget {
        case .score:
            BrightScoreWidgetV5(
                title: "Sleep Score",
                systemImage: "moon.zzz.fill",
                tint: .defaultCyan,
                subtitle: SleepViewDemo.nightSubtitle,
                score: night.score,
                emptyStatus: SleepScoreBand.status(night.score),
                showsInsight: true,
                change: SleepViewDemo.scoreChange,
                showsChevron: true,
                chevronFontSize: .subheading2
            )
        case .stages:
            SleepBarRingsV5(
                segments: night.segments,
                asleepMinutes: night.asleepMinutes,
                inBedMinutes: night.inBedMinutes,
                bedtime: night.bedtime,
                wake: night.wake
            )
        case .heartRateDip:
            HeartRateDipWidgetV5(dip: SleepViewDemo.heartRateDip)
        }
    }

    private var vitalsSection: some View {
        BrightWidgetTitleV5(icon: .symbol("waveform.path.ecg.rectangle"), title: "Key Sleep Vitals") {
            BrightDottedRangeChartWidgetV5(
                appearance: Constants.vitalsAppearance,
                measures: SleepViewDemo.vitalMeasures,
                size: .large,
                subtitle: SleepViewDemo.nightSubtitle
            )
        }
    }

    private var comparisonSection: some View {
        BrightWidgetTitleV5(icon: .symbol("arrow.left.arrow.right"), title: "Comparison") {
            metricMenu
        } content: {
            VStack(spacing: .spacing3x) {
                ForEach(SleepComparisonWidget.allCases) { widget in
                    switch widget {
                    case .weekly:
                        BrightWeeklyComparisonWidgetV5(
                            appearance: comparedMetric.appearance,
                            unit: comparedMetric.unit,
                            slots: SleepViewDemo.weeklySlots(comparedMetric)
                        )
                    case .trend:
                        BrightTrendWidgetV5(appearance: comparedMetric.appearance, rows: SleepViewDemo.trendRows(comparedMetric))
                    }
                }
            }
        }
    }

    private var metricMenu: some View {
        Menu {
            ForEach(SleepComparisonMetric.allCases) { metric in
                Button {
                    comparedMetric = metric
                } label: {
                    Label {
                        Text(metric.title)
                    } icon: {
                        if metric == comparedMetric {
                            Image(systemName: "checkmark")
                        } else {
                            Image(systemName: metric.systemImage)
                        }
                    }
                }
            }
        } label: {
            BrightPillButton(comparedMetric.title, systemImage: comparedMetric.systemImage, size: .body1, buttonSize: .medium) {}
                .allowsHitTesting(false)
        }
        .brightHapticV5(.light, trigger: comparedMetric)
    }

    private var consistencySection: some View {
        let quality = SleepViewDemo.quality
        return BrightWidgetTitleV5(icon: .symbol("person.crop.rectangle.stack"), title: "Consistency") {
            BrightConsistencyWidgetV5(
                title: "Sleep Quality",
                subtitle: "Past \(quality.levels.count) days",
                months: quality.months,
                legend: .scale(JournalConsistency.scale)
            )
        }
    }

    private enum Constants {
        static let vitalsAppearance = BrightWidgetAppearanceV5(title: "Sleep Vitals", systemImage: "moon.fill", tint: .defaultCyan)
    }
}

#Preview {
    NavigationStack {
        SleepView()
    }
}
