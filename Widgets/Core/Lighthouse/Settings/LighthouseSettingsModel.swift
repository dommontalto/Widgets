//
//  LighthouseSettingsModel.swift
//  Bright
//
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import Foundation

// The settings sheet's state. Each change shows at once and is
// rolled back if the server refuses it.
@MainActor @Observable
final class LighthouseSettingsModel {
    private let client: LighthouseClient
    private(set) var settings: LighthouseSettings?
    private(set) var catalogue: LighthouseModelCatalogue?
    var errorMessage: String?
    // The server's one-time "model no longer offered" notice, until another model is picked.
    var notice: String?
    // Each saved or loaded settings, for the open chat.
    var onSaved: ((LighthouseSettings) -> Void)?

    // What the server last confirmed, which a refused change goes back to.
    private var confirmed: LighthouseSettings?
    // Changes go out one at a time, in the order they were made.
    private var queue: Task<Void, Never>?
    private var queued = 0

    init(client: LighthouseClient) {
        self.client = client
    }

    static func placeholder(client: LighthouseClient) -> LighthouseSettingsModel {
        let model = LighthouseSettingsModel(client: client)
        model.settings = LighthouseSettings.placeholder
        return model
    }

    func load() async {
        async let settings = client.settings()
        async let catalogue = client.models()
        do {
            let loaded = try await settings
            confirmed = loaded
            if queued == 0 { self.settings = loaded }
            if let text = loaded.notice?.text { notice = text }
            errorMessage = nil
            onSaved?(loaded)
        } catch {
            errorMessage = (error as? LighthouseError ?? .transport).userMessage
        }
        self.catalogue = try? await catalogue
    }

    func setDefaultWhisper(_ isOn: Bool) {
        change(.init(defaultWhisper: isOn)) { $0.defaultWhisper = isOn }
    }

    func setByokFallback(_ isOn: Bool) {
        change(.init(byokFallback: isOn)) { $0.byokFallback = isOn }
    }

    // The engine's own default is saved as no choice, so new chats keep following it.
    func setModel(_ id: String) {
        notice = nil
        let saved = id == catalogue?.defaultModel ? nil : id
        change(.init(model: .some(saved))) { $0.model = saved }
    }

    func setAccess(_ access: LighthouseSettings.Access, for category: String) {
        change(.init(dataAccess: [category: access])) { $0.dataAccess[category] = access }
    }

    func access(for category: String) -> LighthouseSettings.Access {
        settings?.dataAccess[category] ?? .off
    }

    // Each offered direct model with a name that says whose it is ("3.8 Flash" reads "Gemini 3.8 Flash").
    var models: [(id: String, name: String)] {
        catalogue?.providers.filter { LighthouseMoreModels.directProviders.contains($0.id) }.flatMap { provider in
            provider.models.filter { $0.offeredForChat ?? true }.map { model in
                let bare = model.name.first?.isNumber == true
                return (model.id, bare ? "\(provider.label ?? provider.id.capitalized) \(model.name)" : model.name)
            }
        } ?? []
    }

    // More models, maker beside each; empty while its switch is off.
    var moreModels: [(id: String, name: String)] {
        LighthouseMoreModels.groups(in: catalogue).flatMap { group in
            group.models.map { ($0.id, "\($0.name) · \(group.maker)") }
        }
    }

    // The model new chats and the summary use: the saved one, else the engine's default.
    var modelName: String {
        (models + moreModels).first { $0.id == selectedModelID }?.name ?? Constants.defaultModel
    }

    var selectedModelID: String? {
        settings?.model ?? catalogue?.defaultModel
    }

    private func change(_ patch: LighthouseSettingsChange, _ apply: (inout LighthouseSettings) -> Void) {
        guard var next = settings else { return }
        let previous = next
        apply(&next)
        settings = next
        errorMessage = nil
        queued += 1
        let prior = queue
        queue = Task {
            await prior?.value
            defer { queued -= 1 }
            do {
                let saved = try await client.updateSettings(patch)
                confirmed = saved
                // A later change is still on its way; its answer is the one to show.
                if queued == 1 { settings = saved }
                onSaved?(saved)
            } catch {
                Log("Lighthouse: settings change failed")
                if queued == 1 { settings = confirmed ?? previous }
                errorMessage = (error as? LighthouseError ?? .transport).userMessage
            }
        }
    }

    private enum Constants {
        static let defaultModel = "Lighthouse default"
    }
}

// The engine's data categories, in its order, with the names its notices use.
enum LighthouseDataCategory: String, CaseIterable, Identifiable {
    case sleep
    case heart
    case activity
    case nutrition
    case weightBody = "weight_body"
    case biomarkersDocuments = "biomarkers_documents"
    case cycleReproductive = "cycle_reproductive"
    case genome
    case mentalHealthMedication = "mental_health_medication"
    case location

    var id: Self { self }

    var title: String {
        switch self {
        case .sleep: "Sleep"
        case .heart: "Heart"
        case .activity: "Activity"
        case .nutrition: "Nutrition"
        case .weightBody: "Weight & body"
        case .biomarkersDocuments: "Biomarkers & documents"
        case .cycleReproductive: "Cycle & reproductive health"
        case .genome: "DNA"
        case .mentalHealthMedication: "Mental health & medication"
        case .location: "Location"
        }
    }
}

enum LighthouseAccessChoice: CaseIterable, Identifiable {
    case off
    case ask
    case on

    var id: Self { self }

    init(_ access: LighthouseSettings.Access) {
        self = !access.enabled ? .off : access.needsPrompt ? .ask : .on
    }

    var access: LighthouseSettings.Access {
        switch self {
        case .off: .off
        case .ask: .ask
        case .on: .on
        }
    }

    var title: String {
        switch self {
        case .off: "Off"
        case .ask: "Ask first"
        case .on: "On"
        }
    }
}
