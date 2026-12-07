//
//  BrightBarV5.swift
//  Bright
//
//  Created by Dom Montalto on 7/12/2026.
//

import SwiftUI

struct BrightBarV5: View {
    enum Style: Equatable {
        case goal(position: Double)
        case split(opacity: Double = .opaque, dividers: Bool)
    }

    struct Zone: Hashable {
        let upperBound: Double
        let color: Color
    }

    let style: Style
    let range: ClosedRange<Double>
    let zones: [Zone]
    var height: CGFloat = .spacing6x
    var cardColor: Color = .defaultCards

    @State private var isRevealed = false

    init(_ style: Style, range: ClosedRange<Double>, zones: [Zone], height: CGFloat = .spacing6x, cardColor: Color = .defaultCards) {
        self.style = style
        self.range = range
        self.zones = zones
        self.height = height
        self.cardColor = cardColor
    }

    init(_ style: Style, shares: [(share: Double, color: Color)], height: CGFloat = .spacing6x, cardColor: Color = .defaultCards) {
        var total = 0.0
        let zones = shares.map { part in
            total += max(part.share, 0)
            return Zone(upperBound: total, color: part.color)
        }
        self.init(style, range: 0 ... max(total, .leastNonzeroMagnitude), zones: zones, height: height, cardColor: cardColor)
    }

    private var position: Double? {
        if case let .goal(position) = style { return position }
        return nil
    }

    private var showsDividers: Bool {
        if case let .split(_, dividers) = style { return dividers }
        return false
    }

    private var span: Double { max(range.upperBound - range.lowerBound, .leastNonzeroMagnitude) }

    private var clamped: Double { min(max(position ?? range.lowerBound, range.lowerBound), range.upperBound) }

    private var activeIndex: Int? {
        guard position != nil else { return nil }
        return zones.firstIndex { clamped <= $0.upperBound } ?? max(zones.count - 1, 0)
    }

    private var overhang: CGFloat { position == nil ? .zero : BrightBarConstants.markerOverhang }

    private var gap: CGFloat {
        showsDividers ? BrightBarConstants.zoneGap * 2 + BrightBarConstants.dividerWidth : BrightBarConstants.zoneGap
    }

    private func fillOpacity(_ index: Int) -> Double {
        switch style {
        case .goal: index == activeIndex ? .opaque : .minimalOpacity
        case let .split(opacity, _): opacity
        }
    }

    private func strokeOpacity(_ index: Int) -> Double {
        switch style {
        case .goal: index == activeIndex ? .zero : .semiLowOpacity
        case let .split(opacity, _): opacity < .opaque ? .semiLowOpacity : .zero
        }
    }

    var body: some View {
        GeometryReader { geometry in
            let widths = zoneWidths(in: geometry.size.width)

            ZStack(alignment: .leading) {
                HStack(spacing: .spacing0x) {
                    ForEach(Array(zones.enumerated()), id: \.offset) { index, zone in
                        if index > 0 {
                            divider
                        }

                        RoundedRectangle(cornerRadius: .barCornerRadius, style: .continuous)
                            .fill(zone.color.opacity(fillOpacity(index)))
                            .overlay {
                                RoundedRectangle(cornerRadius: .barCornerRadius, style: .continuous)
                                    .strokeBorder(zone.color.opacity(strokeOpacity(index)), lineWidth: BrightBarConstants.strokeWidth)
                            }
                            .frame(width: index < widths.count ? widths[index] : .zero)
                    }
                }
                .padding(.vertical, overhang)

                if position != nil {
                    marker
                        .offset(x: (isRevealed ? markerX(widths: widths) : .zero) - BrightBarConstants.markerWidth / 2)
                        .animation(.brightReveal, value: isRevealed)
                        .animation(.brightEaseInOut, value: position)
                }
            }
        }
        .frame(height: height + overhang * 2)
        .brightRevealV5($isRevealed)
    }

    private var divider: some View {
        Capsule()
            .fill(Color.textColor.opacity(showsDividers ? fillOpacity(0) : .zero))
            .frame(width: showsDividers ? BrightBarConstants.dividerWidth : .zero, height: height * BrightBarConstants.dividerShare)
            .padding(.horizontal, showsDividers ? BrightBarConstants.zoneGap : BrightBarConstants.zoneGap / 2)
    }

    private var marker: some View {
        VStack(spacing: .spacing0x) {
            pointer(pointsDown: true)

            Spacer(minLength: .spacing0x)

            Capsule()
                .fill(Color.defaultBlack)
                .frame(width: BrightBarConstants.lineWidth, height: height * BrightBarConstants.lineShare)

            Spacer(minLength: .spacing0x)

            pointer(pointsDown: false)
        }
        .padding(.vertical, BrightBarConstants.pointerInset)
        .frame(width: BrightBarConstants.markerWidth)
    }

    private func pointer(pointsDown: Bool) -> some View {
        BrightBarPointerShape(pointsDown: pointsDown)
            .fill(Color.textColor)
            .background {
                BrightBarPointerShape(pointsDown: pointsDown)
                    .stroke(cardColor, style: StrokeStyle(lineWidth: BrightBarConstants.pointerGap * 2, lineJoin: .round))
            }
            .frame(width: BrightBarConstants.pointerWidth, height: BrightBarConstants.pointerHeight)
    }

    private func zoneWidths(in width: CGFloat) -> [CGFloat] {
        let usable = max(width - gap * CGFloat(max(zones.count - 1, 0)), 0)
        var lower = range.lowerBound
        let raw: [CGFloat] = zones.map { zone in
            let upper = min(max(zone.upperBound, lower), range.upperBound)
            defer { lower = upper }
            return usable * (upper - lower) / span
        }
        guard position == nil else { return raw }
        let minimum = min(height, usable / CGFloat(max(zones.count, 1)))
        let shown: [CGFloat] = raw.map { $0 > 0 ? max($0, minimum) : 0 }
        let extra = shown.reduce(0, +) - usable
        let room: [CGFloat] = raw.map { max($0 - minimum, 0) }
        let totalRoom = room.reduce(0, +)
        guard extra > 0, totalRoom > 0 else { return shown }
        return zip(shown, room).map { shown, room in shown - extra * room / totalRoom }
    }

    private func markerX(widths: [CGFloat]) -> CGFloat {
        guard let activeIndex, activeIndex < widths.count else { return .zero }
        let lower = activeIndex == 0 ? range.lowerBound : zones[activeIndex - 1].upperBound
        let upper = min(zones[activeIndex].upperBound, range.upperBound)
        let share = upper > lower ? (clamped - lower) / (upper - lower) : 0
        let before = widths.prefix(activeIndex).reduce(0, +) + gap * CGFloat(activeIndex)
        return before + widths[activeIndex] * share
    }
}

struct BrightBarPointerShape: Shape {
    let pointsDown: Bool

    func path(in rect: CGRect) -> Path {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + rect.width * x, y: rect.minY + rect.height * (pointsDown ? y : 1 - y))
        }
        var path = Path()
        path.move(to: point(0.62, 0.92))
        path.addCurve(to: point(0.38, 0.92), control1: point(0.567, 1.025), control2: point(0.433, 1.025))
        path.addLine(to: point(0.02, 0.23))
        path.addCurve(to: point(0.14, 0), control1: point(-0.034, 0.128), control2: point(0.033, 0))
        path.addLine(to: point(0.86, 0))
        path.addCurve(to: point(0.98, 0.23), control1: point(0.967, 0), control2: point(1.034, 0.128))
        path.closeSubpath()
        return path
    }
}

private enum BrightBarConstants {
    static let markerOverhang: CGFloat = .spacing2x - .spacing025x
    static let markerWidth: CGFloat = .spacing3x
    static let pointerWidth: CGFloat = .spacing2x - .spacing025x
    static let pointerHeight: CGFloat = .spacing105x
    static let pointerInset: CGFloat = .spacing05x
    static let pointerGap: CGFloat = .spacing05x
    static let lineWidth: CGFloat = .spacing05x + .spacing025x
    static let dividerWidth: CGFloat = .spacing05x
    static let dividerShare: CGFloat = 0.75
    static let lineShare: CGFloat = 0.5
    static let zoneGap: CGFloat = .spacing05x
    static let strokeWidth: CGFloat = 1
}

#Preview {
    VStack(spacing: .spacing5x) {
        BrightBarV5(
            .goal(position: 68),
            range: 0 ... 100,
            zones: [.init(upperBound: 60, color: .defaultYellow), .init(upperBound: 80, color: .defaultCyan), .init(upperBound: 100, color: .defaultGreen)]
        )

        BrightBarV5(.split(dividers: false), shares: [(0.05, .defaultBlue), (0.15, .defaultGreen), (0.2, .defaultYellow), (0.35, .defaultOrange), (0.1, .defaultRed)])

        BrightBarV5(.split(dividers: true), shares: [(1_100, .defaultCyan), (220, .defaultOrange)], height: .spacing4x)

        BrightBarV5(.split(opacity: .veryLowOpacity, dividers: true), shares: [(1_150, .defaultCyan), (250, .defaultOrange)], height: .spacing4x)
    }
    .padding(.spacing3x)
    .frame(maxHeight: .infinity)
    .background(Color.defaultCards)
}
