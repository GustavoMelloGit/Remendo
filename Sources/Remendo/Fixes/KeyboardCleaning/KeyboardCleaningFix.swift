import AppKit
import SwiftUI

/// Fix 5: bloqueia o teclado por um tempo, pra limpar sem digitar nada.
final class KeyboardCleaningFix: Fix {
    let title = String(localized: "Keyboard cleaning")
    let symbol = "keyboard"
    let summary = String(localized: "Locks the keyboard so you can wipe it without typing anything.")

    /// Em minutos.
    static let limits = [1, 2, 5, 10]
    static let defaultLimit = 2

    private let controller = CleaningController(
        blocker: KeyboardBlocker(), now: Date.init, limit: { TimeInterval(Settings.keyboardCleaningLimit * 60) }
    )
    private lazy var panel = CleaningPanel { [weak self] in self?.endIfActive() }

    func start() {
        // Quem volta do sleep ou da tela bloqueada precisa do teclado pra digitar a senha.
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.sessionDidResignActiveNotification] {
            workspace.addObserver(self, selector: #selector(endIfActive), name: name, object: nil)
        }
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(endIfActive), name: Notification.Name("com.apple.screenIsLocked"), object: nil,
            suspensionBehavior: .deliverImmediately
        )
        panel.follow(controller)
    }

    func stop() {
        endIfActive()
    }

    // MARK: - Limpeza

    func startCleaning() {
        do {
            try controller.start()
        } catch KeyboardBlockerError.notAllowed {
            Accessibility.requestAccess()
        } catch KeyboardBlockerError.secureInput {
            showRefusal(String(localized: "An app is protecting what you type, as password fields do. Close that field and try again."))
        } catch KeyboardBlockerError.refused {
            showRefusal(String(localized: "macOS refused to lock the keyboard."))
        } catch {
            NSLog("Remendo: %@", String(describing: error))
            NSSound.beep()
        }
    }

    @objc private func endIfActive() {
        guard case .active = controller.state else { return }
        do {
            try controller.end()
        } catch {
            NSLog("Remendo: %@", String(describing: error))
        }
    }

    private func showRefusal(_ text: String) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = String(localized: "The keyboard wasn't locked")
        alert.informativeText = text
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    // MARK: - Painel e ajustes

    func panelControl() -> PanelControl {
        .toggle(isOn: controller.state != .idle, closesPanel: true) { [weak self] isOn in
            if isOn {
                self?.startCleaning()
            } else {
                self?.endIfActive()
            }
        }
    }

    func settingsView() -> AnyView {
        AnyView(KeyboardCleaningSettingsView(fix: self))
    }
}
