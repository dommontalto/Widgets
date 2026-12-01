//
//  RootView.swift
//  Widgets
//

import SwiftUI

struct RootView: View {
    @State private var isLoading = true
    @State private var isExiting = false

    var body: some View {
        ZStack {
            // Built under the splash from launch, so the hand-off animates a finished screen instead of
            // laying one out mid-fade; hidden until the flood starts so it costs nothing to draw before then.
            MainDockView()
                .brightToastHostV5()
                .environment(\.healthGridEntranceHeld, isLoading)
                .opacity(isExiting ? 1 : 0)
                .allowsHitTesting(!isLoading)

            if isLoading {
                LoadingScreenView(isExiting: isExiting)
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .background(Color.defaultBackground.ignoresSafeArea())
        .task {
            // Compiled under the splash, so the widgets' first glow doesn't stall their entrance.
            try? await HealthWidgetEntranceGlowV5.shader(size: .zero).compile(as: .colorEffect)
        }
        .task {
            try? await Task.sleep(for: Constants.loadingDuration)
            isExiting = true
            try? await Task.sleep(for: Constants.floodLead)
            withAnimation(Constants.reveal) {
                isLoading = false
            }
        }
    }

    private enum Constants {
        // Long enough for the rim beam to finish its climb, with nothing real to load here.
        static let loadingDuration: Duration = .milliseconds(2200)
        // The tide is most of the way up the screen before the dashboard starts coming through it.
        static let floodLead: Duration = .milliseconds(350)
        static let reveal: Animation = .smooth(duration: 0.6)
    }
}

#Preview {
    RootView()
}
