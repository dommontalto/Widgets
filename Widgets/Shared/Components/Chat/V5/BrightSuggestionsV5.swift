//
//  BrightSuggestionsV5.swift
//  Widgets
//

import SwiftUI

struct BrightSuggestionTopic: Identifiable, Hashable {
    let title: String
    let systemImage: String
    let prompts: [String]
    var isFixed = false

    var id: String { title }
}

struct BrightChatTopics {
    let topics: [BrightSuggestionTopic]
    var opensOnAppear: BrightSuggestionTopic.ID?
    var onIntroChange: ((Bool) -> Void)?
    let onSelect: (String) -> Void
}

extension EnvironmentValues {
    @Entry var brightChatTopics: BrightChatTopics?
}

struct BrightSuggestionsV5: View {
    var topics: [BrightSuggestionTopic] = BrightSuggestionsDemo.topics
    var count = Constants.defaultCount
    var opensOnAppear: BrightSuggestionTopic.ID?
    var onIntroChange: ((Bool) -> Void)?
    let onSelect: (String) -> Void

    @State private var shown: [BrightSuggestionTopic.ID: [String]] = [:]
    @State private var hasAutoOpened = false

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: .spacing1x) {
                ForEach(topics) { topic in
                    if topic.id == opensOnAppear, !hasAutoOpened {
                        tag(for: topic)
                            .overlay {
                                BrightSuggestionMenuButton(prompts: prompts(in: topic), onSelect: onSelect) {
                                    onIntroChange?(true)
                                } onClose: {
                                    hasAutoOpened = true
                                    onIntroChange?(false)
                                }
                            }
                    } else {
                        menu(for: topic)
                    }
                }
            }
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, .spacing3x, for: .scrollContent)
        .brightHorizontalBlurV5()
        .onAppear {
            for topic in topics where shown[topic.id] == nil {
                deal(from: topic)
            }
        }
    }

    private func menu(for topic: BrightSuggestionTopic) -> some View {
        Menu {
            ForEach(prompts(in: topic), id: \.self) { prompt in
                Button(prompt, systemImage: Constants.promptSymbol) {
                    onSelect(prompt)
                }
            }

            if !topic.isFixed {
                Divider()

                Button(Constants.randomiseTitle, systemImage: Constants.randomiseSymbol) {
                    deal(from: topic)
                }
                .menuActionDismissBehavior(.disabled)
            }
        } label: {
            tag(for: topic)
        }
        .menuOrder(.fixed)
    }

    private func tag(for topic: BrightSuggestionTopic) -> some View {
        BrightTagV5(title: topic.title, systemImage: topic.systemImage, isSelected: true) {}
            .allowsHitTesting(false)
    }

    private func prompts(in topic: BrightSuggestionTopic) -> [String] {
        topic.isFixed ? Array(topic.prompts.prefix(count)) : shown[topic.id] ?? Array(topic.prompts.prefix(count))
    }

    private func deal(from topic: BrightSuggestionTopic) {
        guard !topic.isFixed else { return }
        let current = shown[topic.id] ?? []
        let fresh = topic.prompts.filter { !current.contains($0) }
        let source = fresh.count >= count ? fresh : topic.prompts
        shown[topic.id] = Array(source.shuffled().prefix(count))
    }

    private enum Constants {
        static let defaultCount = 3
        static let promptSymbol = "arrow.turn.down.right"
        static let randomiseTitle = "Randomise"
        static let randomiseSymbol = "shuffle"
    }
}

private struct BrightSuggestionMenuButton: UIViewRepresentable {
    let prompts: [String]
    let onSelect: (String) -> Void
    let onOpen: () -> Void
    let onClose: () -> Void

    func makeUIView(context: Context) -> MenuButton {
        let button = MenuButton()
        button.showsMenuAsPrimaryAction = true
        button.menu = menu
        button.onOpen = onOpen
        button.onClose = onClose
        return button
    }

    func updateUIView(_ button: MenuButton, context: Context) {
        button.menu = menu
        button.onOpen = onOpen
        button.onClose = onClose
    }

    private var menu: UIMenu {
        UIMenu(children: prompts.map { prompt in
            UIAction(title: prompt, image: UIImage(systemName: Constants.promptSymbol)) { _ in onSelect(prompt) }
        })
    }

    final class MenuButton: UIButton {
        var onOpen: (() -> Void)?
        var onClose: (() -> Void)?
        private var hasOpened = false
        private var isAutoOpen = false

        override func contextMenuInteraction(
            _ interaction: UIContextMenuInteraction,
            willEndFor configuration: UIContextMenuConfiguration,
            animator: (any UIContextMenuInteractionAnimating)?
        ) {
            super.contextMenuInteraction(interaction, willEndFor: configuration, animator: animator)
            guard isAutoOpen, let onClose else { return }
            isAutoOpen = false
            if let animator {
                animator.addCompletion(onClose)
            } else {
                onClose()
            }
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil, !hasOpened else { return }
            hasOpened = true
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(Constants.openDelay))
                guard let self, self.window != nil else { return }
                self.isAutoOpen = true
                self.onOpen?()
                self.performPrimaryAction()
            }
        }
    }

    private enum Constants {
        static let openDelay: TimeInterval = 2
        static let promptSymbol = "arrow.turn.down.right"
    }
}

enum BrightSuggestionsDemo {
    static let topics = [
        BrightSuggestionTopic(
            title: "Forecast metrics",
            systemImage: "graph.2d",
            prompts: [
                "Predict my half marathon pace",
                "My resting heart rate in a month?",
                "Forecast my VO2 max for 12 weeks",
                "How long to lose 5 kg?",
                "Where's my HRV heading?",
                "When will I hit my step goal daily?",
                "Predict this week's sleep score",
                "When will I reach 15% body fat?",
                "How recovered will I be this weekend?",
            ]
        ),
        BrightSuggestionTopic(
            title: "Create check-in",
            systemImage: "person.badge.clock.fill",
            prompts: [
                "Ask how I slept each morning",
                "Remind me to log water each evening",
                "Weekly check-in on my training load",
                "Ask how each workout felt",
                "Check in on my stress each night",
                "Monthly review of my key trends",
                "Nudge me to walk if steps are low",
                "Track my mood against my sleep",
                "Weekly check on my nutrition plan",
            ]
        ),
        BrightSuggestionTopic(
            title: "Create a training plan",
            systemImage: "figure.run",
            prompts: [
                "12-week sub-2 half marathon plan",
                "3-day strength plan around my runs",
                "How much Zone 2 for better HRV?",
                "4 weeks to raise my VO2 max",
                "Couch to 5 km in six weeks",
                "10-minute pre-session mobility",
                "Plan a deload week for me",
                "Lift my FTP by 10% this summer",
                "Train around my cycle",
            ]
        ),
        BrightSuggestionTopic(
            title: "Impact analysis",
            systemImage: "exclamationmark.magnifyingglass",
            prompts: [
                "How does alcohol affect my sleep?",
                "Does afternoon caffeine keep me up?",
                "Do late workouts raise my heart rate?",
                "How does bad sleep hit my HRV?",
                "Is screen time hurting my deep sleep?",
                "Rest days vs active days on recovery",
                "What has extra protein done for me?",
                "How long does jet lag affect my sleep?",
                "How does work stress show up in me?",
            ]
        ),
    ]
}

#Preview {
    BrightSuggestionsV5 { _ in }
        .padding(.vertical, .spacing3x)
        .background(Color.defaultBackground)
}
