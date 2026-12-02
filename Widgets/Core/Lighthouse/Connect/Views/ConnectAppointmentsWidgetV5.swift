//
//  ConnectAppointmentsWidgetV5.swift
//  Widgets
//

import SwiftUI

// The next three appointments: a mosaic with the soonest one large, then a row for each.
struct ConnectAppointmentsWidgetV5: View {
    let providers: [ConnectProvider]
    let onAsk: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing4x) {
            Button {
                onAsk("What appointments do I have?")
            } label: {
                HStack(spacing: .spacing2x) {
                    BrightText("Your appointments", size: .standout3, color: .semiLightTextColor)

                    BrightRoundButton(systemImage: "chevron.right")
                        .allowsHitTesting(false)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            mosaic

            VStack(spacing: .spacing2x) {
                ForEach(Array(providers.enumerated()), id: \.element.id) { index, provider in
                    row(provider)

                    if index < providers.count - 1 {
                        BrightDividerV5()
                    }
                }
            }
        }
    }

    private var mosaic: some View {
        GeometryReader { proxy in
            let small = (proxy.size.width - Constants.gap) / 3

            HStack(spacing: Constants.gap) {
                if let first = providers.first {
                    tile(first, isLarge: true)
                }

                VStack(spacing: Constants.gap) {
                    ForEach(providers.dropFirst().prefix(2)) { provider in
                        tile(provider, isLarge: false)
                    }
                }
                .frame(width: providers.count > 1 ? small : .spacing0x)
            }
        }
        .frame(height: Constants.height)
        .clipShape(RoundedRectangle(cornerRadius: .cardCornerRadius, style: .continuous))
    }

    private func tile(_ provider: ConnectProvider, isLarge: Bool) -> some View {
        Button {
            onAsk(managePrompt(provider))
        } label: {
            ZStack(alignment: .bottomLeading) {
                LinearGradient(
                    colors: [provider.tint.opacity(.lowOpacity), provider.tint.opacity(.ultraLowOpacity)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .background(Color.defaultCards)

                Image(systemName: provider.systemImage)
                    .font(.standardSFPro(size: isLarge ? .enormous : .standout1, weight: .regular))
                    .foregroundStyle(provider.tint)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: isLarge ? .topTrailing : .center)
                    .padding(isLarge ? .spacing4x : .spacing0x)
                    .padding(.bottom, isLarge ? .spacing0x : .spacing3x)

                if let visit = provider.nextVisit {
                    VStack(alignment: .leading, spacing: .spacing025x) {
                        if isLarge {
                            BrightText("Next up", size: .body3, color: .semiLightTextColor)
                        }

                        BrightText(visit.formatted(.brightDate), size: isLarge ? .standout1 : .body2, weight: .medium)
                            .monospacedDigit()

                        if isLarge {
                            BrightText("\(visit.formatted(.brightTime)) · \(provider.name)", size: .body2, color: .semiLightTextColor)
                                .monospacedDigit()
                        }
                    }
                    .lineLimit(1)
                    .padding(isLarge ? .spacing3x : .spacing2x)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func row(_ provider: ConnectProvider) -> some View {
        Button {
            onAsk(managePrompt(provider))
        } label: {
            HStack(alignment: .top, spacing: .spacing105x) {
                VStack(alignment: .leading, spacing: .spacing1x) {
                    BrightText(provider.name, size: .body2, color: .semiLightTextColor)

                    BrightText(provider.detail, size: .body3, color: .lightTextColor)

                    if let visit = provider.nextVisit {
                        BrightText(
                            "\(visit.formatted(.brightDate)), \(visit.formatted(.brightTime)) · \(source(provider))",
                            size: .body3,
                            color: .semiLightTextColor
                        )
                        .monospacedDigit()
                    }
                }

                Spacer(minLength: .spacing0x)

                BrightRoundButton(systemImage: "chevron.right")
                    .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func source(_ provider: ConnectProvider) -> String {
        provider.booksOnHotDoc ? "HotDoc" : "Added by you"
    }

    private func managePrompt(_ provider: ConnectProvider) -> String {
        "Manage my appointment with \(provider.name)"
    }

    private enum Constants {
        static let height: CGFloat = 224
        static let gap: CGFloat = 2
    }
}

#Preview {
    ConnectAppointmentsWidgetV5(providers: ConnectDemo.providers, onAsk: { _ in })
        .padding(.spacing3x)
        .frame(maxHeight: .infinity)
        .background(Color.defaultBackground)
}
