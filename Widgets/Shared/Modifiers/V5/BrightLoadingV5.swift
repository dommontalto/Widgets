//
//  BrightLoadingV5.swift
//  Bright
//

import SwiftUI

private struct BrightLoadingV5: ViewModifier {
    let isLoading: Bool

    func body(content: Content) -> some View {
        content
            .redacted(reason: isLoading ? .placeholder : [])
            .allowsHitTesting(!isLoading)
            .animation(.brightEaseInOut, value: isLoading)
    }
}

extension View {
    func brightLoadingV5(_ isLoading: Bool) -> some View {
        modifier(BrightLoadingV5(isLoading: isLoading))
    }
}

#Preview {
    VStack(alignment: .leading, spacing: .spacing2x) {
        BrightText("Heart Health Panel", size: .subheading)
        BrightText("An epigenetic read of biological age", size: .body1, color: .lightTextColor)
    }
    .padding(.spacing3x)
    .brightLoadingV5(true)
}
