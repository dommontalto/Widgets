//
//  BrightBackSwipeV5.swift
//  Widgets
//

import SwiftUI
import UIKit

extension View {
    // Calls onBegan the moment a back swipe starts on the navigation stack this screen is pushed on,
    // edge or full width, before the screen has gone; SwiftUI only says so once it has.
    func brightBackSwipeV5(onBegan: @escaping () -> Void) -> some View {
        background {
            BackSwipeProbe(onBegan: onBegan)
                .allowsHitTesting(false)
        }
    }
}

// An invisible view that finds its navigation controller up the responder chain and listens to its
// back-swipe recognizers.
private struct BackSwipeProbe: UIViewRepresentable {
    let onBegan: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onBegan: onBegan)
    }

    func makeUIView(context: Context) -> ProbeView {
        let view = ProbeView()
        view.isUserInteractionEnabled = false
        view.coordinator = context.coordinator
        return view
    }

    func updateUIView(_ uiView: ProbeView, context: Context) {
        context.coordinator.onBegan = onBegan
    }

    @MainActor
    final class Coordinator: NSObject {
        var onBegan: () -> Void

        init(onBegan: @escaping () -> Void) {
            self.onBegan = onBegan
        }

        @objc func handle(_ recognizer: UIGestureRecognizer) {
            if recognizer.state == .began {
                onBegan()
            }
        }
    }

    final class ProbeView: UIView {
        weak var coordinator: Coordinator?
        private var recognizers: [UIGestureRecognizer] = []

        override func didMoveToWindow() {
            super.didMoveToWindow()
            detach()
            if window != nil { attach() }
        }

        // The navigation controller can arrive after the window, so it's looked for again on layout.
        override func layoutSubviews() {
            super.layoutSubviews()
            if recognizers.isEmpty, window != nil { attach() }
        }

        private func attach() {
            guard let coordinator, let navigation = navigationController else { return }
            var found = [navigation.interactivePopGestureRecognizer].compactMap { $0 }
            if #available(iOS 26.0, *), let content = navigation.interactiveContentPopGestureRecognizer {
                found.append(content)
            }
            for recognizer in found {
                recognizer.addTarget(coordinator, action: #selector(Coordinator.handle(_:)))
            }
            recognizers = found
        }

        private func detach() {
            guard let coordinator else { return }
            for recognizer in recognizers {
                recognizer.removeTarget(coordinator, action: #selector(Coordinator.handle(_:)))
            }
            recognizers = []
        }

        private var navigationController: UINavigationController? {
            var responder: UIResponder? = self
            while let next = responder?.next {
                if let navigation = next as? UINavigationController { return navigation }
                if let controller = next as? UIViewController, let navigation = controller.navigationController { return navigation }
                responder = next
            }
            return nil
        }
    }
}
