//
//  LighthouseCheckInsSheet.swift
//  Bright
//
//  Created by Dom Montalto on 10/9/2026.
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI

// The check-ins Lighthouse runs on a schedule, grouped by how often they
// repeat and each one switchable on its own.
struct LighthouseCheckInsSheet: View {
    let model: LighthouseCheckInsModel
    var onOpenThread: (String) -> Void = { _ in }

    @State private var editing: LighthouseCheckIn?

    private var checkIns: [LighthouseCheckIn] { model.isFirstLoad ? LighthouseCheckIn.placeholders : model.checkIns }

    var body: some View {
        BrightPageSheetViewV5(
            content: {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: .spacing4x) {
                        header

                        if let message = model.errorMessage {
                            BrightText(message, size: .body3, color: .defaultOrange)
                                .padding(.horizontal, .spacing2x)
                        }

                        if model.checkIns.isEmpty, !model.isLoading, !model.isFirstLoad {
                            BrightText(Constants.empty, size: .body1, color: .lightTextColor)
                                .padding(.horizontal, .spacing2x)
                        }

                        ForEach(LighthouseCheckInFrequency.allCases) { frequency in
                            section(frequency)
                        }
                        .brightLoadingV5(model.isFirstLoad)
                    }
                    .padding(.top, .spacing2x)
                    .padding(.bottom, .spacing4x)
                }
                .animation(.brightEaseInOut, value: checkIns)
                .task { await model.load() }
                .sheet(item: $editing) { checkIn in
                    LighthouseWaypointSheet(checkIn: checkIn, onConfirm: save, onDelete: remove)
                }
            }
        )
    }

    private var header: some View {
        HStack(spacing: .spacing2x) {
            Image(systemName: "person.badge.clock.fill")
                .font(.standard(size: .standout2, weight: .regular))
                .foregroundStyle(Color.textColor)

            BrightText(Constants.title, size: .standout3)
        }
        .padding(.horizontal, .spacing2x)
    }

    @ViewBuilder
    private func section(_ frequency: LighthouseCheckInFrequency) -> some View {
        let group = checkIns.filter { $0.frequency == frequency }

        if !group.isEmpty {
            VStack(alignment: .leading, spacing: .spacing2x) {
                BrightText(frequency.title, size: .body1, color: .semiLightTextColor)
                    .padding(.horizontal, .spacing2x)

                VStack(spacing: .spacing3x) {
                    ForEach(group) { checkIn in
                        card(binding(checkIn))
                    }
                }
            }
        }
    }

    private func card(_ checkIn: Binding<LighthouseCheckIn>) -> some View {
        VStack(alignment: .leading, spacing: .spacing2x) {
            HStack(spacing: .spacing2x) {
                BrightText(checkIn.wrappedValue.title, size: .body1)

                Spacer(minLength: .spacing2x)

                Toggle("", isOn: checkIn.isOn)
                    .labelsHidden()
                    .tint(Color.defaultGreen)
                    .brightHapticV5(.light, trigger: checkIn.wrappedValue.isOn)
            }

            if checkIn.wrappedValue.waypointID != nil {
                Label(Constants.waypointLink, systemImage: "location.north.circle")
                    .font(.standard(size: .body4, weight: .regular))
                    .foregroundStyle(Color.defaultGreen)
                    .accessibilityIdentifier("lighthouse.checkins.waypoint")
            }

            BrightDividerV5()

            BrightText(checkIn.wrappedValue.detail, size: .body1, color: .lightTextColor)
                .lineSpacing(.lineSpacingMedium)
                .fixedSize(horizontal: false, vertical: true)

            if let next = checkIn.wrappedValue.nextRunAt, checkIn.wrappedValue.isOn {
                BrightText("\(Constants.next) \(next.formatted(.brightTimestamp))", size: .body4, color: .lightTextColor)
            }

            if let thread = checkIn.wrappedValue.lastThreadID {
                BrightPillButton(Constants.lastCheckIn, systemImage: "bubble.left.and.text.bubble.right", buttonSize: .small) {
                    onOpenThread(thread)
                }
                .accessibilityIdentifier("lighthouse.checkins.last")
            }
        }
        .padding(.spacing3x)
        .modifier(BrightCardModifierV5(color: .defaultSheetModalCards))
        .contentShape(Rectangle())
        .onTapGesture { editing = checkIn.wrappedValue }
    }

    // By id, not index: a delete shrinks the list while its row is still on screen.
    private func binding(_ checkIn: LighthouseCheckIn) -> Binding<LighthouseCheckIn> {
        Binding(
            get: { checkIns.first { $0.id == checkIn.id } ?? checkIn },
            set: { updated in
                let current = checkIns.first { $0.id == checkIn.id } ?? checkIn
                if updated.isOn != current.isOn { model.setOn(updated.isOn, for: current) }
            }
        )
    }

    private func save(_ updated: LighthouseCheckIn) {
        Task { await model.save(updated) }
    }

    private func remove(_ checkIn: LighthouseCheckIn) {
        Task { await model.delete(checkIn) }
    }

    private enum Constants {
        static let waypointLink = "Linked to a waypoint"
        static let title = "Check-ins"
        static let empty = "No check-ins yet. Ask Lighthouse to check in with you."
        static let next = "Next:"
        static let lastCheckIn = "Your last check-in"
    }
}

#Preview {
    LighthouseCheckInsSheet(model: LighthouseCheckInsModel(client: LighthouseClient()))
}
