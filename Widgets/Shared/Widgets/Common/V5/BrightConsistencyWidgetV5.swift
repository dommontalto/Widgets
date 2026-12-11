//
//  BrightConsistencyWidgetV5.swift
//  Widgets
//
//  Created by Dom Montalto on 27/11/2026.
//

import SwiftUI

struct BrightConsistencyMonth {
    let name: String
    // Week columns of 7 weekday slots, Monday first; nil is a day outside the range.
    let columns: [[AnyShapeStyle?]]
}

enum BrightConsistencyLegend {
    case key([BrightDotGridV5Key])
    case scale([Color])
}

struct BrightConsistencyWidgetV5<Footer: View>: View {
    let title: String
    let subtitle: String?
    let months: [BrightConsistencyMonth]
    let legend: BrightConsistencyLegend
    let visibleColumns: Int?
    let cardColor: Color
    let onExpand: (() -> Void)?
    let footer: Footer

    @State private var gridWidth: CGFloat = 0

    init(
        title: String,
        subtitle: String? = nil,
        months: [BrightConsistencyMonth],
        legend: BrightConsistencyLegend,
        visibleColumns: Int? = nil,
        cardColor: Color = .defaultCards,
        onExpand: (() -> Void)? = nil,
        @ViewBuilder footer: () -> Footer
    ) {
        self.title = title
        self.subtitle = subtitle
        self.months = months
        self.legend = legend
        self.visibleColumns = visibleColumns
        self.cardColor = cardColor
        self.onExpand = onExpand
        self.footer = footer()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing3x) {
            header

            VStack(alignment: .leading, spacing: .spacing1x) {
                monthRow
                heatmap
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            legendRow
                .frame(maxWidth: .infinity)

            if Footer.self != EmptyView.self {
                BrightDividerV5()
                footer
            }
        }
        .padding(.spacing3x)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(BrightCardModifierV5(color: cardColor))
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: .spacing05x) {
                BrightText(title, size: .subheading2)
                if let subtitle {
                    BrightText(subtitle, size: .body2, color: .lightTextColor)
                }
            }

            Spacer()

            if let onExpand {
                BrightRoundButton(systemImage: "arrow.down.backward.and.arrow.up.forward", onTapCallback: onExpand)
            }
        }
    }

    private var monthRow: some View {
        HStack(spacing: BrightConsistencyConstants.cellSpacing) {
            ForEach(visibleMonths.indices, id: \.self) { index in
                BrightText(visibleMonths[index].name, size: .body3, color: .lightTextColor)
                    .lineLimit(1)
                    .fixedSize()
                    .frame(width: monthWidth(visibleMonths[index]), alignment: .leading)
            }
        }
        .padding(.leading, dayColumnWidth)
    }

    private var heatmap: some View {
        HStack(alignment: .top, spacing: .spacing105x) {
            VStack(spacing: BrightConsistencyConstants.cellSpacing) {
                ForEach(BrightConsistencyConstants.dayLabels.indices, id: \.self) { index in
                    BrightText(BrightConsistencyConstants.dayLabels[index], size: .body3, color: .lightTextColor)
                        .frame(width: BrightConsistencyConstants.dayLabelWidth, height: cellSize)
                }
            }

            BrightDotGridV5(columns: dotColumns, legend: [], spacing: BrightConsistencyConstants.cellSpacing, dotShape: .squircle)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { gridWidth = $0 }
        }
    }

    @ViewBuilder
    private var legendRow: some View {
        switch legend {
        case let .key(items):
            HStack(spacing: .spacing3x) {
                ForEach(items, id: \.title) { item in
                    HStack(spacing: .spacing1x) {
                        swatch(item.fill)
                        BrightText(item.title, size: .body1, color: .lightTextColor)
                    }
                }
            }
        case let .scale(colors):
            HStack(spacing: .spacing1x) {
                BrightText("Less", size: .body3, color: .lightTextColor)
                ForEach(colors.indices, id: \.self) { index in
                    swatch(AnyShapeStyle(colors[index]))
                }
                BrightText("More", size: .body3, color: .lightTextColor)
            }
        }
    }

    private func swatch(_ fill: AnyShapeStyle) -> some View {
        BrightDotGridV5Shape.squircle.shape
            .fill(fill)
            .frame(width: .spacing2x, height: .spacing2x)
    }

    private var columnCount: Int {
        visibleColumns ?? months.reduce(0) { $0 + $1.columns.count }
    }

    private var visibleMonths: [BrightConsistencyMonth] {
        var remaining = columnCount
        var result: [BrightConsistencyMonth] = []
        for month in months {
            guard remaining > 0 else { break }
            let columns = Array(month.columns.prefix(remaining))
            remaining -= columns.count
            result.append(BrightConsistencyMonth(name: month.name, columns: columns))
        }
        return result
    }

    private var dotColumns: [[BrightDotGridV5Dot?]] {
        var columns: [[BrightDotGridV5Dot?]] = []
        for (monthIndex, month) in visibleMonths.enumerated() {
            for (columnIndex, column) in month.columns.enumerated() {
                columns.append(column.enumerated().map { row, fill in
                    fill.map { BrightDotGridV5Dot(id: "\(monthIndex)-\(columnIndex)-\(row)", fill: $0, isSelectable: false) }
                })
            }
        }
        while columns.count < columnCount {
            columns.append([])
        }
        return columns
    }

    private var cellSize: CGFloat {
        let count = CGFloat(max(columnCount, 1))
        guard gridWidth > 0 else { return BrightConsistencyConstants.fallbackCellSize }
        return (gridWidth - (count - 1) * BrightConsistencyConstants.cellSpacing) / count
    }

    private var dayColumnWidth: CGFloat {
        BrightConsistencyConstants.dayLabelWidth + .spacing105x
    }

    private func monthWidth(_ month: BrightConsistencyMonth) -> CGFloat {
        max(0, CGFloat(month.columns.count) * (cellSize + BrightConsistencyConstants.cellSpacing) - BrightConsistencyConstants.cellSpacing)
    }
}

extension BrightConsistencyWidgetV5 where Footer == EmptyView {
    init(
        title: String,
        subtitle: String? = nil,
        months: [BrightConsistencyMonth],
        legend: BrightConsistencyLegend,
        visibleColumns: Int? = nil,
        cardColor: Color = .defaultCards,
        onExpand: (() -> Void)? = nil
    ) {
        self.init(
            title: title,
            subtitle: subtitle,
            months: months,
            legend: legend,
            visibleColumns: visibleColumns,
            cardColor: cardColor,
            onExpand: onExpand
        ) {
            EmptyView()
        }
    }
}

private enum BrightConsistencyConstants {
    static let cellSpacing: CGFloat = .spacing05x
    static let dayLabelWidth: CGFloat = 14
    static let fallbackCellSize: CGFloat = 14
    static let dayLabels = ["M", "T", "W", "T", "F", "S", "S"]
}

#Preview {
    let colors: [Color] = [.defaultCyan.opacity(.ultraLowOpacity), .defaultCyan.opacity(.lowOpacity), .defaultCyan]
    let months = ["Sep", "Oct", "Nov"].enumerated().map { index, name in
        BrightConsistencyMonth(name: name, columns: (0 ..< 4).map { column in
            (0 ..< 7).map { row in AnyShapeStyle(colors[(index + column + row) % colors.count]) }
        })
    }
    VStack(spacing: .spacing3x) {
        BrightConsistencyWidgetV5(title: "Logged entries", subtitle: "Past 90 days", months: months, legend: .scale(colors))
        BrightConsistencyWidgetV5(
            title: "Strength & Cardio",
            months: months,
            legend: .key([BrightDotGridV5Key(title: "Cardio", fill: Color.defaultCyan)]),
            visibleColumns: 16,
            onExpand: {}
        )
    }
    .padding(.spacing2x)
    .background(Color.defaultBackground)
}
