//
//  ConnectTilesWidgetV5.swift
//  Widgets
//

import SwiftUI

struct ConnectTilesWidgetV5: View {
    let heading: String
    let subtitle: String
    let tiles: [ConnectTile]
    var cardColor: Color = .defaultCards
    let onTileTapped: (ConnectTile) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing3x) {
            VStack(alignment: .leading, spacing: .spacing05x) {
                BrightText(heading, size: .body1)

                BrightText(subtitle, size: .body3, color: .lightTextColor)
            }
            .lineLimit(1)

            HStack(alignment: .top, spacing: .spacing105x) {
                ForEach(tiles) { tile in
                    tileButton(tile)
                }
            }
        }
        .padding(.spacing3x)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .modifier(BrightCardModifierV5(color: cardColor))
    }

    private func tileButton(_ tile: ConnectTile) -> some View {
        Button {
            onTileTapped(tile)
        } label: {
            VStack(alignment: .leading, spacing: .spacing1x) {
                ConnectTileImage(tile: tile, height: Constants.imageHeight)

                BrightText(tile.name, size: .body3, color: .semiLightTextColor)
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)

                if let value = tile.value {
                    VStack(alignment: .leading, spacing: .spacing0x) {
                        BrightText(value, size: .body1)
                            .monospacedDigit()

                        if let caption = tile.caption {
                            BrightText(caption, size: .body5, color: .lightTextColor)
                                .monospacedDigit()
                        }
                    }
                    .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private enum Constants {
        static let imageHeight: CGFloat = 84
    }
}

struct ConnectTileImage: View {
    let tile: ConnectTile
    var height: CGFloat

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [tile.tint.opacity(.semiLowOpacity), tile.tint.opacity(.finalBossLowOpacity)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Image(systemName: tile.systemImage)
                .font(.standardSFPro(size: .standout3, weight: .regular))
                .foregroundStyle(tile.tint)
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: .squareCornerRadius, style: .continuous))
    }
}

#Preview {
    ConnectTilesWidgetV5(
        heading: "Earliest times",
        subtitle: "When your doctors are next free",
        tiles: ConnectDemo.earliestTiles,
        onTileTapped: { _ in }
    )
    .padding(.spacing3x)
    .frame(maxHeight: .infinity)
    .background(Color.defaultBackground)
}
