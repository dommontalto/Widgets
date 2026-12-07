//
//  ExploreComingSoonView.swift
//  Widgets
//

import SwiftUI

struct ExploreComingSoonView: View {
    var body: some View {
        VStack(spacing: .spacing0x) {
            Spacer()

            VStack(spacing: .spacing2x) {
                Image(systemName: "map.fill")
                    .font(.system(size: FontSizes.enormous.rawValue, weight: .medium))
                    .foregroundStyle(Color.textColor)
                    .accessibilityHidden(true)

                BrightText("Explore", size: .huge205, weight: .medium)

                BrightText("Agents, clinics and offers picked for your health are on their way", size: .body1, color: .lightTextColor)
                    .multilineTextAlignment(.center)
            }

            Spacer()

            HStack(spacing: .spacing1x) {
                Image(systemName: "clock")
                    .font(.system(size: FontSizes.body1.rawValue, weight: .medium))
                BrightText("Coming Soon", size: .body1, color: .defaultCyan, weight: .medium)
            }
            .foregroundStyle(Color.defaultCyan)
            .padding(.bottom, Constants.dockClearance)
        }
        .padding(.horizontal, .spacing6x)
        // The page is a scroll view, so fill its visible height for Coming Soon to reach the bottom.
        .containerRelativeFrame([.horizontal, .vertical])
    }

    private enum Constants {
        static let dockClearance: CGFloat = .spacing4x
    }
}

#Preview {
    ExploreComingSoonView()
        .background(Color.defaultBackground)
}
