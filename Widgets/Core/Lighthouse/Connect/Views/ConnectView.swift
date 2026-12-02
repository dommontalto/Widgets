//
//  ConnectView.swift
//  Widgets
//

import SwiftUI

struct ConnectView: View {
    let onAsk: (String) -> Void

    @State private var isConnected = true

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing5x) {
            ConnectAppointmentsWidgetV5(providers: ConnectDemo.providers, onAsk: onAsk)

            quickActions

            connections

            BrightWidgetTitleV5(icon: .symbol("clock"), title: "Free times") {
                ConnectTilesWidgetV5(
                    heading: "Earliest times",
                    subtitle: isConnected ? "When your doctors are next free" : "Connect HotDoc to see them",
                    tiles: isConnected ? ConnectDemo.earliestTiles : []
                ) { tile in
                    onAsk(tile.prompt)
                }
            }

            VStack(alignment: .leading, spacing: .spacing3x) {
                ForEach(ConnectDemo.providers) { provider in
                    providerCard(provider)
                }
            }

            careTeam
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, .spacing3x)
        .padding(.top, .spacing4x)
        .padding(.bottom, .spacing12x)
        .animation(.brightEaseInOut, value: isConnected)
    }

    private var quickActions: some View {
        VStack(alignment: .leading, spacing: .spacing2x) {
            BrightText("Quick actions", size: .body1, color: .semiLightTextColor)

            // One row that scrolls sideways, out to the screen's edges.
            ScrollView(.horizontal) {
                HStack(spacing: .spacing1x) {
                    ForEach(ConnectDemo.quickActions(isConnected: isConnected)) { action in
                        BrightTagV5(title: action.title, systemImage: "light.beacon.max.fill", isSelected: true) {
                            onAsk(action.prompt)
                        }
                    }
                }
                .padding(.horizontal, .spacing3x)
            }
            .scrollIndicators(.hidden)
            .padding(.horizontal, -.spacing3x)
        }
    }

    private var connections: some View {
        BrightRowGroupV5(header: "Connections", footer: "You sign in on HotDoc's own page. Bright never sees your HotDoc password.") {
            BrightRowV5(
                "HotDoc",
                subtitle: isConnected ? "Connected on this iPhone" : "Not connected",
                icon: .symbol(isConnected ? "checkmark.circle.fill" : "circle.dashed",
                              tint: isConnected ? .defaultGreen : .textColor),
                trailing: {
                    if isConnected {
                        BrightPillButton("Disconnect", textColor: .defaultRed, buttonSize: .small) {
                            isConnected = false
                        }
                    } else {
                        BrightPillButton("Connect", buttonSize: .small) {
                            isConnected = true
                        }
                    }
                }
            )

            BrightRowV5("Add to Calendar", subtitle: "Your next appointment", icon: .symbol("calendar.badge.plus"), trailing: .chevron) {
                onAsk("Add my next appointment to Calendar")
            }
        }
    }

    private func providerCard(_ provider: ConnectProvider) -> some View {
        VStack(alignment: .leading, spacing: .spacing2x) {
            HStack(alignment: .firstTextBaseline, spacing: .spacing105x) {
                Image(systemName: provider.systemImage)
                    .font(.standard(size: .body1, weight: .regular))
                    .foregroundStyle(provider.tint)

                VStack(alignment: .leading, spacing: .spacing025x) {
                    BrightText(provider.name, size: .body1)

                    BrightText(provider.detail, size: .body4, color: .lightTextColor)
                }

                Spacer(minLength: .spacing0x)
            }

            detailRow("Next visit", value: provider.nextVisit.map(visitTitle) ?? "None booked")

            detailRow("Books on", value: provider.booksOnHotDoc ? "HotDoc" : "Not set", isLast: true)

            FlowLayout {
                ForEach(ConnectDemo.actions(for: provider, isConnected: isConnected)) { action in
                    BrightTagV5(title: action.title, systemImage: action.systemImage, isSelected: true) {
                        onAsk(action.prompt)
                    }
                }
            }
        }
        .padding(.spacing3x)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(BrightCardModifierV5())
    }

    private func detailRow(_ label: String, value: String, isLast: Bool = false) -> some View {
        VStack(spacing: .spacing1x) {
            HStack(alignment: .firstTextBaseline, spacing: .spacing2x) {
                BrightText(label, size: .body3, color: .lightTextColor)

                Spacer(minLength: .spacing1x)

                BrightText(value, size: .body3)
                    .monospacedDigit()
                    .multilineTextAlignment(.trailing)
            }

            if !isLast {
                BrightDividerV5()
            }
        }
    }

    private func visitTitle(_ visit: Date) -> String {
        "\(visit.formatted(.brightDate)), \(visit.formatted(.brightTime))"
    }

    private var careTeam: some View {
        BrightRowGroupV5(header: "Care team") {
            ForEach(ConnectDemo.providers) { provider in
                BrightRowV5(provider.name, subtitle: provider.detail, icon: .symbol(provider.systemImage), trailing: .chevron) {
                    onAsk("Book with \(provider.name)")
                }
            }

            BrightRowV5("Add a provider", icon: .symbol("person.badge.plus"), trailing: .chevron) {
                onAsk(isConnected ? "Bring in my doctors from HotDoc" : "Add a provider to my care team")
            }
        }
    }
}

#Preview {
    ScrollView {
        ConnectView(onAsk: { _ in })
    }
    .background(Color.defaultBackground)
}
