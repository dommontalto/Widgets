//
//  BrightSoftScrollEdgesV5.swift
//  Bright
//
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI

struct BrightSoftScrollEdges: ViewModifier {
    var hidesTop = false

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .scrollEdgeEffectStyle(.soft, for: .vertical)
                .scrollEdgeEffectHidden(hidesTop, for: .top)
        } else {
            content
        }
    }
}

extension View {
    func brightSoftScrollEdgesV5(hidesTop: Bool = false) -> some View {
        modifier(BrightSoftScrollEdges(hidesTop: hidesTop))
    }
}
