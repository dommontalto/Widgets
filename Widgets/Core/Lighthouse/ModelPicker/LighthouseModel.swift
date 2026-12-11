//
//  LighthouseModel.swift
//  Bright
//
//  Created by Dom Montalto on 2/4/2026.
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI

struct LighthouseModelTier: Identifiable, Hashable {
    let id: String
    let name: String
    let label: String
    let modelId: String
}

enum LighthouseModel: String, CaseIterable, Identifiable {
    case chatGPT
    case gemini
    case claude
    case grok
    // Every other /models provider (LighthouseMoreModels); offered only while its switch is on.
    case more

    var id: String {
        rawValue
    }

    // What the pickers offer: the four direct providers, and More models when it has any.
    static var available: [LighthouseModel] {
        let direct: [LighthouseModel] = [.chatGPT, .gemini, .claude, .grok]
        return LighthouseMoreModels.models(in: LighthouseCatalogue.shared.catalogue).isEmpty ? direct : direct + [.more]
    }

    var displayName: String {
        switch self {
        case .chatGPT: "ChatGPT"
        case .gemini: "Gemini"
        case .claude: "Claude"
        case .grok: "Grok"
        case .more: LighthouseMoreModels.title
        }
    }

    // The tier pill: the provider before a tier the catalogue names bare ("Gemini 3.8 Flash",
    // "Claude Sonnet 5.5"); names that already carry it ("GPT-6.1 Sol", "Grok 4.3") stay as they are.
    func pillName(_ tier: LighthouseModelTier) -> String {
        switch self {
        case .gemini, .claude:
            tier.name.hasPrefix(displayName) ? tier.name : "\(displayName) \(tier.name)"
        case .chatGPT, .grok, .more:
            tier.name
        }
    }

    var providerKey: String {
        switch self {
        case .chatGPT: "openai"
        case .gemini: "gemini"
        case .claude: "claude"
        case .grok: "grok"
        case .more: "more"
        }
    }

    var tint: Color {
        switch self {
        case .chatGPT: .lighthouseGptTint
        case .gemini: .lighthouseGeminiTint
        case .claude: .lighthouseClaudeTint
        case .grok: .lighthouseGrokTint
        case .more: .defaultLighthouseBlue
        }
    }

    // More models has no artwork yet (needs-design): its views draw LighthouseMoreModelsGlyph instead.
    var hasArtwork: Bool {
        self != .more
    }

    var imageName: String {
        switch self {
        case .chatGPT: ImageNames.lighthouseGptV5
        case .gemini: ImageNames.lighthouseGeminiV5
        case .claude: ImageNames.lighthouseClaudeV5
        case .grok: ImageNames.lighthouseGrokV5
        case .more: ""
        }
    }

    // The richer "tier" logo (icon on its coloured backdrop) — used only in the
    // Lighthouse input bar's model picker.
    var tierImageName: String {
        switch self {
        case .chatGPT: ImageNames.lighthouseGptTierV5
        case .gemini: ImageNames.lighthouseGeminiTierV5
        case .claude: ImageNames.lighthouseClaudeTierV5
        case .grok: ImageNames.lighthouseGrokTierV5
        case .more: ""
        }
    }

    var artworkImageName: String {
        hasArtwork ? tierImageName : ImageNames.lighthouseApiKeyTierV5
    }

    var wallpaperImageName: String {
        switch self {
        case .chatGPT: ImageNames.lighthouseGptWallpaperV5
        case .gemini: ImageNames.lighthouseGeminiWallpaperV5
        case .claude: ImageNames.lighthouseClaudeWallpaperV5
        case .grok: ImageNames.lighthouseGrokWallpaperV5
        case .more: ""
        }
    }

    // The server's `/models` list is the only source of ids.
    var tiers: [LighthouseModelTier] {
        if self == .more {
            return LighthouseMoreModels.models(in: LighthouseCatalogue.shared.catalogue).map { model in
                LighthouseModelTier(id: model.id, name: model.name, label: model.maker ?? model.label ?? "", modelId: model.id)
            }
        }
        return LighthouseCatalogue.shared.catalogue?.models(forProvider: providerKey).map { model in
            LighthouseModelTier(id: model.tier ?? model.id, name: model.name, label: model.label ?? "", modelId: model.id)
        } ?? []
    }

    // An empty id until the catalogue arrives, which no turn sends.
    var defaultTier: LighthouseModelTier {
        let served = LighthouseCatalogue.shared.catalogue?.defaultModel
        return tiers.first { $0.modelId == served } ?? tiers.first
            ?? LighthouseModelTier(id: rawValue, name: displayName, label: "", modelId: "")
    }

    // Turns name a model only once one was picked; until then the server's default applies.
    var isPicked: Bool {
        Self.hasPick || LocalStorage.lighthouseModelTiers[rawValue] != nil
    }

    static var hasPick: Bool {
        UserDefaults.standard.object(forKey: UserDefaultsKey.lighthouseSelectedModel.rawValue) != nil
    }

    // The picked model, else the one serving the server's default.
    static var current: LighthouseModel {
        if !hasPick,
           let provider = LighthouseCatalogue.shared.catalogue?.defaultProvider,
           let served = allCases.first(where: { $0.providerKey == provider }) {
            return served
        }
        let picked = LighthouseModel(rawValue: LocalStorage.lighthouseSelectedModel) ?? .chatGPT
        // More models picked earlier but no longer offered (switch off, none listed): back to the default's provider.
        guard picked != .more || available.contains(.more) else {
            let provider = LighthouseCatalogue.shared.catalogue?.defaultProvider
            return available.first { $0.providerKey == provider } ?? .chatGPT
        }
        return picked
    }

    func selectedTier() -> LighthouseModelTier {
        let stored = LocalStorage.lighthouseModelTiers
        if let tierId = stored[rawValue],
           let tier = tiers.first(where: { $0.id == tierId }) {
            return tier
        }
        return defaultTier
    }

    func saveTier(_ tier: LighthouseModelTier) {
        var stored = LocalStorage.lighthouseModelTiers
        stored[rawValue] = tier.id
        LocalStorage.lighthouseModelTiers = stored
    }
}


// How hard the model works on a reply, picked under the card in the model
// selector.
enum LighthouseSpeed: String, CaseIterable, Identifiable {
    case fast
    case thinking
    case adaptive

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .fast: "Fast"
        case .thinking: "Thinking"
        case .adaptive: "Adaptive"
        }
    }

    var subtitle: String {
        switch self {
        case .fast: "Fast and efficient"
        case .thinking: "For long answers"
        case .adaptive: "Adapts based on task"
        }
    }

    var symbol: String {
        switch self {
        case .fast: "hare.fill"
        case .thinking: "brain"
        case .adaptive: "sparkles"
        }
    }
}
