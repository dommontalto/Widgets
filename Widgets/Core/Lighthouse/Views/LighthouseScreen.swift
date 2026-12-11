//
//  LighthouseScreen.swift
//  Bright
//

import PDFKit
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

struct LighthouseScreen: View {
    @Bindable var viewModel: LighthouseViewModel
    let onClose: () -> Void

    @State private var showingHistory = false
    @State private var isMenuOpen = false
    @State private var isIntroOpen = false
    @State private var showsWhisperLabel = false
    @State private var attachments = [BrightChatAttachment]()
    @State private var attachmentSource: BrightChatAttachmentSource?
    @State private var pickedPhotos = [PhotosPickerItem]()
    @State private var dictation = BrightDictation()
    @FocusState private var isTyping: Bool

    private var hasConversation: Bool {
        !viewModel.messages.isEmpty || viewModel.isOpeningThread
    }

    var body: some View {
        NavigationStack {
            BrightSideMenuV5(isExpanded: $isMenuOpen) {
                menuPage
                    .background { veil }
            } content: {
                chatPage
                    .background { veil }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .overlay { dictationGlow }
        .overlay {
            if isIntroOpen {
                BrightScreenEdgeBeamV5()
                    .transition(.opacity)
            }
        }
        .onChange(of: viewModel.startsDictation, initial: true) { _, startsDictation in
            guard startsDictation else { return }
            viewModel.startsDictation = false
            dictation.isStartRequested = true
        }
        .onChange(of: viewModel.startsTyping, initial: true) { _, startsTyping in
            guard startsTyping else { return }
            viewModel.startsTyping = false
            isTyping = true
        }
        .onChange(of: viewModel.startsAttachment, initial: true) { _, source in
            guard let source else { return }
            viewModel.startsAttachment = nil
            attachmentSource = source
        }
        .onChange(of: isMenuOpen) { _, isMenuOpen in
            guard isMenuOpen else { return }
            isTyping = false
        }
        .onDisappear {
            if viewModel.isWhisper, !viewModel.keepsChatOnClose { viewModel.startNewChat() }
            viewModel.keepsChatOnClose = false
            viewModel.showsSuggestions = false
        }
        .modifier(LighthouseScreenPresentations(
            viewModel: viewModel,
            showingHistory: $showingHistory,
            attachments: $attachments,
            attachmentSource: $attachmentSource,
            pickedPhotos: $pickedPhotos,
            onOpen: openThread
        ))
    }

    private var chatPage: some View {
        chat
            .environment(\.brightChatTopics, BrightChatTopics(
                topics: viewModel.suggestionTopics,
                isShown: $viewModel.showsSuggestions,
                opensOnAppear: nil, // opensOnAppear: screenTopic?.id
                onIntroChange: { isOpen in
                    withAnimation(.brightEaseInOut) { isIntroOpen = isOpen }
                },
                onSelect: sendStarter
            ))
            .modifier(LighthouseTopBar { menuRow })
            .brightSoftScrollEdgesV5()
    }

    private func sendStarter(_ question: String) {
        guard !viewModel.isLoading else { return }
        guard question != LighthouseAction.checkIn.prompt else {
            viewModel.showingCheckIns = true
            return
        }
        withAnimation(.brightSnappy) { viewModel.send(question) }
    }

    private var dictationGlow: some View {
        VoiceGlow(
            type: .mobile,
            levelProvider: { dictation.audioLevel },
            active: dictation.isListening,
            cornerRadius: Double(CGFloat.screenCornerRadius)
        ) {
            Color.clear
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private var veil: some View {
        Color.defaultBackground
            .ignoresSafeArea()
    }

    private var menuRow: some View {
        HStack(spacing: .spacing2x) {
            BrightRoundButton(imageName: ImageNames.lighthouseMenuV5, size: .large, fontSize: .standout3) {
                withAnimation(.brightSnappy) { isMenuOpen = true }
            }
            .accessibilityLabel(Constants.menuLabel)

            BrightRoundButton(
                imageName: ImageNames.lighthouseWhisperV5,
                size: .large,
                fontSize: .huge,
                color: viewModel.isWhisper ? .defaultGreen : nil,
                imageColor: viewModel.isWhisper ? .black : nil,
                onTapCallback: toggleWhisper
            )
            .accessibilityLabel(Constants.whisperTitle)
            .accessibilityAddTraits(viewModel.isWhisper ? .isSelected : [])

            if showsWhisperLabel {
                BrightText(Constants.temporaryChatTitle, size: .body1, color: .semiLightTextColor)
                    .lineLimit(1)
                    .transition(.opacity)
                    .accessibilityHidden(true)
            }

            Spacer(minLength: .spacing0x)

            BrightRoundButton(systemImage: "xmark", size: .large, onTapCallback: onClose)
                .accessibilityLabel(Constants.closeLabel)
        }
        .padding(.horizontal, .spacing3x)
        .task(id: viewModel.isWhisper) {
            withAnimation(.brightEaseInOut) { showsWhisperLabel = viewModel.isWhisper }
            guard viewModel.isWhisper else { return }
            try? await Task.sleep(for: Constants.whisperLabelDuration)
            guard !Task.isCancelled else { return }
            withAnimation(.brightEaseInOut) { showsWhisperLabel = false }
        }
    }

    private var chat: some View {
        LighthouseChatView(
            viewModel: viewModel,
            isTyping: $isTyping,
            attachments: $attachments,
            dictation: dictation,
            onDismiss: onClose,
            onAttach: { attachmentSource = $0 }
        )
    }

    private var menuPage: some View {
        LighthouseMenuView(
            viewModel: viewModel,
            onSwitchModel: { viewModel.showingModelSelector = true },
            onCheckIns: { viewModel.showingCheckIns = true },
            onTemporaryChat: {
                withAnimation(.brightSnappy) { isMenuOpen = false }
                startTemporaryChat()
            },
            onSettings: { viewModel.showingSettings = true },
            onNewChat: {
                withAnimation(.brightSnappy) { isMenuOpen = false }
                startNewChat()
            },
            onOpen: { entry in
                withAnimation(.brightSnappy) { isMenuOpen = false }
                openThread(entry)
            }
        )
    }

    private func startNewChat() {
        attachments = []
        withAnimation(.brightSnappy) { viewModel.startNewChat() }
    }

    private func startTemporaryChat() {
        attachments = []
        withAnimation(.brightSnappy) {
            viewModel.startNewChat()
            viewModel.startWhisper()
        }
    }

    // A whisper is a session of its own, so switching either way starts a fresh chat.
    private func toggleWhisper() {
        withAnimation(.brightEaseInOut) {
            if viewModel.isWhisper {
                startNewChat()
            } else {
                startTemporaryChat()
            }
        }
    }

    private func openThread(_ entry: LighthouseHistoryEntry) {
        guard let id = entry.threadID else { return }
        attachments = []
        Task { await viewModel.openThread(id) }
    }

    private enum Constants {
        static let menuLabel = "Lighthouse menu"
        static let closeLabel = "Close"
        static let whisperTitle = "Whisper mode"
        static let temporaryChatTitle = "Temporary Chat"
        static let whisperLabelDuration: Duration = .seconds(3)
    }
}

// The topics above the input, in Lighthouse and on the inner screens' ask bar alike.
extension LighthouseViewModel {
    var suggestionTopics: [BrightSuggestionTopic] {
        (screenTopic.map { [$0] } ?? []) + [startersTopic] + BrightSuggestionsDemo.topics
    }

    private var startersTopic: BrightSuggestionTopic {
        BrightSuggestionTopic(
            title: LighthouseTopicConstants.startersTitle,
            systemImage: LighthouseTopicConstants.startersSymbol,
            prompts: LighthouseTopicConstants.starters + customPrompts,
            isFixed: true,
            showsAll: true
        )
    }

    private var screenTopic: BrightSuggestionTopic? {
        let starters = LighthouseScreens.shared.starters
        guard !starters.isEmpty else { return nil }
        return BrightSuggestionTopic(
            title: LighthouseTopicConstants.suggestedTitle,
            systemImage: "sparkles",
            prompts: starters,
            isFixed: true
        )
    }
}

private enum LighthouseTopicConstants {
    static let suggestedTitle = "Suggested"
    static let startersTitle = "Log"
    static let startersSymbol = "bolt.fill"
    static let starters = [
        "Log Hydration",
        "Log Nutrition",
        "Log Weight",
    ]
}

private struct LighthouseTopBar<Bar: View>: ViewModifier {
    @ViewBuilder let bar: Bar

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.safeAreaBar(edge: .top, spacing: .spacing0x) { bar }
        } else {
            content.overlay(alignment: .top) { bar }
        }
    }
}

private struct LighthouseScreenPresentations: ViewModifier {
    @Bindable var viewModel: LighthouseViewModel
    @Binding var showingHistory: Bool
    @Binding var attachments: [BrightChatAttachment]
    @Binding var attachmentSource: BrightChatAttachmentSource?
    @Binding var pickedPhotos: [PhotosPickerItem]
    let onOpen: (LighthouseHistoryEntry) -> Void

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $showingHistory) {
                LighthouseHistorySheet(viewModel: viewModel, onOpen: onOpen)
            }
            .sheet(isPresented: $viewModel.showingCheckIns) {
                LighthouseCheckInsSheet(model: viewModel.session.checkIns) { thread in
                    viewModel.showingCheckIns = false
                    Task { await viewModel.openThread(thread) }
                }
            }
            .modifier(LighthouseConsentAlert(
                isPresented: viewModel.consentRequest != nil,
                onContinue: { viewModel.answerConsent(continue: true) },
                onNotNow: { viewModel.answerConsent(continue: false) }
            ))
            .sheet(item: $viewModel.moreModelsDisclosure) { _ in
                LighthouseMoreModelsDisclosureSheet(
                    onContinue: { viewModel.answerMoreModelsDisclosure(continue: true) },
                    onNotNow: { viewModel.answerMoreModelsDisclosure(continue: false) }
                )
            }
            .sheet(isPresented: $viewModel.showingSettings) {
                LighthouseSettingsSheet(chat: viewModel)
            }
            .sheet(item: $viewModel.chartFeature) { kind in
                NavigationStack {
                    switch kind {
                    case .intake, .macros, .micros, .nutrition:
                        NutritionView()
                    case .sleep:
                        SleepView()
                    case .water:
                        HydrationView()
                    default:
                        BrightPageViewV5(title: kind.title) {
                            EmptyView()
                        }
                    }
                }
            }
            .photosPicker(
                isPresented: attaching(.photos),
                selection: $pickedPhotos,
                maxSelectionCount: Constants.maxAttachments,
                matching: .images
            )
            .onChange(of: pickedPhotos) { _, items in
                guard !items.isEmpty else { return }
                pickedPhotos = []
                Task { await attach(items) }
            }
            .fullScreenCover(isPresented: attaching(.camera)) {
                BrightCameraPicker { image in
                    attachments.append(BrightChatAttachment(image: image))
                }
                .ignoresSafeArea()
            }
            .fileImporter(
                isPresented: attaching(.files),
                allowedContentTypes: [.image, .pdf],
                allowsMultipleSelection: true
            ) { result in
                attach(try? result.get())
            }
            .fullScreenCover(isPresented: $viewModel.showingModelSelector) {
                LighthouseModelSelectorView(
                    currentModel: viewModel.selectedModel,
                    keys: viewModel.ownKeys,
                    speed: viewModel.speed,
                    onSpeedPicked: viewModel.pickSpeed
                ) {
                    viewModel.selectedModel = $0
                }
            }
    }

    private func attaching(_ source: BrightChatAttachmentSource) -> Binding<Bool> {
        Binding(
            get: { attachmentSource == source },
            set: { if !$0, attachmentSource == source { attachmentSource = nil } }
        )
    }

    private func attach(_ items: [PhotosPickerItem]) async {
        for item in items {
            guard let data = try? await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else { continue }
            attachments.append(BrightChatAttachment(image: image))
        }
    }

    private func attach(_ urls: [URL]?) {
        for url in urls ?? [] {
            let accessed = url.startAccessingSecurityScopedResource()
            defer {
                if accessed { url.stopAccessingSecurityScopedResource() }
            }
            guard let data = try? Data(contentsOf: url) else { continue }
            if UTType(filenameExtension: url.pathExtension)?.conforms(to: .pdf) == true {
                guard let preview = PDFDocument(data: data)?.page(at: 0)?.thumbnail(of: Constants.pdfPreviewSize, for: .mediaBox) else { continue }
                attachments.append(BrightChatAttachment(image: preview, file: data, contentType: "application/pdf"))
            } else if let image = UIImage(data: data) {
                attachments.append(BrightChatAttachment(image: image))
            }
        }
    }

    private enum Constants {
        static let maxAttachments = 4
        static let pdfPreviewSize = CGSize(width: 240, height: 320)
    }
}
