//
//  LighthouseModelChoice.swift
//  Bright
//
//  Created by Dom Montalto on 18/9/2026.
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import Foundation

enum LighthouseModelChoice: Identifiable, Hashable, CaseIterable {
    case apiKey
    case ownKey(LighthouseOwnKey)
    case model(LighthouseModel)

    static var allCases: [LighthouseModelChoice] {
        choices(keys: [])
    }

    // Adding a key first, then each saved key, then the models.
    static func choices(keys: [LighthouseOwnKey]) -> [LighthouseModelChoice] {
        [.apiKey] + keys.map(Self.ownKey) + LighthouseModel.available.map(Self.model)
    }

    var id: String {
        switch self {
        case .apiKey: Constants.apiKeyId
        case let .ownKey(key): "\(Constants.ownKeyPrefix)\(key.provider)"
        case let .model(model): model.id
        }
    }

    var model: LighthouseModel? {
        guard case let .model(model) = self else { return nil }
        return model
    }

    var ownKey: LighthouseOwnKey? {
        guard case let .ownKey(key) = self else { return nil }
        return key
    }

    static let apiKeySymbol = "key.icloud"
    static let apiKeyTitle = "API key"

    private enum Constants {
        static let apiKeyId = "api-key"
        static let ownKeyPrefix = "own-key-"
    }
}
