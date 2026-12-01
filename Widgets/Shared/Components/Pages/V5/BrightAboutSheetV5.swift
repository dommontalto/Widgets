//
//  BrightAboutSheetV5.swift
//  Widgets
//
//  Created by Dom Montalto on 30/11/2026.
//

import SwiftUI

struct BrightAboutItemV5 {
    let symbol: String
    let title: String
    let body: String
}

struct BrightAboutSectionV5: Identifiable {
    let title: String
    let systemImage: String
    let tint: Color
    let items: [BrightAboutItemV5]

    var id: String { title }
}

struct BrightAboutSheetV5: View {
    let title: String
    let systemImage: String
    let tint: Color
    let summary: String
    let sections: [BrightAboutSectionV5]
    let file: String?

    init(title: String, systemImage: String, tint: Color, summary: String, sections: [BrightAboutSectionV5], file: String? = #file) {
        self.title = title
        self.systemImage = systemImage
        self.tint = tint
        self.summary = summary
        self.sections = sections
        self.file = file
    }

    var body: some View {
        BrightPageSheetViewV5(title: title, horizontalPadding: .spacing0x, file: file) {
            ScrollView {
                page
                    .padding(.horizontal, .spacing3x)
            }
        }
    }

    private var page: some View {
        VStack(alignment: .leading, spacing: .spacing5x) {
            hero

            ForEach(sections) { section in
                VStack(alignment: .leading, spacing: .spacing105x) {
                    HStack(spacing: .spacing1x) {
                        Image(systemName: section.systemImage)
                            .font(.standardSFPro(size: .subheading2, weight: .regular))
                            .foregroundStyle(section.tint)
                            .frame(width: .spacing4x, height: .spacing4x)

                        BrightText(section.title, size: .body1)
                    }
                    .padding(.leading, .spacing2x)

                    VStack(alignment: .leading, spacing: .spacing3x) {
                        ForEach(Array(section.items.enumerated()), id: \.offset) { index, item in
                            if index > 0 {
                                BrightDividerV5()
                                    .padding(.leading, Constants.badge + .spacing2x)
                            }

                            row(item, tint: section.tint)
                        }
                    }
                    .padding(.spacing3x)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .modifier(BrightCardModifierV5(color: .defaultSheetModalCards))
                }
            }
        }
        .padding(.bottom, .viewPaddingBottom)
    }

    private var hero: some View {
        VStack(spacing: .spacing2x) {
            Image(systemName: systemImage)
                .font(.standardSFPro(size: .standout1, weight: .regular))
                .foregroundStyle(tint)
                .frame(width: Constants.heroBadge, height: Constants.heroBadge)
                .background(tint.opacity(.ultraLowOpacity), in: Circle())

            BrightText(summary, size: .body1, color: .semiLightTextColor)
                .lineSpacing(.lineSpacingMedium)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, .spacing3x)
    }

    private func row(_ item: BrightAboutItemV5, tint: Color) -> some View {
        HStack(alignment: .top, spacing: .spacing2x) {
            Image(systemName: item.symbol)
                .font(.standardSFPro(size: .body1, weight: .regular))
                .foregroundStyle(tint)
                .frame(width: Constants.badge, height: Constants.badge)
                .background(tint.opacity(.ultraLowOpacity), in: Circle())

            VStack(alignment: .leading, spacing: .spacing1x) {
                BrightText(item.title, size: .body1, weight: .medium)

                BrightText(item.body, size: .body2, color: .lightTextColor)
                    .lineSpacing(.lineSpacingMedium)
            }
        }
    }

    private enum Constants {
        static let badge: CGFloat = .spacing6x
        static let heroBadge: CGFloat = .spacing12x
    }
}

#Preview {
    Color.defaultBackground
        .sheet(isPresented: .constant(true)) {
            BrightAboutSheetV5(
                title: "About",
                systemImage: "flame.fill",
                tint: .defaultOrange,
                summary: "A short line about what this screen is for.",
                sections: [
                    BrightAboutSectionV5(title: "Overview", systemImage: "info.circle", tint: .defaultCyan, items: [
                        BrightAboutItemV5(symbol: "flame", title: "What it does", body: "A short explanation of the screen."),
                        BrightAboutItemV5(symbol: "applewatch", title: "Where the numbers come from", body: "The sources behind the data."),
                    ]),
                ]
            )
        }
}
