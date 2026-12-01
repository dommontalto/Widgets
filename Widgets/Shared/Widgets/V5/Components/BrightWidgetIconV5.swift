//
//  BrightWidgetIconV5.swift
//  Widgets
//
//  Created by Dom Montalto on 13/10/2026.
//

import SwiftUI

struct BrightWidgetIconV5<Style: ShapeStyle>: View {
    let systemImage: String
    let style: Style
    var image: String?

    var body: some View {
        Group {
            if let image {
                Image(image)
                    .resizable()
                    .scaledToFit()
            } else {
                Image(systemName: systemImage)
                    .resizable()
                    .scaledToFit()
                    .fontWeight(.regular)
                    .foregroundStyle(style)
            }
        }
        .frame(width: Constants.size, height: Constants.size)
    }

    private enum Constants {
        static var size: CGFloat { 18 }
    }
}
