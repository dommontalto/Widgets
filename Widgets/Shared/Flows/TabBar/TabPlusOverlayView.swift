//
//  TabPlusOverlayView.swift
//  Widgets
//
//  Created by Dom Montalto on 14/12/2026.
//

import SwiftUI

enum TabPlusItem: String, CaseIterable, Identifiable {
    case lighthouse
    case logWithVoice
    case uploadDocument
    case startExercise
    case imageSearch
    case savedMeals
    case logWater
    case logWeight
    case logHeart
    case logCycle
    case journal
    case createRecipe
    case searchMeal
    case manualLog
    case scanBarcode
    case importRecipe

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .lighthouse: "Lighthouse"
        case .logWithVoice: "Log with Voice"
        case .uploadDocument: "Upload Document"
        case .startExercise: "Start Exercise"
        case .imageSearch: "Scan Meal"
        case .savedMeals: "Saved Meals"
        case .logWater: "Log Water"
        case .logWeight: "Log Weight"
        case .logHeart: "Log Blood Pressure"
        case .logCycle: "Log Cycle"
        case .journal: "Journal"
        case .createRecipe: "Create Recipe"
        case .searchMeal: "Search Meal"
        case .manualLog: "Manual Log"
        case .scanBarcode: "Scan Barcode"
        case .importRecipe: "Import Recipe"
        }
    }

    var tileName: String {
        switch self {
        case .lighthouse: ImageNames.lighthouseCirclePlusV5
        case .logWithVoice: ImageNames.voiceTileV5
        case .uploadDocument: ImageNames.uploadDocumentTileV5
        case .startExercise: ImageNames.exerciseTileV5
        case .imageSearch: ImageNames.cameraTileV5
        case .savedMeals: ImageNames.savedMealsTileV5
        case .logWater: ImageNames.waterTileV5
        case .logWeight: ImageNames.weightTileV5
        case .logHeart: ImageNames.heartTileV5
        case .logCycle: ImageNames.menstrualTileV5
        case .journal: ImageNames.journalTileV5
        case .createRecipe: ImageNames.createRecipeTileV5
        case .searchMeal: ImageNames.searchMealTileV5
        case .manualLog: ImageNames.manualLogTileV5
        case .scanBarcode: ImageNames.scanBarcodeTileV5
        case .importRecipe: ImageNames.importRecipeTileV5
        }
    }
}

// How fast the plus menu's rows come into focus, and blur away again on closing.
// Picked from Home's top right while the design is decided.
enum TabPlusEntrance: String, CaseIterable, Identifiable {
    case snap
    case quick
    case smooth
    case slow
    case dreamy

    static let storageKey = "tabPlusEntranceFocus"

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .snap: "Snap"
        case .quick: "Quick"
        case .smooth: "Smooth"
        case .slow: "Slow"
        case .dreamy: "Dreamy"
        }
    }

    var symbol: String {
        switch self {
        case .snap: "hare"
        case .quick: "bolt"
        case .smooth: "camera.filters"
        case .slow: "tortoise"
        case .dreamy: "moon.stars"
        }
    }

    var duration: TimeInterval {
        switch self {
        case .snap: 0.25
        case .quick: 0.35
        case .smooth: 0.45
        case .slow: 0.65
        case .dreamy: 0.9
        }
    }

    // Seconds between one row starting and the next.
    var stagger: TimeInterval {
        switch self {
        case .snap: 0.015
        case .quick: 0.02
        case .smooth: 0.025
        case .slow: 0.035
        case .dreamy: 0.05
        }
    }

    var entranceAnimation: Animation {
        .easeOut(duration: duration)
    }

    // Leaving is quicker than arriving, so closing never holds up the screen behind.
    var exitAnimation: Animation {
        .easeIn(duration: duration * Constants.exitShare)
    }

    var exitStagger: TimeInterval {
        stagger * Constants.exitShare
    }

    private enum Constants {
        static let exitShare = 0.7
    }
}

// Rows sit blurred, faded and a touch large until they come into focus.
private struct TabPlusRowFocus: ViewModifier {
    let isShown: Bool

    func body(content: Content) -> some View {
        content
            .scaleEffect(isShown ? 1 : Constants.hiddenScale)
            .blur(radius: isShown ? .spacing0x : .spacing2x)
            .opacity(isShown ? 1 : 0)
            .allowsHitTesting(isShown)
    }

    private enum Constants {
        static let hiddenScale: CGFloat = 1.08
    }
}

struct TabPlusOverlayView: View {
    var menuTrailing: CGFloat = .spacing3x
    let onItem: (TabPlusItem) -> Void
    let onClose: () -> Void

    @AppStorage(TabPlusEntrance.storageKey) private var entrance = TabPlusEntrance.smooth
    @State private var overlayOpacity: Double = 0
    @State private var shownRows = Set<Int>()
    @State private var isClosing = false
    @State private var edgeProgress: CGFloat = 0

    private let items = TabPlusItem.allCases

    // The customise row comes after the items.
    private var customiseRow: Int {
        items.count
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Color.clear
                .contentShape(Rectangle())
                .ignoresSafeArea()
                .onTapGesture { close(then: onClose) }

            menu
                .frame(maxHeight: .infinity, alignment: .bottom)
                .containerRelativeFrame(.vertical) { length, _ in length * Constants.menuHeightShare }
                .padding(.trailing, menuTrailing)
                .padding(.bottom, Constants.menuBottomPadding)
        }
        .safeAreaPadding([.top, .bottom])
        .opacity(overlayOpacity)
        .ignoresSafeArea(edges: .all)
        .task { await open() }
    }

    private var menu: some View {
        VStack(spacing: .spacing0x) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: Constants.itemGap) {
                    ForEach(Array(items.enumerated()), id: \.element) { index, item in
                        row(index) {
                            close { onItem(item) }
                        } label: {
                            TabPlusRow(title: item.title, tileName: item.tileName, model: item == .lighthouse ? .current : nil)
                        }
                    }
                }
                .padding(.top, Constants.cardInset)
                .padding(.bottom, Constants.itemGap / 2)
                .padding(.leading, Constants.cardInset)
            }
            .frame(height: listHeight)
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                max(geometry.contentSize.height - geometry.visibleRect.maxY, 0)
            } action: { _, remaining in
                edgeProgress = BrightEdgeV5.progress(forOffset: remaining)
            }
            .brightEdgeV5(progress: edgeProgress)

            row(customiseRow) {
                close(then: onClose)
            } label: {
                TabPlusRow(title: "Customise", tileName: ImageNames.customiseTileV5)
            }
            .padding(.top, Constants.itemGap / 2)
            .padding(.bottom, Constants.cardInset)
            .padding(.leading, Constants.cardInset)
        }
        .containerRelativeFrame(.horizontal) { length, _ in min(length * Constants.menuWidthShare, Constants.menuMaxWidth) }
        .clipShape(.rect(cornerRadius: .screenCornerRadius))
        .modifier(BrightGlassEffectV5(shape: .roundedRect, cornerRadius: .screenCornerRadius, interactive: false))
    }

    private func row<Label: View>(_ index: Int, action: @escaping () -> Void, @ViewBuilder label: () -> Label) -> some View {
        let isShown = shownRows.contains(index)
        return HStack {
            Spacer()
            Button(action: action) {
                label()
            }
            .buttonStyle(.plain)
        }
        .frame(height: Constants.iconSize)
        .modifier(TabPlusRowFocus(isShown: isShown))
    }

    private var listHeight: CGFloat {
        let shown = CGFloat(min(items.count, Constants.shownItems))
        return Constants.cardInset + shown * Constants.iconSize + max(shown - 1, 0) * Constants.itemGap + Constants.itemGap / 2
    }

    // Only the first screenful is staggered; rows below the fold arrive with the last of them.
    private func open() async {
        withAnimation(.easeIn(duration: Constants.fadeDuration)) {
            overlayOpacity = 1
        }
        try? await Task.sleep(for: Constants.openDelay)
        let order = staggeredRows
        for (step, index) in order.enumerated() {
            withAnimation(entrance.entranceAnimation.delay(Double(step) * entrance.stagger)) {
                _ = shownRows.insert(index)
            }
        }
        withAnimation(entrance.entranceAnimation.delay(Double(order.count) * entrance.stagger)) {
            shownRows.formUnion(Constants.shownItems ..< items.count)
        }
    }

    // The rows blur away from the bottom up, and the card fades out with the last of them.
    private func close(then action: @escaping () -> Void) {
        guard !isClosing else { return }
        isClosing = true
        BrightHaptic.medium.play()
        let order = Array(staggeredRows.reversed())
        withAnimation(entrance.exitAnimation) {
            shownRows.subtract(Constants.shownItems ..< items.count)
        }
        for (step, index) in order.enumerated() {
            withAnimation(entrance.exitAnimation.delay(Double(step) * entrance.exitStagger)) {
                _ = shownRows.remove(index)
            }
        }
        let lastRowStart = Double(max(order.count - 1, 0)) * entrance.exitStagger
        withAnimation(entrance.exitAnimation.delay(lastRowStart)) {
            overlayOpacity = 0
        } completion: {
            action()
        }
    }

    private var staggeredRows: [Int] {
        Array(0 ..< min(Constants.shownItems, items.count)) + [customiseRow]
    }

    private enum Constants {
        static let iconSize: CGFloat = 44
        static let cardInset: CGFloat = .spacing4x
        static let menuWidthShare: CGFloat = 0.7
        static let menuMaxWidth: CGFloat = 308
        static let menuHeightShare: CGFloat = 0.6
        static let shownItems = 5
        static let itemGap: CGFloat = .spacing5x
        static let menuBottomPadding: CGFloat = .spacing12x + .spacing4x
        static let fadeDuration: TimeInterval = 0.25
        static let openDelay: Duration = .milliseconds(20)
    }
}

private struct TabPlusRow: View {
    let title: String
    let tileName: String
    var model: LighthouseModel?

    var body: some View {
        HStack(spacing: .spacing3x) {
            BrightText(title, size: .heading)
            if let model {
                LighthouseModelLogo(model: model, size: Constants.iconSize)
            } else {
                Image(tileName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: Constants.iconSize, height: Constants.iconSize)
                    .clipShape(Circle())
            }
        }
        .padding(.trailing, .spacing4x)
    }

    private enum Constants {
        static let iconSize: CGFloat = 44
    }
}

// Home's top right: which entrance the plus menu plays.
struct TabPlusEntrancePicker: View {
    @AppStorage(TabPlusEntrance.storageKey) private var entrance = TabPlusEntrance.smooth

    var body: some View {
        Menu {
            ForEach(TabPlusEntrance.allCases) { option in
                Button {
                    entrance = option
                } label: {
                    Label {
                        Text(option.title)
                    } icon: {
                        if option == entrance {
                            Image(systemName: "checkmark")
                        } else {
                            Image(systemName: option.symbol)
                        }
                    }
                }
            }
        } label: {
            Label("Plus menu entrance", systemImage: "sparkles")
                .labelStyle(.iconOnly)
        }
    }
}

#Preview {
    ZStack {
        Color.defaultBackground.ignoresSafeArea()
        TabPlusOverlayView(onItem: { _ in }, onClose: {})
    }
}
