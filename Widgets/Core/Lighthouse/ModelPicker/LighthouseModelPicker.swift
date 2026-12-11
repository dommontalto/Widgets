//
//  LighthouseModelPicker.swift
//  Bright
//
//  Created by Dom Montalto on 10/9/2026.
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI

// The model question and the carousel that answers it, shared by the
// onboarding and the selector so a switch later looks like the first choice.
struct LighthouseModelPicker: View {
    @Binding var activeIndex: Int?
    @Binding var selectedTiers: [String: BrightCarouselTier]
    // False while the page is off screen, so the cards and their tiers fade in
    // together as it arrives and out again as it goes.
    var isVisible = true
    var keys: [LighthouseOwnKey] = []
    var onDeleteKey: ((LighthouseOwnKey) -> Void)?
    @State private var showingAllModels = false

    var body: some View {
        VStack(spacing: .spacing0x) {
            BrightText(Constants.title, size: .heading)
                .padding(.top, .spacing12x)
                .padding(.horizontal, .spacing6x)

            Spacer(minLength: .spacing0x)

            BrightCarouselV5(
                items: LighthouseModelChoice.choices(keys: keys),
                activeIndex: $activeIndex,
                cardWidthRatio: Constants.cardWidthRatio,
                tiers: { choice in Self.tiers(for: choice, keys: keys) },
                selectedTiers: $selectedTiers
            ) { choice, width in
                card(for: choice, width: width)
            }
            .opacity(isVisible ? 1 : 0)
            .animation(.brightSnappy, value: isVisible)
            .onChange(of: selectedTiers[LighthouseModel.more.id]) { previous, tier in
                guard tier?.id == LighthouseMoreModels.showAllId else { return }
                // "Show all" isn't a model: keep the last pick until one is made in the sheet.
                selectedTiers[LighthouseModel.more.id] = previous
                showingAllModels = true
            }
            .sheet(isPresented: $showingAllModels) {
                LighthouseMoreModelsSheet(selectedId: selectedTiers[LighthouseModel.more.id]?.id) { model in
                    selectedTiers[LighthouseModel.more.id] = BrightCarouselTier(
                        id: model.id, name: model.name, label: model.maker ?? model.label ?? ""
                    )
                }
            }

            Spacer(minLength: .spacing0x)
            Spacer(minLength: .spacing0x)
        }
    }

    @ViewBuilder
    private func card(for choice: LighthouseModelChoice, width: CGFloat) -> some View {
        switch choice {
        case .model(.more):
            LighthouseMoreModelsCard(width: width, height: width * Constants.cardAspect)
        case let .model(model):
            Image(model.wallpaperImageName)
                .resizable()
                .scaledToFill()
                .frame(width: width, height: width * Constants.cardAspect)
                .clipShape(RoundedRectangle(cornerRadius: .screenCornerRadius))
                .overlay(alignment: .bottom) {
                    // The provider's models run on the person's key whichever card is chosen.
                    if let key = keys.first(where: { $0.isValid && $0.model == model }) {
                        LighthouseOwnKeyBadge(key: key)
                            .padding(.bottom, .spacing2x)
                    }
                }
        case let .ownKey(key):
            LighthouseOwnKeyCard(key: key, width: width, height: width * Constants.cardAspect, onDelete: onDeleteKey)
        case .apiKey:
            LighthouseApiKeyCard(width: width, height: width * Constants.cardAspect)
        }
    }

    static func tiers(for choice: LighthouseModelChoice, keys: [LighthouseOwnKey]) -> [BrightCarouselTier] {
        let covered = Set(keys.filter(\.isValid).flatMap(\.models))
        switch choice {
        case .model(.more):
            // The first few in the menu, maker beside each; the rest behind "Show all", grouped by maker.
            let all = LighthouseModel.more.tiers.map { BrightCarouselTier(id: $0.id, name: $0.name, label: $0.label) }
            guard all.count > LighthouseMoreModels.shownInMenu else { return all }
            return Array(all.prefix(LighthouseMoreModels.shownInMenu))
                + [BrightCarouselTier(id: LighthouseMoreModels.showAllId, name: LighthouseMoreModels.showAllTitle, label: "\(all.count)")]
        case let .model(model):
            return model.tiers.map { tier in
                let label = covered.contains(tier.modelId) ? "\(tier.label) \(Constants.yourKeySuffix)" : tier.label
                return BrightCarouselTier(id: tier.id, name: tier.name, label: label)
            }
        case let .ownKey(key):
            guard key.isValid, let model = key.model else { return [] }
            return model.tiers.filter { key.models.contains($0.modelId) }
                .map { BrightCarouselTier(id: $0.id, name: $0.name, label: $0.label) }
        case .apiKey:
            return []
        }
    }

    // The tiers the carousel shows, keyed by model id, seeded from what each
    // model last had chosen.
    static func storedTiers(keys: [LighthouseOwnKey] = []) -> [String: BrightCarouselTier] {
        var tiers: [String: BrightCarouselTier] = [:]
        for model in LighthouseModel.allCases {
            let tier = model.selectedTier()
            tiers[model.id] = BrightCarouselTier(id: tier.id, name: tier.name, label: tier.label)
        }
        // A key's card shows the tier in use when its model runs on the key, else the one it selects.
        for key in keys where key.isValid {
            let current = key.model?.selectedTier()
            let picked = current.flatMap { key.models.contains($0.modelId) ? BrightCarouselTier(id: $0.id, name: $0.name, label: $0.label) : nil }
            if let tier = tier(for: key, picked: picked) {
                tiers[LighthouseModelChoice.ownKey(key).id] = BrightCarouselTier(id: tier.id, name: tier.name, label: tier.label)
            }
        }
        return tiers
    }

    static func save(_ tiers: [String: BrightCarouselTier]) {
        for model in LighthouseModel.allCases {
            if let tier = tiers[model.id],
               let match = model.tiers.first(where: { $0.id == tier.id }) {
                model.saveTier(match)
            }
        }
    }

    static func choice(at index: Int?, keys: [LighthouseOwnKey] = []) -> LighthouseModelChoice {
        let choices = LighthouseModelChoice.choices(keys: keys)
        return choices[min(max(index ?? 0, 0), choices.count - 1)]
    }

    static func model(at index: Int?, keys: [LighthouseOwnKey] = []) -> LighthouseModel {
        choice(at: index, keys: keys).model ?? .chatGPT
    }

    // A model on the person's key opens on its key's card, so the choice reads back as it was made.
    static func index(of model: LighthouseModel, keys: [LighthouseOwnKey] = []) -> Int {
        let choices = LighthouseModelChoice.choices(keys: keys)
        if let key = keys.first(where: { $0.isValid && $0.model == model && $0.models.contains(model.selectedTier().modelId) }),
           let index = choices.firstIndex(of: .ownKey(key)) {
            return index
        }
        return choices.firstIndex { $0.model == model } ?? 0
    }

    static func pick(
        at index: Int?,
        keys: [LighthouseOwnKey],
        tiers: inout [String: BrightCarouselTier]
    ) -> LighthouseModelPick {
        switch choice(at: index, keys: keys) {
        case let .model(model):
            return .model(model)
        case .apiKey:
            return .addKey
        case let .ownKey(key):
            guard key.isValid, let model = select(key, picked: tiers[LighthouseModelChoice.ownKey(key).id], tiers: &tiers)
            else { return .replaceKey(key) }
            return .model(model)
        }
    }

    // Saves the key's tier as its model's, so the card choice outlasts the carousel's own tier save.
    static func select(
        _ key: LighthouseOwnKey,
        picked: BrightCarouselTier? = nil,
        tiers: inout [String: BrightCarouselTier]
    ) -> LighthouseModel? {
        guard let model = key.model, let tier = tier(for: key, picked: picked) else { return nil }
        model.saveTier(tier)
        tiers[model.id] = BrightCarouselTier(id: tier.id, name: tier.name, label: tier.label)
        return model
    }

    static func tier(for key: LighthouseOwnKey, picked: BrightCarouselTier?) -> LighthouseModelTier? {
        guard let model = key.model else { return nil }
        let covered = model.tiers.filter { key.models.contains($0.modelId) }
        return covered.first { $0.id == picked?.id }
            ?? covered.first { $0.modelId == key.defaultModel }
            ?? covered.first
    }

    private enum Constants {
        static let title = "Which LLM would you like to use?"
        static let cardWidthRatio: CGFloat = 0.46
        static let cardAspect: CGFloat = 1.25
        static let yourKeySuffix = "· your key"
    }
}

enum LighthouseModelPick {
    case model(LighthouseModel)
    case addKey
    case replaceKey(LighthouseOwnKey)
}

// A saved key's card: its provider's model card, badged as the person's key.
struct LighthouseOwnKeyCard: View {
    let key: LighthouseOwnKey
    let width: CGFloat
    let height: CGFloat
    var onDelete: ((LighthouseOwnKey) -> Void)?

    var body: some View {
        Group {
            if let model = key.model {
                Image(model.wallpaperImageName)
                    .resizable()
                    .scaledToFill()
                    .opacity(key.isValid ? 1 : Constants.brokenOpacity)
            } else {
                Color.clear.modifier(BrightGlassEffectV5(shape: .roundedRect, cornerRadius: .screenCornerRadius))
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: .screenCornerRadius))
        .overlay(alignment: .bottom) {
            LighthouseOwnKeyBadge(key: key)
                .padding(.horizontal, .spacing105x)
                .padding(.bottom, .spacing2x)
        }
        .overlay(alignment: .topTrailing) {
            if let onDelete {
                // The app's own close control, as on the selector's top-right; deleting asks first.
                BrightRoundButton(systemImage: Constants.deleteSymbol, size: .small) { onDelete(key) }
                    .padding(.spacing105x)
                    .accessibilityLabel("\(Constants.deletePrefix) \(key.label) \(Constants.deleteSuffix)")
                    .accessibilityIdentifier("lighthouse.ownKey.delete.\(key.provider)")
            }
        }
        .accessibilityIdentifier("lighthouse.ownKey.\(key.provider)")
    }

    private enum Constants {
        static let brokenOpacity: Double = 0.45
        static let deleteSymbol = "xmark"
        static let deletePrefix = "Delete"
        static let deleteSuffix = "key"
    }
}

// "Your key · ····BQAA" on every card that runs on the person's key; a broken key shows why instead.
struct LighthouseOwnKeyBadge: View {
    let key: LighthouseOwnKey

    var body: some View {
        HStack(spacing: .spacing1x) {
            Image(systemName: key.isValid ? Constants.keySymbol : Constants.brokenSymbol)
                .font(.standard(size: .body4, weight: .regular))
                .foregroundStyle(key.isValid ? Color.textColor : Color.defaultOrange)

            BrightText(key.isValid ? "\(Constants.yourKey) · ····\(key.last4)" : (key.reason ?? Constants.notWorking),
                       size: .body4, color: key.isValid ? .textColor : .defaultOrange)
                .lineLimit(Constants.lines)
        }
        .padding(.horizontal, .spacing105x)
        .padding(.vertical, .spacing05x + .spacing025x)
        // A solid card fill, not glass: it stays readable on every wallpaper in light and dark.
        .background(Capsule().fill(Color.defaultCards))
        .accessibilityElement(children: .combine)
    }

    private enum Constants {
        static let keySymbol = "key.fill"
        static let brokenSymbol = "exclamationmark.triangle.fill"
        static let yourKey = "Your key"
        static let notWorking = "This key isn't working."
        static let lines = 2
    }
}

struct LighthouseApiKeyCard: View {
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        VStack(spacing: .spacing3x) {
            Image(systemName: LighthouseModelChoice.apiKeySymbol)
                .font(.system(size: Constants.glyphSize, weight: .regular))
                .foregroundStyle(Color.textColor)

            BrightText(Constants.title, size: .body1)
        }
        .frame(width: width, height: height)
        .modifier(BrightGlassEffectV5(shape: .roundedRect, cornerRadius: .screenCornerRadius))
    }

    private enum Constants {
        static let title = "Use your API key"
        static let glyphSize: CGFloat = 36
    }
}
