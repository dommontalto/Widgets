//
//  BrightTopRightButtonV5.swift
//  Widgets
//
//  Created by Dom Montalto on 25/11/2026.
//

import SwiftUI

struct BrightTopRightButtonV5: View {
    enum Kind {
        case tick(String)
        case log
        case text(String)

        var title: String {
            switch self {
            case let .tick(title), let .text(title): title
            case .log: "Log"
            }
        }
    }

    let kind: Kind
    var isActive = true
    var onInactiveTap: (() -> Void)?
    let action: () -> Void

    @State private var nudge = 0

    init(_ kind: Kind, isActive: Bool = true, onInactiveTap: (() -> Void)? = nil, action: @escaping () -> Void) {
        self.kind = kind
        self.isActive = isActive
        self.onInactiveTap = onInactiveTap
        self.action = action
    }

    var body: some View {
        if isActive {
            Button(action: action) {
                label
            }
            .buttonStyle(.borderedProminent)
            .tint(.defaultGreen)
            .transition(.opacity.combined(with: .scale).animation(.brightEaseInOut))
        } else {
            Button {
                if let onInactiveTap {
                    onInactiveTap()
                } else {
                    nudge += 1
                }
            } label: {
                label
            }
            .brightWiggleV5(trigger: nudge)
        }
    }

    @ViewBuilder
    private var label: some View {
        switch kind {
        case let .tick(title):
            Label(title, systemImage: "checkmark")
                .labelStyle(.iconOnly)
                .foregroundStyle(isActive ? Color.black : Color.textColor)
        case .log, .text:
            Text(kind.title)
        }
    }
}
