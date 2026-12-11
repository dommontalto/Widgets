//
//  LighthouseViewModel.swift
//  Bright
//
//  Created by Dom Montalto on 25/3/2026.
//  Copyright © 2026 Bryan Jordan. All rights reserved.
//

import SwiftUI

@MainActor @Observable
class LighthouseViewModel {

    var inputText: String = ""
    // The input's placeholder when an opener fixed one, like Describe's; nil shows the usual one.
    var placeholder: String?
    // The suggestions above the input, opened by the bar's sparkles or by the ask bar on inner screens.
    var showsSuggestions = false
    var startsDictation = false
    // A picker the ask bar on an inner screen asked for, shown once Lighthouse opens.
    var startsAttachment: BrightChatAttachmentSource?
    // Opened from the ask bar mid-typing, so the keyboard stays up in Lighthouse.
    var startsTyping = false
    // The chat thread: what was asked, and the answers that came back.
    var messages: [LighthouseChatMessage] = []
    var isLoading: Bool = false
    // A link opened from the chat closes the tray without ending a Temporary chat.
    var keepsChatOnClose = false
    var errorMessage: String?
    // Source tags sent as `focus`. Empty for a general question.
    var focus: [String] = []
    var customPrompts: [String] = LocalStorage.lighthouseCustomPrompts
    var isAddingPrompt: Bool = false
    var showingModelSelector: Bool = false
    // Presented by the tab bar, not the Lighthouse layer: a sheet modifier
    // inside the layer wraps it in a UIKit host and the chat's input card stops
    // tracking the keyboard.
    var showingCheckIns: Bool = false
    var showingSettings: Bool = false
    // A turn held until the person answers the More models disclosure.
    var moreModelsDisclosure: LighthouseMoreModelsPendingTurn?
    var consentRequest: LighthouseMoreModelsPendingTurn?
    // A chart's feature screen, opened over the chat rather than pushed behind the cover.
    var chartFeature: HealthWidgetKind?
    var speed: LighthouseSpeed = .adaptive
    var menuSettings: LighthouseSettingsModel?
    var selectedModel: LighthouseModel = .current {
        didSet {
            guard !isFollowingServerDefault else { return }
            LocalStorage.lighthouseSelectedModel = selectedModel.rawValue
            Log("Lighthouse: Model selected: \(selectedModel.displayName)")
        }
    }
    func followServerDefault() {
        isFollowingServerDefault = true
        selectedModel = .current
        isFollowingServerDefault = false
    }

    func ownKeyCovers(modelID: String) -> Bool {
        ownKeys.covers(modelID: modelID)
    }

    func ownKeyCovers(speed: LighthouseSpeed) -> Bool {
        ownKeys.covers(speed: speed, model: selectedModel)
    }
    var newPromptText: String = ""
    // True while the search input is focused (keyboard up). On page two this
    // fades the held widget/response away so the user can ask a follow-up.
    var isComposing: Bool = false
    var viewHeight: CGFloat = 0

    // Set while showing the server's default, which mustn't read as the user's pick.
    private var isFollowingServerDefault = false
    let session: LighthouseSession
    let ownKeys: LighthouseKeysModel

    init(client: LighthouseClient = LighthouseClient()) {
        session = LighthouseSession(client: client)
        ownKeys = LighthouseKeysModel(client: client)
        LighthouseKeysModel.forgetStoredKey()
    }

    // A fresh thread: anything still being worked out is dropped with it.
    func startNewChat() {
        cancelActiveTask()
        clearResponse()
        startNewThread()
    }

    func handleSuggestionTapped(_ suggestion: String) {
        send(suggestion)
    }

    func start(_ action: LighthouseAction) {
        switch action {
        case .checkIn:
            showingCheckIns = true
        case .settings:
            showingSettings = true
        case let .thread(id):
            Task { await openThread(id) }
        case let .newChat(prompt):
            startNormalChat(asking: prompt)
        }
    }

    func addCustomPrompt(_ prompt: String) {
        let trimmed = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !customPrompts.contains(trimmed) else { return }
        customPrompts.append(trimmed)
        LocalStorage.lighthouseCustomPrompts = customPrompts
        newPromptText = ""
        isAddingPrompt = false
    }

    func deleteCustomPrompt(_ prompt: String) {
        customPrompts.removeAll { $0 == prompt }
        LocalStorage.lighthouseCustomPrompts = customPrompts
    }

    func clearContext() {
        focus = []
    }

    func clearResponse() {
        messages = []
        errorMessage = nil
    }

    func cancelActiveTask() {
        stop()
        withAnimation(.brightSnappy) {
            isLoading = false
        }
    }
}
