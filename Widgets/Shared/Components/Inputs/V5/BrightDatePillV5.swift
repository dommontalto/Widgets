//
//  BrightDatePillV5.swift
//  Widgets
//
//  Created by Dom Montalto on 25/11/2026.
//

import SwiftUI

struct BrightDatePillV5: View {
    @Binding var selection: Date
    var components: DatePickerComponents = .date
    var minimum: Date?
    var maximum: Date?
    var tint: Color = .textColor
    var dateText: (Date) -> String = { $0.formatted(.brightDate) }

    var body: some View {
        HStack(spacing: .spacing1x) {
            if components.contains(.date) {
                pill(dateText(selection), components: .date)
            }
            if components.contains(.hourAndMinute) {
                pill(selection.formatted(.brightTime), components: .hourAndMinute)
            }
        }
    }

    private func pill(_ text: String, components: DatePickerComponents) -> some View {
        BrightText(text, size: .body1, color: tint)
            .monospacedDigit()
            .lineLimit(1)
            .contentTransition(.numericText())
            .padding(.horizontal, .spacing2x)
            .padding(.vertical, .spacing1x)
            .modifier(BrightGlassEffectV5())
            .overlay {
                picker(components)
                    .datePickerStyle(.compact)
                    .labelsHidden()
                    .tint(.textColor)
                    .blendMode(.destinationOver)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .animation(.brightSnappy, value: selection)
    }

    @ViewBuilder
    private func picker(_ components: DatePickerComponents) -> some View {
        switch (minimum, maximum) {
        case let (min?, max?):
            DatePicker("", selection: $selection, in: min ... max, displayedComponents: components)
        case let (min?, nil):
            DatePicker("", selection: $selection, in: min..., displayedComponents: components)
        case let (nil, max?):
            DatePicker("", selection: $selection, in: ...max, displayedComponents: components)
        case (nil, nil):
            DatePicker("", selection: $selection, displayedComponents: components)
        }
    }
}

#Preview {
    @Previewable @State var date = Date.now

    VStack(spacing: .spacing3x) {
        BrightDatePillV5(selection: $date, components: [.date, .hourAndMinute])
        BrightDatePillV5(selection: $date, components: .hourAndMinute)
    }
    .padding(.spacing3x)
}
