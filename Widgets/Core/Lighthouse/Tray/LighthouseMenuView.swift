//
//  LighthouseMenuView.swift
//  Bright
//
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI

struct LighthouseMenuView: View {
    @Bindable var viewModel: LighthouseViewModel
    let onSwitchModel: () -> Void
    let onCheckIns: () -> Void
    let onTemporaryChat: () -> Void
    let onSettings: () -> Void
    let onNewChat: () -> Void
    let onOpen: (LighthouseHistoryEntry) -> Void

    @State private var historySort = HistorySort.newest
    @State private var searchText = ""
    @State private var searchRowHeight: CGFloat = .zero
    @State private var renaming: LighthouseHistoryEntry?
    @State private var newTitle = ""
    @State private var isConfirmingDeleteAll = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: .spacing3x) {
                if !isSearching {
                    VStack(alignment: .leading, spacing: .spacing3x) {
                        modelRow

                        LighthouseUsageView(used: usedFraction)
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
        .alert(Constants.deleteAllTitle, isPresented: $isConfirmingDeleteAll) {
            Button(String(localized: "Button.Cancel"), role: .cancel) {}
            Button(Constants.deleteAllAction, role: .destructive) {
                Task { _ = await viewModel.deleteAll() }
            }
            .tint(.defaultRed)
        } message: {
            Text(Constants.deleteAllDetail)
        }
        .task {
            await viewModel.refreshHistory()
            let loaded = viewModel.menuSettings ?? LighthouseSettingsModel(client: viewModel.session.client)
            loaded.onSaved = { viewModel.applySettings($0) }
            viewModel.menuSettings = loaded
            await loaded.load()
        }
        .task(id: searchText) {
            if isSearching { try? await Task.sleep(for: .milliseconds(Constants.searchDebounceMs)) }
            guard !Task.isCancelled else { return }
            await viewModel.search(searchText)
        }
    }

    private var usedFraction: Double {
        let usage = viewModel.menuSettings?.settings?.usage
        return usage?.activeCredits?.fraction ?? usage?.fraction ?? .zero
    }

    private var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private var modelRow: some View {
        HStack(spacing: .spacing105x) {
            modelGlyph
                .frame(width: Constants.tierImageSize, height: Constants.tierImageSize)
                .clipShape(Circle())
                .lighthouseModelSheen(viewModel.selectedModel.tint)

            BrightText(Constants.modelTitle, size: .heading, color: .semiLightTextColor)

            Spacer(minLength: .spacing2x)

            Button(action: onSwitchModel) {
                BrightTextMenuV5(viewModel.selectedModel.selectedTier().name)
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private var modelGlyph: some View {
        if !viewModel.selectedModel.hasArtwork {
            LighthouseMoreModelsGlyph(size: Constants.tierImageSize, maker: viewModel.selectedModel.selectedTier().label)
        } else {
            Image(viewModel.selectedModel.tierImageName)
                .resizable()
                .scaledToFill()
        }
    }

    private var shortcuts: some View {
        VStack(spacing: .spacing0x) {
            BrightDividerV5()
            shortcutRow(symbol: "person.badge.clock.fill", title: Constants.checkInTitle, action: onCheckIns)
            shortcutRow(symbol: "bubble.left.and.bubble.right.fill", title: Constants.temporaryChatTitle, action: onTemporaryChat)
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
            .brightLoadingV5(isLoadingHistory)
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

            Divider()

            Button(Constants.deleteAllAction, systemImage: "trash", role: .destructive) {
                isConfirmingDeleteAll = true
            }
            .tint(.defaultRed)
        } label: {
            BrightRoundButton(systemImage: "line.3.horizontal.decrease", size: .small) {}
                .allowsHitTesting(false)
        }
    }

    private var isLoadingHistory: Bool {
        !isSearching && !viewModel.session.didLoadHistory && viewModel.session.history.isEmpty
    }

    private var sortedHistory: [LighthouseHistoryEntry] {
        let matching = isSearching ? viewModel.session.searchResults ?? [] : isLoadingHistory ? LighthouseHistoryEntry.placeholders : viewModel.session.history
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
            Button {
                onOpen(entry)
            } label: {
                VStack(alignment: .leading, spacing: .spacing05x) {
                    HStack(spacing: .spacing1x) {
                        if entry.isPinned {
                            Image(systemName: "pin.fill")
                                .font(.standard(size: .body1, weight: .regular))
                                .foregroundStyle(Color.lightTextColor)
                        }

                        BrightText(entry.title, size: .body1, color: .semiLightTextColor)
                            .lineLimit(1)
                    }

                    BrightText(entry.when, size: .body1, color: .lightTextColor)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, .spacing2x)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            rowMenu(entry)
        }
    }

    private func rowMenu(_ entry: LighthouseHistoryEntry) -> some View {
        Menu {
            Button(
                entry.isPinned ? Constants.unpinAction : Constants.pinAction,
                systemImage: entry.isPinned ? "pin.slash" : "pin"
            ) {
                viewModel.togglePin(entry)
            }

            Button(Constants.renameAction, systemImage: "pencil") {
                newTitle = entry.title
                renaming = entry
            }

            Button(Constants.deleteAction, systemImage: "trash", role: .destructive) {
                viewModel.delete(entry)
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

    private var isRenaming: Binding<Bool> {
        Binding(
            get: { renaming != nil },
            set: { if !$0 { renaming = nil } }
        )
    }

    private func commitRename() {
        defer { renaming = nil }
        guard let renaming else { return }
        viewModel.rename(renaming, to: newTitle)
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
        static let modelTitle = "Model"
        static let checkInTitle = "Check in"
        static let temporaryChatTitle = "Temporary Chat"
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
        static let deleteAllAction = "Delete all chats"
        static let deleteAllTitle = "Delete all chats?"
        static let deleteAllDetail = "Every chat and its attachments are deleted. Check-ins and settings stay."
        static let searchDebounceMs = 300
        static let tierImageSize: CGFloat = 30
        static let glyphWidth: CGFloat = 24
        static let rowHeight: CGFloat = 48
    }
}
