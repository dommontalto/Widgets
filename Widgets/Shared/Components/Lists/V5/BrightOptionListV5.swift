//
//  BrightOptionListV5.swift
//  Widgets
//

import SwiftUI

struct BrightOptionListV5: View {
    struct Row: Identifiable {
        let id: String
        var systemImage: String?
        let title: String
    }

    enum Accessory {
        case arrow
        case tick(Bool)
    }

    let rows: [Row]
    var color: Color = .defaultCards
    var accessory: (Row) -> Accessory = { _ in .arrow }
    let onSelect: (Row) -> Void

    private var hasIcons: Bool { rows.contains { $0.systemImage != nil } }

    var body: some View {
        VStack(spacing: .spacing0x) {
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                rowView(row)

                if index < rows.count - 1 {
                    BrightDividerV5()
                        .padding(.leading, hasIcons ? Constants.iconWidth + .spacing2x : .spacing0x)
                }
            }
        }
        .padding(.horizontal, .spacing3x)
        .padding(.vertical, .spacing05x)
        .modifier(BrightCardModifierV5(color: color))
    }

    private func rowView(_ row: Row) -> some View {
        Button {
            onSelect(row)
        } label: {
            HStack(spacing: .spacing2x) {
                if hasIcons {
                    Image(systemName: row.systemImage ?? "circle")
                        .font(.standardSFPro(size: .subheading, weight: .regular))
                        .foregroundStyle(Color.semiLightTextColor)
                        .frame(width: Constants.iconWidth)
                        .opacity(row.systemImage == nil ? 0 : 1)
                }

                BrightText(row.title, size: .body2, color: .semiLightTextColor)
                    .lineSpacing(.lineSpacingMedium)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)

                accessoryView(accessory(row))
            }
            .padding(.vertical, .spacing1x)
            .frame(minHeight: .rowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func accessoryView(_ accessory: Accessory) -> some View {
        switch accessory {
        case .arrow:
            Image(systemName: "arrow.turn.down.right")
                .font(.standardSFPro(size: .subheading, weight: .medium))
                .foregroundStyle(Color.semiLightTextColor)
        case let .tick(isTicked):
            BrightTickV5(isTicked: isTicked)
        }
    }

    private enum Constants {
        static let iconWidth: CGFloat = 20
    }
}

#Preview {
    BrightOptionListV5(rows: [
        .init(id: "goal", systemImage: "arrow.down", title: "Lower your daily move goal"),
        .init(id: "alert", systemImage: "clock", title: "Create an alert when you’ve hit your daily move goal."),
        .init(id: "amount", systemImage: "square.resize.up", title: "Amount"),
    ]) { _ in }
        .padding(.spacing3x)
        .frame(maxHeight: .infinity)
        .background(Color.defaultBackground)
}
