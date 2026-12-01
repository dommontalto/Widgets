//
//  NutritionMicrosWidgetV5.swift
//  Widgets
//

import SwiftUI

struct NutritionMicrosWidgetV5: View {
    struct Micro: Identifiable {
        let id: String
        let title: String
        let value: Double
        let target: Double
        let color: Color
        var status: Color?
    }

    let subtitle: String
    let micros: [Micro]
    var onExpand: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing3x) {
            HStack(alignment: .top, spacing: .spacing2x) {
                VStack(alignment: .leading, spacing: .spacing05x) {
                    BrightText("Pinned Micros", size: .body1)

                    BrightText(subtitle, size: .body3, color: .lightTextColor)
                }
                .lineLimit(1)

                if let onExpand {
                    Spacer(minLength: .spacing0x)

                    BrightRoundButton(systemImage: "arrow.up.left.and.arrow.down.right", size: .medium, onTapCallback: onExpand)
                }
            }

            HStack(alignment: .top, spacing: .spacing0x) {
                ForEach(micros) { micro in
                    NutritionTargetRingV5(title: micro.title, value: micro.value, target: micro.target, color: micro.color, status: micro.status)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(.spacing3x)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .modifier(BrightCardModifierV5(color: .defaultCards))
    }
}

#Preview {
    NutritionMicrosWidgetV5(subtitle: "12 AM – Now", micros: [
        .init(id: "vitaminA", title: "Vit A", value: 75, target: 200, color: .defaultPurple, status: .defaultGreen),
        .init(id: "caffeine", title: "Caffeine", value: 75, target: 200, color: .defaultSkyBlue),
    ])
        .padding(.spacing3x)
        .frame(maxHeight: .infinity)
        .background(Color.defaultBackground)
}
