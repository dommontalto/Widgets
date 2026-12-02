//
//  HealthView.swift
//  Widgets
//
//  Created by Dom Montalto on 1/7/2026.
//

import SwiftUI

struct HealthView: View {
    var rootResetID = 0
    var onOpenLighthouse: (LighthouseAction?) -> Void = { _ in }
    var isMenuExpanded: Binding<Bool> = .constant(false)
    var isInnerScreenOpen: Binding<Bool> = .constant(false)

    @State private var selectedPage = HomePage.health.rawValue
    @State private var editor = HealthWidgetEditorV5()
    @State private var revealReplay = 0
    @State private var showsEmptyState = false
    @State private var showingGenome = false
    @State private var showingLab = false
    @State private var showingMyOrders = false
    @State private var showingDataLogs = false
    @State private var openedWidget: HealthWidgetKindV5?
    @State private var hasShownSyncStatus = false

    var body: some View {
        NavigationStack {
            BrightSideMenuV5(
                isEnabled: !editor.isEditing,
                canOpenBySwipe: selectedPage == HomePage.health.rawValue,
                isExpanded: isMenuExpanded
            ) {
                SideMenuView(
                    isExpanded: isMenuExpanded,
                    onLab: {
                        isMenuExpanded.wrappedValue = false
                        showingLab = true
                    },
                    onDNA: {
                        isMenuExpanded.wrappedValue = false
                        showingGenome = true
                    },
                    onMyOrders: {
                        isMenuExpanded.wrappedValue = false
                        showingMyOrders = true
                    },
                    onDataLogs: {
                        isMenuExpanded.wrappedValue = false
                        showingDataLogs = true
                    }
                ) {
                    BrightHaptic.medium.play()
                    withAnimation(.brightEaseInOut) {
                        isMenuExpanded.wrappedValue = false
                        selectedPage = HomePage.health.rawValue
                        editor.isEditing = true
                    }
                }
            } content: {
                content
            }
            .background(Color.defaultBackground)
            .navigationDestination(isPresented: $showingGenome) {
                GenomeView()
                    .safeAreaPadding(.bottom, LighthouseAskBar.clearance)
            }
            .navigationDestination(isPresented: $showingLab) {
                LabsView()
                    .safeAreaPadding(.bottom, LighthouseAskBar.clearance)
            }
            .navigationDestination(isPresented: $showingMyOrders) {
                MyOrdersView()
                    .safeAreaPadding(.bottom, LighthouseAskBar.clearance)
            }
            .navigationDestination(isPresented: $showingDataLogs) {
                DataLogsView()
                    .safeAreaPadding(.bottom, LighthouseAskBar.clearance)
            }
            .navigationDestination(item: $openedWidget) { kind in
                Group {
                    switch kind {
                    case .intake, .macros, .micros, .nutrition:
                        NutritionView()
                    default:
                        BrightPageViewV5(title: kind.title) {
                            EmptyView()
                        }
                    }
                }
                .safeAreaPadding(.bottom, LighthouseAskBar.clearance)
            }
            .onChange(of: showingGenome || showingLab || showingMyOrders || showingDataLogs || openedWidget != nil) { _, isOpen in
                isInnerScreenOpen.wrappedValue = isOpen
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if editor.isEditing {
                        Button {
                            BrightHaptic.medium.play()
                            editor.isShowingAddSheet = true
                        } label: {
                            Label("Add", systemImage: "plus")
                                .labelStyle(.iconOnly)
                        }
                    } else {
                        Button {
                            withAnimation(.interactiveSpring(duration: Constants.menuToggleDuration, extraBounce: Constants.menuToggleBounce)) {
                                isMenuExpanded.wrappedValue.toggle()
                            }
                        } label: {
                            Image(ImageNames.brightLogoSearchingV4)
                                .resizable()
                                .scaledToFit()
                                .frame(width: Constants.logoSize, height: Constants.logoSize)
                        }
                        .accessibilityLabel("Menu")
                    }
                }

                if editor.isEditing {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            editor.endEditing()
                        } label: {
                            Label("Done", systemImage: "checkmark")
                                .labelStyle(.iconOnly)
                        }
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.circle)
                        .tint(.defaultGreen)
                    }
                }
            }
            .sheet(isPresented: $editor.isShowingAddSheet) {
                AddWidgetSheetV5 {
                    editor.add($0)
                } onReset: {
                    editor.layout.reset()
                }
                .presentationDragIndicator(.hidden)
                .presentationContentInteraction(.scrolls)
            }
            .sheet(item: $editor.editingWidget) { widget in
                EditWidgetSheetV5(widget: widget) { edited in
                    withAnimation(.brightSpring) {
                        editor.layout.update(edited)
                    }
                }
                .presentationDragIndicator(.hidden)
                .presentationContentInteraction(.scrolls)
            }
        }
        .id(rootResetID)
    }

    private var content: some View {
        BrightSwipePageViewV5(
            pages: HomePage.allCases.map { SwipePage(title: $0.title, systemImage: $0.systemImage) },
            fakeLargeTitle: "",
            showInlineTabs: !editor.isEditing && !isMenuExpanded.wrappedValue,
            pillsInToolbar: true,
            disableHorizontalScroll: editor.isEditing,
            collapsesTitleToToolbar: false,
            scrollDismissesKeyboardMode: .interactively,
            onPageScroll: { index, y, maxY in
                guard index == HomePage.health.rawValue else { return }
                editor.scrollOffsetY = y
                editor.scrollMaxOffsetY = maxY
            },
            verticalScrollPosition: $editor.scrollPosition,
            scrollControlledPageIndex: HomePage.health.rawValue,
            verticalScrollDisabledPageIndex: editor.isResizing ? HomePage.health.rawValue : nil,
            file: nil,
            selectedIndex: $selectedPage
        ) { index in
            switch HomePage(rawValue: index) ?? .health {
            case .health:
                healthPage
            case .waypoint:
                WaypointView(onCheckIn: { onOpenLighthouse(.checkIn) })
            case .connect:
                ConnectView { onOpenLighthouse(.ask($0)) }
            }
        }
        .background(Color.defaultBackground.ignoresSafeArea())
        .environment(\.brightRevealReplay, revealReplay)
        .task { await showSyncStatus() }
        .onChange(of: selectedPage) {
            UIApplication.shared.sendAction(
                #selector(UIResponder.resignFirstResponder),
                to: nil,
                from: nil,
                for: nil
            )
        }
    }

    private func showSyncStatus() async {
        guard !hasShownSyncStatus else { return }
        hasShownSyncStatus = true
        try? await Task.sleep(for: .seconds(Constants.syncStatusDelay))
        BrightToastPresenterV5.shared.loading("Health data syncing")
        try? await Task.sleep(for: .seconds(Constants.syncDuration))
        BrightToastPresenterV5.shared.success("Synced at \(Date.now.formatted(.brightTime))")
    }

    private var healthPage: some View {
        VStack(spacing: .spacing0x) {
            HealthWidgetGridV5(editor: editor, onOpen: { openedWidget = $0.kind })
                .brightWidgetEmptyV5(showsEmptyState)

            // Room below the last widget to drag into while editing.
            Spacer(minLength: editor.isEditing ? Constants.editingBottomRoom : .spacing0x)
                .animation(.brightEaseInOut, value: editor.isEditing)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private enum Constants {
        static let editingBottomRoom: CGFloat = 300
        static let syncStatusDelay: TimeInterval = 1
        static let syncDuration: TimeInterval = 3
        static let logoSize: CGFloat = 22
        static let menuToggleDuration: TimeInterval = 0.25
        static let menuToggleBounce: Double = 0.02
    }
}

private enum HomePage: Int, CaseIterable {
    case health
    case waypoint
    case connect

    var title: String {
        switch self {
        case .health: "Health"
        case .waypoint: "Waypoint"
        case .connect: "Connect"
        }
    }

    var systemImage: String {
        switch self {
        case .health: "heart.fill"
        case .waypoint: "arrow.up.forward"
        case .connect: "stethoscope"
        }
    }
}

#Preview {
    HealthView()
}
