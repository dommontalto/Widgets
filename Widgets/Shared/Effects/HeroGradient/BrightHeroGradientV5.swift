//
//  BrightHeroGradientV5.swift
//  Bright
//

import SwiftUI

struct BrightHeroGradientV5: View {
    enum Style: CaseIterable {
        case activity
        case dna
        case exercise
        case heart
        case hydration
        case journal
        case lab
        case menstrual
        case nutrition
        case sleep
        case vault
        case weight

        fileprivate var palette: BrightHeroPalette {
            switch self {
            case .activity: .activity
            case .dna: .dna
            case .exercise: .exercise
            case .heart: .heart
            case .hydration: .hydration
            case .journal: .journal
            case .lab: .lab
            case .menstrual: .menstrual
            case .nutrition: .nutrition
            case .sleep: .sleep
            case .vault: .vault
            case .weight: .weight
            }
        }
    }

    static let height: CGFloat = 640

    var style: Style = .activity

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let palette = style.palette
        TimelineView(.animation(minimumInterval: Constants.frameInterval, paused: reduceMotion)) { context in
            MeshGradient(
                width: Constants.columns,
                height: palette.rows.count,
                points: points(for: palette, at: reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate),
                colors: palette.rows.flatMap { Self.widen($0.colors) },
                smoothsColors: true
            )
        }
        .mask {
            LinearGradient(
                stops: [
                    .init(color: .black, location: 0),
                    .init(color: .black, location: palette.fadeStart),
                    .init(color: palette.fadeStart < 1 ? .clear : .black, location: 1),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .frame(maxWidth: .infinity)
        .frame(height: Self.height, alignment: .top)
        .clipped()
        .allowsHitTesting(false)
    }

    private func points(for palette: BrightHeroPalette, at time: TimeInterval) -> [SIMD2<Float>] {
        palette.rows.enumerated().flatMap { index, row -> [SIMD2<Float>] in
            let isEdge = index == 0 || index == palette.rows.count - 1
            let phase = time * Constants.speed + Double(index) * Constants.rowPhase
            let lift = isEdge ? 0 : sin(phase) * Constants.lift
            return (0 ..< Constants.columns).map { column in
                let x = Double(column) / Double(Constants.columns - 1)
                guard !isEdge else { return SIMD2(Float(x), row.y) }
                let crest = x * Constants.waves * 2 * .pi - time * Constants.waveSpeed + Double(index) * Constants.rowPhase
                let wave = sin(crest) * Constants.amplitude
                let isSide = column == 0 || column == Constants.columns - 1
                let sway = isSide ? 0 : cos(crest) * Constants.sway
                return SIMD2(Float(x + sway), row.y + Float(lift + wave))
            }
        }
    }

    private static func widen(_ colors: [Color]) -> [Color] {
        guard let first = colors.first, let last = colors.last else { return [] }
        let middle = colors.count > 2 ? colors[1] : first.mix(with: last, by: 0.5)
        return [first, first.mix(with: middle, by: 0.5), middle, middle.mix(with: last, by: 0.5), last]
    }

    private enum Constants {
        static let columns = 5
        static let frameInterval = 1.0 / 30
        static let speed = 0.4
        static let rowPhase = 0.9
        static let lift = 0.03
        static let waves = 0.9
        static let waveSpeed = 1.1
        static let amplitude = 0.06
        static let sway = 0.08
    }
}

private struct BrightHeroPalette {
    struct Row {
        let y: Float
        let colors: [Color]
    }

    typealias Palette = BrightHeroPalette

    let rows: [Row]
    var fadeStart = 1.0

    private static func tone(_ red: Double, _ green: Double, _ blue: Double, _ opacity: Double = 1) -> Color {
        Color(red: red, green: green, blue: blue, opacity: opacity)
    }

    private static func dusk(_ red: Double, _ green: Double, _ blue: Double) -> Color {
        Color(red: red, green: green, blue: blue)
    }

    static let activity = Palette(rows: [
        Row(y: 0, colors: [tone(0.99, 0.66, 0.96, 0.31), tone(1.00, 0.30, 0.19, 0.27), tone(0.78, 0.63, 1.00, 0.35)]),
        Row(y: 0.12, colors: [tone(1.00, 0.56, 0.67, 0.46), tone(1.00, 0.36, 0.16, 0.49), tone(1.00, 0.62, 0.82, 0.44)]),
        Row(y: 0.3, colors: [tone(1.00, 0.61, 0.70, 0.62), tone(1.00, 0.61, 0.34, 0.87), tone(1.00, 0.63, 0.75, 0.62)]),
        Row(y: 0.5, colors: [tone(0.97, 0.67, 1.00, 0.45), tone(1.00, 0.62, 0.58, 0.78), tone(0.95, 0.66, 1.00, 0.46)]),
        Row(y: 0.72, colors: [tone(0.45, 0.52, 1.00, 0.32), tone(0.87, 0.62, 1.00, 0.36), tone(0.46, 0.52, 1.00, 0.33)]),
        Row(y: 1.0, colors: [tone(0.45, 0.52, 1.00, 0), tone(0.87, 0.62, 1.00, 0), tone(0.46, 0.52, 1.00, 0)]),
    ])

    static let dna = Palette(rows: [
        Row(y: 0, colors: [tone(0.33, 0.47, 1.00, 0.31), tone(0.78, 0.36, 0.92, 0.27), tone(0.45, 0.72, 1.00, 0.35)]),
        Row(y: 0.12, colors: [tone(0.40, 0.54, 1.00, 0.46), tone(0.88, 0.42, 0.90, 0.49), tone(0.52, 0.76, 1.00, 0.44)]),
        Row(y: 0.3, colors: [tone(0.52, 0.62, 1.00, 0.62), tone(0.98, 0.55, 0.88, 0.87), tone(0.62, 0.82, 1.00, 0.62)]),
        Row(y: 0.5, colors: [tone(0.38, 0.50, 1.00, 0.45), tone(0.92, 0.58, 0.95, 0.78), tone(0.44, 0.68, 1.00, 0.46)]),
        Row(y: 0.72, colors: [tone(0.30, 0.42, 1.00, 0.32), tone(0.70, 0.42, 0.98, 0.36), tone(0.34, 0.58, 1.00, 0.33)]),
        Row(y: 1.0, colors: [tone(0.30, 0.42, 1.00, 0), tone(0.70, 0.42, 0.98, 0), tone(0.34, 0.58, 1.00, 0)]),
    ])

    static let exercise = Palette(rows: [
        Row(y: 0, colors: [tone(0.52, 0.51, 1.00, 0.31), tone(0.47, 0.32, 1.00, 0.27), tone(0.52, 0.51, 1.00, 0.35)]),
        Row(y: 0.12, colors: [tone(0.67, 0.50, 1.00, 0.46), tone(0.49, 0.38, 1.00, 0.49), tone(0.66, 0.50, 1.00, 0.44)]),
        Row(y: 0.3, colors: [tone(0.77, 0.56, 1.00, 0.62), tone(0.68, 0.61, 1.00, 0.87), tone(0.77, 0.56, 1.00, 0.62)]),
        Row(y: 0.5, colors: [tone(0.46, 0.51, 1.00, 0.45), tone(0.74, 0.63, 1.00, 0.78), tone(0.46, 0.51, 1.00, 0.46)]),
        Row(y: 0.72, colors: [tone(0.30, 0.50, 1.00, 0.32), tone(0.55, 0.52, 1.00, 0.36), tone(0.30, 0.50, 1.00, 0.33)]),
        Row(y: 1.0, colors: [tone(0.30, 0.50, 1.00, 0), tone(0.55, 0.52, 1.00, 0), tone(0.30, 0.50, 1.00, 0)]),
    ])

    static let heart = Palette(rows: [
        Row(y: 0, colors: [tone(0.91, 0.29, 0.35, 0.31), tone(1.00, 0.19, 0.25, 0.27), tone(0.91, 0.29, 0.34, 0.35)]),
        Row(y: 0.12, colors: [tone(0.97, 0.34, 0.38, 0.46), tone(1.00, 0.25, 0.29, 0.49), tone(0.97, 0.34, 0.38, 0.44)]),
        Row(y: 0.3, colors: [tone(0.99, 0.43, 0.46, 0.62), tone(1.00, 0.50, 0.51, 0.87), tone(0.99, 0.44, 0.46, 0.62)]),
        Row(y: 0.5, colors: [tone(0.89, 0.27, 0.33, 0.45), tone(0.99, 0.51, 0.52, 0.78), tone(0.89, 0.27, 0.33, 0.46)]),
        Row(y: 0.72, colors: [tone(0.84, 0.20, 0.28, 0.32), tone(0.92, 0.30, 0.35, 0.36), tone(0.85, 0.20, 0.28, 0.33)]),
        Row(y: 1.0, colors: [tone(0.84, 0.20, 0.28, 0), tone(0.92, 0.30, 0.35, 0), tone(0.85, 0.20, 0.28, 0)]),
    ])

    static let hydration = Palette(rows: [
        Row(y: 0, colors: [tone(0.35, 0.61, 1.00, 0.31), tone(0.16, 0.73, 0.91, 0.27), tone(0.35, 0.61, 1.00, 0.35)]),
        Row(y: 0.12, colors: [tone(0.38, 0.73, 0.98, 0.46), tone(0.23, 0.81, 0.94, 0.49), tone(0.37, 0.73, 0.98, 0.44)]),
        Row(y: 0.3, colors: [tone(0.47, 0.79, 0.99, 0.62), tone(0.55, 0.93, 0.99, 0.87), tone(0.47, 0.80, 0.99, 0.62)]),
        Row(y: 0.5, colors: [tone(0.34, 0.57, 1.00, 0.45), tone(0.57, 0.89, 1.00, 0.78), tone(0.35, 0.58, 1.00, 0.46)]),
        Row(y: 0.72, colors: [tone(0.30, 0.50, 1.00, 0.32), tone(0.37, 0.61, 1.00, 0.36), tone(0.30, 0.50, 1.00, 0.33)]),
        Row(y: 1.0, colors: [tone(0.30, 0.50, 1.00, 0), tone(0.37, 0.61, 1.00, 0), tone(0.30, 0.50, 1.00, 0)]),
    ])

    static let journal = Palette(rows: [
        Row(y: 0, colors: [tone(0.51, 0.81, 0.81, 0.31), tone(0.42, 0.81, 0.80, 0.27), tone(0.51, 0.81, 0.82, 0.35)]),
        Row(y: 0.12, colors: [tone(0.55, 0.89, 0.83, 0.46), tone(0.47, 0.87, 0.85, 0.49), tone(0.55, 0.89, 0.84, 0.44)]),
        Row(y: 0.3, colors: [tone(0.60, 0.90, 0.76, 0.62), tone(0.65, 0.92, 0.89, 0.87), tone(0.60, 0.90, 0.76, 0.62)]),
        Row(y: 0.5, colors: [tone(0.47, 0.74, 0.76, 0.45), tone(0.66, 0.91, 0.85, 0.78), tone(0.48, 0.74, 0.76, 0.46)]),
        Row(y: 0.72, colors: [tone(0.35, 0.58, 0.61, 0.32), tone(0.52, 0.82, 0.83, 0.36), tone(0.35, 0.57, 0.61, 0.33)]),
        Row(y: 1.0, colors: [tone(0.35, 0.58, 0.61, 0), tone(0.52, 0.82, 0.83, 0), tone(0.35, 0.57, 0.61, 0)]),
    ])

    static let lab = Palette(rows: [
        Row(y: 0, colors: [tone(0.61, 0.45, 0.96, 0.31), tone(0.61, 0.31, 0.98, 0.27), tone(0.62, 0.46, 0.95, 0.35)]),
        Row(y: 0.12, colors: [tone(0.80, 0.49, 0.94, 0.46), tone(0.64, 0.39, 1.00, 0.49), tone(0.80, 0.49, 0.94, 0.44)]),
        Row(y: 0.3, colors: [tone(0.91, 0.58, 0.93, 0.62), tone(0.79, 0.66, 1.00, 0.87), tone(0.91, 0.58, 0.93, 0.62)]),
        Row(y: 0.5, colors: [tone(0.54, 0.44, 0.97, 0.45), tone(0.85, 0.67, 0.97, 0.78), tone(0.55, 0.45, 0.97, 0.46)]),
        Row(y: 0.72, colors: [tone(0.35, 0.40, 1.00, 0.32), tone(0.65, 0.46, 0.95, 0.36), tone(0.35, 0.40, 1.00, 0.33)]),
        Row(y: 1.0, colors: [tone(0.35, 0.40, 1.00, 0), tone(0.65, 0.46, 0.95, 0), tone(0.35, 0.40, 1.00, 0)]),
    ])

    static let menstrual = Palette(rows: [
        Row(y: 0, colors: [tone(0.83, 0.50, 0.86, 0.31), tone(0.92, 0.32, 0.42, 0.27), tone(0.83, 0.50, 0.86, 0.35)]),
        Row(y: 0.12, colors: [tone(0.94, 0.54, 0.75, 0.46), tone(0.97, 0.41, 0.48, 0.49), tone(0.94, 0.53, 0.75, 0.44)]),
        Row(y: 0.3, colors: [tone(0.99, 0.61, 0.76, 0.62), tone(1.00, 0.65, 0.66, 0.87), tone(0.99, 0.61, 0.76, 0.62)]),
        Row(y: 0.5, colors: [tone(0.79, 0.49, 0.90, 0.45), tone(0.99, 0.67, 0.73, 0.78), tone(0.79, 0.49, 0.90, 0.46)]),
        Row(y: 0.72, colors: [tone(0.70, 0.45, 0.95, 0.32), tone(0.83, 0.52, 0.88, 0.36), tone(0.70, 0.45, 0.95, 0.33)]),
        Row(y: 1.0, colors: [tone(0.70, 0.45, 0.95, 0), tone(0.83, 0.52, 0.88, 0), tone(0.70, 0.45, 0.95, 0)]),
    ])

    static let nutrition = Palette(rows: [
        Row(y: 0, colors: [tone(0.37, 0.82, 0.75, 0.31), tone(0.26, 0.79, 0.36, 0.27), tone(0.37, 0.82, 0.75, 0.35)]),
        Row(y: 0.12, colors: [tone(0.45, 0.92, 0.67, 0.46), tone(0.33, 0.86, 0.39, 0.49), tone(0.45, 0.92, 0.67, 0.44)]),
        Row(y: 0.3, colors: [tone(0.56, 0.98, 0.68, 0.62), tone(0.63, 0.98, 0.52, 0.87), tone(0.56, 0.98, 0.67, 0.62)]),
        Row(y: 0.5, colors: [tone(0.34, 0.79, 0.78, 0.45), tone(0.65, 0.99, 0.60, 0.78), tone(0.34, 0.79, 0.78, 0.46)]),
        Row(y: 0.72, colors: [tone(0.25, 0.70, 0.80, 0.32), tone(0.39, 0.83, 0.77, 0.36), tone(0.25, 0.70, 0.80, 0.33)]),
        Row(y: 1.0, colors: [tone(0.25, 0.70, 0.80, 0), tone(0.39, 0.83, 0.77, 0), tone(0.25, 0.70, 0.80, 0)]),
    ])

    static let vault = Palette(rows: [
        Row(y: 0, colors: [tone(0.28, 0.82, 0.52, 0.31), tone(0.22, 0.78, 0.70, 0.27), tone(0.24, 0.72, 0.92, 0.35)]),
        Row(y: 0.12, colors: [tone(0.34, 0.88, 0.58, 0.46), tone(0.28, 0.84, 0.76, 0.49), tone(0.30, 0.78, 0.96, 0.44)]),
        Row(y: 0.3, colors: [tone(0.45, 0.94, 0.62, 0.62), tone(0.50, 0.95, 0.85, 0.87), tone(0.42, 0.86, 0.98, 0.62)]),
        Row(y: 0.5, colors: [tone(0.30, 0.80, 0.60, 0.45), tone(0.52, 0.92, 0.88, 0.78), tone(0.30, 0.70, 0.95, 0.46)]),
        Row(y: 0.72, colors: [tone(0.22, 0.68, 0.62, 0.32), tone(0.32, 0.78, 0.84, 0.36), tone(0.24, 0.60, 0.92, 0.33)]),
        Row(y: 1.0, colors: [tone(0.22, 0.68, 0.62, 0), tone(0.32, 0.78, 0.84, 0), tone(0.24, 0.60, 0.92, 0)]),
    ])

    static let weight = Palette(rows: [
        Row(y: 0, colors: [tone(0.71, 0.45, 0.92, 0.31), tone(0.79, 0.26, 0.94, 0.27), tone(0.71, 0.45, 0.92, 0.35)]),
        Row(y: 0.12, colors: [tone(0.87, 0.47, 0.88, 0.46), tone(0.83, 0.32, 0.98, 0.49), tone(0.87, 0.47, 0.88, 0.44)]),
        Row(y: 0.3, colors: [tone(0.97, 0.54, 0.86, 0.62), tone(0.97, 0.55, 1.00, 0.87), tone(0.97, 0.54, 0.87, 0.62)]),
        Row(y: 0.5, colors: [tone(0.65, 0.44, 0.94, 0.45), tone(0.99, 0.58, 0.95, 0.78), tone(0.65, 0.44, 0.94, 0.46)]),
        Row(y: 0.72, colors: [tone(0.50, 0.40, 1.00, 0.32), tone(0.73, 0.46, 0.90, 0.36), tone(0.50, 0.40, 1.00, 0.33)]),
        Row(y: 1.0, colors: [tone(0.50, 0.40, 1.00, 0), tone(0.73, 0.46, 0.90, 0), tone(0.50, 0.40, 1.00, 0)]),
    ])

    static let sleep = Palette(
        rows: [
            Row(y: 0, colors: [dusk(0.18, 0.21, 0.32), dusk(0.19, 0.22, 0.34), dusk(0.18, 0.21, 0.32)]),
            Row(y: 0.26, colors: [dusk(0.27, 0.34, 0.55), dusk(0.29, 0.36, 0.56), dusk(0.26, 0.33, 0.53)]),
            Row(y: 0.46, colors: [dusk(0.55, 0.50, 0.66), dusk(0.62, 0.53, 0.66), dusk(0.51, 0.48, 0.66)]),
            Row(y: 0.6, colors: [dusk(0.96, 0.73, 0.45), dusk(0.89, 0.56, 0.47), dusk(0.73, 0.50, 0.53)]),
            Row(y: 0.76, colors: [dusk(0.51, 0.39, 0.42), dusk(0.48, 0.36, 0.42), dusk(0.41, 0.34, 0.41)]),
            Row(y: 1, colors: [dusk(0.23, 0.20, 0.23), dusk(0.22, 0.20, 0.23), dusk(0.21, 0.19, 0.23)]),
        ],
        fadeStart: 0.62
    )
}

extension View {
    func brightHeroGradientV5(_ style: BrightHeroGradientV5.Style) -> some View {
        background(alignment: .top) {
            ZStack(alignment: .top) {
                Color.defaultBackground

                BrightHeroGradientV5(style: style)
            }
            .ignoresSafeArea()
        }
    }
}

#Preview {
    ScrollView(.horizontal) {
        HStack(spacing: .spacing0x) {
            ForEach(BrightHeroGradientV5.Style.allCases, id: \.self) { style in
                Color.clear
                    .containerRelativeFrame(.horizontal)
                    .brightHeroGradientV5(style)
            }
        }
    }
    .scrollTargetBehavior(.paging)
    .ignoresSafeArea()
}
