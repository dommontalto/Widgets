//
//  LabPanelCard.swift
//  Widgets
//

import SwiftUI

struct LabPanelCard: View {
    let test: VaultClinicTest
    let style: VaultTestCategory
    let onTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing2x) {
            LabCategoryBadge(category: style)

            HStack(alignment: .firstTextBaseline, spacing: .spacing2x) {
                BrightText(test.name, size: .subheading)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: .spacing0x)

                VStack(alignment: .trailing, spacing: .spacing05x) {
                    BrightText(test.priceText, size: .subheading)
                        .monospacedDigit()

                    if let note = test.priceNote {
                        BrightText(note, size: .body3, color: .lightTextColor)
                    }
                }
            }

            BrightDividerV5()

            BrightText(test.detail, size: .body1, color: .lightTextColor)
                .lineSpacing(.lineSpacingMedium)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: .spacing105x) {
                BrightText(Constants.availableTitle, size: .body1)

                ForEach(test.availability) { availability in
                    HStack(spacing: .spacing105x) {
                        Image(systemName: availability.systemImage)
                            .font(.standard(size: .body1, weight: .regular))
                            .foregroundStyle(Color.textColor)
                            .frame(width: Constants.availabilitySize, height: Constants.availabilitySize)
                            .background(
                                Color.textColor.opacity(.ultraLowOpacity),
                                in: RoundedRectangle(cornerRadius: .squareCornerRadius, style: .continuous)
                            )

                        BrightText(availability.rawValue, size: .body1)
                    }
                }
            }
            .padding(.top, .spacing1x)
        }
        .padding(.spacing3x)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(BrightCardModifierV5(color: .defaultCards))
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }

    private enum Constants {
        static let availableTitle = "Available:"
        static let availabilitySize: CGFloat = 32
    }
}

struct LabCategoryBadge: View {
    let category: VaultTestCategory

    var body: some View {
        Image(category.tileName)
            .resizable()
            .scaledToFill()
            .frame(width: Constants.size, height: Constants.size)
            .overlay {
                VaultTestCategoryIcon(category: category, symbolSize: .heading)
                    .foregroundStyle(.white)
                    .frame(width: Constants.iconSize, height: Constants.iconSize)
            }
            .clipShape(RoundedRectangle(cornerRadius: .squareCornerRadius, style: .continuous))
    }

    private enum Constants {
        static let size: CGFloat = 46
        static let iconSize: CGFloat = .spacing4x
    }
}

#Preview {
    LabPanelCard(test: VaultTestingClinic.demo[0].tests[0], style: VaultTestCategory.all[5], onTap: {})
        .padding(.spacing3x)
        .frame(maxHeight: .infinity)
        .background(Color.defaultBackground)
}
