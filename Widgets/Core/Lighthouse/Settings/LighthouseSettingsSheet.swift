//
//  LighthouseSettingsSheet.swift
//  Bright
//
//  Created by Dom Montalto on 16/9/2026.
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI

// Lighthouse's own settings: how much of the week's allowance has gone, the
// whisper mode switches, and what it may read from the rest of the app.
struct LighthouseSettingsSheet: View {
    let chat: LighthouseViewModel

    @State private var model: LighthouseSettingsModel?
    @State private var confirming: Confirmation?
    @State private var failure: String?
    @State private var isAddingKey = false
    // A More models default waiting for the disclosure's answer.
    @State private var pendingMoreModel: String?
    @State private var moreModelsOn = LighthouseMoreModels.isOn

    var body: some View {
        BrightPageSheetViewV5(
            content: {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: .spacing3x) {
                        header

                        sections(model ?? .placeholder(client: chat.session.client))
                            .brightLoadingV5(model == nil)

                        BrightTextButtonV5(Constants.deleteChatsTitle, systemImage: "trash", color: .defaultRed) {
                            confirming = .deleteChats
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, .spacing3x)
                    }
                    .padding(.top, .spacing2x)
                    .padding(.bottom, .spacing4x)
                }
            }
        )
        // Each opening reloads, so the usage bar is never older than the last turn.
        .task {
            let loaded = model ?? LighthouseSettingsModel(client: chat.session.client)
            loaded.onSaved = { chat.applySettings($0) }
            if let notice = chat.session.settingsNotice {
                loaded.notice = notice
                chat.session.settingsNotice = nil
            }
            await loaded.load()
            model = loaded
        }
        .alert(
            confirming?.title ?? "",
            isPresented: isConfirming,
            presenting: confirming
        ) { confirmation in
            Button(Constants.cancelTitle, role: .cancel) {}
            Button(confirmation.action, role: .destructive) { run(confirmation) }
                .tint(.defaultRed)
        } message: { confirmation in
            Text(confirmation.detail)
        }
        .alert(Constants.failedTitle, isPresented: isFailing) {
            Button(Constants.okTitle, role: .cancel) { failure = nil }
        } message: {
            Text(failure ?? "")
        }
        .lighthouseApiKeyAlert(isPresented: $isAddingKey, keys: chat.ownKeys) { _ in }
    }

    @ViewBuilder
    private func sections(_ model: LighthouseSettingsModel) -> some View {
        if let message = model.errorMessage {
            BrightText(message, size: .body2, color: .defaultOrange)
                .padding(.horizontal, .spacing2x)
        }

        if let settings = model.settings {
            if let credits = settings.usage?.activeCredits {
                section(Constants.creditsTitle) {
                    creditsCard(credits)
                }
            } else if let usage = settings.usage, let fraction = usage.fraction {
                section(Constants.limitsTitle) {
                    usageCard(
                        used: fraction,
                        resets: usage.resetsAt.flatMap { Date(lighthouseISO: $0) }
                    )
                }
            }

            section(Constants.whisperTitle) {
                toggleCard(
                    Constants.defaultWhisperTitle,
                    detail: Constants.defaultWhisperDetail,
                    isOn: Binding(get: { settings.defaultWhisper }, set: model.setDefaultWhisper)
                )
            }

            if !model.models.isEmpty {
                section(Constants.modelTitle) {
                    menuCard(Constants.defaultModelTitle, detail: model.notice ?? Constants.defaultModelDetail, value: model.modelName) {
                        ForEach(model.models, id: \.id) { option in
                            tickButton(option.name, isOn: option.id == model.selectedModelID) { model.setModel(option.id) }
                        }
                        if !model.moreModels.isEmpty {
                            Section(LighthouseMoreModels.title) {
                                ForEach(model.moreModels, id: \.id) { option in
                                    tickButton(option.name, isOn: option.id == model.selectedModelID) {
                                        if LighthouseMoreModels.hasAcceptedDisclosure {
                                            model.setModel(option.id)
                                        } else {
                                            pendingMoreModel = option.id
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .sheet(item: Binding(get: { pendingMoreModel.map(PendingModel.init) }, set: { pendingMoreModel = $0?.id })) { pending in
                        LighthouseMoreModelsDisclosureSheet(
                            onContinue: {
                                model.setModel(pending.id)
                                pendingMoreModel = nil
                            },
                            onNotNow: { pendingMoreModel = nil }
                        )
                    }
                }
            }

            #if DEBUG
            section(Constants.developerTitle) {
                toggleCard(Constants.moreModelsToggle, detail: Constants.moreModelsDetail, isOn: Binding(
                    get: { moreModelsOn },
                    set: { moreModelsOn = $0; LighthouseMoreModels.setOn($0) }
                ))
            }
            #endif

            keysSection(chat.ownKeys, settings: settings, model: model)

            section(Constants.accessTitle) {
                BrightRowGroupV5(footer: Constants.accessDetail, color: .defaultSheetModalCards) {
                    ForEach(LighthouseDataCategory.allCases) { category in
                        accessRow(category, model: model)
                    }
                }
            }

            section(Constants.resetSectionTitle) {
                BrightRowGroupV5(footer: Constants.resetDetail, color: .defaultSheetModalCards) {
                    BrightRowV5(Constants.resetTitle, trailing: .none) { confirming = .reset }
                        .accessibilityIdentifier("lighthouse.settings.reset")
                }
            }
        }
    }

    @ViewBuilder
    private func keysSection(
        _ keys: LighthouseKeysModel,
        settings: LighthouseSettings,
        model: LighthouseSettingsModel
    ) -> some View {
        section(Constants.keysTitle) {
            if let problem = keys.problem, !isAddingKey {
                BrightText(problem, size: .body2, color: .defaultOrange)
                    .padding(.horizontal, .spacing2x)
            }

            BrightRowGroupV5(footer: Constants.keysDetail, color: .defaultSheetModalCards) {
                ForEach(keys.keys, id: \.provider) { key in
                    BrightRowV5(
                        key.title,
                        subtitle: keySubtitle(key),
                        icon: key.model.map { BrightRowV5Icon.asset($0.imageName) },
                        color: .defaultSheetModalCards,
                        trailing: .chevron
                    ) {
                        confirming = .deleteKey(provider: key.provider, label: key.label)
                    }
                    .accessibilityIdentifier("lighthouse.settings.key.\(key.provider)")
                }

                BrightRowV5(Constants.addKeyTitle, icon: .symbol("plus"), color: .defaultSheetModalCards) {
                    isAddingKey = true
                }
                .accessibilityIdentifier("lighthouse.settings.addKey")
            }
            .task { await keys.load() }

            toggleCard(
                Constants.fallbackTitle,
                detail: Constants.fallbackDetail,
                isOn: Binding(get: { settings.byokFallback }, set: model.setByokFallback)
            )

            BrightRowGroupV5(footer: Constants.keyCostDetail, color: .defaultSheetModalCards) {
                BrightRowV5(
                    Constants.keyCostTitle,
                    color: .defaultSheetModalCards,
                    trailing: .value((settings.usage?.byokUsed ?? 0).formatted(.currency(code: Constants.currency).locale(.bright)))
                )
            }
        }
    }

    private func keySubtitle(_ key: LighthouseOwnKey) -> String {
        let state = key.isValid ? Constants.readyLabel : (key.reason ?? Constants.notWorkingLabel)
        let added = key.addedDate.map { "\(Constants.addedPrefix) \($0.formatted(.brightDate))" }
        return ["····\(key.last4)", state, added].compactMap { $0 }.joined(separator: " · ")
    }

    private func accessRow(_ category: LighthouseDataCategory, model: LighthouseSettingsModel) -> some View {
        let current = LighthouseAccessChoice(model.access(for: category.rawValue))
        return BrightRowV5(category.title, trailing: {
            Menu {
                ForEach(LighthouseAccessChoice.allCases) { choice in
                    tickButton(choice.title, isOn: choice == current) {
                        model.setAccess(choice.access, for: category.rawValue)
                    }
                }
            } label: {
                BrightPillButton(current.title, buttonSize: .small) {}
                    .allowsHitTesting(false)
            }
            .brightHapticV5(.light, trigger: current)
            .accessibilityIdentifier("lighthouse.access.\(category.rawValue)")
        })
    }

    private func menuCard<Items: View>(
        _ title: String,
        detail: String,
        value: String,
        @ViewBuilder items: () -> Items
    ) -> some View {
        BrightRowGroupV5(footer: detail, color: .defaultSheetModalCards) {
            BrightRowV5(title, trailing: {
                Menu {
                    items()
                } label: {
                    BrightPillButton(value, buttonSize: .small) {}
                        .allowsHitTesting(false)
                }
                .brightHapticV5(.light, trigger: value)
            })
        }
    }

    private func tickButton(_ title: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label {
                Text(title)
            } icon: {
                if isOn {
                    Image(systemName: "checkmark")
                }
            }
        }
    }

    private func run(_ confirmation: Confirmation) {
        Task {
            if case let .deleteKey(provider, _) = confirmation {
                await chat.ownKeys.delete(provider: provider)
                return
            }
            let error = switch confirmation {
            case .deleteChats: await chat.deleteAll()
            case .reset: await chat.reset()
            case .deleteKey: nil as LighthouseError?
            }
            if let error {
                failure = error.userMessage
            } else if confirmation == .reset {
                await model?.load()
            }
        }
    }

    private var isConfirming: Binding<Bool> {
        Binding(get: { confirming != nil }, set: { if !$0 { confirming = nil } })
    }

    private var isFailing: Binding<Bool> {
        Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })
    }

    private enum Confirmation: Identifiable, Hashable {
        case deleteChats
        case reset
        case deleteKey(provider: String, label: String)

        var id: Self { self }

        var title: String {
            switch self {
            case .deleteChats: "Delete all chats?"
            case .reset: "Reset Lighthouse?"
            case let .deleteKey(_, label): "Delete your \(label) key?"
            }
        }

        var action: String {
            switch self {
            case .deleteChats: "Delete Chats"
            case .reset: "Reset Lighthouse"
            case .deleteKey: "Delete Key"
            }
        }

        var detail: String {
            switch self {
            case .deleteChats: "Every chat and its attachments are deleted. Check-ins and settings stay."
            case .reset: "Everything Lighthouse keeps is deleted: chats, attachments, check-ins, settings and feedback. This can't be undone."
            case .deleteKey: "Lighthouse deletes it from Bright's servers. Its models go back to Bright's key, which counts toward your weekly limit."
            }
        }
    }

    private var header: some View {
        HStack(spacing: .spacing2x) {
            Image(systemName: "gear")
                .font(.standard(size: .standout2, weight: .regular))
                .foregroundStyle(Color.textColor)

            BrightText(Constants.title, size: .standout3)
        }
        .padding(.horizontal, .spacing2x)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: .spacing2x) {
            BrightText(title, size: .body1, color: .semiLightTextColor)
                .padding(.horizontal, .spacing2x)

            content()
        }
    }

    private func usageCard(used: Double, resets: Date?) -> some View {
        let lines = [
            LocalStorage.lifetimeUserNumber == nil ? nil : Constants.lifetimePlan,
            resets.map { "\(Constants.resetsPrefix) \($0.formatted(.brightTimestamp))" },
        ]
        let label = lines.compactMap { $0 }.joined(separator: " · ")
        return VStack(alignment: .leading, spacing: .spacing2x) {
            LighthouseUsageView(used: used)

            if !label.isEmpty {
                BrightText(label, size: .body1, color: .lightTextColor)
            }
        }
        .padding(.spacing3x)
        .modifier(BrightCardModifierV5(color: .defaultSheetModalCards))
    }

    private func creditsCard(_ credits: LighthouseSettings.Credits) -> some View {
        VStack(alignment: .leading, spacing: .spacing2x) {
            LighthouseUsageView(used: credits.fraction)

            BrightText(
                "\(credits.remainingTokens.formatted(.number.notation(.compactName))) \(Constants.tokensLeftSuffix)",
                size: .body1,
                color: .lightTextColor
            )
        }
        .padding(.spacing3x)
        .modifier(BrightCardModifierV5(color: .defaultSheetModalCards))
    }

    private func toggleCard(_ title: String, detail: String, isOn: Binding<Bool>) -> some View {
        BrightRowGroupV5(footer: detail, color: .defaultSheetModalCards) {
            BrightRowV5(title, trailing: .toggle(isOn))
                .brightHapticV5(.light, trigger: isOn.wrappedValue)
        }
    }

    private enum Constants {
        static let title = "Settings"
        static let limitsTitle = "Weekly Limits"
        static let creditsTitle = "Tokens"
        static let tokensLeftSuffix = "tokens left"
        static let whisperTitle = "Whisper Mode"
        static let defaultWhisperTitle = "Default to Whisper Mode"
        static let defaultWhisperDetail = "Always open new chats in whisper mode."
        static let accessTitle = "Lighthouse Data Access"
        static let deleteChatsTitle = "Delete Chats"
        static let cancelTitle = "Cancel"
        static let failedTitle = "That didn't work"
        static let resetsPrefix = "Usage resets"
        static let lifetimePlan = "Lifetime plan"
        static let modelTitle = "Model"
        static let defaultModelTitle = "Default model"
        static let developerTitle = "Developer"
        static let moreModelsToggle = "More models (OpenRouter)"
        static let moreModelsDetail = "On by default in Dev builds. Reopen Lighthouse after changing it."
        static let defaultModelDetail = "Used for new chats and your daily summary."
        static let accessDetail = "Ask first means Lighthouse asks before it reads that data in a chat."
        static let resetSectionTitle = "Reset"
        static let resetTitle = "Reset Lighthouse"
        static let resetDetail = "Deletes everything Lighthouse keeps, check-ins and settings included."
        static let okTitle = "OK"
        static let keysTitle = "API keys"
        static let keysDetail = "Lighthouse runs a provider's models on your key. Keys are kept encrypted on Bright's servers, never on this phone."
        static let addKeyTitle = "Add API key"
        static let readyLabel = "Ready"
        static let notWorkingLabel = "Not working"
        static let addedPrefix = "Added"
        static let fallbackTitle = "Use Bright's models if my key fails"
        static let fallbackDetail = "When your key doesn't work, Bright's key answers instead and counts toward your weekly limit."
        static let keyCostTitle = "Your key this week"
        static let keyCostDetail = "An estimate of what your own keys were charged this week. It doesn't count toward your weekly limit."
        static let currency = "USD"
    }
}

#Preview {
    LighthouseSettingsSheet(chat: LighthouseViewModel())
}

private struct PendingModel: Identifiable {
    let id: String
}
