//
//  HealthWidgetGridV5.swift
//  Widgets
//
//  Created by Dom Montalto on 7/10/2026.
//

import SwiftUI

struct HealthWidgetViewV5: View {
    let widget: HealthWidgetItemV5
    var allowsSelection = true

    var body: some View {
        switch (widget.kind, widget.style) {
        case (.intake, .intakeMeter):
            BrightHorizontalBarChartWidgetV5(bars: [HealthWidgetDemoV5.intakeBar], subtitle: HealthWidgetDemoV5.intakeBehind, size: widget.size, allowsSelection: allowsSelection)
        case (.water, .waterMeter):
            BrightHorizontalBarChartWidgetV5(bars: [HealthWidgetDemoV5.waterBar], subtitle: HealthWidgetDemoV5.waterBehind, size: widget.size, allowsSelection: allowsSelection)
        case (.macros, .macroMeter):
            BrightHorizontalBarChartWidgetV5(bars: [HealthWidgetDemoV5.macroBar(widget.macro)], subtitle: HealthWidgetDemoV5.macroBehind(widget.macro), size: widget.size, allowsSelection: allowsSelection)
        case (.macros, .macroMeters):
            BrightHorizontalBarChartWidgetV5(bars: HealthWidgetDemoV5.macroBars, size: widget.size, allowsSelection: allowsSelection)
        case (.sleep, .sleepStageMeter):
            BrightHorizontalBarChartWidgetV5(bars: [HealthWidgetDemoV5.sleepStageBar(widget.stage)], subtitle: HealthWidgetDemoV5.sleepStageShare(widget.stage), size: widget.size, allowsSelection: allowsSelection)
        case (.sleep, .sleepStageRing):
            let ring = HealthWidgetDemoV5.sleepStageRing(widget.stage)
            BrightRingGroupWidgetV5(rings: [ring], size: widget.size, allowsSelection: allowsSelection) {
                ringHeader(ring.label, systemImage: widget.kind.systemImage, color: ring.color)
            }
        case (.wellbeing, .wellbeingMeter):
            BrightHorizontalBarChartWidgetV5(bars: [HealthWidgetDemoV5.scoreBar(widget.score)], size: widget.size, allowsSelection: allowsSelection)
        case (.wellbeing, .wellbeingMeters):
            BrightHorizontalBarChartWidgetV5(bars: HealthWidgetDemoV5.scoreBars, size: widget.size, allowsSelection: allowsSelection)
        case (.wellbeing, .wellbeingRing):
            let ring = HealthWidgetDemoV5.scoreRing(widget.score)
            BrightRingGroupWidgetV5(rings: [ring], size: widget.size, allowsSelection: allowsSelection) {
                ringHeader(ring.label, systemImage: widget.kind.systemImage, color: ring.color)
            }
        case (.heart, .heartLine):
            BrightLineChartWidgetV5(
                appearance: heartRateAppearance,
                samples: HealthWidgetDemoV5.heartRate,
                events: HealthWidgetDemoV5.heartRateEvents,
                range: widget.range,
                size: widget.size,
                allowsSelection: allowsSelection
            )
        case (.water, .waterNumber):
            BrightLeadingNumberWidgetV5(
                appearance: HealthWidgetDemoV5.water.appearance,
                value: HealthWidgetDemoV5.waterToday,
                latest: HealthWidgetDemoV5.anchor
            )
        case (.water, .waterTank):
            BrightWaterWidgetV5(
                appearance: HealthWidgetDemoV5.water.appearance,
                drinks: HealthWidgetDemoV5.waterDrinks,
                goal: HealthWidgetDemoV5.waterGoal,
                yesterday: HealthWidgetDemoV5.water.yesterday,
                week: HealthWidgetDemoV5.water.weekBars.map(\.value),
                size: widget.size,
                allowsSelection: allowsSelection
            )
        // One case for both sizes, so resizing keeps the same widget and glides its rings.
        case (.water, .waterRing):
            BrightRingGroupWidgetV5(
                rings: widget.size == .small ? [HealthWidgetDemoV5.waterRing] : HealthWidgetDemoV5.waterRings,
                size: widget.size,
                allowsSelection: allowsSelection
            ) {
                ringHeader(HealthWidgetDemoV5.water.appearance.title, systemImage: HealthWidgetDemoV5.water.appearance.systemImage, color: widget.kind.tint)
            }
        case (.water, _):
            barChart(HealthWidgetDemoV5.water)
        case (.weight, .weightNumber):
            BrightLeadingNumberWidgetV5(
                appearance: HealthWidgetDemoV5.weightAppearance,
                value: HealthWidgetDemoV5.weightPoints.last?.value ?? 0,
                latest: HealthWidgetDemoV5.weightPoints.last?.date ?? .now,
                showsTime: HealthWidgetDemoV5.weightPoints.last?.hasTime ?? true
            )
        case (.heart, .vo2Number):
            BrightLeadingNumberWidgetV5(
                appearance: HealthWidgetDemoV5.vo2MaxAppearance,
                value: HealthWidgetDemoV5.vo2MaxPoints.last?.value ?? 0,
                latest: HealthWidgetDemoV5.vo2MaxPoints.last?.date ?? .now,
                showsTime: HealthWidgetDemoV5.vo2MaxPoints.last?.hasTime ?? true
            )
        case (.weight, _):
            BrightDottedLineChartWidgetV5(
                appearance: HealthWidgetDemoV5.weightAppearance,
                subtitle: HealthWidgetDemoV5.anchor.formatted(.brightDate),
                points: HealthWidgetDemoV5.weightPoints,
                trend: .init(systemImage: "arrow.down", text: "0.36kg Weekly AVG"),
                showsTrendLine: true,
                changes: HealthWidgetDemoV5.weightChanges,
                size: widget.size,
                allowsSelection: allowsSelection
            )
        case (.heart, .vo2Line):
            BrightDottedLineChartWidgetV5(
                appearance: HealthWidgetDemoV5.vo2MaxAppearance,
                subtitle: "Latest: \(HealthWidgetDemoV5.anchor.formatted(.brightDate))",
                points: HealthWidgetDemoV5.vo2MaxPoints,
                size: widget.size,
                allowsSelection: allowsSelection
            )
        case (.menstrual, _):
            BrightMenstrualWidgetV5(
                cycle: HealthWidgetDemoV5.menstrualCycle,
                today: HealthWidgetDemoV5.menstrualToday,
                nextPeriod: HealthWidgetDemoV5.nextPeriod,
                daysUntilPeriod: HealthWidgetDemoV5.daysUntilPeriod,
                details: HealthWidgetDemoV5.menstrualDetails,
                size: widget.size,
                allowsSelection: allowsSelection
            )
        case (.exercise, _):
            BrightExerciseSplitsWidgetV5(
                title: widget.kind.title,
                subtitle: "Past 4 weeks",
                strengthPercent: HealthWidgetDemoV5.exerciseStrengthPercent,
                cardioPercent: HealthWidgetDemoV5.exerciseCardioPercent,
                weeks: HealthWidgetDemoV5.exerciseWeeks,
                size: widget.size,
                allowsSelection: allowsSelection
            )
        case (.journal, _):
            BrightChecklistWidgetV5(
                title: widget.kind.title,
                image: ImageNames.pencilBlueV5,
                tint: widget.kind.tint,
                days: HealthWidgetDemoV5.journalDays,
                streak: HealthWidgetDemoV5.journalStreak,
                unit: "Day Streak",
                allowsSelection: allowsSelection
            )
        case (.micros, _):
            BrightRingGroupWidgetV5(rings: HealthWidgetDemoV5.microRings(widget.nutrients), size: widget.size, allowsSelection: allowsSelection) {
                ringHeader(widget.kind.title, systemImage: widget.kind.systemImage, color: widget.kind.tint)
            }
        case (.nutrition, _):
            BrightLeadingNumberWidgetV5(
                appearance: HealthWidgetDemoV5.nutritionAppearance,
                value: HealthWidgetDemoV5.mealsLoggedToday,
                latest: HealthWidgetDemoV5.latestMeal,
                details: HealthWidgetDemoV5.mealDetails,
                allowsSelection: allowsSelection
            )
        case (.heart, _):
            BrightLeadingNumberWidgetV5(
                appearance: heartRateAppearance,
                value: HealthWidgetDemoV5.heartRate.last?.value ?? 0,
                latest: HealthWidgetDemoV5.heartRate.last?.date ?? .now
            )
        case (.macros, .macroRings):
            BrightRingGroupWidgetV5(rings: HealthWidgetDemoV5.macroRings, size: widget.size, allowsSelection: allowsSelection) {
                ringHeader(widget.kind.rowTitle, color: widget.kind.tint)
            }
        case (.macros, .macroRing):
            BrightRingGroupWidgetV5(rings: [HealthWidgetDemoV5.macroRing(widget.macro)], size: widget.size, allowsSelection: allowsSelection) {
                ringHeader(widget.macro.title, color: HealthWidgetDemoV5.macroRing(widget.macro).color)
            }
        case (.intake, .intakeRing):
            BrightRingGroupWidgetV5(rings: [HealthWidgetDemoV5.intakeRing], size: widget.size, allowsSelection: allowsSelection) {
                ringHeader(widget.kind.title, color: widget.kind.tint)
            }
        case (.sleep, .sleepStages):
            BrightSleepWidgetV5(
                segments: HealthWidgetDemoV5.sleepSegments,
                asleepMinutes: HealthWidgetDemoV5.sleepAsleepMinutes,
                inBedMinutes: HealthWidgetDemoV5.sleepInBedMinutes,
                score: HealthWidgetDemoV5.sleepScore,
                restingHeartRate: HealthWidgetDemoV5.sleepRestingHeartRate,
                heartRateVariability: HealthWidgetDemoV5.sleepHeartRateVariability,
                size: widget.size,
                allowsSelection: allowsSelection
            )
        case (.sleep, .sleepVitals):
            BrightDottedRangeChartWidgetV5(
                appearance: HealthWidgetDemoV5.sleepVitalsAppearance,
                measures: HealthWidgetDemoV5.sleepVitals,
                size: widget.size,
                allowsSelection: allowsSelection
            )
        case (.sleep, _):
            BrightRingGroupWidgetV5(rings: HealthWidgetDemoV5.sleepRings, size: widget.size, allowsSelection: allowsSelection) {
                BrightSleepSummaryV5(
                    asleepMinutes: HealthWidgetDemoV5.sleepAsleepMinutes,
                    inBedMinutes: HealthWidgetDemoV5.sleepInBedMinutes,
                    score: HealthWidgetDemoV5.sleepScore
                )
            }
        case (.macros, _):
            BrightVerticalBarChartWidgetV5(
                appearance: HealthWidgetDemoV5.macrosAppearance,
                subtitle: HealthWidgetDemoV5.macrosYesterday,
                range: .week,
                bars: HealthWidgetDemoV5.macroWeek,
                headline: .split,
                size: widget.size,
                allowsSelection: allowsSelection
            )
        case (.intake, _):
            barChart(HealthWidgetDemoV5.intake)
        case (.wellbeing, _):
            BrightRingGroupWidgetV5(rings: HealthWidgetDemoV5.wellbeingRings(size: widget.size), size: widget.size, allowsSelection: allowsSelection) {
                ringHeader(widget.kind.title, systemImage: widget.kind.systemImage, color: widget.kind.tint)
            }
        case (.activity, .activeEnergyBars):
            barChart(HealthWidgetDemoV5.activeEnergy)
        case (.activity, .exerciseEnergyBars):
            barChart(HealthWidgetDemoV5.exerciseEnergy)
        case (.activity, _):
            barChart(HealthWidgetDemoV5.totalEnergy)
        }
    }

    // The icon-and-name header the single rings use; intake and macros keep the arrow.
    private func ringHeader(_ title: String, systemImage: String = "arrow.right", color: Color) -> some View {
        HStack(spacing: .spacing1x) {
            BrightWidgetIconV5(systemImage: systemImage, style: color)

            BrightText(title, size: .body1)
                .contentTransition(.numericText())
        }
        .lineLimit(1)
    }

    private var heartRateAppearance: BrightWidgetAppearanceV5 {
        BrightWidgetAppearanceV5(title: widget.kind.title, systemImage: widget.kind.systemImage, tint: widget.kind.tint, unit: "BPM")
    }

    // Small and medium weeks lead with the average; large leads with today and lists the week below.
    private func barChart(_ metric: HealthWidgetDemoV5.BarMetric) -> some View {
        let range = widget.range
        let isLarge = widget.size == .large
        let headline: BrightVerticalBarChartWidgetV5.Headline = range.isWeek ? (isLarge ? .current : .average) : .total

        return BrightVerticalBarChartWidgetV5(
            appearance: metric.appearance,
            subtitle: metric.subtitle(for: range),
            range: range,
            bars: metric.bars(for: range),
            fill: metric.fill(for: range),
            target: metric.target(for: range),
            headline: headline,
            comparison: headline == .average ? nil : "Yesterday: \(metric.appearance.format(metric.yesterday))",
            summary: isLarge ? metric.summary : nil,
            size: widget.size,
            allowsSelection: allowsSelection
        )
    }
}

extension EnvironmentValues {
    @Entry var healthGridEntranceHeld = false
}

struct HealthWidgetGridV5: View {
    @Bindable var editor: HealthWidgetEditorV5
    var onOpen: (HealthWidgetItemV5) -> Void = { _ in }

    @State private var containerWidth: CGFloat = 0
    @State private var viewport: CGRect = .zero
    @State private var jigglePhase = false
    @State private var shownCount = 0
    @State private var hasShownAll = false
    @State private var isRampReleased = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.healthGridEntranceHeld) private var isEntranceHeld
    // Resets when the touch ends or is cancelled; `onEnded` only fires on the first.
    @GestureState private var isHoldingResizeHandle = false

    private var layout: HealthWidgetLayoutV5 {
        editor.layout
    }

    var body: some View {
        let cellSize = HealthWidgetGridMetricsV5.cellSize(containerWidth: containerWidth)

        ZStack(alignment: .topLeading) {
            ForEach(Array(layout.widgets.enumerated()), id: \.element.id) { index, widget in
                if hasShownAll || (reduceMotion && !isEntranceHeld) || index < shownCount {
                    tile(widget, index: index, cellSize: cellSize)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .frame(
            height: max(layout.height(cellSize: cellSize), cellSize + HealthWidgetGridMetricsV5.spacing * 2),
            alignment: .top
        )
        .onGeometryChange(for: CGFloat.self, of: \.size.width) { containerWidth = $0 }
        .onGeometryChange(for: CGRect.self) { proxy in
            guard let bounds = proxy.bounds(of: .scrollView) else { return .zero }
            let origin = proxy.frame(in: .global).origin
            return bounds.offsetBy(dx: origin.x, dy: origin.y)
        } action: {
            viewport = $0
        }
        .task(id: isEntranceHeld) {
            guard !isEntranceHeld, !hasShownAll else { return }
            try? await Task.sleep(for: Constants.entranceDelay)
            for count in 1 ... max(layout.widgets.count, 1) {
                withAnimation(Constants.entrance) {
                    shownCount = count
                }
                try? await Task.sleep(for: Constants.entranceStagger)
            }
            hasShownAll = true
            try? await Task.sleep(for: Constants.entranceSettle)
            isRampReleased = true
        }
        .onChange(of: isHoldingResizeHandle) { _, isHolding in
            if !isHolding {
                editor.resizeEnded()
            }
        }
        .task(id: isJiggling) {
            guard isJiggling else {
                withAnimation(.brightEaseInOut) {
                    jigglePhase = false
                }
                return
            }
            // Flips faster than the swing animation lasts, so each swing is cut off
            // mid-arc. That's what gives the iOS home-screen jitter rather than a sway.
            while !Task.isCancelled {
                try? await Task.sleep(for: Constants.jiggleInterval)
                jigglePhase.toggle()
            }
        }
    }

    private func entranceEdge(for widget: HealthWidgetItemV5, column: Int) -> Edge {
        if widget.size.columns >= HealthWidgetGridMetricsV5.columns {
            return .bottom
        }
        return column == 0 ? .leading : .trailing
    }

    private var isJiggling: Bool {
        editor.isEditing && !editor.isShowingSheet
    }

    @ViewBuilder
    private func tile(_ widget: HealthWidgetItemV5, index: Int, cellSize: CGFloat) -> some View {
        if let position = layout.positions[widget.id] {
            let drag = editor.dragging?.widgetID == widget.id ? editor.dragging : nil
            let isLifted = drag?.isLifted == true
            let resize = editor.resizing?.widgetID == widget.id ? editor.resizing : nil
            let frame = resize?.frame(for: widget.style.sizes, cellSize: cellSize)
                ?? HealthWidgetGridMetricsV5.frame(for: widget.size, cellSize: cellSize)
            let origin = drag?.location
                ?? resize?.origin(for: frame)
                ?? HealthWidgetGridMetricsV5.origin(of: position, cellSize: cellSize)
            let growsLeading = resize?.growsLeading ?? (position.col > 0)

            HealthWidgetViewV5(widget: widget, allowsSelection: !editor.isEditing)
                .environment(\.brightRevealHeld, !isRampReleased && !reduceMotion)
                .frame(width: frame.width, height: frame.height)
                .contentShape(.rect(cornerRadius: .cardCornerRadius))
                .modifier(HealthWidgetEntranceGlowV5(isEnabled: !hasShownAll && !reduceMotion))
                .overlay(alignment: .topTrailing) {
                    if editor.isEditing {
                        removeButton(for: widget)
                    }
                }
                .overlay(alignment: growsLeading ? .bottomLeading : .bottomTrailing) {
                    if editor.isEditing, widget.style.sizes.count > 1 {
                        resizeHandle(for: widget, growsLeading: growsLeading, cellSize: cellSize)
                    }
                }
                .modifier(BrightJiggleV5(isEnabled: isJiggling && resize == nil, phase: jigglePhase, seed: index))
                .animation(.brightJigglePhase, value: jigglePhase)
                .scaleEffect(isLifted ? Constants.liftedScale : 1)
                .shadow(color: .black.opacity(isLifted ? .veryLowOpacity : .zero), radius: Constants.liftedShadowRadius)
                .offset(x: origin.x, y: origin.y)
                .zIndex(drag == nil && resize == nil ? 0 : 1)
                .animation(drag == nil && resize == nil ? .brightSpring : nil, value: position)
                .transition(
                    .asymmetric(
                        insertion: hasShownAll
                            ? .scale(scale: Constants.removedScale).combined(with: .opacity)
                            : .move(edge: entranceEdge(for: widget, column: position.col)).combined(with: .opacity),
                        removal: .scale(scale: Constants.removedScale).combined(with: .opacity)
                    )
                )
                .onTapGesture {
                    guard editor.isEditing, editor.dragging == nil, editor.resizing == nil else { return }
                    BrightHaptic.medium.play()
                    editor.editingWidget = widget
                }
                .brightWidgetTapV5(isEnabled: !editor.isEditing) {
                    onOpen(widget)
                }
                .gesture(editor.isEditing ? dragGesture(for: widget, cellSize: cellSize) : nil)
        }
    }

    private func dragGesture(for widget: HealthWidgetItemV5, cellSize: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: Constants.dragMinimumDistance, coordinateSpace: .global)
            .onChanged { value in
                editor.dragChanged(value, widget: widget, cellSize: cellSize, viewport: viewport)
            }
            .onEnded { _ in
                editor.dragEnded(widget: widget, cellSize: cellSize)
            }
    }

    // Sits on the bottom corner facing open space: a widget in the right-hand column
    // grows leftward. A drag-only target, so a tap on it doesn't open the edit sheet.
    private func resizeHandle(for widget: HealthWidgetItemV5, growsLeading: Bool, cellSize: CGFloat) -> some View {
        resizeHandleGlass
            .scaleEffect(x: growsLeading ? -1 : 1)
            .frame(width: .cardCornerRadius, height: .cardCornerRadius)
            .frame(width: .spacing8x, height: .spacing8x, alignment: growsLeading ? .bottomLeading : .bottomTrailing)
            .contentShape(Rectangle())
            .transition(.opacity)
            .gesture(
                DragGesture(minimumDistance: .zero, coordinateSpace: .global)
                    .updating($isHoldingResizeHandle) { _, isHolding, _ in
                        isHolding = true
                    }
                    .onChanged { value in
                        editor.resizeChanged(value, widget: widget, cellSize: cellSize)
                    }
            )
    }

    @ViewBuilder
    private var resizeHandleGlass: some View {
        if #available(iOS 26.0, *) {
            Color.clear.glassEffect(.clear, in: HealthResizeHandleShape())
        } else {
            HealthResizeHandleShape().fill(.ultraThinMaterial)
        }
    }

    private func removeButton(for widget: HealthWidgetItemV5) -> some View {
        BrightRoundButton(systemImage: "minus", size: .extraSmall, haptic: nil) {
            editor.remove(widget)
        }
        .offset(x: .spacing05x, y: -.spacing05x)
    }

    private enum Constants {
        static let entranceDelay: Duration = .milliseconds(200)
        static let entranceStagger: Duration = .milliseconds(60)
        static let entrance: Animation = .spring(response: 0.5, dampingFraction: 0.82)
        static let entranceSettle: Duration = .milliseconds(450)
        static let liftedScale: CGFloat = 1.05
        static let removedScale: CGFloat = 0.92
        static let liftedShadowRadius: CGFloat = 10
        static let dragMinimumDistance: CGFloat = 5
        static let jiggleInterval: Duration = .milliseconds(130)
    }
}

// The launch rim light's glow, swelling out from round a widget once it has landed, then fading away.
struct HealthWidgetEntranceGlowV5: ViewModifier {
    // Read once as the widget arrives: the grid stops asking for it while the last glows are still out.
    @State private var isEnabled: Bool
    @State private var isLit = false
    @State private var isDone = false
    @Environment(\.colorScheme) private var colorScheme

    init(isEnabled: Bool) {
        _isEnabled = State(initialValue: isEnabled)
    }

    func body(content: Content) -> some View {
        content
            .background {
                if isEnabled, !isDone {
                    GeometryReader { geometry in
                        Rectangle()
                            .colorEffect(Self.shader(size: geometry.size))
                    }
                    .padding(-Constants.reach)
                    // Adding light only reads on a dark page; over a light one it would wash out to white.
                    .blendMode(colorScheme == .dark ? .plusLighter : .normal)
                    .opacity(isLit ? 1 : 0)
                    .allowsHitTesting(false)
                }
            }
            .task {
                guard isEnabled else { return }
                try? await Task.sleep(for: Constants.landing)
                withAnimation(.easeInOut(duration: Constants.swell)) {
                    isLit = true
                }
                try? await Task.sleep(for: .seconds(Constants.swell))
                withAnimation(.easeInOut(duration: Constants.fade)) {
                    isLit = false
                }
                try? await Task.sleep(for: .seconds(Constants.fade))
                isDone = true
            }
    }

    static func shader(size: CGSize) -> Shader {
        ShaderLibrary.brightTideCardGlow(
            .float2(size),
            .float(CGFloat.cardCornerRadius),
            .float(Constants.reach),
            .float(Constants.width),
            .color(.defaultCyan),
            .color(.defaultSkyBlue),
            .color(.defaultWhite)
        )
    }

    private enum Constants {
        static let reach: CGFloat = 14
        static let width: CGFloat = 5
        static let landing: Duration = .milliseconds(350)
        static let swell: TimeInterval = 0.6
        static let fade: TimeInterval = 1.1
    }
}

// The middle of a quarter arc tracing the card's bottom-trailing corner, its centre at
// the rect's top-leading point, outlined as a solid shape so glass can fill it.
private struct HealthResizeHandleShape: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.addArc(
                center: CGPoint(x: rect.minX, y: rect.minY),
                radius: rect.width,
                startAngle: Constants.startAngle,
                endAngle: Constants.endAngle,
                clockwise: false
            )
        }
        .strokedPath(StrokeStyle(lineWidth: Constants.thickness, lineCap: .round))
    }

    private enum Constants {
        static let startAngle: Angle = .degrees(12)
        static let endAngle: Angle = .degrees(78)
        static let thickness: CGFloat = 10
    }
}
