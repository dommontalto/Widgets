//
//  SleepStageBarV5.swift
//  Widgets
//
//  Created by Dom Montalto on 30/11/2026.
//

import SwiftUI

struct SleepStageBarV5: View {
    let segments: [BrightSleepWidgetV5.Segment]
    var selected: BrightSleepWidgetV5.Segment?

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width

            ForEach(segments) { segment in
                let x = xPosition(of: segment.start, width: width)
                let blockWidth = max(xPosition(of: segment.end, width: width) - x - Constants.stageGap, Constants.minimumStageWidth)

                RoundedRectangle(cornerRadius: .dotCornerRadius)
                    .fill(segment.stage.color)
                    .frame(width: blockWidth, height: geometry.size.height)
                    .offset(x: x)
                    .opacity(selected == nil || selected == segment ? .opaque : .ultraLowOpacity)
            }
        }
        .animation(.brightEaseInOut, value: selected)
    }

    private func xPosition(of date: Date, width: CGFloat) -> CGFloat {
        guard let first = segments.first, let last = segments.last else { return 0 }
        let span = last.end.timeIntervalSince(first.start)
        guard span > 0 else { return 0 }
        return width * date.timeIntervalSince(first.start) / span
    }

    private enum Constants {
        static let stageGap: CGFloat = 1
        static let minimumStageWidth: CGFloat = 1
    }
}
