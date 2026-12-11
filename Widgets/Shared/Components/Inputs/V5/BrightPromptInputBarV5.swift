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
        // Attachments sit inside the bar, above the text, and open it out as a long question does.
        VStack(alignment: .leading, spacing: .spacing1x) {
            if !attachments.isEmpty {
                attachmentStrip
                    .transition(.scale(scale: 0.9, anchor: .topLeading).combined(with: .opacity))
            }

            // A typed line break opens it out too, which the measured text wouldn't show as a wrap.
            BrightPromptBarLayout(forcesWrap: !attachments.isEmpty || text.contains("\n")) {
                if showsModelPicker {
                    modelPicker
                        .frame(height: BrightButtonSizes.large.rawValue)
                }

                field
                    .layoutValue(key: BrightPromptBarFieldKey.self, value: true)

                // The text as plain text, unseen: it measures where the field's lines break.
                Text(text.isEmpty ? " " : text)
                    .font(.standard(size: .body1, weight: .regular))
                    .hidden()
                    .layoutValue(key: BrightPromptBarProbeKey.self, value: true)

                attachMenu

                actionButton
            }
        }
        .padding(Constants.inset)
        .frame(minHeight: Constants.height)
        .contentShape(RoundedRectangle(cornerRadius: .cardCornerRadius, style: .continuous))
        .onTapGesture { isFocused.wrappedValue = true }
        .modifier(BrightGlassEffectV5(shape: .roundedRect, cornerRadius: .cardCornerRadius))
        .animation(.brightBouncy, value: isBusy)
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
        // The same in both arrangements, so the layout can measure where the text wraps.
        .padding(.vertical, Constants.fieldInset)
        .padding(.leading, .spacing105x)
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
        }
    }

    private func thumbnail(_ attachment: BrightChatAttachment) -> some View {
        Image(uiImage: attachment.image)
            .resizable()
            .scaledToFill()
            .frame(width: Constants.thumbnailSize, height: Constants.thumbnailSize)
            // Concentric with the bar, which is inset from the thumbnail's corner by its rim.
            .clipShape(RoundedRectangle(cornerRadius: CGFloat.cardCornerRadius.concentric(inset: Constants.inset), style: .continuous))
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
                // Clear of the rounded corner.
                .padding(.spacing1x)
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
            case .send, .suggesting: .defaultBlackWhite
            case .suggest, .dictate: nil
            }
        }

        // Send, and the sparkles while the suggestions show, stand out solid: white on dark, black on light.
        var color: Color? {
            self == .send || self == .suggesting ? .defaultWhiteBlack : nil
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
        // Plain glass and the solid fill are different looks, so the sparkles crossfade between
        // them as the suggestions open and close.
        .id(isSuggesting)
        .transition(.opacity)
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

// The bar's controls in a row around the field while the text fits on a line there; once it
// wouldn't, the field takes the full width on top and the controls sit in a row beneath, keeping
// their sides. The layout asks the field itself whether its text wraps at the row's width, so the
// switch lands exactly where the text would break. One layout for both, so the field keeps its
// identity and the keyboard stays up.
struct BrightPromptBarLayout: Layout {
    // Opens out regardless, as attachments do.
    var forcesWrap = false
    var spacing: CGFloat = .spacing1x

    private struct Parts {
        var leading: [LayoutSubview] = []
        var field: LayoutSubview?
        var probe: LayoutSubview?
        var trailing: [LayoutSubview] = []
    }

    private struct Arrangement {
        var isWrapped: Bool
        var fieldWidth: CGFloat
        var fieldHeight: CGFloat
        var rowHeight: CGFloat

        var height: CGFloat {
            isWrapped
                ? BrightPromptBarLayoutConstants.wrappedTop + fieldHeight + BrightPromptBarLayoutConstants.wrappedGap + rowHeight
                : max(fieldHeight, rowHeight)
        }
    }

    private func split(_ subviews: Subviews) -> Parts {
        var parts = Parts()
        for subview in subviews {
            if subview[BrightPromptBarProbeKey.self] {
                parts.probe = subview
            } else if subview[BrightPromptBarFieldKey.self] {
                parts.field = subview
            } else if parts.field == nil {
                parts.leading.append(subview)
            } else {
                parts.trailing.append(subview)
            }
        }
        return parts
    }

    private func rowWidth(of controls: [LayoutSubview]) -> CGFloat {
        guard !controls.isEmpty else { return 0 }
        return controls.map { $0.sizeThatFits(.unspecified).width }.reduce(0, +) + spacing * CGFloat(controls.count - 1)
    }

    private func rowHeight(of controls: [LayoutSubview]) -> CGFloat {
        controls.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
    }

    // The field sits flush after the leading controls, its own padding the gap, and a spacing
    // before the trailing ones.
    private func arrange(_ parts: Parts, width: CGFloat) -> Arrangement {
        let controlsHeight = rowHeight(of: parts.leading + parts.trailing)
        let rowFieldWidth = max(width - rowWidth(of: parts.leading) - rowWidth(of: parts.trailing) - (parts.trailing.isEmpty ? 0 : spacing), 0)
        guard let field = parts.field else {
            return Arrangement(isWrapped: false, fieldWidth: rowFieldWidth, fieldHeight: 0, rowHeight: controlsHeight)
        }
        // Plain text measures its line breaks reliably, where a vertical text field doesn't. Its
        // width is the field's less the field's own padding and a margin, so the bar opens out a
        // touch before the field itself would break the line, never after.
        let textsWrap = parts.probe.map { probe in
            let lineHeight = probe.sizeThatFits(.unspecified).height
            let textWidth = max(rowFieldWidth - Constants.fieldPadding - Constants.breakMargin, 0)
            return probe.sizeThatFits(ProposedViewSize(width: textWidth, height: nil)).height > lineHeight + Constants.tolerance
        } ?? false
        let isWrapped = forcesWrap || textsWrap
        let rowFieldHeight = field.sizeThatFits(ProposedViewSize(width: rowFieldWidth, height: nil)).height
        guard isWrapped else {
            return Arrangement(isWrapped: false, fieldWidth: rowFieldWidth, fieldHeight: rowFieldHeight, rowHeight: controlsHeight)
        }
        let fieldHeight = field.sizeThatFits(ProposedViewSize(width: width, height: nil)).height
        return Arrangement(isWrapped: true, fieldWidth: width, fieldHeight: fieldHeight, rowHeight: controlsHeight)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let parts = split(subviews)
        let width = proposal.width ?? rowWidth(of: parts.leading + parts.trailing) + spacing
        return CGSize(width: width, height: arrange(parts, width: width).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let parts = split(subviews)
        let arrangement = arrange(parts, width: bounds.width)
        let rowBottom = bounds.maxY
        var x = bounds.minX
        for control in parts.leading {
            let size = control.sizeThatFits(.unspecified)
            control.place(at: CGPoint(x: x, y: rowBottom), anchor: .bottomLeading, proposal: ProposedViewSize(size))
            x += size.width + spacing
        }
        if let field = parts.field {
            let fieldSize = ProposedViewSize(width: arrangement.fieldWidth, height: arrangement.fieldHeight)
            if arrangement.isWrapped {
                field.place(at: CGPoint(x: bounds.minX, y: bounds.minY + BrightPromptBarLayoutConstants.wrappedTop), anchor: .topLeading, proposal: fieldSize)
            } else {
                // Flush after the leading controls, centred on the row.
                let fieldX = parts.leading.isEmpty ? bounds.minX : x - spacing
                field.place(at: CGPoint(x: fieldX, y: rowBottom - arrangement.rowHeight / 2), anchor: .leading, proposal: fieldSize)
            }
        }
        parts.probe?.place(at: bounds.origin, anchor: .topLeading, proposal: .zero)
        var trailingX = bounds.maxX
        for control in parts.trailing.reversed() {
            let size = control.sizeThatFits(.unspecified)
            control.place(at: CGPoint(x: trailingX, y: rowBottom), anchor: .bottomTrailing, proposal: ProposedViewSize(size))
            trailingX -= size.width + spacing
        }
    }

    private enum Constants {
        // Rounding in a text's height that isn't a second line.
        static let tolerance: CGFloat = 1
        // The field's leading padding, which its text doesn't get to use.
        static let fieldPadding: CGFloat = .spacing105x
        static let breakMargin: CGFloat = .spacing1x
    }
}

// Room the opened-out bar gives its text: above it, so it starts as far from the bar's top as from
// its side, and between it and the buttons.
private enum BrightPromptBarLayoutConstants {
    static let wrappedTop: CGFloat = .spacing05x
    static let wrappedGap: CGFloat = .spacing1x
}

struct BrightPromptBarFieldKey: LayoutValueKey {
    static let defaultValue = false
}

struct BrightPromptBarProbeKey: LayoutValueKey {
    static let defaultValue = false
}

// Shared with the ask bar on inner screens, so the two sit and size alike.
enum BrightPromptBarMetrics {
    // One line: the 44pt controls with a 6pt rim above and below.
    static let height: CGFloat = 56
    static let inset = (height - BrightButtonSizes.large.rawValue) / 2
    // From the screen's sides, as the dock sits.
    static let margin: CGFloat = 21
    // Below the bar: from the screen's bottom edge, or from the keyboard while it's up.
    static let bottomGap: CGFloat = .spacing205x
}

private enum Constants {
    static let height = BrightPromptBarMetrics.height
    static let inset = BrightPromptBarMetrics.inset
    static let fieldInset: CGFloat = .spacing1x
    static let maxLines = 5
    static let thumbnailSize: CGFloat = .spacing10x + .spacing5x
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
