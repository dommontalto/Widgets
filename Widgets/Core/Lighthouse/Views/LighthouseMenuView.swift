//
//  LighthouseMenuView.swift
//  Widgets
//
//  Created by Dom Montalto on 10/9/2026.
//

import SwiftUI

// The page beside the chat: the model in use, check-ins and configurations,
// then the chats that came before, with settings tucked in the bottom corner.
struct LighthouseMenuView: View {
    let model: LighthouseModel
    let usesApiKey: Bool
    let onSwitchModel: () -> Void
    let onCheckIns: () -> Void
    let onConfigurations: () -> Void
    let onSettings: () -> Void
    let onNewChat: () -> Void

    @State private var historySort = HistorySort.newest
    @State private var searchText = ""
    @State private var searchRowHeight: CGFloat = .zero
    @State private var entries = LighthouseDemo.history
    // The chat being renamed, and the name being typed for it.
    @State private var renaming: LighthouseHistoryEntry?
    @State private var newTitle = ""
    @State private var usedFraction: Double = .zero

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: .spacing3x) {
                // Typing a search clears the way for the results; the card and
                // shortcuts come back as soon as the field is empty again.
                if !isSearching {
                    VStack(alignment: .leading, spacing: .spacing3x) {
                        modelRow
                        LighthouseUsageView(used: usedFraction)
                            .onAppear { usedFraction = Constants.demoUsage }
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))

                    shortcuts
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                history
            }
            .padding(.horizontal, .spacing3x)
            .padding(.top, .spacing2x)
            .animation(.brightSnappy, value: isSearching)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaPadding(.top, searchRowHeight)
        .brightSoftScrollEdgesV5()
        .overlay(alignment: .top) { searchRow }
        // A tap anywhere off the search field puts the keyboard away.
        .contentShape(Rectangle())
        .onTapGesture {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .safeAreaInset(edge: .bottom, spacing: .spacing0x) {
            bottomBar
        }
        .alert(Constants.renameTitle, isPresented: isRenaming) {
            TextField(Constants.renamePlaceholder, text: $newTitle)
            Button(Constants.saveTitle, action: commitRename)
            Button(Constants.cancelTitle, role: .cancel) { renaming = nil }
        }
    }

    private var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private var modelRow: some View {
        HStack(spacing: .spacing105x) {
            if usesApiKey {
                LighthouseApiKeyGlyph(size: Constants.tierImageSize)

                BrightText(LighthouseModelChoice.apiKeyTitle, size: .heading, color: .semiLightTextColor)
            } else {
                Image(model.tierImageName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: Constants.tierImageSize, height: Constants.tierImageSize)
                    .clipShape(Circle())
                    .lighthouseModelSheen(model.tint)

                BrightText(model.selectedTier().name, size: .heading, color: .semiLightTextColor)
            }

            Spacer(minLength: .spacing2x)

            BrightPillButton(Constants.switchTitle, buttonSize: .small, onTapCallback: onSwitchModel)
        }
    }

    private var shortcuts: some View {
        VStack(spacing: .spacing0x) {
            BrightDividerV5()
            shortcutRow(symbol: "person.badge.clock.fill", title: Constants.checkInTitle, action: onCheckIns)
            shortcutRow(symbol: "rectangle.3.group.fill", title: Constants.configurationsTitle, action: onConfigurations)
            shortcutRow(symbol: "gearshape.fill", title: Constants.settingsTitle, isLast: true, action: onSettings)
        }
    }

    private func shortcutRow(symbol: String, title: String, isLast: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: .spacing0x) {
                HStack(spacing: .spacing2x) {
                    Image(systemName: symbol)
                        .font(.standard(size: .subheading, weight: .regular))
                        .foregroundStyle(Color.textColor)
                        .frame(width: Constants.glyphWidth, alignment: .leading)

                    BrightText(title, size: .body1)

                    Spacer(minLength: .spacing2x)

                    Image(systemName: "chevron.right")
                        .font(.standard(size: .body1, weight: .medium))
                        .foregroundStyle(Color.lightTextColor)
                }
                .frame(height: Constants.rowHeight)

                if !isLast {
                    BrightDividerV5()
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var history: some View {
        VStack(spacing: .spacing0x) {
            HStack(spacing: .spacing2x) {
                Image(systemName: "clock")
                    .font(.standard(size: .subheading, weight: .regular))
                    .foregroundStyle(Color.textColor)
                    .frame(width: Constants.glyphWidth, alignment: .leading)

                BrightText(Constants.historyTitle, size: .body1)

                Spacer(minLength: .spacing2x)

                sortMenu
            }
            .frame(height: Constants.rowHeight)

            BrightDividerV5()

            ForEach(sortedHistory) { entry in
                historyRow(entry)
            }
        }
        .animation(.brightSnappy, value: historySort)
        .animation(.brightSnappy, value: searchText)
        .padding(.top, .spacing2x)
    }

    private var sortMenu: some View {
        Menu {
            ForEach(HistorySort.allCases) { sort in
                Button {
                    historySort = sort
                } label: {
                    Label {
                        Text(sort.title)
                    } icon: {
                        if sort == historySort {
                            Image(systemName: "checkmark")
                        } else {
                            Image(systemName: sort.symbol)
                        }
                    }
                }
            }
        } label: {
            BrightRoundButton(systemImage: "line.3.horizontal.decrease", size: .small) {}
                .allowsHitTesting(false)
        }
    }

    // The demo list is already newest first, so that order is the source
    // and the alphabetical one is derived from it; the search narrows it
    // by title.
    private var sortedHistory: [LighthouseHistoryEntry] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        let matching = query.isEmpty
            ? entries
            : entries.filter { $0.title.localizedCaseInsensitiveContains(query) }
        let sorted = switch historySort {
        case .newest:
            matching
        case .alphabetical:
            matching.sorted {
                $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending
            }
        }
        return sorted.filter(\.isPinned) + sorted.filter { !$0.isPinned }
    }

    private func historyRow(_ entry: LighthouseHistoryEntry) -> some View {
        HStack(spacing: .spacing2x) {
            VStack(alignment: .leading, spacing: .spacing05x) {
                HStack(spacing: .spacing1x) {
                    if entry.isPinned {
                        Image(systemName: "pin.fill")
                            .font(.standard(size: .body1, weight: .regular))
                            .foregroundStyle(Color.lightTextColor)
                            .transition(.scale.combined(with: .opacity))
                    }

                    BrightText(entry.title, size: .body1, color: .semiLightTextColor)
                        .lineLimit(1)
                }

                BrightText(entry.when, size: .body1, color: .lightTextColor)
            }

            Spacer(minLength: .spacing2x)

            Menu {
                Button(
                    entry.isPinned ? Constants.unpinAction : Constants.pinAction,
                    systemImage: entry.isPinned ? "pin.slash" : "pin"
                ) {
                    togglePin(entry)
                }

                Button(Constants.renameAction, systemImage: "pencil") {
                    newTitle = entry.title
                    renaming = entry
                }

                Button(Constants.deleteAction, systemImage: "trash", role: .destructive) {
                    withAnimation(.brightSnappy) {
                        entries.removeAll { $0.id == entry.id }
                    }
                }
                .tint(.defaultRed)
            } label: {
                Image(systemName: "ellipsis")
                    .font(.standard(size: .body1, weight: .medium))
                    .foregroundStyle(Color.lightTextColor)
                    .frame(width: BrightButtonSizes.small.rawValue, height: BrightButtonSizes.small.rawValue)
                    .contentShape(Circle())
            }
        }
        .padding(.vertical, .spacing2x)
    }

    private func togglePin(_ entry: LighthouseHistoryEntry) {
        guard let index = entries.firstIndex(where: { $0.id == entry.id }) else { return }
        withAnimation(.brightSnappy) {
            entries[index].isPinned.toggle()
        }
    }

    private var isRenaming: Binding<Bool> {
        Binding(
            get: { renaming != nil },
            set: { if !$0 { renaming = nil } }
        )
    }

    private func commitRename() {
        let trimmed = newTitle.trimmingCharacters(in: .whitespaces)
        defer { renaming = nil }
        guard let renaming, !trimmed.isEmpty,
              let index = entries.firstIndex(where: { $0.id == renaming.id }) else { return }
        entries[index].title = trimmed
    }

    private var searchRow: some View {
        BrightSearchBarV5(Constants.searchPlaceholder, text: $searchText)
            .padding(.horizontal, .spacing3x)
            .padding(.bottom, .spacing2x)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { searchRowHeight = $0 }
    }

    private var bottomBar: some View {
        HStack(spacing: .spacing0x) {
            BrightPillButton(
                Constants.newChatTitle,
                systemImage: "bubble.left",
                buttonSize: .large,
                selectedTint: .swipePagePillText,
                selectedFill: .swipePagePillBackground,
                onTapCallback: onNewChat
            )
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, .spacing3x)
        .padding(.bottom, .spacing2x)
    }

    private enum HistorySort: CaseIterable, Identifiable {
        case newest
        case alphabetical

        var id: Self { self }

        var title: String {
            switch self {
            case .newest: "Newest"
            case .alphabetical: "Alphabetical"
            }
        }

        var symbol: String {
            switch self {
            case .newest: "clock"
            case .alphabetical: "textformat.abc"
            }
        }
    }

    private enum Constants {
        static let searchPlaceholder = "Search chats"
        static let switchTitle = "Switch"
        static let checkInTitle = "Check in"
        static let configurationsTitle = "Configurations"
        static let settingsTitle = "Settings"
        static let historyTitle = "History"
        static let renameTitle = "Rename chat"
        static let renamePlaceholder = "Chat name"
        static let saveTitle = "Save"
        static let cancelTitle = "Cancel"
        static let pinAction = "Pin"
        static let unpinAction = "Unpin"
        static let renameAction = "Rename"
        static let deleteAction = "Delete"
        static let newChatTitle = "New Chat"
        static let tierImageSize: CGFloat = 30
        static let demoUsage = 0.34
        static let glyphWidth: CGFloat = 24
        static let rowHeight: CGFloat = 48
    }
}

#Preview {
    Color.defaultBackground
        .ignoresSafeArea()
        .overlay {
            LighthouseMenuView(
                model: .chatGPT,
                usesApiKey: false,
                onSwitchModel: {},
                onCheckIns: {},
                onConfigurations: {},
                onSettings: {},
                onNewChat: {}
            )
            .background { LighthouseChatBackground() }
        }
}
