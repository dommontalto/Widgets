//
//  HydrationView.swift
//  Widgets
//

import SwiftUI

enum HydrationViewTab: Int, CaseIterable {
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

enum HydrationSummarySection: String, BrightReorderableSection {
    case goal
    case comparison
}

enum HydrationComparisonWidget: String, BrightReorderableSection {
    case daily
    case weekly
    case trend
}

struct HydrationView: View {
    @State private var selectedTabIndex = HydrationViewTab.summary.rawValue
    @State private var cellSize: CGFloat = 0

    var body: some View {
        BrightSwipePageViewV5(
            pages: HydrationViewTab.allCases.map { SwipePage(title: $0.title, systemImage: $0.systemImage) },
            fakeLargeTitle: "Hydration",
            hero: .hydration,
            selectedIndex: $selectedTabIndex
        ) { index in
            switch HydrationViewTab(rawValue: index) ?? .summary {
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
            if #available(iOS 26, *) {
                ToolbarSpacer(.fixed, placement: .topBarTrailing)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {} label: {
                    Label("Add", systemImage: "plus")
                        .labelStyle(.iconOnly)
                }
            }
        }
    }

    private var summaryTab: some View {
        BrightReorderableStackV5(.hydrationSummary, spacing: .spacing5x) { (section: HydrationSummarySection) in
            switch section {
            case .goal:
                goalSection
            case .comparison:
                comparisonSection
            }
        }
        .padding(.spacing2x)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width in
            cellSize = HealthWidgetGridMetricsV5.cellSize(containerWidth: width)
        }
    }

    private var goalSection: some View {
        BrightWaterWidgetV5(
            appearance: HydrationViewDemo.goalAppearance,
            drinks: HydrationViewDemo.goalDrinks,
            goal: HydrationViewDemo.goalTarget,
            yesterday: HydrationViewDemo.goalYesterday,
            size: .medium,
            showsGoal: HydrationViewDemo.showsGoal
        )
        .frame(height: cellSize)
    }

    private var comparisonSection: some View {
        BrightWidgetTitleV5(icon: .symbol("arrow.left.arrow.right"), title: "Comparison") {
            VStack(spacing: .spacing3x) {
                ForEach(HydrationComparisonWidget.allCases) { widget in
                    switch widget {
                    case .daily:
                        BrightDailyComparisonWidgetV5(
                            appearance: HydrationViewDemo.comparisonAppearance,
                            unit: HydrationViewDemo.smallUnit,
                            today: HydrationViewDemo.comparisonToday,
                            yesterday: HydrationViewDemo.comparisonYesterday,
                            todaySubtitle: HydrationViewDemo.todaySubtitle,
                            parts: HydrationViewDemo.comparisonParts,
                            todaySplit: HydrationViewDemo.comparisonTodayOther,
                            yesterdaySplit: HydrationViewDemo.comparisonYesterdayOther
                        )
                    case .weekly:
                        BrightWeeklyComparisonWidgetV5(
                            appearance: HydrationViewDemo.weeklyAppearance,
                            unit: HydrationViewDemo.largeUnit,
                            slots: HydrationViewDemo.weeklySlots
                        )
                    case .trend:
                        BrightTrendWidgetV5(appearance: HydrationViewDemo.trendAppearance, rows: HydrationViewDemo.trendRows)
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        HydrationView()
    }
}
