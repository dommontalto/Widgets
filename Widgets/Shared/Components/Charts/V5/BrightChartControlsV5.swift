//
//  BrightChartControlsV5.swift
//  Widgets
//
//  Created by Dom Montalto on 03/12/2026.
//

import SwiftUI

enum BrightChartSpanV5: Int, CaseIterable, Identifiable {
    case week
    case month
    case threeMonths
    case sixMonths
    case year

    var id: Self { self }

    var title: String {
        switch self {
        case .week: "Weekly"
        case .month: "Monthly"
        case .threeMonths: "3M"
        case .sixMonths: "6M"
        case .year: "1Y"
        }
    }

    var days: Int {
        switch self {
        case .week: 7
        case .month: 30
        case .threeMonths: 90
        case .sixMonths: 180
        case .year: 365
        }
    }
}

struct BrightChartControlV5: Hashable, Identifiable {
    enum Kind: Int, CaseIterable, Identifiable {
        case average
        case range

        var id: Self { self }

        var title: String {
            switch self {
            case .average: "Average"
            case .range: "Ranges"
            }
        }

        var suffix: String {
            switch self {
            case .average: "AVG"
            case .range: "H/L"
            }
        }
    }

    let kind: Kind
    let span: BrightChartSpanV5

    var id: Self { self }

    var title: String { "\(span.title) \(kind.suffix)" }

    func guide(endingOn date: Date, points: (BrightChartV5v2Period) -> [BrightChartV5v2Point]) -> BrightChartGuideV5? {
        let calendar = BrightChartV5v2Period.calendar
        let today = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: 1, to: today),
              let start = calendar.date(byAdding: .day, value: -span.days, to: end) else { return nil }
        let values = (Constants.oldestPage ... 0)
            .flatMap { points(BrightChartV5v2Period(range: .threeMonths, offset: $0)) }
            .filter { $0.date >= start && $0.date < end && $0.value > 0 }
            .map(\.value)
        guard let lowest = values.min(), let highest = values.max() else { return nil }
        switch kind {
        case .average:
            let average = values.reduce(0, +) / Double(values.count)
            return BrightChartGuideV5(id: title, title: title, low: average, high: average)
        case .range:
            return BrightChartGuideV5(id: title, title: title, low: lowest, high: highest)
        }
    }

    private enum Constants {
        static let oldestPage = -4
    }
}

struct BrightChartGuideV5: Identifiable, Equatable {
    let id: String
    let title: String
    let low: Double
    let high: Double

    var isLine: Bool { low == high }
}

struct BrightChartControlsSheetV5: View {
    @Binding var selection: Set<BrightChartControlV5>

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing3x) {
            BrightText("Chart controls", size: .subheading, weight: .medium)
                .frame(maxWidth: .infinity)

            ForEach(BrightChartControlV5.Kind.allCases) { kind in
                VStack(alignment: .leading, spacing: .spacing105x) {
                    BrightText(kind.title, size: .body1)
                        .padding(.horizontal, .spacing3x)

                    ScrollView(.horizontal) {
                        HStack(spacing: .spacing1x) {
                            ForEach(BrightChartSpanV5.allCases) { span in
                                chip(BrightChartControlV5(kind: kind, span: span))
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                    .contentMargins(.horizontal, .spacing3x, for: .scrollContent)
                }
            }
        }
        .padding(.top, .spacing4x)
        .padding(.bottom, .spacing5x)
        .brightHapticV5(.light, trigger: selection)
    }

    private func chip(_ control: BrightChartControlV5) -> some View {
        BrightChipV5(title: control.title, size: .body2, isSelected: selection.contains(control)) {
            withAnimation(.brightEaseInOut) {
                if selection.contains(control) {
                    selection.remove(control)
                } else {
                    selection.insert(control)
                }
            }
        }
    }
}

private struct BrightChartControlsV5: ViewModifier {
    @Binding var date: Date
    @Binding var controls: Set<BrightChartControlV5>

    @State private var showingControls = false

    func body(content: Content) -> some View {
        content
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Image(systemName: "calendar")
                        .overlay {
                            DatePicker("", selection: $date, in: ...Date.now, displayedComponents: .date)
                                .tint(.textColor)
                                .datePickerStyle(.compact)
                                .labelsHidden()
                                .colorMultiply(.clear)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .clipped()
                        }
                        .accessibilityLabel("Calendar")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingControls = true
                    } label: {
                        Label("Chart controls", systemImage: "chart.stackedarea")
                            .labelStyle(.iconOnly)
                    }
                }
            }
            .brightMiniSheetV5(isPresented: $showingControls) {
                BrightChartControlsSheetV5(selection: $controls)
            }
    }
}

extension View {
    func brightChartControlsV5(date: Binding<Date>, controls: Binding<Set<BrightChartControlV5>>) -> some View {
        modifier(BrightChartControlsV5(date: date, controls: controls))
    }
}
