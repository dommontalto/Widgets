//
//  LighthouseModelButton.swift
//  Bright
//
//  Created by Dom Montalto on 04/12/2026.
//

import SwiftUI

struct LighthouseModelButton: View {
    let model: LighthouseModel
    let onOpen: () -> Void

    var body: some View {
        Button {
            BrightHaptic.light.play()
            onOpen()
        } label: {
            Image(model.tierImageName)
                .resizable()
                .scaledToFill()
                .frame(width: Constants.size, height: Constants.size)
                .clipShape(Circle())
                .lighthouseModelSheen(model.tint)
                .modifier(BrightGlassEffectV5(shape: .circle))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Constants.label)
    }

    private enum Constants {
        static let label = "Ask Lighthouse"
        static let size: CGFloat = .spacing9x
    }
}

#Preview {
    LighthouseModelButton(model: .chatGPT) {}
        .padding(.spacing3x)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        .background(Color.defaultBackground)
}
