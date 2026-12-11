//
//  BrightTextMenuV5.swift
//  Widgets
//

import SwiftUI

struct BrightTextMenuV5: View {
    let value: String
    var systemImage: String?

    init(_ value: String, systemImage: String? = nil) {
        self.value = value
        self.systemImage = systemImage
    }

    var body: some View {
        HStack(spacing: .spacing1x) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.standardSFPro(size: .body1, weight: .regular))
                    .foregroundStyle(Color.textColor)
                    .contentTransition(.symbolEffect(.replace))
            }
            BrightText(value, size: .body1)
                .lineLimit(1)
                .contentTransition(.numericText())
            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: Constants.chevronSize, weight: .semibold))
                .foregroundStyle(Color.semiLightTextColor)
        }
        .animation(.brightBouncy, value: value)
        .contentShape(Rectangle())
    }

    private enum Constants {
        static let chevronSize: CGFloat = 12
    }
}

#Preview {
    BrightRowGroupV5 {
        BrightRowV5("Appearance", trailing: {
            Menu {
                Button("Light") {}
                Button("Dark") {}
            } label: {
                BrightTextMenuV5("System")
            }
        })
    }
    .padding(.spacing3x)
}
