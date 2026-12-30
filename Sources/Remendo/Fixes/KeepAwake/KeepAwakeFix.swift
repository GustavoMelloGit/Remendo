import AppKit
import SwiftUI

/// Fix 4: o Mac continua acordado com a tampa fechada, por um tempo.
final class KeepAwakeFix: Fix {
    let id = "keepAwake"
    let title = String(localized: "Keep awake")
    let symbol = "laptopcomputer"
    let tint = Color.green
    let summary = String(localized: "Your Mac keeps running with the lid closed, even on battery and without an external display.")

    private let controller = KeepAwakeController(
        blocker: SleepBlocker(),
        lastEnding: Settings.keepAwakeLastEnding,
        conditions: {
            AwakeConditions(now: Date(), power: .current(), thermal: ProcessInfo.processInfo.thermalState)
        },
        batteryLimit: { Settings.keepAwakeBatteryLimit },
        saveEnding: { Settings.keepAwakeLastEnding = $0 }
    )
    private var sleepObserver: NSObjectProtocol?

    func start() {
        sleepObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.willSleepNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.endIfActive(.macSlept)
        }
    }

    func stop() {
        endIfActive(.quit)
    }

    private func endIfActive(_ reason: AwakeEndReason) {
        guard case .active = controller.state else { return }
        perform { try controller.end(reason) }
    }

    /// A tela pode estar desatualizada quando o clique chega, por exemplo se a sessão acabou com o painel aberto.
    private func perform(_ action: () throws -> Void) {
        do {
            try action()
        } catch {
            NSLog("Remendo: %@", String(describing: error))
            NSSound.beep()
        }
    }

    // MARK: - Painel

    func panelControl() -> PanelControl {
        guard case let .active(session) = controller.state else {
            return .submenu(status: nil, items: durationItems { [weak self] in self?.startFromPanel($0) })
        }
        let end = ActionMenuItem(String(localized: "End session")) { [weak self] in
            self?.endSession()
        }
        let durations = durationItems { [weak self] in self?.replaceSession(with: $0) }
        return .submenu(status: session.shortText, items: durations + [.separator(), end])
    }

    private func durationItems(_ choose: @escaping (AwakeDuration) -> Void) -> [NSMenuItem] {
        AwakeDuration.allCases.map { duration in
            ActionMenuItem(duration.text) { choose(duration) }
        }
    }

    /// Sem a página de ajustes à vista, a recusa precisa aparecer em algum lugar.
    private func startFromPanel(_ duration: AwakeDuration) {
        startSession(duration)
        guard case let .refused(refusal) = controller.state else { return }
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = String(localized: "The session didn't start")
        alert.informativeText = refusal.text
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    // MARK: - Ajustes

    func startSession(_ duration: AwakeDuration) {
        perform { try controller.start(duration) }
    }

    private func replaceSession(with duration: AwakeDuration) {
        perform { try controller.replace(with: duration) }
    }

    func endSession() {
        perform { try controller.end(.stopped) }
    }

    func settingsView() -> AnyView {
        AnyView(KeepAwakeSettingsView(fix: self, controller: controller))
    }
}

// MARK: - Textos

extension AwakeDuration {
    var text: String {
        switch self {
        case .oneHour: String(localized: "1 hour")
        case .fourHours: String(localized: "4 hours")
        case .eightHours: String(localized: "8 hours")
        case .untilStopped: String(localized: "Until I turn it off")
        }
    }
}

extension AwakeSession {
    var text: String {
        guard let endsAt else { return String(localized: "Active until you turn it off") }
        return String(localized: "Active until \(endsAt.formatted(date: .omitted, time: .shortened))")
    }

    /// Pra linha do painel, ao lado do nome do fix.
    var shortText: String {
        guard let endsAt else { return String(localized: "on") }
        return String(localized: "until \(endsAt.formatted(date: .omitted, time: .shortened))")
    }
}

extension AwakeRefusal {
    var text: String {
        switch self {
        case let .system(code): String(localized: "macOS refused to stay awake (error \(errorText(code))).")
        case let .batteryLow(percent): String(localized: "The battery is at \(percent)%, within the limit you set.")
        case .overheated: String(localized: "Your Mac is too hot.")
        }
    }
}

extension AwakeEndReason {
    var text: String {
        switch self {
        case .stopped: String(localized: "You ended it")
        case .timeUp: String(localized: "Time was up")
        case let .batteryLow(percent): String(localized: "The battery reached \(percent)%")
        case .overheated: String(localized: "Your Mac got too hot")
        case .macSlept: String(localized: "You or another app put the Mac to sleep")
        case let .blockLost(code): String(localized: "macOS stopped keeping it awake (error \(errorText(code)))")
        case .quit: String(localized: "Remendo quit")
        case .crashed: String(localized: "Remendo closed unexpectedly")
        }
    }
}

private func errorText(_ code: Int32) -> String {
    "0x" + String(UInt32(bitPattern: code), radix: 16)
}
