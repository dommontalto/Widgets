//
//  AppStubs.swift
//  Widgets
//

import Foundation
import OSLog

enum LocalStorage {
    static var brightReorderOrders: [String: [String]] {
        get { UserDefaults.standard.dictionary(forKey: "brightReorderOrders") as? [String: [String]] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: "brightReorderOrders") }
    }

    static var labRegion: String? {
        get { UserDefaults.standard.string(forKey: "labRegion") }
        set { UserDefaults.standard.set(newValue, forKey: "labRegion") }
    }

    static var lighthouseCustomPrompts: [String] {
        get { UserDefaults.standard.stringArray(forKey: UserDefaultsKey.lighthouseCustomPrompts.rawValue) ?? [] }
        set { UserDefaults.standard.set(newValue, forKey: UserDefaultsKey.lighthouseCustomPrompts.rawValue) }
    }

    static var lighthouseSelectedModel: String {
        get { UserDefaults.standard.string(forKey: UserDefaultsKey.lighthouseSelectedModel.rawValue) ?? LighthouseModel.chatGPT.rawValue }
        set { UserDefaults.standard.set(newValue, forKey: UserDefaultsKey.lighthouseSelectedModel.rawValue) }
    }

    static var lighthouseModelTiers: [String: String] {
        get { UserDefaults.standard.dictionary(forKey: UserDefaultsKey.lighthouseModelTiers.rawValue) as? [String: String] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: UserDefaultsKey.lighthouseModelTiers.rawValue) }
    }

    // The demo account isn't a lifetime member.
    static var lifetimeUserNumber: Int? { nil }
}

enum UserDefaultsKey: String {
    case lighthouseApiKey
    case lighthouseSelectedModel
    case lighthouseModelTiers
    case lighthouseCustomPrompts
    case lighthouseMoreModels
    case lighthouseMoreModelsDisclosure
    case lighthouseConsent
}

// The signed-in person; the demo has one fixed account.
final class UserSessionDetails {
    static let shared = UserSessionDetails()
    let userUid = "demo-user"
}

enum BrightEnvironment {
    static let isStaging = true
}

// A screen in the app, as a link block or notice step names it.
struct BrightLinkTarget: Decodable, Equatable, Hashable, Sendable {
    let path: String
    var params: [String: String] = [:]

    init(path: String, params: [String: String] = [:]) {
        self.path = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        self.params = params
    }

    private enum CodingKeys: String, CodingKey {
        case path, params
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(path: try container.decode(String.self, forKey: .path),
                  params: (try? container.decodeIfPresent([String: String].self, forKey: .params)) ?? [:])
    }
}

typealias HealthWidgetKind = HealthWidgetKindV5

typealias TabBarTab = MainDockTab

@discardableResult
func Log(_ message: @autoclosure () -> String) -> String {
    let text = message()
    Logger(subsystem: Bundle.main.bundleIdentifier ?? "Widgets", category: "App").info("\(text, privacy: .public)")
    return text
}

enum BrightScreenLog {
    static func record(_ line: String) {
        Log(line)
    }
}
