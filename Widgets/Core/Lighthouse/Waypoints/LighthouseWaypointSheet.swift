//
//  LighthouseWaypointSheet.swift
//  Bright
//
//  Created by Dom Montalto on 16/9/2026.
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI

// The waypoint Lighthouse is setting up, or an existing check-in being edited:
// how often it checks in, on what day and when, how long for, and anything
// extra to keep in mind.
struct LighthouseWaypointSheet: View {
    private let checkIn: LighthouseCheckIn?
    private let onConfirm: (LighthouseCheckIn) -> Void
    private let onSkip: () -> Void
    private let onDelete: (LighthouseCheckIn) -> Void

    @State private var name: String
    @State private var frequency: LighthouseCheckInFrequency
    @State private var day: LighthouseWeekday
    @State private var dayOfMonth: Int
    @State private var time: Date
    @State private var focus: String
    // Nil while editing until a choice is made, so the check-in keeps the end date it has.
    @State private var endDate: EndDate?
    // A waypoint's check-in: its own end date (the waypoint's target date), or none.
    @State private var waypointEnd: Date
    @State private var waypointHasEnd: Bool
    @State private var waypointFrequency: WaypointFrequency
    @State private var nameNudge = 0
    @FocusState private var isNamingFocus: Bool
    @Environment(\.dismiss) private var dismiss

    init(
        checkIn: LighthouseCheckIn? = nil,
        onConfirm: @escaping (LighthouseCheckIn) -> Void = { _ in },
        onSkip: @escaping () -> Void = {},
        onDelete: @escaping (LighthouseCheckIn) -> Void = { _ in }
    ) {
        self.checkIn = checkIn
        self.onConfirm = onConfirm
        self.onSkip = onSkip
        self.onDelete = onDelete
        _name = State(initialValue: checkIn?.title ?? Constants.defaultName)
        _frequency = State(initialValue: checkIn?.frequency ?? .weekly)
        _day = State(initialValue: checkIn?.weekday ?? .sunday)
        _dayOfMonth = State(initialValue: checkIn?.dayOfMonth ?? 1)
        _time = State(initialValue: checkIn?.time ?? Constants.defaultTime)
        _focus = State(initialValue: checkIn?.detail ?? "")
        _endDate = State(initialValue: checkIn == nil ? .endOfProgram : nil)
        _waypointEnd = State(initialValue: checkIn?.endsAt ?? Calendar.autoupdatingCurrent.date(byAdding: .month, value: 3, to: .now) ?? .now)
        _waypointHasEnd = State(initialValue: checkIn?.endsAt != nil)
        _waypointFrequency = State(initialValue: checkIn?.frequency == .daily ? .daily : .weekly)
    }

    private var isEditing: Bool { checkIn != nil }
    private var isWaypoint: Bool { checkIn?.waypointID != nil }

    var body: some View {
        BrightPageSheetViewV5(
            file: nil,
            trailing: {
                ToolbarItem(placement: .principal) {
                    title
                }

                if !isEditing {
                    ToolbarItem(placement: .topBarTrailing) {
                        BrightTopRightButtonV5(.text(Constants.skipTitle)) {
                            onSkip()
                            dismiss()
                        }
                    }
                }
            },
            content: {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: .spacing3x) {
                        nameField

                        if isWaypoint {
                            waypointCard
                        } else {
                            scheduleCard

                            endDateCard

                            BrightText(Constants.focusTitle, size: .body1)
                                .padding(.horizontal, .spacing2x)

                            focusField
                        }
                    }
                    .padding(.top, .spacing2x)
                    .padding(.bottom, .spacing4x)
                }
                .safeAreaInset(edge: .bottom, spacing: .spacing0x) {
                    HStack(spacing: .spacing2x) {
                        if isEditing {
                            BrightTextButtonV5(isWaypoint ? Constants.deleteWaypointTitle : Constants.deleteTitle, systemImage: "trash", color: .defaultRed, action: delete)
                        }

                        BrightPillButton(confirmTitle, systemImage: "checkmark", buttonSize: .large) {
                            confirm()
                        }
                    }
                    .padding(.bottom, .spacing2x)
                }
            }
        )
    }

    private var title: some View {
        HStack(spacing: .spacing105x) {
            Image(systemName: "circle.dotted")
                .font(.standard(size: .body1, weight: .regular))
                .foregroundStyle(Color.textColor)

            BrightText(Constants.title, size: .body1)
        }
    }

    private var confirmTitle: String {
        isEditing ? Constants.saveTitle : Constants.confirmTitle
    }

    private var nameField: some View {
        TextField(Constants.namePlaceholder, text: $name)
            .focused($isNamingFocus)
            .font(.standard(size: .heading, weight: .regular))
            .foregroundStyle(Color.textColor)
            .brightWiggleV5(trigger: nameNudge)
            .padding(.horizontal, .spacing2x)
    }

    private var scheduleCard: some View {
        VStack(spacing: .spacing0x) {
            pickerRow(symbol: "gauge.with.needle", title: Constants.frequencyTitle, selection: $frequency, isLast: false)

            switch frequency {
            case .daily:
                EmptyView()
            case .weekly:
                pickerRow(symbol: "calendar", title: Constants.dayTitle, selection: $day, isLast: false)
            case .monthly:
                dayOfMonthRow
            }

            timeRow
        }
        .padding(.horizontal, .spacing3x)
        .padding(.vertical, .spacing1x)
        .modifier(BrightCardModifierV5(color: .defaultSheetModalCards))
        .animation(.brightEaseInOut, value: frequency)
    }

    // Each choice sits in a small pill that opens a ticked menu of the rest.
    private func pickerRow<Option: PickerOption>(
        symbol: String,
        title: String,
        selection: Binding<Option>,
        isLast: Bool
    ) -> some View {
        VStack(spacing: .spacing0x) {
            HStack(spacing: .spacing2x) {
                rowLabel(symbol: symbol, title: title)

                Spacer(minLength: .spacing2x)

                Menu {
                    ForEach(Option.allCases) { option in
                        Button {
                            selection.wrappedValue = option
                        } label: {
                            Label {
                                Text(option.title)
                            } icon: {
                                if option == selection.wrappedValue {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    BrightPillButton(selection.wrappedValue.title, buttonSize: .small) {}
                        .allowsHitTesting(false)
                }
                .brightHapticV5(.light, trigger: selection.wrappedValue)
            }
            .padding(.vertical, .spacing2x)

            if !isLast {
                BrightDividerV5()
            }
        }
    }

    private var dayOfMonthRow: some View {
        VStack(spacing: .spacing0x) {
            HStack(spacing: .spacing2x) {
                rowLabel(symbol: "calendar", title: Constants.dateTitle)

                Spacer(minLength: .spacing2x)

                Menu {
                    ForEach(Constants.daysOfMonth, id: \.self) { option in
                        Button {
                            dayOfMonth = option
                        } label: {
                            Label {
                                Text(option.ordinalSuffix())
                            } icon: {
                                if option == dayOfMonth {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    BrightPillButton(dayOfMonth.ordinalSuffix(), buttonSize: .small) {}
                        .allowsHitTesting(false)
                }
                .brightHapticV5(.light, trigger: dayOfMonth)
            }
            .padding(.vertical, .spacing2x)

            BrightDividerV5()
        }
    }

    private var timeRow: some View {
        HStack(spacing: .spacing2x) {
            rowLabel(symbol: "clock", title: Constants.timeTitle)

            Spacer(minLength: .spacing2x)

            BrightDatePillV5(selection: $time, components: .hourAndMinute)
        }
        .padding(.vertical, .spacing2x)
    }

    private var endDateTitle: String {
        if let endDate { return endDate.title }
        return checkIn?.endsAt?.formatted(.brightDate) ?? EndDate.never.title
    }

    private var endDateCard: some View {
        HStack(spacing: .spacing2x) {
            rowLabel(symbol: "smallcircle.filled.circle", title: Constants.endDateTitle)

            Spacer(minLength: .spacing2x)

            Menu {
                ForEach(EndDate.allCases) { option in
                    Button {
                        endDate = option
                    } label: {
                        Label {
                            Text(option.title)
                        } icon: {
                            if option == endDate {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: .spacing2x) {
                    BrightText(endDateTitle, size: .body1)

                    BrightRoundButton(systemImage: "chevron.up.chevron.down", size: .small) {}
                        .allowsHitTesting(false)
                }
                .contentShape(Rectangle())
            }
            .brightHapticV5(.light, trigger: endDate)
        }
        .padding(.horizontal, .spacing3x)
        .padding(.vertical, .spacing2x)
        .modifier(BrightCardModifierV5(color: .defaultSheetModalCards))
    }

    // Daily or weekly at 8:00, ending on the waypoint's target date; the waypoint it belongs to.
    private var waypointCard: some View {
        VStack(spacing: .spacing0x) {
            HStack(spacing: .spacing2x) {
                rowLabel(symbol: "location.north.circle", title: Constants.waypointTitle)
                Spacer(minLength: .spacing2x)
                BrightText(Constants.waypointLinked, size: .body1, color: .defaultGreen)
            }
            .padding(.vertical, .spacing2x)
            .accessibilityIdentifier("lighthouse.checkin.waypoint")

            BrightDividerV5()

            pickerRow(symbol: "gauge.with.needle", title: Constants.frequencyTitle, selection: $waypointFrequency, isLast: false)

            HStack(spacing: .spacing2x) {
                rowLabel(symbol: "smallcircle.filled.circle", title: Constants.endDateTitle)
                Spacer(minLength: .spacing2x)
                Toggle("", isOn: $waypointHasEnd)
                    .labelsHidden()
                    .tint(Color.defaultGreen)
            }
            .padding(.vertical, .spacing2x)

            if waypointHasEnd {
                HStack {
                    Spacer(minLength: .spacing2x)
                    BrightDatePillV5(selection: $waypointEnd, minimum: .now)
                }
                .padding(.bottom, .spacing2x)
            }
        }
        .padding(.horizontal, .spacing3x)
        .padding(.vertical, .spacing1x)
        .modifier(BrightCardModifierV5(color: .defaultSheetModalCards))
        .animation(.brightEaseInOut, value: waypointHasEnd)
    }

    private var focusField: some View {
        ZStack(alignment: .topLeading) {
            if focus.isEmpty {
                BrightText(Constants.focusPlaceholder, size: .body1, color: .lightTextColor)
                    .allowsHitTesting(false)
            }

            TextField("", text: $focus, axis: .vertical)
                .font(.standard(size: .body1, weight: .regular))
                .foregroundStyle(Color.textColor)
                .lineLimit(Constants.focusLines, reservesSpace: true)
        }
        .padding(.spacing3x)
        .modifier(BrightCardModifierV5(color: .defaultSheetModalCards))
    }

    private func rowLabel(symbol: String, title: String) -> some View {
        HStack(spacing: .spacing2x) {
            Image(systemName: symbol)
                .font(.standard(size: .body1, weight: .regular))
                .foregroundStyle(Color.semiLightTextColor)
                .frame(width: Constants.glyphWidth)

            BrightText(title, size: .body1, color: .semiLightTextColor)
        }
    }

    private func confirm() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmed.isEmpty else {
            nameNudge += 1
            isNamingFocus = true
            return
        }

        if var updated = checkIn, isWaypoint {
            updated.frequency = waypointFrequency == .daily ? .daily : .weekly
            updated.endsAt = waypointHasEnd ? waypointEnd : nil
            updated.endsAtCleared = !waypointHasEnd
            onConfirm(updated)
        } else if var updated = checkIn {
            updated.title = trimmed
            updated.frequency = frequency
            updated.weekday = day
            updated.dayOfMonth = dayOfMonth
            updated.time = time
            updated.detail = focus
            if let endDate {
                updated.endsAt = endDate.date
                updated.endsAtCleared = endDate.date == nil
            }
            onConfirm(updated)
        } else {
            onConfirm(
                LighthouseCheckIn(
                    title: trimmed,
                    frequency: frequency,
                    weekday: day,
                    dayOfMonth: dayOfMonth,
                    time: time,
                    detail: focus,
                    isOn: true,
                    endsAt: endDate?.date
                )
            )
        }

        dismiss()
    }

    private func delete() {
        guard let checkIn else { return }
        onDelete(checkIn)
        dismiss()
    }

    private enum WaypointFrequency: PickerOption {
        case daily
        case weekly

        var title: String {
            switch self {
            case .daily: "Daily"
            case .weekly: "Weekly"
            }
        }
    }

    private enum EndDate: PickerOption {
        case endOfProgram
        case oneMonth
        case threeMonths
        case never

        // The date sent as the check-in's ends_at; no date runs it until it's switched off.
        var date: Date? {
            let calendar = Calendar.autoupdatingCurrent
            switch self {
            case .endOfProgram, .never: return nil
            case .oneMonth: return calendar.date(byAdding: .month, value: 1, to: .now)
            case .threeMonths: return calendar.date(byAdding: .month, value: 3, to: .now)
            }
        }

        var title: String {
            switch self {
            case .endOfProgram: "End of Program"
            case .oneMonth: "In a month"
            case .threeMonths: "In 3 months"
            case .never: "Never"
            }
        }
    }

    private enum Constants {
        static let title = "Waypoint"
        static let defaultName = "Weekly Climbing Check In"
        static let namePlaceholder = "Check-in name"
        static let skipTitle = "Skip"
        static let confirmTitle = "Confirm"
        static let saveTitle = "Save"
        static let deleteTitle = "Delete"
        static let deleteWaypointTitle = "Delete Waypoint"
        static let frequencyTitle = "Frequency"
        static let dayTitle = "Check-in day"
        static let dateTitle = "Check-in date"
        static let timeTitle = "Time"
        static let endDateTitle = "End Date"
        static let waypointTitle = "Waypoint"
        static let waypointLinked = "Linked"
        static let focusTitle = "Focus"
        static let focusPlaceholder = "Add extra context to your waypoint check in."
        static let focusLines = 4
        static let glyphWidth: CGFloat = .spacing4x
        static let daysOfMonth = Array(1 ... 28)
        static let defaultTime = Calendar.autoupdatingCurrent.date(bySettingHour: 18, minute: 0, second: 0, of: .now) ?? .now
    }
}

private protocol PickerOption: CaseIterable, Identifiable, Hashable where AllCases: RandomAccessCollection {
    var title: String { get }
}

private extension PickerOption {
    var id: Self { self }
}

extension LighthouseCheckInFrequency: PickerOption {}

extension LighthouseWeekday: PickerOption {}

#Preview {
    LighthouseWaypointSheet()
}
