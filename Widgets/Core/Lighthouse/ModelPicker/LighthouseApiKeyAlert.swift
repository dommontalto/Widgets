//
//  LighthouseApiKeyAlert.swift
//  Bright
//
//  Created by Dom Montalto on 18/9/2026.
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI

extension View {
    // With `keys` the key goes to the server and `onSave` gets an empty string once it's confirmed.
    func lighthouseApiKeyAlert(
        isPresented: Binding<Bool>,
        keys: LighthouseKeysModel? = nil,
        replacing: LighthouseOwnKey? = nil,
        onSave: @escaping (String) -> Void
    ) -> some View {
        modifier(LighthouseApiKeyAlert(isPresented: isPresented, keys: keys, replacing: replacing, onSave: onSave))
    }
}

private struct LighthouseApiKeyAlert: ViewModifier {
    @Binding var isPresented: Bool
    let keys: LighthouseKeysModel?
    let replacing: LighthouseOwnKey?
    let onSave: (String) -> Void

    @State private var key = ""
    @State private var isConfirming = false

    func body(content: Content) -> some View {
        content
            .alert(title, isPresented: $isPresented) {
                SecureField(Constants.placeholder, text: $key)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)
                    .accessibilityIdentifier("lighthouse.ownKey.field")

                Button(Constants.saveTitle, action: save)

                Button(Constants.cancelTitle, role: .cancel) {
                    key = ""
                    keys?.dismissProblem()
                }
            } message: {
                Text(message)
            }
            .alert(keys?.confirmation ?? "", isPresented: $isConfirming) {
                Button(Constants.okTitle) {
                    keys?.dismissConfirmation()
                    onSave("")
                }
            }
            .task(id: isPresented) {
                guard isPresented, let keys else { return }
                await keys.load()
            }
    }

    private var title: String {
        guard let replacing else { return Constants.title }
        return "\(Constants.replacePrefix) \(replacing.label) \(Constants.replaceSuffix)"
    }

    private var message: String {
        if let problem = keys?.problem { return problem }
        if let replacing { return replacing.reason ?? Constants.message }
        return Constants.message
    }

    private func save() {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        key = ""
        guard !trimmed.isEmpty else { return }
        guard let keys else {
            onSave(trimmed)
            return
        }
        Task {
            if await keys.save(trimmed) {
                isConfirming = true
            } else {
                // The alert comes back with the server's reason in its message.
                isPresented = true
            }
        }
    }

    private enum Constants {
        static let title = "Use your API key"
        static let message = "Paste an OpenAI, Anthropic, Google or xAI key. Lighthouse runs that provider's models on it and keeps it encrypted on Bright's servers, never on this phone."
        static let placeholder = "API key"
        static let saveTitle = "Save"
        static let cancelTitle = "Cancel"
        static let okTitle = "OK"
        static let replacePrefix = "Replace your"
        static let replaceSuffix = "key"
    }
}
