//
//  SleepTimelineV5.swift
//  Widgets
//
//  Created by Dom Montalto on 03/12/2026.
//

import SwiftUI

struct SleepTimelineV5: View {
    let start: Date
    let end: Date
    var showsTimes = true

    var body: some View {
        VStack(spacing: .spacing1x) {
            HStack(spacing: .spacing0x) {
                ForEach(0 ..< Constants.ticks, id: \.self) { index in
                    let isEnd = index == 0 || index == Constants.ticks - 1
                    Capsule()
                        .fill(Color.lightTextColor)
                        .frame(width: isEnd ? Constants.endTickWidth : Constants.dotSize, height: isEnd ? Constants.endTickHeight : Constants.dotSize)

                    if index < Constants.ticks - 1 {
                        Spacer(minLength: .spacing0x)
                    }
                }
            }
            .frame(height: Constants.endTickHeight)

            if showsTimes {
                HStack(spacing: .spacing0x) {
                    BrightText(start.formatted(.brightTime), size: .body5, color: .lightTextColor)

                    Spacer(minLength: .spacing0x)

                    BrightText(end.formatted(.brightTime), size: .body5, color: .lightTextColor)
                }
                .monospacedDigit()
                .lineLimit(1)
            }
        }
    }

    private enum Constants {
        static let ticks = 10
        static let dotSize: CGFloat = .spacing05x
        static let endTickWidth: CGFloat = .spacing05x + .spacing025x
        static let endTickHeight: CGFloat = .spacing105x
    }
}
