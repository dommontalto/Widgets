//
//  ConnectDemo.swift
//  Widgets
//

import SwiftUI

enum ConnectDemo {
    private static func day(_ offset: Int, _ hour: Int, _ minute: Int) -> Date {
        let calendar = Calendar.autoupdatingCurrent
        let start = calendar.startOfDay(for: .now)
        let day = calendar.date(byAdding: .day, value: offset, to: start) ?? start
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
    }

    static let providers: [ConnectProvider] = [
        ConnectProvider(id: "gp", name: "Dr Amelia Chen", kind: "GP", practice: "Carlton Family Practice",
                        systemImage: "stethoscope", tint: .defaultSkyBlue, nextVisit: day(2, 9, 40),
                        earliest: day(1, 8, 20), booksOnHotDoc: true),
        ConnectProvider(id: "physio", name: "Marcus Bell", kind: "Physio", practice: "Northside Physio",
                        systemImage: "figure.walk", tint: .defaultGreen, nextVisit: day(6, 14, 15),
                        earliest: day(1, 16, 30), booksOnHotDoc: true),
        ConnectProvider(id: "dentist", name: "Dr Priya Nair", kind: "Dentist", practice: "Lygon Dental",
                        systemImage: "mouth", tint: .defaultBrightViolet, nextVisit: day(19, 11, 0),
                        earliest: day(3, 10, 45), booksOnHotDoc: false),
    ]

    static func quickActions(isConnected: Bool) -> [ConnectAction] {
        var actions: [ConnectAction] = []
        if let first = providers.first {
            actions.append(ConnectAction(title: "Book with \(first.name)", systemImage: "calendar.badge.plus",
                                         prompt: "Book with \(first.name)"))
        }
        actions.append(ConnectAction(title: "My appointments", systemImage: "calendar",
                                     prompt: "What appointments do I have?"))
        if isConnected {
            actions.append(ConnectAction(title: "When my doctors are free", systemImage: "clock",
                                         prompt: "When are my doctors free?"))
            actions.append(ConnectAction(title: "Cancel an appointment", systemImage: "calendar.badge.minus",
                                         prompt: "Cancel my appointment"))
        }
        return actions
    }

    static func actions(for provider: ConnectProvider, isConnected: Bool) -> [ConnectAction] {
        var actions = [
            ConnectAction(title: "Book", systemImage: "calendar.badge.plus", prompt: "Book with \(provider.name)"),
        ]
        if provider.booksOnHotDoc, isConnected {
            actions.append(ConnectAction(title: "Earliest time", systemImage: "bolt",
                                         prompt: "Book the earliest time with \(provider.name)"))
        }
        if provider.nextVisit != nil {
            actions.append(ConnectAction(title: "Manage booking", systemImage: "calendar",
                                         prompt: "Show my appointments with \(provider.name)"))
        }
        actions.append(ConnectAction(title: "Edit", systemImage: "pencil",
                                     prompt: "Change \(provider.name)'s details in my care team"))
        return actions
    }

    static var earliestTiles: [ConnectTile] {
        providers.filter(\.booksOnHotDoc).map { provider in
            ConnectTile(
                id: "earliest-\(provider.id)",
                name: provider.name,
                systemImage: provider.systemImage,
                tint: provider.tint,
                value: provider.earliest.formatted(.brightTime),
                caption: provider.earliest.formatted(.brightDate),
                prompt: "Book the earliest time with \(provider.name)"
            )
        }
    }
}
