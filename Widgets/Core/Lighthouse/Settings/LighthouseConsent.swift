//
//  LighthouseConsent.swift
//  Bright
//
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI

enum LighthouseConsent {
    nonisolated(unsafe) static var isAcceptedForTesting: Bool?

    static var hasAccepted: Bool {
        if let isAcceptedForTesting { return isAcceptedForTesting }
        return accepted.contains(UserSessionDetails.shared.userUid)
    }

    static func accept(uid: String = UserSessionDetails.shared.userUid) {
        var people = accepted
        people.insert(uid)
        UserDefaults.standard.set(Array(people), forKey: UserDefaultsKey.lighthouseConsent.rawValue)
    }

    private static var accepted: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: UserDefaultsKey.lighthouseConsent.rawValue) ?? [])
    }
}

struct LighthouseConsentAlert: ViewModifier {
    let isPresented: Bool
    let onContinue: () -> Void
    let onNotNow: () -> Void

    func body(content: Content) -> some View {
        content
            .alert(Constants.title, isPresented: .constant(isPresented)) {
                Button(Constants.notNowTitle, role: .cancel, action: onNotNow)
                    .accessibilityIdentifier("lighthouse.consent.notNow")
                Button(Constants.continueTitle) {
                    LighthouseConsent.accept()
                    onContinue()
                }
                .accessibilityIdentifier("lighthouse.consent.continue")
            } message: {
                Text(Constants.message)
            }
    }

    private enum Constants {
        static let title = String(localized: "Before you ask Lighthouse")
        static let message = String(localized: "Lighthouse answers with AI models run by other companies: OpenAI, Google, Anthropic and xAI. Your question, anything you attach and the health data Lighthouse reads to answer it are sent to the company whose model you use, which may be outside Australia. That can include your DNA results, lab reports and Vault files when a question needs them.")
        static let continueTitle = String(localized: "Agree and continue")
        static let notNowTitle = String(localized: "Not now")
    }
}

struct LighthouseDisclosureLayout: View {
    let title: String
    let message: String
    let continueTitle: String
    let notNowTitle: String
    let identifier: String
    let onContinue: () -> Void
    let onNotNow: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing4x) {
            BrightText(title, size: .heading)

            BrightText(message, size: .body2, color: .semiLightTextColor)

            Spacer(minLength: .spacing0x)

            VStack(spacing: .spacing2x) {
                BrightPillButton(continueTitle, buttonSize: .large, onTapCallback: onContinue)
                    .accessibilityIdentifier("\(identifier).continue")

                BrightPillButton(notNowTitle, buttonSize: .large, isClear: true, onTapCallback: onNotNow)
                    .accessibilityIdentifier("\(identifier).notNow")
            }
        }
        .padding(.spacing6x)
        .presentationDetents([.medium])
        .interactiveDismissDisabled()
    }
}
