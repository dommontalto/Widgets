//
//  BrightWidgetTitleV5.swift
//  Bright
//
//  Created by Dom Montalto on 23/9/2026.
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI

// A small icon-and-title label over a widget, with the widget underneath.
struct BrightWidgetTitleV5<Content: View, Accessory: View>: View {
    enum Icon {
        case asset(String)
        case symbol(String, tint: Color = .textColor)
    }

    let icon: Icon
    let title: String
    let onTap: (() -> Void)?
    let accessory: Accessory
    let content: Content

    @Environment(\.brightPinnedTop) private var pinnedTop
    @State private var headerHeight: CGFloat = 0
    @State private var pin = Pin()

    init(
        icon: Icon,
        title: String,
        onTap: (() -> Void)? = nil,
        @ViewBuilder accessory: () -> Accessory,
        @ViewBuilder content: () -> Content
    ) {
        self.icon = icon
        self.title = title
        self.onTap = onTap
        self.accessory = accessory()
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing105x) {
            HStack(spacing: .spacing2x) {
                if let onTap {
                    Button(action: onTap) { header }
                        .buttonStyle(.plain)
                } else {
                    header
                }

                if Accessory.self != EmptyView.self {
                    Spacer(minLength: .spacing0x)

                    accessory
                        .padding(.trailing, .spacing3x)
                        .offset(y: pin.offset)
                        .opacity(pin.isPinned ? .zero : .opaque)
                }
            }
            .padding(.leading, .spacing2x)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { headerHeight = $0 }
            .zIndex(1)

            content
        }
        .onGeometryChange(for: Pin.self) { [pinnedTop, headerHeight] proxy in
            guard Accessory.self != EmptyView.self, let pinnedTop else { return Pin() }
            let frame = proxy.frame(in: .global)
            let travel = max(0, frame.height - headerHeight)
            let offset = min(max(0, pinnedTop - frame.minY), travel)
            let isOnScreen = frame.minX >= 0 && frame.minX < .spacing5x
            return Pin(offset: offset, isPinned: isOnScreen && offset > 0 && offset < travel, trailingX: frame.maxX - .spacing3x)
        } action: { newPin in
            if pin != newPin { pin = newPin }
        }
        .preference(key: BrightPinnedAccessoryKey.self, value: pin.isPinned ? BrightPinnedAccessoryV5(view: AnyView(accessory), trailingX: pin.trailingX) : nil)
    }

    private var header: some View {
        HStack(spacing: .spacing1x) {
            iconView
                .frame(width: Constants.iconSize, height: Constants.iconSize)

            BrightText(title, size: .body1)

            if onTap != nil {
                Image(systemName: "chevron.forward")
                    .font(.standardSFPro(size: .body1, weight: .semibold))
                    .foregroundStyle(Color.lightTextColor)
            }
        }
        .contentShape(Rectangle())
    }

    @ViewBuilder private var iconView: some View {
        switch icon {
        case let .asset(name):
            Image(name)
                .resizable()
                .scaledToFit()
                .foregroundStyle(Color.textColor)
        case let .symbol(name, tint):
            Image(systemName: name)
                .font(.standardSFPro(size: .subheading2, weight: .regular))
                .foregroundStyle(tint)
        }
    }
}

extension BrightWidgetTitleV5 where Accessory == EmptyView {
    init(
        icon: Icon,
        title: String,
        onTap: (() -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.init(icon: icon, title: title, onTap: onTap, accessory: { EmptyView() }, content: content)
    }
}

nonisolated private struct Pin: Equatable {
    var offset: CGFloat = 0
    var isPinned = false
    var trailingX: CGFloat = 0
}

// Outside the struct: a generic type cannot hold static stored properties.
private enum Constants {
    static let iconSize: CGFloat = 24
}

#Preview {
    BrightWidgetTitleV5(icon: .symbol("trophy.fill"), title: "Personal Records") {
        RoundedRectangle(cornerRadius: .cardCornerRadius)
            .fill(Color.defaultCards)
            .frame(height: .spacing12x)
    }
    .padding(.spacing3x)
    .frame(maxHeight: .infinity, alignment: .top)
    .background(Color.defaultBackground.ignoresSafeArea())
}
