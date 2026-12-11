//
//  LighthouseMoreModels.swift
//  Bright
//
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI

// "More models": every /models provider beyond the four direct ones (OpenRouter today), behind a switch.
enum LighthouseMoreModels {
    static let directProviders: Set<String> = ["openai", "gemini", "claude", "grok"]

    // On by default in Dev builds, off in Production debug builds; Lighthouse settings or `-LighthouseMoreModels` changes it.
    nonisolated(unsafe) static var isOnForTesting: Bool?

    static var isOn: Bool {
        if let isOnForTesting { return isOnForTesting }
        let key = UserDefaultsKey.lighthouseMoreModels.rawValue
        let chosen = UserDefaults.standard.object(forKey: key) == nil ? nil : UserDefaults.standard.bool(forKey: key)
        if BrightEnvironment.isStaging { return chosen ?? true }
        #if DEBUG
        return chosen ?? false
        #else
        return false
        #endif
    }

    static func setOn(_ isOn: Bool) {
        UserDefaults.standard.set(isOn, forKey: UserDefaultsKey.lighthouseMoreModels.rawValue)
    }

    static func models(in catalogue: LighthouseModelCatalogue?) -> [LighthouseModelCatalogue.Model] {
        guard let catalogue else { return [] }
        let extra = catalogue.providers.filter { !directProviders.contains($0.id) }
        let models = extra.flatMap { provider in provider.models.filter { $0.offeredForChat ?? true } }
        if !isOn, !models.isEmpty {
            Log("Lighthouse: \(models.count) models from \(extra.map(\.id).joined(separator: ", ")) hidden (More models is off)")
        }
        return isOn ? models : []
    }

    // Models grouped by maker, makers in catalogue order; a model without one goes under its provider's label.
    static func groups(in catalogue: LighthouseModelCatalogue?) -> [(maker: String, models: [LighthouseModelCatalogue.Model])] {
        guard let catalogue else { return [] }
        var order: [String] = []
        var grouped: [String: [LighthouseModelCatalogue.Model]] = [:]
        for provider in catalogue.providers where !directProviders.contains(provider.id) {
            for model in provider.models where model.offeredForChat ?? true {
                let maker = model.maker ?? provider.label ?? provider.id.capitalized
                if grouped[maker] == nil { order.append(maker) }
                grouped[maker, default: []].append(model)
            }
        }
        return isOn ? order.map { ($0, grouped[$0] ?? []) } : []
    }

    static func isMoreModel(_ id: String?, in catalogue: LighthouseModelCatalogue?) -> Bool {
        guard let id else { return false }
        return models(in: catalogue).contains { $0.id == id }
    }

    // The disclosure, once per person on this device: there's no server setting for it yet.
    static var hasAcceptedDisclosure: Bool {
        hasAcceptedDisclosure(uid: UserSessionDetails.shared.userUid)
    }

    static func hasAcceptedDisclosure(uid: String) -> Bool {
        accepted.contains(uid)
    }

    static func acceptDisclosure(uid: String = UserSessionDetails.shared.userUid) {
        var people = accepted
        people.insert(uid)
        UserDefaults.standard.set(Array(people), forKey: UserDefaultsKey.lighthouseMoreModelsDisclosure.rawValue)
    }

    private static var accepted: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: UserDefaultsKey.lighthouseMoreModelsDisclosure.rawValue) ?? [])
    }

    static let title = "More models"
    static let symbol = "square.grid.2x2"
    static let shownInMenu = 4
    static let showAllId = "more-models-show-all"
    static let showAllTitle = "Show all"
}

struct LighthouseMoreModelsPendingTurn: Identifiable {
    let id = UUID()
    let text: String
    let attachments: [BrightChatAttachment]
    let replyTo: String?
    let allowOnce: [String]?
}

// Placeholder icon until the designer's (needs-design: maker icons).
struct LighthouseMoreModelsGlyph: View {
    let size: CGFloat
    var maker: String?

    var body: some View {
        Group {
            if let initials = maker.map(Self.initials), !initials.isEmpty {
                Text(initials)
                    .font(.standard(size: .body3, weight: .medium))
                    .minimumScaleFactor(Constants.minScale)
            } else {
                Image(systemName: LighthouseMoreModels.symbol)
                    .font(.system(size: size * Constants.glyphRatio, weight: .regular))
            }
        }
        .foregroundStyle(Color.textColor)
        .frame(width: size, height: size)
        .modifier(BrightGlassEffectV5(shape: .roundedRect, cornerRadius: size * Constants.cornerRatio))
    }

    static func initials(_ maker: String) -> String {
        String(maker.split(separator: " ").prefix(2).compactMap(\.first)).uppercased()
    }

    private enum Constants {
        static let glyphRatio: CGFloat = 0.5
        static let cornerRatio: CGFloat = 0.24
        static let minScale: CGFloat = 0.6
    }
}

struct LighthouseMoreModelsCard: View {
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        VStack(spacing: .spacing3x) {
            Image(systemName: LighthouseMoreModels.symbol)
                .font(.system(size: Constants.glyphSize, weight: .regular))
                .foregroundStyle(Color.textColor)

            BrightText(LighthouseMoreModels.title, size: .body1)
        }
        .frame(width: width, height: height)
        .modifier(BrightGlassEffectV5(shape: .roundedRect, cornerRadius: .screenCornerRadius))
        .accessibilityIdentifier("lighthouse.moreModels.card")
    }

    private enum Constants {
        static let glyphSize: CGFloat = 36
    }
}

// Every model in the group, by maker. Picking one closes the sheet.
struct LighthouseMoreModelsSheet: View {
    let selectedId: String?
    let onPick: (LighthouseModelCatalogue.Model) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(LighthouseMoreModels.groups(in: LighthouseCatalogue.shared.catalogue), id: \.maker) { group in
                    Section(group.maker) {
                        ForEach(group.models, id: \.id) { model in
                            Button {
                                onPick(model)
                                dismiss()
                            } label: {
                                row(model, maker: group.maker)
                            }
                            .accessibilityIdentifier("lighthouse.moreModels.row.\(model.id)")
                        }
                    }
                }
            }
            .navigationTitle(LighthouseMoreModels.title)
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
    }

    private func row(_ model: LighthouseModelCatalogue.Model, maker: String) -> some View {
        HStack(spacing: .spacing2x) {
            LighthouseMoreModelsGlyph(size: Constants.glyphSize, maker: maker)

            VStack(alignment: .leading, spacing: .spacing05x) {
                BrightText(model.name, size: .body1)
                if let description = model.modelDescription ?? model.label {
                    BrightText(description, size: .body4, color: .semiLightTextColor)
                }
            }

            Spacer(minLength: .spacing0x)

            if model.id == selectedId {
                Image(systemName: Constants.tick)
                    .foregroundStyle(Color.textColor)
            }
        }
        .contentShape(Rectangle())
    }

    private enum Constants {
        static let glyphSize: CGFloat = 32
        static let tick = "checkmark"
    }
}

// Shown once per person before the first More models turn. DRAFT wording: OR8 provides the final text.
struct LighthouseMoreModelsDisclosureSheet: View {
    let onContinue: () -> Void
    let onNotNow: () -> Void

    var body: some View {
        LighthouseDisclosureLayout(
            title: Constants.title,
            message: Constants.body,
            continueTitle: Constants.continueTitle,
            notNowTitle: Constants.notNowTitle,
            identifier: Constants.identifier,
            onContinue: {
                LighthouseMoreModels.acceptDisclosure()
                onContinue()
            },
            onNotNow: onNotNow
        )
    }

    private enum Constants {
        static let title = "Before you use this model"
        static let body = "This model runs through OpenRouter, a US service. Your question and the health data Lighthouse "
            + "reads to answer it go to OpenRouter and to the company that runs the model, which may be outside Australia. "
            + "Bright only uses providers that don't keep or train on your data. DNA, mental health and medication, "
            + "cycle and file data are never sent to these models."
        static let continueTitle = "Continue"
        static let notNowTitle = "Not now"
        static let identifier = "lighthouse.moreModels.disclosure"
    }
}
