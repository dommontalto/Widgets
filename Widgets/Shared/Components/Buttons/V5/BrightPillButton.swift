//
//  BrightPillButton.swift
//  Bright
//
//  Created by Zoe Friedman on 8/8/2023.
//  Copyright © 2023 Bryan Jordan. All rights reserved.
//
import SwiftUI

struct BrightPillButton: View {
    let title: String
    let image: String?
    let systemImage: String?
    let color: Color?
    let textColor: Color?
    let size: FontSizes?
    let buttonSize: BrightButtonSizes
    let isClear: Bool
    // Unselected dims the whole capsule and drops the label to 60%. Defaults
    // to true, so a plain button is full strength. `BrightTagV5` and the page
    // pills in `BrightSwipePageViewV5` are this button at `.small`.
    let isSelected: Bool
    // Glass by default. `false` gives the capsule a flat fill instead — the
    // colour a chip takes on a sheet — for a rail of many tags, where each
    // glass capsule is a backdrop pass of its own every frame.
    let isGlass: Bool
    // While selected: the label and icon in this colour over a 30% wash of it.
    let selectedTint: Color?
    // While selected: the fill behind the label, when it differs from `selectedTint`.
    let selectedFill: Color?
    let isSolidGreen: Bool
    let isLoading: Bool
    let onTapCallback: () -> Void

    init(
        _ title: String,
        image: String? = nil,
        systemImage: String? = nil,
        color: Color? = nil,
        textColor: Color? = nil,
        size: FontSizes? = nil,
        buttonSize: BrightButtonSizes = .medium,
        isClear: Bool = false,
        isSelected: Bool = true,
        isGlass: Bool = true,
        selectedTint: Color? = nil,
        selectedFill: Color? = nil,
        isSolidGreen: Bool = true,
        isLoading: Bool = false,
        onTapCallback: @escaping (() -> Void)
    ) {
        self.title = title
        self.image = image
        self.systemImage = systemImage
        self.color = color
        self.textColor = textColor
        self.size = size
        self.buttonSize = buttonSize
        self.isClear = isClear
        self.isSelected = isSelected
        self.isGlass = isGlass
        self.selectedTint = selectedTint
        self.selectedFill = selectedFill
        self.isSolidGreen = isSolidGreen
        self.isLoading = isLoading
        self.onTapCallback = onTapCallback
    }

    private var isIconOnly: Bool {
        title.isEmpty && (systemImage != nil || image != nil)
    }

    private var horizontalPadding: CGFloat {
        switch buttonSize {
        case .large: .spacing3x
        case .medium: .spacing2x
        default: .spacing105x
        }
    }

    // An icon before the title sits closer to the edge at every size.
    private var leadingPadding: CGFloat {
        guard systemImage != nil || image != nil else { return horizontalPadding }
        return buttonSize == .large ? .spacing2x : .spacing105x
    }

    private var showsSolidGreen: Bool {
        isSolidGreen && isSelected && selectedTint == .swipePagePillText
    }

    private var resolvedTextColor: Color {
        if let textColor { return textColor }
        if showsSolidGreen { return .defaultWhite }
        if isSelected, let selectedTint { return selectedTint }
        if color != nil { return .black }
        return isSelected ? .textColor : .lightTextColor
    }

    private var resolvedSize: FontSizes {
        if let size { return size }
        switch buttonSize {
        case .medium, .large: return .heading
        default: return buttonSize.defaultFontSize
        }
    }

    private static func outlineName(of name: String) -> String {
        let outline = name.replacingOccurrences(of: ".fill", with: "")
        return UIImage(systemName: outline) == nil ? name : outline
    }

    var body: some View {
        Button(action: onTapCallback) {
            ZStack {
                if isLoading {
                    BrightSolvingOrbV5(size: buttonSize.rawValue * Constants.orbScale)
                        .transition(.scale.combined(with: .opacity))
                } else {
                    HStack(spacing: .spacing1x) {
                        if let systemImage {
                            Image(systemName: Self.outlineName(of: systemImage))
                                .font(.system(size: Constants.imageSize, weight: .medium))
                                .foregroundStyle(resolvedTextColor)
                        } else if let image {
                            // A template, so the asset takes the label's colour and
                            // dims with it, the way a symbol does.
                            Image(image)
                                .renderingMode(.template)
                                .resizable()
                                .scaledToFit()
                                .frame(width: Constants.imageSize, height: Constants.imageSize)
                                .foregroundStyle(resolvedTextColor)
                        }
                        // An empty title leaves just the icon, so a pill can fold down to it.
                        if !title.isEmpty {
                            BrightText(title, size: resolvedSize, color: resolvedTextColor)
                                .transition(.opacity)
                        }
                    }
                    .fixedSize()
                    .transition(.opacity)
                }
            }
            .padding(.leading, isLoading || isIconOnly ? .spacing0x : leadingPadding)
            .padding(.trailing, isLoading || isIconOnly ? .spacing0x : horizontalPadding)
            .frame(width: isLoading || isIconOnly ? buttonSize.rawValue : nil, height: buttonSize.rawValue)
            .clipShape(Capsule())
        }
        .disabled(isLoading)
        .background(backgroundFill, in: Capsule())
        .modifier(OptionalGlass(isOn: isGlass && !showsSolidGreen, isClear: isClear))
        .animation(Constants.morph, value: isLoading)
    }

    private var backgroundFill: Color {
        if showsSolidGreen { return .defaultGreen }
        if isSelected, let fill = selectedFill ?? selectedTint { return fill.opacity(.veryLowOpacity) }
        return (color ?? flatFill).opacity(.veryHighOpacity)
    }

    // Under glass the capsule is clear and the glass is the fill; without
    // it, the flat chip colour stands in.
    private var flatFill: Color {
        isGlass ? .clear : .defaultSheetModalCards
    }

    private enum Constants {
        static let imageSize: CGFloat = 16
        static let orbScale: CGFloat = 0.6
        static let morph: Animation = .smooth(duration: 0.5)
    }
}

// Glass only when asked, so a flat pill is left exactly as it draws itself.
private struct OptionalGlass: ViewModifier {
    let isOn: Bool
    let isClear: Bool

    func body(content: Content) -> some View {
        if isOn {
            content.modifier(BrightGlassEffectV5(shape: .capsule, isClear: isClear))
        } else {
            content
        }
    }
}
