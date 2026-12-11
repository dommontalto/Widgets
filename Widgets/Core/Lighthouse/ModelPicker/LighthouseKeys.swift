//
//  LighthouseKeys.swift
//  Bright
//
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import Foundation

// A saved own API key as `GET /keys` lists it: never the key, only its last four characters.
struct LighthouseOwnKey: Decodable, Hashable, Sendable {
    let provider: String
    let last4: String
    // `valid`, `invalid` or `not_usable`.
    let status: String
    // Why the key can't be used, in the server's words; null when it works.
    let reason: String?
    let addedAt: String?
    let checkedAt: String?
    let name: String?
    // The `/models` provider id (`openai`, `gemini`, `claude`, `grok`): the icon the app already draws.
    let icon: String?
    let models: [String]
    let defaultModel: String?
    // Absent for a mode with no model on this key: that mode runs on Bright's key.
    let modes: [String: String]

    private enum CodingKeys: String, CodingKey {
        case provider, last4, status, reason, name, icon, models, modes
        case addedAt = "added_at"
        case checkedAt = "checked_at"
        case defaultModel = "default_model"
        case catalogueProvider = "catalogue_provider"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        provider = try container.decode(String.self, forKey: .provider)
        last4 = try container.decode(String.self, forKey: .last4)
        status = try container.decode(String.self, forKey: .status)
        reason = try container.decodeIfPresent(String.self, forKey: .reason)
        addedAt = try container.decodeIfPresent(String.self, forKey: .addedAt)
        checkedAt = try container.decodeIfPresent(String.self, forKey: .checkedAt)
        name = try container.decodeIfPresent(String.self, forKey: .name)
        icon = try container.decodeIfPresent(String.self, forKey: .icon)
            ?? container.decodeIfPresent(String.self, forKey: .catalogueProvider)
        models = (try? container.decodeIfPresent([String].self, forKey: .models)) ?? []
        defaultModel = try container.decodeIfPresent(String.self, forKey: .defaultModel)
        let modes = (try? container.decodeIfPresent([String: String?].self, forKey: .modes)) ?? [:]
        self.modes = modes.compactMapValues { $0 }
    }

    var isValid: Bool { status == "valid" }

    var label: String { name ?? Self.label(provider) }

    var model: LighthouseModel? {
        let catalogue = icon ?? Self.catalogueProvider(provider)
        return LighthouseModel.allCases.first { $0.providerKey == catalogue }
    }

    var title: String { "\(label) \(Constants.yourKeySuffix)" }

    var statusLine: String {
        if isValid { return "\(Constants.ready) · ····\(last4)" }
        return reason ?? Constants.notWorking
    }

    var summary: String {
        let name = "\(label) key ending \(last4)"
        guard let reason, !reason.isEmpty else { return name }
        return "\(name): \(reason)"
    }

    var addedDate: Date? { addedAt.flatMap { Date(lighthouseISO: $0) } }

    static func label(_ provider: String) -> String {
        switch provider {
        case "openai": "OpenAI"
        case "google": "Google"
        case "xai": "xAI"
        case "anthropic": "Anthropic"
        default: provider.capitalized
        }
    }

    // A key from before BKX, listed without its icon id.
    static func catalogueProvider(_ provider: String) -> String {
        switch provider {
        case "google": "gemini"
        case "xai": "grok"
        case "anthropic": "claude"
        default: provider
        }
    }

    private enum Constants {
        static let yourKeySuffix = "· your key"
        static let ready = "Ready"
        static let notWorking = "This key isn't working."
    }
}

struct LighthouseOwnKeyList: Decodable, Equatable, Sendable {
    let keys: [LighthouseOwnKey]
}

// `POST /keys`: the provider is left out, so the server reads it from the key's prefix.
struct LighthouseSaveKey: Encodable, Sendable {
    let key: String
}

// The key goes to the server and is never kept in the app: not in UserDefaults, the Keychain or a log.
@MainActor @Observable
final class LighthouseKeysModel {
    private let client: LighthouseClient
    private(set) var keys: [LighthouseOwnKey] = []
    // The last save's or delete's problem, in the server's words where it gave any.
    private(set) var problem: String?
    private(set) var confirmation: String?
    // The key just saved and checked, whose default model a confirmed save selects.
    private(set) var lastSaved: LighthouseOwnKey?

    init(client: LighthouseClient) {
        self.client = client
    }

    // A key kept by an earlier version in plain UserDefaults is removed without being sent anywhere.
    static func forgetStoredKey(_ defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: UserDefaultsKey.lighthouseApiKey.rawValue)
    }

    // What the alert's message says: the problem, else each saved key, else nil for the alert's own text.
    var message: String? {
        if let problem { return problem }
        guard !keys.isEmpty else { return nil }
        return keys.map(\.summary).joined(separator: "\n")
    }

    var validKeys: [LighthouseOwnKey] { keys.filter(\.isValid) }

    func key(for model: LighthouseModel) -> LighthouseOwnKey? {
        keys.first { $0.model == model }
    }

    func covers(modelID: String) -> Bool {
        validKeys.contains { $0.models.contains(modelID) }
    }

    func covers(speed: LighthouseSpeed, model: LighthouseModel) -> Bool {
        guard let key = key(for: model), key.isValid else { return false }
        return key.modes[speed.rawValue] != nil
    }

    // Keeps a save's problem, so the alert reopened after it still says why.
    func load() async {
        do {
            keys = try await client.ownKeys().keys
        } catch {
            problem = problem ?? Self.text(for: error)
        }
    }

    func dismissProblem() {
        problem = nil
    }

    func dismissConfirmation() {
        confirmation = nil
    }

    func save(_ key: String) async -> Bool {
        problem = nil
        confirmation = nil
        do {
            let saved = try await client.saveOwnKey(LighthouseSaveKey(key: key))
            keys = keys.filter { $0.provider != saved.provider } + [saved]
            guard saved.isValid else {
                problem = saved.summary
                return false
            }
            lastSaved = saved
            confirmation = Self.confirmation(for: saved)
            return true
        } catch {
            problem = Self.text(for: error)
            return false
        }
    }

    func delete(provider: String) async {
        problem = nil
        do {
            try await client.deleteOwnKey(provider: provider)
            keys.removeAll { $0.provider == provider }
        } catch LighthouseError.notFound {
            // Already gone: the list just catches up.
            keys.removeAll { $0.provider == provider }
        } catch {
            problem = Self.text(for: error)
        }
    }

    static func confirmation(for key: LighthouseOwnKey) -> String {
        let count = key.models.count
        let models = count == 1 ? Constants.oneModel : "\(count) \(Constants.models)"
        return "\(key.label) \(Constants.savedSuffix) \(models) \(Constants.willUseIt)"
    }

    static func text(for error: Error) -> String {
        switch error as? LighthouseError ?? .transport {
        case .tooSoon: Constants.tooManyTries
        case let .forbidden(message): message ?? Constants.unavailable
        case let other: other.userMessage
        }
    }

    private enum Constants {
        static let savedSuffix = "key saved."
        static let oneModel = "1 model"
        static let models = "models"
        static let willUseIt = "will use it."
        static let tooManyTries = "Too many tries; try again in an hour"
        static let unavailable = "Using your own API key isn't available yet."
    }
}
