//
//  NutritionView.swift
//  Widgets
//

import SwiftUI

enum NutritionViewTab: Int, CaseIterable {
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

private enum NutritionIntakeRange {
    static let allowanceShare = 0.1
    static let headroom = 1.15
}

struct NutritionView: View {
    @State private var selectedTabIndex = NutritionViewTab.summary.rawValue
    @State private var comparedSeries = NutritionSeries.intake
    @State private var showingMealLogs = false
    @State private var showingSettings = false
    @State private var showingAbout = false
    @State private var showingStory = false

    var body: some View {
        BrightSwipePageViewV5(
            pages: NutritionViewTab.allCases.map { SwipePage(title: $0.title, systemImage: $0.systemImage) },
            fakeLargeTitle: "Nutrition",
            hero: .nutrition,
            selectedIndex: $selectedTabIndex
        ) { index in
            switch NutritionViewTab(rawValue: index) ?? .data {
            case .summary:
                summaryTab
            case .data:
                NutritionDataTab()
            case .insights:
                insightsTab
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Share", systemImage: "square.and.arrow.up") {
                        showingStory = true
                    }
                    Button("About", systemImage: "info.circle") {
                        showingAbout = true
                    }
                    Button("Settings", systemImage: "gearshape") {
                        showingSettings = true
                    }
                } label: {
                    Label("More", systemImage: "ellipsis")
                        .labelStyle(.iconOnly)
                }
            }
            if #available(iOS 26, *) {
                ToolbarSpacer(.fixed, placement: .topBarTrailing)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    ForEach(Constants.addItems) { item in
                        Button(item.title, systemImage: item.systemImage) {}
                    }
                } label: {
                    Label("Add", systemImage: "plus")
                        .labelStyle(.iconOnly)
                }
            }
        }
        .sheet(isPresented: $showingAbout) {
            NutritionAboutSheet()
        }
        .sheet(isPresented: $showingSettings) {
            NutritionSettingsSheet()
        }
        .sheet(isPresented: $showingMealLogs) {
            NutritionMealLogsSheet()
        }
        .fullScreenCover(isPresented: $showingStory) {
            let today = NutritionDemo.story(for: .today)
            let week = NutritionDemo.story(for: .week)
            BrightStoryV5(
                hero: .nutrition,
                today: today.cards,
                week: week.cards,
                dataID: [today.intake, week.intake],
                shareTitle: { $0 == .today ? "My nutrition today on Bright" : "My nutrition this week on Bright" }
            ) { card, scope, reveal in
                NutritionStoryCardView(card: card, data: scope == .week ? week : today, reveal: reveal)
            }
        }
    }

    private var intakeWidget: some View {
        let value = NutritionDemo.todayIntake
        let target = NutritionDemo.intakeTarget
        let upper = target + target * NutritionIntakeRange.allowanceShare
        let top = max(upper * NutritionIntakeRange.headroom, value, 1)
        let format: (Double) -> String = { $0.formatted(.number.precision(.fractionLength(0))) }
        let isOver = value > upper
        let isOnTarget = value >= target && !isOver
        let status = isOver ? "\(format(value - target)) Over" : isOnTarget ? "On target" : "\(format(target - value)) Remaining"
        return BrightRangeWidgetV5(
            title: "Today",
            systemImage: "fork.knife",
            tint: .defaultCyan,
            subtitle: NutritionDemo.todaySubtitle,
            value: format(value),
            unit: "Cal",
            status: status,
            tone: isOver ? .warning : isOnTarget ? .good : .neutral,
            position: value,
            range: 0 ... top,
            zones: [
                BrightRangeZoneV5(upperBound: target, color: .defaultCyan),
                BrightRangeZoneV5(upperBound: upper, color: .defaultGreen),
                BrightRangeZoneV5(upperBound: top, color: .defaultYellow),
            ],
            lowLabel: "0",
            highLabel: format(top),
            isOpenEnded: false
        )
    }

    private var summaryTab: some View {
        BrightReorderableStackV5(.nutritionSummary, spacing: .spacing5x) { (section: NutritionSummarySection) in
            switch section {
            case .today:
                VStack(spacing: .spacing3x) {
                    intakeWidget

                    NutritionBalanceWidgetV5(
                        subtitle: NutritionDemo.todaySubtitle,
                        intake: NutritionDemo.todayIntake,
                        activity: NutritionDemo.todayBurned
                    )
                }
            case .comparison:
                BrightWidgetTitleV5(icon: .symbol("arrow.left.arrow.right"), title: "Comparison") {
                    seriesMenu
                } content: {
                    VStack(spacing: .spacing3x) {
                        BrightDailyComparisonWidgetV5(
                            appearance: comparedSeries.comparisonAppearance,
                            unit: comparedSeries.unit,
                            today: NutritionDemo.value(of: comparedSeries, on: NutritionDemo.today),
                            yesterday: NutritionDemo.value(of: comparedSeries, on: NutritionDemo.yesterday),
                            todaySubtitle: NutritionDemo.todaySubtitle
                        )

                        BrightWeeklyComparisonWidgetV5(
                            appearance: comparedSeries.comparisonAppearance,
                            unit: comparedSeries.unit,
                            slots: NutritionDemo.weeklySlots(for: comparedSeries)
                        )
                    }
                }
            case .macros:
                BrightWidgetTitleV5(icon: .symbol("chart.pie"), title: "Macro summary") {
                    NutritionMacroSummaryWidgetV5(
                        subtitle: NutritionDemo.todaySubtitle,
                        macros: NutritionDemo.summaryMacros,
                        contributors: NutritionDemo.summaryContributors
                    )
                }
            case .patterns:
                BrightWidgetTitleV5(icon: .symbol("aqi.medium"), title: "Patterns") {
                    BrightPatternWidgetV5(
                        title: "Avg intake pattern",
                        subtitle: "Past 14 days",
                        hours: NutritionDemo.intakePattern,
                        color: .defaultGreen
                    )
                }
            case .micros:
                BrightWidgetTitleV5(icon: .symbol("atom"), title: "Micros") {
                    NutritionMicrosWidgetV5(subtitle: NutritionDemo.todaySubtitle, micros: NutritionDemo.summaryMicros)
                }
            case .meals:
                BrightWidgetTitleV5(icon: .symbol("carrot.fill"), title: "Meal logs") {
                    NutritionMealLogsWidgetV5(
                        title: "Today",
                        subtitle: NutritionDemo.todaySubtitle,
                        meals: Array(NutritionDemo.mealLogs.prefix(Constants.summaryMeals))
                    ) {
                        showingMealLogs = true
                    }
                }
            case .recipes:
                BrightWidgetTitleV5(icon: .symbol("frying.pan"), title: "Recipes") {
                    NutritionRecipesWidgetV5(recipes: NutritionDemo.recipes, onRecipeTapped: { _ in })
                }
            }
        }
        .padding(.spacing2x)
    }

    private var insightsTab: some View {
        VStack(alignment: .leading, spacing: .spacing5x) {
            BrightWidgetTitleV5(icon: .symbol("light.beacon.max.fill"), title: "Lighthouse") {
                BrightImpactWidgetV5(type: .summary, title: "This week", data: NutritionDemo.lighthouse)
            }

            BrightWidgetTitleV5(icon: .symbol("globe.americas.fill"), title: "Atlas") {
                BrightImpactWidgetV5(type: .how, title: "Compared to others", data: NutritionDemo.atlas)
            }

            BrightWidgetTitleV5(icon: .symbol("flask.fill"), title: "Experiments") {
                BrightImpactWidgetV5(type: .what, title: "What's working", data: NutritionDemo.experiments)
            }
        }
        .padding(.spacing3x)
    }

    private var seriesMenu: some View {
        Menu {
            Picker("Metric", selection: $comparedSeries) {
                ForEach(NutritionSeries.comparison) { series in
                    Text(series.comparisonAppearance.title).tag(series)
                }
            }
        } label: {
            BrightPillButton(comparedSeries.comparisonAppearance.title, size: .body1, buttonSize: .medium) {}
                .allowsHitTesting(false)
        }
        .brightHapticV5(.light, trigger: comparedSeries)
    }

    private struct AddItem: Identifiable {
        let title: String
        let systemImage: String

        var id: String { title }
    }

    private enum Constants {
        static let summaryMeals = 3
        static let addItems = [
            AddItem(title: "Describe a meal", systemImage: "text.bubble"),
            AddItem(title: "Photo", systemImage: "camera"),
            AddItem(title: "Search", systemImage: "magnifyingglass"),
            AddItem(title: "Scan a barcode", systemImage: "barcode.viewfinder"),
            AddItem(title: "Manual log", systemImage: "hand.tap"),
            AddItem(title: "Create a recipe", systemImage: "frying.pan"),
            AddItem(title: "Import a recipe", systemImage: "square.and.arrow.down"),
        ]
    }
}

private struct NutritionDataTab: View {
    @State private var selectedDate = Calendar.current.startOfDay(for: .now)
    @State private var cellSize: CGFloat = 0

    var body: some View {
        VStack(spacing: .spacing0x) {
            BrightCalendarV5(selectedDate: $selectedDate, backgroundColor: .clear, showsIcon: false)
                .padding(.top, .spacing2x)

            widgets
        }
    }

    private var widgets: some View {
        BrightReorderableStackV5(.nutritionData, spacing: .spacing5x) { (section: NutritionSection) in
            BrightWidgetTitleV5(icon: .symbol(section.systemImage), title: section.title) {
                LazyVStack(spacing: .spacing3x) {
                    ForEach(section.series) { series in
                        widget(series)
                    }
                }
            }
        }
        .padding(.spacing2x)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width in
            cellSize = HealthWidgetGridMetricsV5.cellSize(containerWidth: width)
        }
    }

    private func widget(_ series: NutritionSeries) -> some View {
        let isToday = Calendar.current.isDateInToday(selectedDate)
        return BrightVerticalBarChartWidgetV5(
            appearance: series.appearance,
            subtitle: NutritionDemo.subtitle(on: selectedDate),
            range: isToday ? .today : .yesterday,
            bars: NutritionDemo.bars(for: series, on: selectedDate),
            fill: .solid(series.appearance.tint),
            size: .medium
        )
        .frame(height: cellSize)
    }
}

#Preview {
    NavigationStack {
        NutritionView()
    }
}
