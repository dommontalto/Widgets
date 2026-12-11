//
//  LighthouseChoiceBox.swift
//  Bright
//

import SwiftUI

// The follow-up Lighthouse asks under an answer: one tap sends a single choice; several
// are ticked, then sent with Submit.
struct LighthouseChoiceBox: View {
    let options: [String]
    var prompt: String?
    var allowsMultiple = false
    var submitTitle: String?
    // Already answered, so it opens dimmed and locked.
    var isAnswered = false
    let onSubmit: (String) -> Void

    @State private var picked: [String] = []
    @State private var isSubmitted = false

    private var isLocked: Bool {
        isSubmitted || isAnswered
    }

    var body: some View {
        VStack(spacing: .spacing0x) {
            if let prompt {
                BrightText(prompt, size: .body1)
                    .lineSpacing(.lineSpacingMedium)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, .spacing1x)
            }

            BrightOptionListV5(
                rows: options.map { .init(id: $0, title: $0) },
                accessory: { allowsMultiple ? .tick(isPicked($0.id)) : .arrow }
            ) { row in
                guard allowsMultiple else {
                    isSubmitted = true
                    onSubmit(row.id)
                    return
                }
                toggle(row.id)
            }

            if allowsMultiple {
                // Faded until there's something to send.
                BrightPillButton(submitTitle ?? Constants.submitTitle, isSelected: !picked.isEmpty && !isLocked) {
                    guard !picked.isEmpty else { return }
                    isSubmitted = true
                    onSubmit(picked.joined(separator: ", "))
                }
                .disabled(picked.isEmpty || isLocked)
                .padding(.top, .spacing2x)
            }
        }
        .opacity(isLocked ? .lowOpacity : 1)
        .disabled(isLocked)
        .animation(.brightSnappy, value: picked)
        .animation(.brightSnappy, value: isSubmitted)
    }

    private func isPicked(_ option: String) -> Bool {
        picked.contains(option)
    }

    private func toggle(_ option: String) {
        if let index = picked.firstIndex(of: option) {
            picked.remove(at: index)
        } else {
            picked.append(option)
        }
    }

    private enum Constants {
        static let submitTitle = "Submit"
    }
}
