import Combine
import SwiftUI
import UIKit

public final class KeyboardViewController: UIInputViewController {
    private let settingsStore = KeyboardSettingsStore()
    private var hostingController: UIHostingController<SplitKeyboardView>?
    private var heightConstraint: NSLayoutConstraint?
    private var cancellables = Set<AnyCancellable>()

    public override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = .clear
        if let inputView = self.inputView {
            inputView.allowsSelfSizing = true
            inputView.backgroundColor = .clear
        }

        let actions = KeyboardActions(
            insertText: { [weak self] text in
                self?.textDocumentProxy.insertText(text)
            },
            deleteBackward: { [weak self] in
                self?.textDocumentProxy.deleteBackward()
            },
            moveCursor: { [weak self] offset in
                self?.textDocumentProxy.adjustTextPosition(byCharacterOffset: offset)
            },
            advanceToNextInputMode: { [weak self] in
                self?.advanceToNextInputMode()
            },
            dismissKeyboard: { [weak self] in
                self?.dismissKeyboard()
            },
            shouldAutoCapitalize: { [weak self] in
                self?.computeShouldAutoCapitalize() ?? false
            },
            textBeforeCursor: { [weak self] in
                self?.textDocumentProxy.documentContextBeforeInput ?? ""
            }
        )

        let rootView = SplitKeyboardView(
            settings: settingsStore,
            actions: actions,
            showGlobeKey: needsInputModeSwitchKey,
            forcedLandscape: nil
        )

        let host = UIHostingController(rootView: rootView)
        host.view.backgroundColor = .clear
        host.view.translatesAutoresizingMaskIntoConstraints = false

        addChild(host)
        view.addSubview(host.view)
        host.didMove(toParent: self)

        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        let constraint = view.heightAnchor.constraint(equalToConstant: currentDesiredHeight())
        constraint.priority = UILayoutPriority(999)
        constraint.isActive = true
        self.heightConstraint = constraint
        self.hostingController = host

        settingsStore.$config
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateKeyboardHeight()
            }
            .store(in: &cancellables)
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        settingsStore.reload()
        updateKeyboardHeight()
    }

    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateKeyboardHeight()
    }

    public override func viewWillTransition(
        to size: CGSize,
        with coordinator: UIViewControllerTransitionCoordinator
    ) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate { _ in
            self.updateKeyboardHeight(for: size)
        }
    }

    private func updateKeyboardHeight(for size: CGSize? = nil) {
        let targetHeight = currentDesiredHeight(for: size)
        if let constraint = heightConstraint, abs(constraint.constant - targetHeight) > 0.5 {
            constraint.constant = targetHeight
        }
    }

    private func currentDesiredHeight(for size: CGSize? = nil) -> CGFloat {
        let screenBounds = view.window?.windowScene?.screen.bounds ?? UIScreen.main.bounds
        let isLandscape: Bool
        if let size {
            isLandscape = size.width > size.height
        } else {
            isLandscape = screenBounds.width > screenBounds.height
        }

        let profile = isLandscape ? settingsStore.config.landscape : settingsStore.config.portrait
        let maxAllowedHeight = max(320, screenBounds.height * 0.68)
        return min(profile.totalKeyboardHeight, maxAllowedHeight)
    }

    private func computeShouldAutoCapitalize() -> Bool {
        let before = textDocumentProxy.documentContextBeforeInput ?? ""
        if before.isEmpty {
            return true
        }
        if before.hasSuffix("\n") {
            return true
        }
        let trimmed = before.trimmingCharacters(in: .whitespaces)
        if before.hasSuffix(" "), let last = trimmed.last, ".!?".contains(last) {
            return true
        }
        return false
    }
}
