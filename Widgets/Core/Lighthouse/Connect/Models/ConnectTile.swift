//
//  ConnectTile.swift
//  Widgets
//

import SwiftUI

struct ConnectProvider: Identifiable, Hashable {
    let id: String
    let name: String
    let kind: String
    let practice: String
    let systemImage: String
    let tint: Color
    let nextVisit: Date?
    let earliest: Date
    let booksOnHotDoc: Bool

    var detail: String { "\(kind) · \(practice)" }
}

struct ConnectAction: Identifiable, Hashable {
    let title: String
    let systemImage: String
    // What Lighthouse is asked when it's tapped: nothing acts outside chat.
    let prompt: String

    var id: String { title }
}

struct ConnectTile: Identifiable, Hashable {
    let id: String
    let name: String
    let systemImage: String
    let tint: Color
    var value: String?
    var caption: String?
    let prompt: String
}
