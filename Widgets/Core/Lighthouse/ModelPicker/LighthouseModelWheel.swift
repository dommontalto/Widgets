//
//  LighthouseModelWheel.swift
//  Bright
//
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI

// Hands the pick out only once the dial settles, so a redraw mid-scroll can't feed back into it.
struct LighthouseModelWheel: View {
    let choices: [LighthouseModelChoice]
    @Binding var selection: LighthouseModelChoice
    var slidesIn = true
    var glow: Double = .zero

    static var selectedLogoSize: CGFloat { Constants.logoSize * Constants.selectedScale }
    static var selectedLogoTrailing: CGFloat { Constants.rimTrailing + Constants.rimGap + selectedLogoSize / 2 }

    @State private var scrolled: LighthouseModelChoice?
    @State private var hasAppeared = false
    @State private var topExcess: CGFloat = .zero

    var body: some View {
        GeometryReader { proxy in
            let height = proxy.size.height

            ZStack(alignment: .topLeading) {
                handle(x: proxy.size.width - Constants.rimTrailing, midY: height / 2)

                dial(height: height, centreY: proxy.frame(in: .global).midY)
                    .offset(x: hasAppeared || !slidesIn ? .zero : Constants.enterOffset)
                    .opacity(hasAppeared ? .opaque : .zero)
            }
        }
        .onAppear {
            scrolled = selection
            withAnimation(.brightLiquid) { hasAppeared = true }
        }
        .onChange(of: selection) { _, new in
            if new != scrolled { withAnimation(.brightSpring) { scrolled = new } }
        }
        .brightHapticV5(.light, trigger: scrolled)
    }

    private func dial(height: CGFloat, centreY: CGFloat) -> some View {
        let margin = max(.zero, (height - Constants.rowHeight) / 2)
        return ScrollView(.vertical) {
            VStack(spacing: .spacing0x) {
                ForEach(choices, id: \.self) { choice in
                    row(choice)
                        .frame(height: Constants.rowHeight)
                        .visualEffect { content, proxy in
                            let placement = DialPlacement(proxy: proxy, centreY: centreY, viewportHeight: height)
                            return content
                                .offset(x: placement.offset)
                                .rotationEffect(placement.tilt, anchor: placement.pivot)
                                .scaleEffect(placement.scale, anchor: placement.pivot)
                                .opacity(placement.opacity)
                                .blur(radius: placement.blur)
                        }
                }
            }
            .scrollTargetLayout()
        }
        // The nav bar deepens the top inset past the bottom one; giving that back lets both ends stop at the middle.
        .contentMargins(.top, max(.zero, margin - topExcess), for: .scrollContent)
        .contentMargins(.bottom, margin, for: .scrollContent)
        .onScrollGeometryChange(for: CGFloat.self) { geometry in
            geometry.contentInsets.top - geometry.contentInsets.bottom
        } action: { _, difference in
            topExcess += difference
        }
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: $scrolled, anchor: .center)
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
        .ignoresSafeArea()
        .onScrollPhaseChange { _, phase in
            if phase == .idle { handOut() }
        }
    }

    private func handOut() {
        if let scrolled, scrolled != selection { selection = scrolled }
    }

    private func row(_ choice: LighthouseModelChoice) -> some View {
        let isSelected = choice == scrolled

        return Button {
            withAnimation(.brightSpring) { scrolled = choice }
            selection = choice
        } label: {
            HStack(spacing: .spacing2x) {
                Spacer(minLength: .spacing0x)

                BrightText(title(of: choice), size: .body1, weight: .medium)
                    .lineLimit(1)

                icon(of: choice)
                    .frame(width: Constants.logoSize, height: Constants.logoSize)
                    .clipShape(Circle())
                    .lighthouseModelSheen(tint(of: choice))
                    .modifier(LighthouseModelGlow(color: tint(of: choice), amount: isSelected ? glow : .zero))
                    .opacity(isSelected ? .opaque : .lowOpacity)
            }
            .scaleEffect(isSelected ? Constants.selectedScale : 1, anchor: .trailing)
            .padding(.trailing, Constants.rimTrailing + Constants.rimGap)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(.brightSnappy, value: isSelected)
    }

    private func handle(x: CGFloat, midY: CGFloat) -> some View {
        Capsule()
            .fill(Color.textColor.opacity(.lowOpacity))
            .frame(width: Constants.handleWidth, height: Constants.handleHeight)
            .position(x: x + Constants.handleWidth / 2 - Constants.handleInset, y: midY)
            .opacity(hasAppeared ? .opaque : .zero)
            .scaleEffect(hasAppeared ? 1 : Constants.handleStartScale, anchor: .trailing)
            .allowsHitTesting(false)
    }

    @ViewBuilder
    private func icon(of choice: LighthouseModelChoice) -> some View {
        switch choice {
        case .model(.more):
            LighthouseMoreModelsGlyph(size: Constants.logoSize)
        case let .model(model):
            logo(model.tierImageName)
        case let .ownKey(key):
            if let model = key.model, model.hasArtwork {
                logo(model.tierImageName)
            } else {
                logo(ImageNames.lighthouseApiKeyTierV5)
            }
        case .apiKey:
            logo(ImageNames.lighthouseApiKeyTierV5)
        }
    }

    private func logo(_ name: String) -> some View {
        Image(name)
            .resizable()
            .scaledToFill()
    }

    private func tint(of choice: LighthouseModelChoice) -> Color {
        switch choice {
        case let .model(model): model.tint
        case let .ownKey(key): key.model?.tint ?? .clear
        case .apiKey: .clear
        }
    }

    private func title(of choice: LighthouseModelChoice) -> String {
        switch choice {
        case let .model(model): model.displayName
        case let .ownKey(key): "\(key.label) \(Constants.yourKeySuffix)"
        case .apiKey: LighthouseModelChoice.apiKeyTitle
        }
    }

    private typealias Constants = LighthouseModelWheelConstants
}

struct LighthouseModelGlow: ViewModifier {
    let color: Color
    let amount: Double

    func body(content: Content) -> some View {
        content
            .shadow(color: color.opacity(amount * Constants.strength), radius: Constants.radius * amount)
    }

    private enum Constants {
        static let radius: CGFloat = 16
        static let strength: Double = 0.45
    }
}

// A row's place on the dial from its distance off the middle: along the curve, leant like a spoke, and faded at the ends.
private struct DialPlacement {
    let offset: CGFloat
    let tilt: Angle
    let pivot: UnitPoint
    let scale: CGFloat
    let opacity: Double
    let blur: CGFloat

    // Measured globally: the scroll view's own space starts inside its content margins.
    init(proxy: GeometryProxy, centreY: CGFloat, viewportHeight: CGFloat) {
        let distance = proxy.frame(in: .global).midY - centreY
        let angle = distance / Constants.dialRadius
        let fade = min(abs(distance) / max(viewportHeight / 2, 1), 1)

        offset = Constants.dialRadius * (1 - cos(angle))
        tilt = .radians(-angle * Constants.tiltShare)
        pivot = UnitPoint(x: 1 - Constants.tileCentre / max(proxy.size.width, 1), y: 0.5)
        scale = 1 - fade * Constants.edgeShrink
        opacity = 1 - fade * Constants.edgeFade
        blur = fade * Constants.edgeBlur
    }

    private typealias Constants = LighthouseModelWheelConstants
}

private enum LighthouseModelWheelConstants {
    static let rowHeight: CGFloat = .spacing12x + .spacing1x
    static let logoSize: CGFloat = .spacing6x
    static let selectedScale: CGFloat = 1.5
    static let rimTrailing: CGFloat = .spacing10x
    static let rimGap: CGFloat = .spacing4x
    static let tileCentre: CGFloat = rimTrailing + rimGap + logoSize / 2
    static let dialRadius: CGFloat = 420
    static let tiltShare: Double = 0.5
    static let edgeShrink: CGFloat = 0.15
    static let edgeFade: Double = 0.8
    static let edgeBlur: CGFloat = 2
    static let handleWidth: CGFloat = .spacing6x
    static let handleHeight: CGFloat = .spacing2x
    static let handleInset: CGFloat = .spacing1x
    static let handleStartScale: CGFloat = 0.9
    static let enterOffset: CGFloat = .spacing12x
    static let yourKeySuffix = "· your key"
}

#Preview {
    @Previewable @State var selection = LighthouseModelChoice.model(.claude)
    LighthouseModelWheel(choices: LighthouseModelChoice.allCases, selection: $selection)
        .background(Color.defaultBackground)
}
