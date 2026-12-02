//
//  RootView.swift
//  Widgets
//

import SwiftUI

struct RootView: View {
    @State private var isLoading = true

    var body: some View {
        VStack {
            if isLoading {
                LoadingScreenView()
                    .transition(.opacity)
            } else {
                MainDockView()
                    .brightToastHostV5()
            }
        }
        .animation(.brightEaseInOut, value: isLoading)
        .background(Color.defaultBackground.ignoresSafeArea())
        .task {
            try? await Task.sleep(for: Constants.loadingDuration)
            isLoading = false
        }
    }

    private enum Constants {
        // Long enough for the rim beam to finish its climb, with nothing real to load here.
        static let loadingDuration: Duration = .milliseconds(2200)
    }
}

#Preview {
    RootView()
}
