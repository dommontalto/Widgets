//
//  LighthouseResponseView.swift
//  Bright
//
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI

// A reply in the thread: the real thinking steps, then its blocks in the order the
// engine sent them. Block types this version doesn't know are skipped.
struct LighthouseResponseView: View {
    let reply: LighthouseReply
    let onSend: (String) -> Void
    let onAnswer: (LighthouseBlock.Choices, String) -> Void
    let onNextStep: (LighthouseBlock.NextStep) -> Void
    var onRate: (LighthouseRating) -> Void = { _ in }
    var cardState: (LighthouseBlock.Card) -> LighthouseCardState = { _ in .pending }
    var onDecide: (LighthouseBlock.Card, LighthouseBlock.Card.Action, LighthouseDecision) -> Void = { _, _, _ in }
    var onChartTap: (HealthWidgetKind) -> Void = { _ in }
    var onLink: (BrightLinkTarget) -> Void = { _ in }

    @State private var isCopied = false
    @State private var tappedRating: LighthouseRating?
    @State private var shareTaps = 0

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing4x) {
            if let progress = reply.uploadProgress {
                uploadRow(progress)
            }

            if reply.hasThinking {
                LighthouseThinkingInline(steps: thoughtSteps, thoughtSeconds: reply.thoughtSeconds, isLive: true)
            }

            ForEach(reply.blocks) { block in
                if case .text = block {
                    blockView(block)
                } else {
                    blockView(block)
                        .modifier(LighthouseBlockEntrance())
                }
            }

            if reply.status == .stopped {
                stoppedRow
            } else if reply.status == .completed, !reply.text.isEmpty {
                actions
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // `.contain` keeps the thumbs' and actions' own identifiers under the reply's.
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("lighthouse.reply")
    }

    @ViewBuilder
    private func blockView(_ block: LighthouseBlock) -> some View {
        switch block {
        case let .text(text):
            LighthouseTextBlockView(block: text, claims: reply.claims(for: text.claims), allClaims: Array(reply.claimsByID.values),
                                    isStreaming: reply.status == .streaming)
        case let .choices(choices):
            LighthouseChoiceBox(
                options: choices.options,
                prompt: choices.prompt,
                allowsMultiple: choices.allowsMultiple,
                submitTitle: choices.submitLabel,
                isAnswered: reply.answeredChoices.contains(choices.id)
            ) { onAnswer(choices, $0) }
        case let .suggestions(suggestions):
            if reply.status == .completed {
                LighthouseChoiceBox(options: suggestions.items, onSubmit: onSend)
            }
        case let .chart(chart):
            LighthouseChartView(chart: chart, onTap: onChartTap)
        case let .notice(notice) where notice.onlyOpensGenomeSettings:
            EmptyView()
        case let .notice(notice):
            LighthouseNoticeView(notice: notice, onNextStep: onNextStep)
        case let .card(card):
            LighthouseCardView(card: card, state: cardState(card), onDecide: { onDecide(card, $0, $1) }, onOpen: onLink)
        case let .link(link):
            if link.isChip {
                BrightTagV5(title: link.label, systemImage: "arrow.up.right", isSelected: false) { onLink(link.target) }
            } else {
                BrightRowV5(link.label, icon: .symbol("arrow.up.right")) { onLink(link.target) }
            }
        case .unknown:
            BrightText(LighthouseUpdatePrompt.text, size: .body3, color: .lightTextColor)
        }
    }

    private var thoughtSteps: [LighthouseThoughtStep] {
        reply.steps.map { step in
            LighthouseThoughtStep(
                id: step.rowID,
                symbol: Self.symbol(kind: step.kind, tool: step.tool),
                title: step.label,
                detail: step.detail ?? "",
                isExpandable: !(step.detail ?? "").isEmpty,
                timing: step.ms.map(Self.timing)
            )
        }
    }

    private func uploadRow(_ progress: Double) -> some View {
        VStack(alignment: .leading, spacing: .spacing1x) {
            BrightText("\(Constants.uploading) \(Int((progress * 100).rounded()))%", size: .body3, color: .lightTextColor)
            ProgressView(value: progress)
                .tint(.textColor)
        }
        .accessibilityIdentifier("lighthouse.upload")
    }

    private var stoppedRow: some View {
        HStack(spacing: .spacing1x) {
            Image(systemName: "stop.circle")
                .font(.standard(size: .body1, weight: .regular))
            BrightText(Constants.stopped, size: .body1, color: .lightTextColor)
        }
        .foregroundStyle(Color.lightTextColor)
        .accessibilityIdentifier("lighthouse.stopped")
    }

    private var actions: some View {
        HStack(spacing: .spacing3x) {
            if reply.messageID != nil {
                ratingButton(.up)
                ratingButton(.down)
            }

            Button {
                UIPasteboard.general.string = reply.text
                isCopied = true
            } label: {
                actionIcon(isCopied ? "checkmark.circle" : "doc.on.doc")
                    .contentTransition(.symbolEffect(.replace))
            }
            .brightHapticV5(.success, trigger: isCopied) { _, copied in copied }
            .task(id: isCopied) {
                guard isCopied else { return }
                try? await Task.sleep(for: .seconds(Constants.copiedDuration))
                isCopied = false
            }

            ShareLink(item: reply.text) {
                actionIcon("square.and.arrow.up")
            }
            .simultaneousGesture(TapGesture().onEnded { shareTaps += 1 })
            .brightHapticV5(.light, trigger: shareTaps)

            Spacer(minLength: .spacing0x)

            BrightText(reply.createdAt.formatted(.brightTime), size: .body1, color: .lightTextColor)
        }
        .buttonStyle(.plain)
        .brightHapticV5(.light, trigger: reply.rating)
    }

    private func ratingButton(_ value: LighthouseRating) -> some View {
        let symbol = value == .up ? "hand.thumbsup" : "hand.thumbsdown"
        return Button {
            tappedRating = value
            onRate(value)
        } label: {
            actionIcon(reply.rating == value ? "\(symbol).fill" : symbol)
                .contentTransition(tappedRating == value ? .symbolEffect(.replace) : .identity)
        }
        .accessibilityLabel(value == .up ? "Good reply" : "Bad reply")
        .accessibilityAddTraits(reply.rating == value ? .isSelected : [])
        .accessibilityIdentifier("lighthouse.rate.\(value.rawValue)")
    }

    private func actionIcon(_ systemName: String) -> some View {
        Image(systemName: systemName)
            .font(.standardSFPro(size: .body1, weight: .regular))
            .foregroundStyle(Color.lightTextColor)
            .frame(width: Constants.iconSize, height: Constants.iconSize)
            .contentShape(Rectangle())
    }

    static func timing(_ ms: Int) -> String {
        "\((Double(ms) / 1000).formatted(.number.precision(.fractionLength(2)))) s"
    }

    static func symbol(kind: String, tool: String?) -> String {
        switch kind {
        case "gate": return "checkmark.shield"
        case "context": return "text.bubble"
        case "compose": return "pencil.line"
        case "validate": return "checkmark.seal"
        default: break
        }
        switch tool {
        case "personal_data": return "heart.text.square"
        case "knowledge": return "books.vertical"
        case "atlas_query": return "person.3"
        case "food_log": return "fork.knife"
        case "program_builder": return "figure.strengthtraining.traditional"
        case "parse_document": return "doc.text.magnifyingglass"
        case "create_checkin": return "person.badge.clock"
        case "log_water": return "drop"
        case "log_weight": return "scalemass"
        case "log_activity": return "figure.run"
        case "undo_log": return "arrow.uturn.backward"
        case "create_waypoint": return "location.north.circle"
        default: return "gearshape"
        }
    }

    private enum Constants {
        static let stopped = "Stopped"
        static let uploading = "Uploading"
        static let copiedDuration: Double = 2
        static let iconSize: CGFloat = .spacing4x
    }
}

// MARK: - Text

struct LighthouseTextBlockView: View {
    let block: LighthouseBlock.Text
    let claims: [LighthouseClaim]
    // Every claim in the reply, for the Atlas group size an Atlas figure is shown with.
    var allClaims: [LighthouseClaim] = []
    var isStreaming = false

    @State private var showsClaims = false

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing2x) {
            if block.isGeneralKnowledge {
                Label(Constants.generalKnowledge, systemImage: "books.vertical")
                    .font(.standard(size: .body4, weight: .regular))
                    .foregroundStyle(Color.lightTextColor)
            }

            LighthouseMarkdown(text: block.text, streams: isStreaming)

            // A general-knowledge block isn't the person's data, so it has no figures line.
            if !claims.isEmpty, !block.isGeneralKnowledge {
                claimsDisclosure
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var claimsDisclosure: some View {
        VStack(alignment: .leading, spacing: .spacing1x) {
            Button {
                withAnimation(.brightSnappy) { showsClaims.toggle() }
            } label: {
                HStack(spacing: .spacing1x) {
                    Image(systemName: "number")
                    BrightText(claims.count == 1 ? Constants.oneFigure : "Based on \(claims.count) figures", size: .body4, color: .lightTextColor)
                    Image(systemName: "chevron.forward")
                        .rotationEffect(.degrees(showsClaims ? 90 : 0))
                    Spacer(minLength: .spacing0x)
                }
                .font(.standard(size: .body4, weight: .regular))
                .foregroundStyle(Color.lightTextColor)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .brightHapticV5(.light, trigger: showsClaims)

            if showsClaims {
                VStack(alignment: .leading, spacing: .spacing105x) {
                    ForEach(claims) { claim in
                        claimRow(claim)
                    }
                }
                .padding(.leading, .spacing2x)
                .transition(.opacity)
            }
        }
    }

    private func claimRow(_ claim: LighthouseClaim) -> some View {
        VStack(alignment: .leading, spacing: .spacing025x) {
            HStack(alignment: .firstTextBaseline, spacing: .spacing1x) {
                BrightText(claim.label.capitalizedFirst, size: .body4, color: .semiLightTextColor)
                Spacer(minLength: .spacing1x)
                BrightText(claim.displayValue, size: .body4)
                    .monospacedDigit()
            }
            BrightText(Self.provenance(of: claim, among: allClaims), size: .body5, color: .lightTextColor)
        }
    }

    static func provenance(of claim: LighthouseClaim, among all: [LighthouseClaim] = []) -> String {
        let who = switch (claim.source, claim.population) {
        case ("atlas", _): atlasPeople(all).map { "From Atlas · \($0) people" } ?? "From Atlas"
        case (_, "cohort"): "People like you"
        case (_, "population"): "Everyone on Bright"
        case (_, "general"): "General knowledge"
        default: "Your data"
        }
        return [who, claim.window?.replacingOccurrences(of: "..", with: " – ")].compactMap { $0 }.joined(separator: " · ")
    }

    // The group an Atlas comparison read: its "people analysed" count, else any Atlas count of people.
    static func atlasPeople(_ claims: [LighthouseClaim]) -> String? {
        let counts = claims.filter { $0.source == "atlas" && $0.unit == "people" }
        let picked = counts.first { $0.label.localizedCaseInsensitiveContains("analysed") } ?? counts.first
        guard case let .number(value)? = picked?.value else { return nil }
        return Int(value).formatted(.number)
    }

    private enum Constants {
        static let generalKnowledge = "General knowledge · not your data"
        static let oneFigure = "Based on 1 figure"
    }
}

// Markdown as the engine writes it: paragraphs, bullet and numbered lists, and headings,
// with inline emphasis. Anything else reads as plain text.
struct LighthouseMarkdown: View {
    let text: String

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.openURL) private var openURL
    // An answer that streams in here lands word by word, each blurring into
    // focus; one that's already whole is selectable text.
    @State private var isStreamed: Bool
    @State private var cache = LighthouseMarkdownCache()
    @State private var arrivals = LighthouseWordArrivals()

    init(text: String, streams: Bool = false) {
        self.text = text
        _isStreamed = State(initialValue: streams)
    }

    var body: some View {
        if isStreamed {
            LighthouseStreamingText(lines: Self.lines(text), arrivals: arrivals)
        } else {
            LighthouseSelectableText(
                text: cache.attributed(text, colorScheme: colorScheme),
                onLink: { openURL($0) }
            )
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    enum Line: Equatable {
        case heading(String)
        case bullet(marker: String, text: String)
        case paragraph(String)
    }

    static func inline(_ text: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
    }

    // One string, so a selection can run across paragraphs and list items.
    static func attributed(_ lines: [Line], colorScheme: ColorScheme) -> NSAttributedString {
        let traits = UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light)
        let textColor = UIColor(Color.textColor).resolvedColor(with: traits)
        let markerColor = UIColor(Color.semiLightTextColor).resolvedColor(with: traits)
        let result = NSMutableAttributedString()
        for (index, line) in lines.enumerated() {
            let style = NSMutableParagraphStyle()
            style.lineSpacing = .lineSpacingMedium
            style.paragraphSpacing = .spacing2x
            let piece = NSMutableAttributedString()
            switch line {
            case let .heading(text):
                piece.append(styled(inline(text), weight: .medium, color: textColor))
            case let .bullet(marker, text):
                let markerFont = font(weight: .regular)
                let indent = (marker as NSString).size(withAttributes: [.font: markerFont]).width + .spacing1x
                style.tabStops = [NSTextTab(textAlignment: .left, location: indent)]
                style.headIndent = indent
                piece.append(NSAttributedString(string: "\(marker)\t", attributes: [.font: markerFont, .foregroundColor: markerColor]))
                piece.append(styled(inline(text), weight: .regular, color: textColor))
            case let .paragraph(text):
                piece.append(styled(inline(text), weight: .regular, color: textColor))
            }
            if index < lines.count - 1 {
                piece.append(NSAttributedString(string: "\n"))
            }
            piece.addAttribute(.paragraphStyle, value: style, range: NSRange(location: 0, length: piece.length))
            result.append(piece)
        }
        return result
    }

    static func styled(_ text: AttributedString, weight: UIFont.Weight, color: UIColor) -> NSAttributedString {
        let result = NSMutableAttributedString()
        for run in text.runs {
            let intent = run.inlinePresentationIntent ?? []
            var attributes: [NSAttributedString.Key: Any] = [
                .font: font(
                    weight: intent.contains(.stronglyEmphasized) ? .semibold : weight,
                    italic: intent.contains(.emphasized),
                    code: intent.contains(.code)
                ),
                .foregroundColor: color,
            ]
            if let link = run.link {
                attributes[.link] = link
            }
            result.append(NSAttributedString(string: String(text[run.range].characters), attributes: attributes))
        }
        return result
    }

    static func font(weight: UIFont.Weight, italic: Bool = false, code: Bool = false) -> UIFont {
        let size = FontSizes.body1.rawValue
        if code {
            return .monospacedSystemFont(ofSize: size, weight: weight)
        }
        var descriptor = UIFont.systemFont(ofSize: size, weight: weight).fontDescriptor
        descriptor = descriptor.withDesign(.rounded) ?? descriptor
        if italic {
            descriptor = descriptor.withSymbolicTraits(descriptor.symbolicTraits.union(.traitItalic)) ?? descriptor
        }
        return UIFont(descriptor: descriptor, size: size)
    }

    static func lines(_ text: String) -> [Line] {
        var result: [Line] = []
        var paragraph: [String] = []
        func flush() {
            guard !paragraph.isEmpty else { return }
            result.append(.paragraph(paragraph.joined(separator: " ")))
            paragraph = []
        }
        for raw in text.components(separatedBy: .newlines) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty {
                flush()
            } else if let heading = line.headingText {
                flush()
                result.append(.heading(heading))
            } else if line.hasPrefix("- ") || line.hasPrefix("* ") || line.hasPrefix("• ") {
                flush()
                result.append(.bullet(marker: "•", text: String(line.dropFirst(2))))
            } else if let (number, rest) = line.numbered {
                flush()
                result.append(.bullet(marker: "\(number).", text: rest))
            } else {
                paragraph.append(line)
            }
        }
        flush()
        return result
    }
}

private extension String {
    var headingText: String? {
        guard hasPrefix("#") else { return nil }
        let text = drop { $0 == "#" }
        guard text.hasPrefix(" ") else { return nil }
        return text.trimmingCharacters(in: .whitespaces)
    }

    var numbered: (Int, String)? {
        guard let dot = firstIndex(of: "."), let number = Int(self[startIndex ..< dot]),
              self[index(after: dot)...].hasPrefix(" ") else { return nil }
        return (number, self[index(after: dot)...].trimmingCharacters(in: .whitespaces))
    }

    var capitalizedFirst: String {
        prefix(1).uppercased() + dropFirst()
    }
}

// SwiftUI Text on iOS only copies a whole run; a part of an answer needs UITextView.
struct LighthouseSelectableText: UIViewRepresentable {
    let text: NSAttributedString
    let onLink: (URL) -> Void

    func makeUIView(context: Context) -> UITextView {
        let view = UITextView()
        view.isEditable = false
        view.isSelectable = true
        view.isScrollEnabled = false
        view.backgroundColor = .clear
        view.textContainerInset = .zero
        view.textContainer.lineFragmentPadding = 0
        view.delegate = context.coordinator
        view.accessibilityIdentifier = "lighthouse.text"
        return view
    }

    func updateUIView(_ view: UITextView, context: Context) {
        context.coordinator.onLink = onLink
        if view.attributedText != text {
            view.attributedText = text
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UITextView, context: Context) -> CGSize? {
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? .greatestFiniteMagnitude
        let size = uiView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
        return CGSize(width: width == .greatestFiniteMagnitude ? size.width : width, height: size.height)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onLink: onLink)
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var onLink: (URL) -> Void

        init(onLink: @escaping (URL) -> Void) {
            self.onLink = onLink
        }

        func textView(_ textView: UITextView, primaryActionFor textItem: UITextItem, defaultAction: UIAction) -> UIAction? {
            guard case let .link(url) = textItem.content else { return defaultAction }
            return UIAction { [onLink] _ in onLink(url) }
        }
    }
}

// MARK: - Notices

struct LighthouseNoticeView: View {
    let notice: LighthouseBlock.Notice
    let onNextStep: (LighthouseBlock.NextStep) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: .spacing2x) {
            HStack(alignment: .top, spacing: .spacing105x) {
                Image(systemName: symbol)
                    .font(.standard(size: .body1, weight: .regular))
                    .foregroundStyle(tint)

                BrightText(notice.text, size: .body2, color: .semiLightTextColor)
                    .lineSpacing(.lineSpacingMedium)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let resets = notice.resetsAt.flatMap({ Date(lighthouseISO: $0) }) {
                BrightText("\(Constants.resets) \(resets.formatted(.brightTimestamp))", size: .body4, color: .lightTextColor)
                    .accessibilityIdentifier("lighthouse.notice.resets")
            }

            if !notice.steps.isEmpty {
                HStack(spacing: .spacing1x) {
                    ForEach(Array(notice.steps.enumerated()), id: \.offset) { _, step in
                        BrightPillButton(step.label, buttonSize: .small) { onNextStep(step) }
                    }
                }
            }
        }
        .padding(.spacing2x)
        .modifier(BrightCardModifierV5())
        .accessibilityIdentifier("lighthouse.notice.\(notice.kind)")
    }

    private enum Constants {
        static let resets = "Resets"
    }

    private var symbol: String {
        switch notice.kind {
        case "usage_limit": "gauge.with.dots.needle.100percent"
        case "refusal": "hand.raised"
        case "data_access": "lock"
        case "fallback": "arrow.triangle.branch"
        case "reframe": "arrow.uturn.right"
        case "error", "own_key": "exclamationmark.triangle"
        default: "info.circle"
        }
    }

    private var tint: Color {
        switch notice.kind {
        case "refusal", "error", "usage_limit", "own_key": .defaultOrange
        case "data_access": .defaultYellow
        default: .lightTextColor
        }
    }
}

// A block or card this version can't draw.
enum LighthouseUpdatePrompt {
    static let text = "Update Bright to see this"
}

// The parsed answer, kept between frames so a typing reveal doesn't re-parse the markdown every tick.
private final class LighthouseMarkdownCache {
    private var text: String?
    private var colorScheme: ColorScheme?
    private var result = NSAttributedString()

    func attributed(_ text: String, colorScheme: ColorScheme) -> NSAttributedString {
        if text != self.text || colorScheme != self.colorScheme {
            self.text = text
            self.colorScheme = colorScheme
            result = LighthouseMarkdown.attributed(LighthouseMarkdown.lines(text), colorScheme: colorScheme)
        }
        return result
    }
}

// When each word of a streaming answer comes into view. Words landing together
// are spread out, so a burst reads as a steady flow.
private final class LighthouseWordArrivals {
    private var times: [TimeInterval] = []

    func time(at index: Int) -> TimeInterval {
        while times.count <= index {
            let now = Date.now.timeIntervalSinceReferenceDate
            times.append(max(now, (times.last ?? .zero) + Constants.stagger))
        }
        return times[index]
    }

    var settlesAt: TimeInterval {
        (times.last ?? .zero) + LighthouseWordRendererConstants.duration
    }

    private enum Constants {
        static let stagger: TimeInterval = 0.035
    }
}

private struct LighthouseWordArrival: TextAttribute {
    let time: TimeInterval
}

private struct LighthouseStreamingText: View {
    let lines: [LighthouseMarkdown.Line]
    let arrivals: LighthouseWordArrivals

    var body: some View {
        let rows = Self.rows(lines, arrivals: arrivals)
        TimelineView(.animation(paused: Date.now.timeIntervalSinceReferenceDate > arrivals.settlesAt)) { context in
            VStack(alignment: .leading, spacing: .spacing2x) {
                ForEach(rows.indices, id: \.self) { index in
                    rows[index]
                }
            }
            .lineSpacing(.lineSpacingMedium)
            .textRenderer(LighthouseWordRenderer(now: context.date.timeIntervalSinceReferenceDate))
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private static func rows(_ lines: [LighthouseMarkdown.Line], arrivals: LighthouseWordArrivals) -> [AnyView] {
        var word = 0
        return lines.map { line in
            switch line {
            case let .heading(text):
                return AnyView(words(text, weight: .medium, from: &word, arrivals: arrivals))
            case let .paragraph(text):
                return AnyView(words(text, weight: .regular, from: &word, arrivals: arrivals))
            case let .bullet(marker, text):
                let arrival = LighthouseWordArrival(time: arrivals.time(at: word))
                let body = words(text, weight: .regular, from: &word, arrivals: arrivals)
                return AnyView(
                    HStack(alignment: .firstTextBaseline, spacing: .spacing1x) {
                        Text(verbatim: marker)
                            .font(Font(LighthouseMarkdown.font(weight: .regular) as CTFont))
                            .foregroundStyle(Color.semiLightTextColor)
                            .customAttribute(arrival)
                        body
                    }
                )
            }
        }
    }

    // The line as one Text, each word carrying when it lands.
    private static func words(_ text: String, weight: UIFont.Weight, from word: inout Int, arrivals: LighthouseWordArrivals) -> Text {
        var result = Text(verbatim: "")
        let inline = LighthouseMarkdown.inline(text)
        for run in inline.runs {
            let intent = run.inlinePresentationIntent ?? []
            let font = Font(LighthouseMarkdown.font(
                weight: intent.contains(.stronglyEmphasized) ? .semibold : weight,
                italic: intent.contains(.emphasized),
                code: intent.contains(.code)
            ) as CTFont)
            for piece in String(inline[run.range].characters).wordPieces {
                var attributed = AttributedString(piece)
                attributed.font = font
                attributed.foregroundColor = Color.textColor
                if let link = run.link { attributed.link = link }
                let arrival = LighthouseWordArrival(time: arrivals.time(at: word))
                if piece.contains(where: { !$0.isWhitespace }) { word += 1 }
                result = Text("\(result)\(Text(attributed).customAttribute(arrival))")
            }
        }
        return result
    }
}

// Each word fades in from a soft blur, rising a touch as it settles.
private struct LighthouseWordRenderer: TextRenderer {
    let now: TimeInterval

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        for line in layout {
            for run in line {
                guard let arrival = run[LighthouseWordArrival.self] else {
                    context.draw(run)
                    continue
                }
                let linear = min(1, max(0, (now - arrival.time) / Constants.duration))
                guard linear > 0 else { continue }
                guard linear < 1 else {
                    context.draw(run)
                    continue
                }
                let progress = 1 - (1 - linear) * (1 - linear)
                var word = context
                word.opacity = progress
                word.addFilter(.blur(radius: (1 - progress) * Constants.blur))
                word.translateBy(x: .zero, y: (1 - progress) * Constants.rise)
                word.draw(run)
            }
        }
    }

    private typealias Constants = LighthouseWordRendererConstants
}

private enum LighthouseWordRendererConstants {
    static let duration: TimeInterval = 0.45
    static let blur: CGFloat = .spacing1x
    static let rise: CGFloat = .spacing05x
}

private extension String {
    // Words with the spaces after them, so the pieces join back into the line.
    var wordPieces: [String] {
        var pieces: [String] = []
        var current = ""
        var inSpace = false
        for character in self {
            if character.isWhitespace {
                inSpace = true
            } else if inSpace {
                pieces.append(current)
                current = ""
                inSpace = false
            }
            current.append(character)
        }
        if !current.isEmpty { pieces.append(current) }
        return pieces
    }
}

// A card or chart landing in a reply fades up into place, the way a widget arrives on the Health grid.
private struct LighthouseBlockEntrance: ViewModifier {
    @State private var hasArrived = false

    func body(content: Content) -> some View {
        content
            .opacity(hasArrived ? .opaque : .zero)
            .scaleEffect(hasArrived ? 1 : Constants.startScale)
            .offset(y: hasArrived ? .zero : Constants.rise)
            .onAppear {
                withAnimation(.brightWidgetEntrance.delay(Constants.delay)) { hasArrived = true }
            }
    }

    private enum Constants {
        static let rise: CGFloat = .spacing4x
        static let startScale: CGFloat = 0.96
        static let delay: TimeInterval = 0.05
    }
}
