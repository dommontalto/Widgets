//
//  MainDockView.swift
//  Widgets
//
//  Created by Dom Montalto on 23/9/2026.
//

import SwiftUI

enum MainDockTab: Int {
    case home
    case vault
    case add
    case atlas
    case dailyLog
}

struct MainDockView: View {
    @State private var selectedTab = MainDockTab.home
    @State private var lighthouseRequest: LighthouseRequest?
    // One chat for the app's life, so closing Lighthouse and opening it again picks up where it was.
    @State private var lighthouse = LighthouseViewModel()
    @State private var isMenuExpanded = false
    @State private var isInnerScreenOpen = false
    @State private var plusFrame = CGRect.zero
    @State private var askBarAnchors = LighthouseAskBarAnchors()
    @State private var isAskBarTyping = false
    @State private var askBarHeight = BrightPromptBarMetrics.height
    @State private var askBarText = ""
    @State private var askBarAttachments: [BrightChatAttachment] = []
    // Where Lighthouse's closing wave folds into, while the app plays it after the cover has gone.
    @State private var closingWaveSource: CGRect?
    @State private var showsPlusMenu = false

    var body: some View {
        ZStack(alignment: .bottom) {
            tabView
                .environment(\.lighthouseAskBarHeight, askBarHeight)
                // A tap on the screen behind puts the ask bar's keyboard away; it still reaches the
                // screen, so scrolling and buttons work as normal.
                .simultaneousGesture(TapGesture().onEnded {
                    guard isAskBarTyping else { return }
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                })
            plusOverlayButton

            if showsAskBar {
                LighthouseAskBar(model: lighthouse.selectedModel, topics: lighthouse.suggestionTopics, text: $askBarText, attachments: $askBarAttachments) {
                    openLighthouse(prompt: nil, from: .orb)
                } onAsk: { question, attachments, source in
                    openLighthouse(prompt: question, attachments: attachments, from: source.map { .frame($0) } ?? .button)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                // Held above the tab view while it leaves; a ZStack drops a removed view's order, so it slid away unseen.
                .zIndex(1)
            }

            if showsPlusMenu {
                TabPlusOverlayView { item in
                    showsPlusMenu = false
                    if item == .lighthouse { openLighthouse(nil) }
                } onClose: {
                    showsPlusMenu = false
                }
                .zIndex(1)
            }

            if let closingWaveSource {
                LighthouseWaveClose(source: closingWaveSource) {
                    self.closingWaveSource = nil
                }
                .zIndex(2)
            }
        }
        .animation(.brightEaseInOut, value: showsAskBar)
        // The ask bar opening out as text wraps glides from here, where the screen's size is fixed,
        // so its bottom stays put and only its top moves.
        .animation(.brightSnappy, value: askBarText)
        .animation(.brightSnappy, value: askBarAttachments)
        // A fresh bar on each inner screen, as when it held its own text.
        .onChange(of: showsAskBar) { _, shows in
            if !shows {
                // Back by the button rather than a swipe: the keyboard goes as the screen does.
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                askBarText = ""
                askBarAttachments = []
            }
        }
        .onPreferenceChange(LighthouseAskBarTypingKey.self) { isAskBarTyping = $0 }
        .onPreferenceChange(LighthouseAskBarHeightKey.self) { askBarHeight = $0 }
        // Kept where the bar rests: not while it's lifted by the keyboard, and not while Lighthouse is
        // over it, when it rides Lighthouse's keyboard and every frame of that would rebuild Lighthouse.
        // Lighthouse opens and closes with the keyboard down, so the resting spot is the one it needs.
        .onPreferenceChange(LighthouseAskBarAnchorsKey.self) { anchors in
            guard lighthouseRequest == nil, !isAskBarTyping, anchors != LighthouseAskBarAnchors(), anchors != askBarAnchors else { return }
            askBarAnchors = anchors
        }
        // A downward swipe anywhere pulls the keyboard down with the finger, as it does in Lighthouse.
        .brightKeyboardDismissDragV5(isActive: isAskBarTyping)
        // The plus is a tab of its own: undo the switch to it with the tab bar's
        // animations off, so it never shows, and open the plus menu instead.
        .onChange(of: selectedTab) { oldTab, newTab in
            if newTab == .add {
                UITabBar.setAnimationsEnabled(false)
                selectedTab = oldTab
                if lighthouseRequest == nil { showsPlusMenu = true }
                DispatchQueue.main.async {
                    UITabBar.setAnimationsEnabled(true)
                }
            }
        }
        // Presented by the request itself, so the cover is built from where it was opened and how,
        // not from state it would read before that state had landed.
        .fullScreenCover(item: $lighthouseRequest) { request in
            lighthouseScreen(request)
        }
    }

    // Lighthouse at full height over the whole app.
    private func lighthouseScreen(_ request: LighthouseRequest) -> some View {
        // Opened from the inner screens' bar, it folds back into the bar's orb, bottom left.
        // The close plays here over the app, so the app takes taps as soon as Lighthouse has faded.
        LighthouseWaveCover(source: source(of: request)) {
            closingWaveSource = request.askBarOrigin == nil ? source(of: request) : askBarAnchors.orb
            present(nil)
        } content: { close in
            LighthouseScreen(viewModel: lighthouse, onClose: close)
        }
        .presentationBackground(.clear)
    }

    // Laid over the system plus tab: a tap opens the plus menu, a hold opens Lighthouse.
    private var plusOverlayButton: some View {
        Color.clear
            .frame(width: Constants.plusTargetWidth, height: Constants.plusTargetHeight)
            .contentShape(Rectangle())
            .background {
                // Read on appear as well as on change, so the wave knows where the plus is before it ever moves.
                GeometryReader { geometry in
                    Color.clear
                        .onAppear { plusFrame = geometry.frame(in: .global) }
                        .onChange(of: geometry.frame(in: .global)) { _, frame in plusFrame = frame }
                }
            }
            .onTapGesture {
                guard lighthouseRequest == nil else { return }
                showsPlusMenu = true
            }
            .onLongPressGesture(minimumDuration: Constants.holdDuration) {
                BrightHaptic.medium.play()
                openLighthouse(nil)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.trailing, .spacing4x)
            .offset(y: isPlusHidden ? Constants.hiddenOffset : Constants.restingOffset)
            .allowsHitTesting(!isPlusHidden)
    }

    private var isPlusHidden: Bool {
        selectedTab == .home && (isMenuExpanded || isInnerScreenOpen)
    }

    private var showsAskBar: Bool {
        selectedTab == .home && isInnerScreenOpen
    }

    private func openLighthouse(_ action: LighthouseAction?) {
        guard lighthouseRequest == nil else { return }
        lighthouse.startNewChat()
        if let action { lighthouse.start(action) }
        present(LighthouseRequest(source: plusFrame))
    }

    // From the inner screens' bar: the wave opens from the orb, the round button or a picked
    // suggestion, and folds back into the orb on closing.
    private func openLighthouse(prompt: String?, attachments: [BrightChatAttachment] = [], from origin: AskBarOrigin) {
        guard lighthouseRequest == nil else { return }
        lighthouse.startNewChat()
        if let prompt, !prompt.isEmpty || !attachments.isEmpty {
            lighthouse.send(prompt, attachments: attachments)
        }
        present(LighthouseRequest(source: .zero, askBarOrigin: origin))
    }

    // The wave brings Lighthouse in and takes it away, so the cover itself neither slides up nor down.
    private func present(_ request: LighthouseRequest?) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { lighthouseRequest = request }
    }

    private struct LighthouseRequest: Identifiable {
        let id = UUID()
        let source: CGRect
        var askBarOrigin: AskBarOrigin?
    }

    // Where on the inner screens' bar Lighthouse opened from. The orb and the button are read live:
    // opening puts the keyboard away, so the wave rises from where they settle at the bottom.
    private enum AskBarOrigin: Equatable {
        case orb
        case button
        case frame(CGRect)
    }

    private func source(of request: LighthouseRequest) -> CGRect {
        switch request.askBarOrigin {
        case .orb: askBarAnchors.orb
        case .button: askBarAnchors.button
        case let .frame(frame): frame
        case nil: request.source
        }
    }

    private var tabView: some View {
        TabView(selection: $selectedTab) {
            Tab(value: MainDockTab.home) {
                HealthView(
                    onOpenLighthouse: openLighthouse,
                    isMenuExpanded: $isMenuExpanded,
                    isInnerScreenOpen: $isInnerScreenOpen
                )
                .toolbarVisibility(isMenuExpanded || isInnerScreenOpen ? .hidden : .visible, for: .tabBar)
            } label: {
                tabLabel("Home", selected: ImageNames.homeTabIconSelectedV5, unselected: ImageNames.homeTabIconUnselectedV5, tab: .home)
            }

            Tab(value: MainDockTab.vault) {
                vaultPage
            } label: {
                tabLabel("Vault", selected: ImageNames.vaultTabIconSelectedV5, unselected: ImageNames.vaultTabIconUnselectedV5, tab: .vault)
            }

            Tab(value: MainDockTab.atlas) {
                NavigationStack {
                    ActivityView()
                }
            } label: {
                tabLabel("Atlas", selected: ImageNames.atlasTabIconSelectedV5, unselected: ImageNames.atlasTabIconUnselectedV5, tab: .atlas)
            }

            Tab(value: MainDockTab.dailyLog) {
                NavigationStack {
                    NutritionView()
                }
            } label: {
                tabLabel("Daily", selected: ImageNames.logTabIconSelectedV5, unselected: ImageNames.logTabIconUnselectedV5, tab: .dailyLog)
            }

            if #available(iOS 27, *) {
                Tab(value: MainDockTab.add, role: .prominent) {
                    Color.clear
                } label: {
                    addTabLabel
                }
            } else {
                Tab(value: MainDockTab.add, role: .search) {
                    Color.clear
                } label: {
                    addTabLabel
                }
            }
        }
        .tint(.primary)
    }

    private var vaultPage: some View {
        NavigationStack {
            VaultView(title: "Vault")
        }
    }

    private var addTabLabel: some View {
        Label {
            Text("Log")
        } icon: {
            Image(systemName: "plus")
        }
    }

    private func tabLabel(_ title: String, selected: String, unselected: String, tab: MainDockTab) -> some View {
        Label {
            Text(title)
        } icon: {
            Image(selectedTab == tab ? selected : unselected)
        }
    }

    private enum Constants {
        static let holdDuration: TimeInterval = 0.5
        static let plusTargetWidth: CGFloat = 60
        static let plusTargetHeight: CGFloat = 50
        static let restingOffset: CGFloat = 4
        static let hiddenOffset: CGFloat = 120
    }
}

#Preview {
    MainDockView()
}
