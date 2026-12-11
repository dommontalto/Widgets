//
//  Lighthouse.swift
//  Widgets
//

import Foundation

// The links Lighthouse sends (`links.py`): BrightOS://lighthouse, …/threads/<id>, …/settings, …/checkins,
// and …/new?prompt=<question>, a Temporary chat's way to carry a question into a normal one.
enum LighthouseLink: Equatable {
    case home
    case thread(String)
    case settings
    case checkIns
    case newChat(prompt: String?)

    init?(_ url: URL) {
        guard url.scheme?.lowercased() == "brightos", url.host()?.lowercased() == "lighthouse" else { return nil }
        let parts = url.pathComponents.filter { $0 != "/" }
        switch parts.first?.lowercased() {
        case nil: self = .home
        case "threads" where parts.count == 2: self = .thread(parts[1])
        case "settings": self = .settings
        case "checkins": self = .checkIns
        case "new":
            let prompt = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?.first { $0.name == "prompt" }?.value?.trimmingCharacters(in: .whitespacesAndNewlines)
            self = .newChat(prompt: prompt?.nonEmpty)
        default: return nil
        }
    }
}

private extension String {
    var nonEmpty: String? { isEmpty ? nil : self }
}
