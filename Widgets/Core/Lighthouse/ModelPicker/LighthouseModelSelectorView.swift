//
//  LighthouseModelSelectorView.swift
//  Bright
//
//  Created by Dom Montalto on 3/9/2026.
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI

// Closing without choosing still keeps any tier changes.
struct LighthouseModelSelectorView: View {
    let currentModel: LighthouseModel
    let keys: LighthouseKeysModel?
    let onModelSelected: (LighthouseModel) -> Void
    let onApiKeySaved: (String) -> Void
    let onSpeedPicked: (LighthouseSpeed) -> Void
    var sourceFrame: CGRect?
    var onReturned: () -> Void = {}

    @Environment(\.dismiss) private var dismiss

    @State private var selection: LighthouseModelChoice
    @State private var showingAllModels = false
    @State private var speed: LighthouseSpeed
    @State private var selectedTiers: [String: BrightCarouselTier]
    @State private var isEnteringKey = false
    @State private var replacing: LighthouseOwnKey?
    @State private var deleting: LighthouseOwnKey?
    @State private var isShowing = false
    @State private var hasLanded = false
    @State private var showsContent = false
    @State private var showsCopy = true
    @State private var glow: Double = .zero
    @State private var isClosing = false

    init(
        currentModel: LighthouseModel = .chatGPT,
        keys: LighthouseKeysModel? = nil,
        speed: LighthouseSpeed = .adaptive,
        sourceFrame: CGRect? = nil,
        onReturned: @escaping () -> Void = {},
        onSpeedPicked: @escaping (LighthouseSpeed) -> Void = { _ in },
        onApiKeySaved: @escaping (String) -> Void = { _ in },
        onModelSelected: @escaping (LighthouseModel) -> Void = { _ in }
    ) {
        self.currentModel = currentModel
        self.keys = keys
        self.sourceFrame = sourceFrame
        self.onReturned = onReturned
        _speed = State(initialValue: speed)
        self.onSpeedPicked = onSpeedPicked
        self.onApiKeySaved = onApiKeySaved
        self.onModelSelected = onModelSelected
        let saved = keys?.keys ?? []
        _selection = State(initialValue: LighthouseModelPicker.choice(at: LighthouseModelPicker.index(of: currentModel, keys: saved), keys: saved))
        _selectedTiers = State(initialValue: LighthouseModelPicker.storedTiers(keys: keys?.keys ?? []))
    }

    var body: some View {
        ZStack {
            veil
            selector
                .opacity(showsContent ? .opaque : .zero)
            if showsCopy, let sourceFrame {
                flyingLogo(from: sourceFrame)
            }
        }
        .ignoresSafeArea(.keyboard)
        .presentationBackground(.clear)
        .onAppear(perform: enter)
    }

    private var veil: some View {
        Rectangle()
            .fill(.ultraThinMaterial)
            .overlay { Color.defaultOverlayDim }
            .ignoresSafeArea()
            .opacity(isShowing ? .opaque : .zero)
    }

    private func flyingLogo(from source: CGRect) -> some View {
        GeometryReader { proxy in
            let landing = CGPoint(
                x: proxy.size.width - LighthouseModelWheel.selectedLogoTrailing,
                y: proxy.size.height / 2
            )
            let size = hasLanded ? LighthouseModelWheel.selectedLogoSize : source.width
            LighthouseModelLogo(model: currentModel, size: size)
                .modifier(LighthouseModelGlow(color: currentModel.tint, amount: isClosing ? glow : .zero))
                .position(hasLanded ? landing : CGPoint(x: source.midX, y: source.midY))
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private func enter() {
        withAnimation(.easeIn(duration: Constants.fadeDuration)) { isShowing = true }
        guard sourceFrame != nil else {
            showsCopy = false
            withAnimation(.easeIn(duration: Constants.fadeDuration)) { showsContent = true }
            return
        }
        withAnimation(.snappy(duration: Constants.flyDuration)) {
            hasLanded = true
        } completion: {
            withAnimation(.easeInOut(duration: Constants.fadeDuration)) {
                showsContent = true
                glow = .opaque
            } completion: {
                showsCopy = false
                withAnimation(.easeOut(duration: Constants.glowFadeDuration).delay(Constants.glowHold)) { glow = .zero }
            }
        }
    }

    private func close() {
        guard !isClosing else { return }
        isClosing = true
        guard sourceFrame != nil else {
            withAnimation(.easeOut(duration: Constants.fadeDuration)) {
                isShowing = false
                showsContent = false
            } completion: {
                dismissInstantly()
            }
            return
        }
        hasLanded = true
        showsCopy = true
        withAnimation(.easeInOut(duration: Constants.fadeDuration)) {
            glow = .opaque
            showsContent = false
        } completion: {
            withAnimation(.easeOut(duration: Constants.fadeDuration)) {
                isShowing = false
            }
            withAnimation(.easeInOut(duration: Constants.returnDuration)) {
                hasLanded = false
            } completion: {
                showsCopy = false
                onReturned()
                dismissInstantly()
            }
        }
    }

    private func dismissInstantly() {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { dismiss() }
    }

    private var selector: some View {
        NavigationStack {
            ZStack {
                LighthouseModelWheel(choices: choices, selection: $selection, slidesIn: sourceFrame == nil, glow: glow)
                    .overlay(alignment: .leading) {
                        tierMenu
                            .padding(.leading, .spacing5x)
                            .opacity(showsTierMenu ? .opaque : .zero)
                            .allowsHitTesting(showsTierMenu)
                            .animation(.brightSnappy, value: selection)
                    }
                    .ignoresSafeArea()

                controls
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea(.keyboard)
            .containerBackground(.clear, for: .navigation)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        choose()
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundStyle(Color.textColor)
                    }
                }
            }
        }
        .ignoresSafeArea(.keyboard)
        .sheet(isPresented: $showingAllModels) {
            LighthouseMoreModelsSheet(selectedId: selectedTiers[LighthouseModel.more.id]?.id) { model in
                selectedTiers[LighthouseModel.more.id] = BrightCarouselTier(
                    id: model.id, name: model.name, label: model.maker ?? model.label ?? ""
                )
            }
        }
        .lighthouseApiKeyAlert(isPresented: $isEnteringKey, keys: keys, replacing: replacing) { key in
            // A confirmed save selects the new key's default model.
            if key.isEmpty, let saved = keys?.lastSaved,
               let model = LighthouseModelPicker.select(saved, tiers: &selectedTiers) {
                onModelSelected(model)
            } else {
                onApiKeySaved(key)
            }
            close()
        }
        .alert(
            deleting.map { "\(Constants.deletePrefix) \($0.label) \(Constants.deleteSuffix)" } ?? "",
            isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
            presenting: deleting
        ) { key in
            Button(String(localized: "Button.Cancel"), role: .cancel) {}
            Button(Constants.deleteAction, role: .destructive) { delete(key) }
                .tint(.defaultRed)
        } message: { _ in
            Text(Constants.deleteDetail)
        }
        .onChange(of: speed) { _, picked in onSpeedPicked(picked) }
        .onDisappear { LighthouseModelPicker.save(selectedTiers) }
    }

    private func delete(_ key: LighthouseOwnKey) {
        guard let keys else { return }
        Task {
            await keys.delete(provider: key.provider)
            // The dial loses a row; land on adding a key rather than a neighbour.
            selection = .apiKey
        }
    }

    private var savedKeys: [LighthouseOwnKey] {
        keys?.keys ?? []
    }

    private var choices: [LighthouseModelChoice] {
        LighthouseModelChoice.choices(keys: savedKeys)
    }

    private var tiers: [BrightCarouselTier] {
        LighthouseModelPicker.tiers(for: selection, keys: savedKeys)
    }

    private var deletableKey: LighthouseOwnKey? {
        keys == nil ? nil : selection.ownKey
    }

    private var showsTierMenu: Bool {
        !tiers.isEmpty || deletableKey != nil
    }

    private var controls: some View {
        VStack(spacing: .spacing0x) {
            Spacer(minLength: .spacing0x)
                .allowsHitTesting(false)

            BrightPillButton(Constants.chooseTitle, buttonSize: .large, onTapCallback: choose)
                .padding(.bottom, .spacing8x)
        }
    }

    private var tierMenu: some View {
        let selected = selectedTiers[selection.id] ?? tiers.first
        return Menu {
            ForEach(tiers) { tier in
                Button {
                    if tier.id == LighthouseMoreModels.showAllId {
                        showingAllModels = true
                    } else {
                        selectedTiers[selection.id] = tier
                    }
                } label: {
                    Label {
                        Text("\(tier.name) — \(tier.label)")
                    } icon: {
                        if tier.id == selected?.id {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }

            if let key = deletableKey {
                Divider()

                Button(Constants.deleteAction, systemImage: "trash", role: .destructive) {
                    deleting = key
                }
                .tint(.defaultRed)
            }
        } label: {
            HStack(spacing: .spacing1x) {
                BrightText(selected?.name ?? deletableKey?.label ?? " ", size: .subheading2)
                    .lineLimit(1)
                    .contentTransition(.numericText())
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.semiLightTextColor)
            }
            .animation(.brightBouncy, value: selected?.id)
            .contentShape(Rectangle())
        }
    }

    private func choose() {
        switch LighthouseModelPicker.pick(at: choices.firstIndex(of: selection), keys: savedKeys, tiers: &selectedTiers) {
        case let .model(model):
            onModelSelected(model)
            close()
        case .addKey:
            replacing = nil
            isEnteringKey = true
        case let .replaceKey(key):
            replacing = key
            isEnteringKey = true
        }
    }

    private enum Constants {
        static let chooseTitle = "Choose"
        static let fadeDuration: TimeInterval = 0.18
        static let flyDuration: TimeInterval = 0.25
        static let returnDuration: TimeInterval = 0.28
        static let glowHold: TimeInterval = 2
        static let glowFadeDuration: TimeInterval = 1
        static let deletePrefix = "Delete your"
        static let deleteSuffix = "key?"
        static let deleteAction = "Delete Key"
        static let deleteDetail = "Lighthouse deletes it from Bright's servers. Its models go back to Bright's key, which counts toward your weekly limit."
    }
}

struct LighthouseModelLogo: View {
    let model: LighthouseModel
    let size: CGFloat

    var body: some View {
        Group {
            if model.hasArtwork {
                Image(model.tierImageName)
                    .resizable()
                    .scaledToFill()
            } else {
                LighthouseMoreModelsGlyph(size: size, maker: model.selectedTier().label)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .lighthouseModelSheen(model.tint)
    }
}

#Preview {
    LighthouseModelSelectorView()
}
