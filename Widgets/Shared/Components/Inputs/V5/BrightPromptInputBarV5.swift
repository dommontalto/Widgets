//
//  BrightPromptInputBarV5.swift
//  Bright
//
//  Created by Dom Montalto on 24/8/2026.
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI
import UIKit

// An image (or a document, shown by its first page) waiting in the input card to go with the next message.
nonisolated struct BrightChatAttachment: Identifiable, Equatable {
    let id = UUID()
    let image: UIImage
    // A document's own bytes and type; an image is sent as its JPEG.
    var file: Data?
    var contentType: String?

    init(image: UIImage, file: Data? = nil, contentType: String? = nil) {
        self.image = image
        self.file = file
        self.contentType = contentType
    }

    var isDocument: Bool { contentType == "application/pdf" }

    // What to upload: a document as it came, an image as a JPEG.
    var upload: (Data, String)? {
        if let file, let contentType { return (file, contentType) }
        return image.jpegData(compressionQuality: 0.85).map { ($0, "image/jpeg") }
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id
    }
}

// Where the "+" can pull an attachment from.
enum BrightChatAttachmentSource: CaseIterable, Identifiable {
    case camera
    case photos
    case files

    var id: Self { self }

    var title: String {
        switch self {
        case .camera: "Camera"
        case .photos: "Photos"
        case .files: "Files"
        }
    }

    var symbol: String {
        switch self {
        case .camera: "camera"
        case .photos: "photo.on.rectangle"
        case .files: "folder"
        }
    }

    // The simulator has no camera, so the option only shows where it works.
    var isAvailable: Bool {
        switch self {
        case .camera: UIImagePickerController.isSourceTypeAvailable(.camera)
        case .photos, .files: true
        }
    }
}

struct BrightPromptInputBarV5<ModelPicker: View>: View {
    @Binding var text: String
    @Binding var attachments: [BrightChatAttachment]
    let isBusy: Bool
    var isFocused: FocusState<Bool>.Binding
    var showsModelPicker: Bool
    var onSend: () -> Void
    var onStop: () -> Void
    var onAttach: (BrightChatAttachmentSource) -> Void
    // Pass the caller's own so it can watch the mic — Lighthouse shows the
    // orb listening — otherwise the bar keeps one to itself.
    var sharedDictation: BrightDictation?
    // Reported in the chat's input coordinate space, so a sent bubble can be
    // laid over the field it flies out of.
    var fieldFrame: Binding<CGRect>
    // Shown in place of the usual placeholder when the opener asked for one.
    var fixedPlaceholder: String?
    // With nothing typed the round button shows sparkles and calls this to show or hide the
    // suggestions; without it, it dictates.
    var onSuggest: (() -> Void)?
    var isSuggesting: Bool
    @ViewBuilder var modelPicker: ModelPicker

    @State private var nudge = 0
    @State private var ownDictation = BrightDictation()

    private var dictation: BrightDictation {
        sharedDictation ?? ownDictation
    }

    init(
        text: Binding<String>,
        attachments: Binding<[BrightChatAttachment]> = .constant([]),
        isBusy: Bool,
        isFocused: FocusState<Bool>.Binding,
        showsModelPicker: Bool,
        onSend: @escaping () -> Void,
        onStop: @escaping () -> Void,
        onAttach: @escaping (BrightChatAttachmentSource) -> Void = { _ in },
        dictation: BrightDictation? = nil,
        fieldFrame: Binding<CGRect> = .constant(.zero),
        fixedPlaceholder: String? = nil,
        onSuggest: (() -> Void)? = nil,
        isSuggesting: Bool = false,
        @ViewBuilder modelPicker: () -> ModelPicker
    ) {
        _text = text
        _attachments = attachments
        self.isBusy = isBusy
        self.isFocused = isFocused
        self.showsModelPicker = showsModelPicker
        self.onSend = onSend
        self.onStop = onStop
        self.onAttach = onAttach
        self.sharedDictation = dictation
        self.fieldFrame = fieldFrame
        self.fixedPlaceholder = fixedPlaceholder
        self.onSuggest = onSuggest
        self.isSuggesting = isSuggesting
        self.modelPicker = modelPicker()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing1x) {
            if !attachments.isEmpty {
                attachmentStrip
                    .transition(.scale(scale: 0.9, anchor: .bottomLeading).combined(with: .opacity))
            }

            HStack(alignment: .bottom, spacing: .spacing1x) {
                if showsModelPicker {
                    modelPicker
                        .frame(height: BrightButtonSizes.large.rawValue)
                }

                field
                    .frame(maxWidth: .infinity, alignment: .leading)

                attachMenu

                actionButton
            }
            .padding(Constants.inset)
            .frame(minHeight: Constants.height)
            .contentShape(Capsule())
            .onTapGesture { isFocused.wrappedValue = true }
            .modifier(BrightGlassEffectV5())
        }
        .animation(.brightBouncy, value: isBusy)
        .animation(.brightSnappy, value: attachments)
        .animation(.brightSnappy, value: action)
        .onDisappear { dictation.stop() }
        .onChange(of: dictation.isStartRequested, initial: true) { _, isStartRequested in
            guard isStartRequested else { return }
            dictation.isStartRequested = false
            Task { await dictation.start($text) }
        }
        .frame(maxWidth: .infinity)
        .geometryGroup()
    }

    private var field: some View {
        ZStack(alignment: .leading) {
            if text.isEmpty {
                BrightText(fixedPlaceholder ?? Constants.placeholder, size: .body1, color: .lightTextColor)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .allowsHitTesting(false)
                    .brightWiggleV5(trigger: nudge)
            }

            TextField("", text: $text, axis: .vertical)
                .accessibilityLabel(fixedPlaceholder ?? Constants.placeholder)
                .font(.standard(size: .body1, weight: .regular))
                .foregroundStyle(Color.textColor)
                .lineLimit(1 ... Constants.maxLines)
                .focused(isFocused)
                .submitLabel(.return)
        }
        .padding(.vertical, Constants.fieldInset)
        .padding(.leading, showsModelPicker ? .spacing05x : .spacing105x)
        .frame(minHeight: BrightButtonSizes.large.rawValue)
        .onGeometryChange(for: CGRect.self) {
            $0.frame(in: .named(BrightChatSpace.input))
        } action: { fieldFrame.wrappedValue = $0 }
    }

    private var attachmentStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: .spacing2x) {
                ForEach(attachments) { attachment in
                    thumbnail(attachment)
                }
            }
            .padding(.top, .spacing1x)
            .padding(.horizontal, .spacing1x)
        }
        .scrollClipDisabled()
    }

    private func thumbnail(_ attachment: BrightChatAttachment) -> some View {
        Image(uiImage: attachment.image)
            .resizable()
            .scaledToFill()
            .frame(width: Constants.thumbnailSize, height: Constants.thumbnailSize)
            .clipShape(RoundedRectangle(cornerRadius: .squareCornerRadius, style: .continuous))
            .overlay(alignment: .topTrailing) {
                Button {
                    attachments.removeAll { $0.id == attachment.id }
                } label: {
                    Image(systemName: "xmark")
                        .font(.standard(size: .body5, weight: .medium))
                        .foregroundStyle(Color.white)
                        .frame(width: Constants.removeSize, height: Constants.removeSize)
                        .background(Color.black.opacity(.lowOpacity), in: .circle)
                        .contentShape(Circle())
                }
                .accessibilityLabel(attachment.isDocument ? "Remove file" : "Remove photo")
                .padding(.spacing05x)
            }
    }

    // Each source the "+" can draw from; the caller presents the picker.
    // The bar sits at the foot of the screen, so the menu opens upward and
    // iOS stacks its items from the button up — reversed here so the first
    // source reads at the top.
    private var attachMenu: some View {
        Menu {
            ForEach(BrightChatAttachmentSource.allCases.filter(\.isAvailable).reversed()) { source in
                Button {
                    onAttach(source)
                } label: {
                    Label(source.title, systemImage: source.symbol)
                }
            }
        } label: {
            glyph("plus")
        }
        .accessibilityLabel("Add a photo or file")
    }

    // A bare glyph rather than a BrightRoundButton: inside the card's own glass
    // a second glass circle reads as a chip.
    private func glyph(_ systemImage: String) -> some View {
        Image(systemName: systemImage)
            .font(.standard(size: .subheading1, weight: .regular))
            .foregroundStyle(Color.textColor)
            // Narrower than it is tall so the two glyphs sit close together
            // while each keeps a 44pt-tall tap target.
            .frame(width: BrightButtonSizes.medium.rawValue, height: BrightButtonSizes.large.rawValue)
            .contentShape(Rectangle())
    }

    // What the round button does right now: with nothing to send it listens,
    // and it morphs into the send arrow as soon as there's something typed.
    private enum Action {
        case stop
        case dictating
        case send
        case suggest
        case suggesting
        case dictate

        var symbol: String {
            switch self {
            case .stop: "stop.fill"
            case .dictating: "waveform"
            case .send: "arrow.up"
            case .suggest, .suggesting: "sparkles"
            case .dictate: "mic.fill"
            }
        }

        var label: String {
            switch self {
            case .stop: "Stop"
            case .dictating: "Stop dictation"
            case .send: "Send"
            case .suggest: "Show suggestions"
            case .suggesting: "Hide suggestions"
            case .dictate: "Dictate"
            }
        }

        var imageColor: Color? {
            switch self {
            case .dictating, .stop: .defaultRed
            case .send: .defaultBlackWhite
            case .suggest, .suggesting, .dictate: nil
            }
        }

        // Send stands out solid: white on dark, black on light.
        var color: Color? {
            self == .send ? .defaultWhiteBlack : nil
        }
    }

    // While busy, a typed question shows Send (it queues, LH-QUEUE); an empty field shows Stop.
    private var action: Action {
        if isBusy, !hasContent || dictation.isListening {
            .stop
        } else if dictation.isListening {
            .dictating
        } else if hasContent {
            .send
        } else if onSuggest != nil {
            isSuggesting ? .suggesting : .suggest
        } else {
            .dictate
        }
    }

    private var hasContent: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !attachments.isEmpty
    }

    private var actionButton: some View {
        BrightRoundButton(
            systemImage: action.symbol,
            size: .large,
            color: action.color,
            imageColor: action.imageColor
        ) {
            switch action {
            case .stop: onStop()
            case .dictating, .dictate: dictation.toggle($text)
            case .suggest, .suggesting: onSuggest?()
            case .send: send()
            }
        }
        .accessibilityLabel(action.label)
        .symbolEffect(.variableColor.iterative, isActive: action == .dictating)
        .brightHapticV5(.light, trigger: isSuggesting)
        .contentTransition(.symbolEffect(.replace.upUp))
        .brightHapticV5(.light, trigger: dictation.isListening)
    }

    private func send() {
        guard hasContent else {
            nudge += 1
            return
        }

        dictation.stop()
        onSend()
    }
}

// Shared with the ask bar on inner screens, so the two sit and size alike.
enum BrightPromptBarMetrics {
    // The system dock's capsule on iPhone, measured rather than documented.
    static let height: CGFloat = 62
    static let inset = (height - BrightButtonSizes.large.rawValue) / 2
    // From the screen's sides and bottom edge, as the dock sits.
    static let margin: CGFloat = 21
    // Above the keyboard while typing.
    static let typingGap: CGFloat = .spacing1x
}

private enum Constants {
    static let height = BrightPromptBarMetrics.height
    static let inset = BrightPromptBarMetrics.inset
    static let fieldInset: CGFloat = .spacing105x
    static let maxLines = 5
    static let thumbnailSize: CGFloat = .spacing10x
    static let removeSize: CGFloat = .spacing3x
    static let placeholder = "Ask Lighthouse Anything"
}

extension BrightPromptInputBarV5 where ModelPicker == EmptyView {
    init(
        text: Binding<String>,
        attachments: Binding<[BrightChatAttachment]> = .constant([]),
        isBusy: Bool,
        isFocused: FocusState<Bool>.Binding,
        showsModelPicker: Bool = false,
        onSend: @escaping () -> Void,
        onStop: @escaping () -> Void,
        onAttach: @escaping (BrightChatAttachmentSource) -> Void = { _ in },
        dictation: BrightDictation? = nil,
        fieldFrame: Binding<CGRect> = .constant(.zero),
        fixedPlaceholder: String? = nil,
        onSuggest: (() -> Void)? = nil,
        isSuggesting: Bool = false
    ) {
        self.init(
            text: text,
            attachments: attachments,
            isBusy: isBusy,
            isFocused: isFocused,
            showsModelPicker: showsModelPicker,
            onSend: onSend,
            onStop: onStop,
            onAttach: onAttach,
            dictation: dictation,
            fieldFrame: fieldFrame,
            fixedPlaceholder: fixedPlaceholder,
            onSuggest: onSuggest,
            isSuggesting: isSuggesting
        ) {
            EmptyView()
        }
    }
}

#Preview {
    @Previewable @State var text = ""
    @Previewable @FocusState var isFocused: Bool

    BrightPromptInputBarV5(
        text: $text,
        isBusy: false,
        isFocused: $isFocused,
        onSend: {},
        onStop: {}
    )
    .padding(.spacing3x)
    .frame(maxHeight: .infinity, alignment: .bottom)
    .background(Color.defaultBackground.ignoresSafeArea())
}
