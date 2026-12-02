//
//  DataLogsView.swift
//  Widgets
//
//  Created by Dom Montalto on 02/12/2026.
//

import SwiftUI

struct DataLogsView: View {
    private struct DemoType: Identifiable {
        let id = UUID()
        let icon: String
        let title: String
        let count: String
        let last: String
        let size: String
        let source: String
        var locked = false
    }

    private let types = [
        DemoType(icon: ImageNames.activityTileV5, title: "Steps", count: "184,210", last: "9:42 AM", size: "4.1 MB", source: "Apple Watch +2"),
        DemoType(icon: ImageNames.heartTileV5, title: "Heart Rate", count: "96,488", last: "9:41 AM", size: "2.8 MB", source: "Apple Watch"),
        DemoType(icon: ImageNames.heartTileV5, title: "Heart Rate Variability", count: "3,912", last: "7:05 AM", size: "212 KB", source: "Apple Watch"),
        DemoType(icon: ImageNames.sleepTileV5, title: "Sleep", count: "1,204", last: "6:58 AM", size: "640 KB", source: "Oura Ring"),
        DemoType(icon: ImageNames.activityTileV5, title: "Active Energy", count: "72,330", last: "9:40 AM", size: "1.9 MB", source: "Apple Watch +1"),
        DemoType(icon: ImageNames.exerciseTileV5, title: "Workouts", count: "214", last: "Yesterday", size: "1.2 MB", source: "Bright"),
        DemoType(icon: ImageNames.weightTileV5, title: "Weight", count: "96", last: "Mon", size: "18 KB", source: "Withings"),
        DemoType(icon: ImageNames.waterTileV5, title: "Water", count: "1,482", last: "8:15 AM", size: "64 KB", source: "Bright"),
        DemoType(icon: ImageNames.journalTileV5, title: "Journal", count: "312", last: "Yesterday", size: "88 KB", source: "Bright", locked: true),
        DemoType(icon: ImageNames.wellbeingTileV5, title: "Mindfulness", count: "58", last: "Sun", size: "9 KB", source: "Headspace"),
    ]

    var body: some View {
        BrightPageViewV5(title: "Data Logs", horizontalPadding: .spacing0x) {
            LazyVStack(alignment: .leading, spacing: .spacing0x) {
                HStack(spacing: .spacing1x) {
                    Image(systemName: "arrow.clockwise.icloud")
                        .font(.system(size: Constants.syncedSymbolSize))
                        .foregroundStyle(Color.semiLightTextColor)
                    BrightText("Updated: 9:42 AM", size: .body1, color: .semiLightTextColor)
                }
                .padding(.leading, .spacing3x)
                .padding(.bottom, .spacing2x)

                BrightText("370,306 data points · 11.1 MB", size: .body3, color: .semiLightTextColor)
                    .padding(.leading, .spacing3x)
                    .padding(.bottom, .spacing5x)

                DataLogColumns.header(metric: "Points", time: "Last", size: "Size", source: "Source")

                ForEach(types) { type in
                    Button {} label: {
                        DataLogColumns.row(
                            icon: type.icon,
                            title: type.title,
                            locked: type.locked,
                            metric: type.count,
                            time: type.last,
                            size: type.size,
                            source: type.source
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private enum Constants {
        static let syncedSymbolSize: CGFloat = 15
    }
}

// MARK: - Shared layout (the Data Logs columns)

enum DataLogColumns {
    static func header(metric: String, time: String, size: String, source: String) -> some View {
        VStack(spacing: .spacing0x) {
            columns(
                metric: label(metric, systemImage: "number.circle"),
                time: label(time, systemImage: "clock"),
                size: label(size, systemImage: "waveform"),
                source: label(source, systemImage: "applewatch")
            )
            .padding(.bottom, .spacing2x)
        }
        .padding(.leading, .spacing3x)
    }

    static func row(
        icon: String,
        title: String,
        locked: Bool = false,
        metric: String,
        time: String,
        size: String,
        source: String
    ) -> some View {
        VStack(alignment: .leading, spacing: .spacing0x) {
            HStack(spacing: .spacing1x) {
                Image(icon)
                    .resizable()
                    .frame(width: Constants.tileSize, height: Constants.tileSize)
                BrightText(title, size: .body1)
                    .lineLimit(1)
                if locked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: Constants.headerSymbolSize))
                        .foregroundStyle(Color.semiLightTextColor)
                        .accessibilityLabel("Locked with Face ID")
                }
            }
            .padding(.leading, .spacing3x)
            .padding(.top, .spacing3x)
            .padding(.bottom, .spacing105x)

            columns(
                metric: BrightText(metric, size: .body2, color: .semiLightTextColor),
                time: BrightText(time, size: .body2, color: .semiLightTextColor),
                size: BrightText(size, size: .body2, color: .semiLightTextColor),
                source: BrightText(source, size: .body2, color: .semiLightTextColor)
            )
            .lineLimit(1)
            .padding(.trailing, .spacing3x)
            .padding(.bottom, .spacing3x)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(BrightCardModifierV5())
        .padding(.horizontal, .spacing3x)
        .padding(.bottom, .spacing2x)
    }

    private static func label(_ title: String, systemImage: String) -> some View {
        HStack(spacing: .spacing05x) {
            Image(systemName: systemImage)
                .font(.system(size: Constants.headerSymbolSize))
            BrightText(title, size: .body2)
        }
    }

    private static func columns(metric: some View, time: some View, size: some View, source: some View) -> some View {
        HStack(spacing: .spacing0x) {
            metric
                .frame(width: Constants.metricColumnWidth, alignment: .leading)
            time
                .frame(width: Constants.timeColumnWidth, alignment: .leading)
            size
                .frame(width: Constants.sizeColumnWidth, alignment: .leading)
            source
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.leading, .spacing3x)
    }

    private enum Constants {
        static let tileSize: CGFloat = 24
        static let headerSymbolSize: CGFloat = 13
        static let metricColumnWidth: CGFloat = 85
        static let timeColumnWidth: CGFloat = 77
        static let sizeColumnWidth: CGFloat = 76
    }
}

#Preview {
    NavigationStack {
        DataLogsView()
    }
}
