//
//  NutritionStoryExport.swift
//  Widgets
//

import SwiftUI

struct NutritionStoryBackground: View {
    var body: some View {
        GeometryReader { geometry in
            let height = geometry.size.height
            ZStack(alignment: .top) {
                Color.defaultBackground

                BrightHeroGradientV5(style: .nutrition)
                    .visualEffect { content, proxy in
                        content.scaleEffect(y: proxy.size.height > 0 ? max(height / proxy.size.height, 1) : 1, anchor: .top)
                    }
            }
        }
    }
}

struct NutritionStoryExportView: View {
    let card: NutritionStoryCard
    let data: NutritionStoryData

    var body: some View {
        ZStack(alignment: .topLeading) {
            NutritionStoryBackground()

            NutritionStoryCardView(card: card, data: data, reveal: 1)

            if card != .finale {
                HStack(spacing: .spacing1x) {
                    Image(ImageNames.brightLogoSearchingV4)
                        .resizable()
                        .scaledToFit()
                        .frame(width: .spacing3x, height: .spacing3x)

                    BrightText("Bright", size: .body1)
                }
                .padding(.spacing4x)
            }
        }
        .frame(width: NutritionStoryRenderer.size.width, height: NutritionStoryRenderer.size.height)
    }
}

@MainActor
enum NutritionStoryRenderer {
    static let size = CGSize(width: 360, height: 640)
    static let scale: CGFloat = 3

    static func image(card: NutritionStoryCard, data: NutritionStoryData, colorScheme: ColorScheme) -> Image? {
        let renderer = ImageRenderer(
            content: NutritionStoryExportView(card: card, data: data)
                .environment(\.colorScheme, colorScheme)
                .environment(\.brightRevealIsStatic, true)
        )
        renderer.scale = scale
        renderer.isOpaque = true
        renderer.proposedSize = ProposedViewSize(size)
        return renderer.uiImage.map { Image(uiImage: $0) }
    }
}

#Preview {
    NutritionStoryExportView(card: .intake, data: NutritionDemo.story(for: .today))
}
