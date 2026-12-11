//
//  BrightTextButtonV5.swift
//  Bright
//
//  Created by Dom Montalto on 9/12/2026.
//

import SwiftUI

struct BrightTextButtonV5: View {
    let title: String
    var systemImage: String?
    var color: Color = .textColor
    var isLoading = false
    let action: () -> Void

    init(_ title: String, systemImage: String? = nil, color: Color = .textColor, isLoading: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.color = color
        self.isLoading = isLoading
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: .spacing1x) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: FontSizes.body1.rawValue))
                        .foregroundStyle(color)
                }
                BrightText(title, size: .body1, color: color)
            }
            .frame(minHeight: BrightButtonSizes.large.rawValue)
            .padding(.horizontal, .spacing2x)
            .contentShape(Rectangle())
            .opacity(isLoading ? .semiLowOpacity : 1)
        }
        .buttonStyle(.plain)
        .tint(color)
        .disabled(isLoading)
    }
}

#Preview {
    VStack {
        BrightTextButtonV5("Delete Log", systemImage: "trash", color: .defaultRed) {}
        BrightTextButtonV5("Reset Widget Layout", systemImage: "arrow.counterclockwise") {}
    }
}
