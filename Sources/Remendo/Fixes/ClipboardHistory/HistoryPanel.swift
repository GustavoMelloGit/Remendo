import AppKit
import Carbon.HIToolbox
import SwiftUI

/// O estado do painel, observável pelo SwiftUI.
final class HistoryPanelModel: ObservableObject {
    @Published private(set) var browser: HistoryBrowser

    init(entries: [HistoryEntry]) {
        browser = HistoryBrowser(entries: entries)
    }

    /// Toda mudança do painel passa por aqui, pra nada trocar de lugar num tranco.
    @discardableResult
    func update<Result>(_ change: (inout HistoryBrowser) -> Result) -> Result {
        withAnimation(Self.animation) { change(&browser) }
    }

    /// `nil` com "Reduzir movimento" ligado nos Ajustes do Sistema.
    static var animation: Animation? {
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.8)
    }
}

/// Painel flutuante do histórico. Recebe o teclado sem ativar o Remendo,
/// então o app da frente continua na frente e é nele que a cópia é colada.
final class HistoryPanel: NSPanel {
    private enum Phase {
        case presented
        /// Terminal: está sumindo e não responde mais a nada. Reabrir cria outro painel.
        case dismissed
    }

    private var phase = Phase.presented
    private let model: HistoryPanelModel
    private let onRun: (ClipAction, HistoryEntry.ID) -> Void
    private let onClose: () -> Void

    init(model: HistoryPanelModel,
         onRun: @escaping (ClipAction, HistoryEntry.ID) -> Void,
         onClose: @escaping () -> Void) {
        self.model = model
        self.onRun = onRun
        self.onClose = onClose
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)

        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isReleasedWhenClosed = false
        contentView = NSHostingView(rootView: HistoryPanelView(model: model, onRun: onRun))
    }

    override var canBecomeKey: Bool { true }

    /// Abre no meio da tela onde está o ponteiro.
    func show() {
        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        guard let area = screen?.visibleFrame else { return }
        let size = NSSize(width: HistoryPanelView.width, height: min(640, area.height * 0.8))
        setFrame(NSRect(x: area.midX - size.width / 2, y: area.midY - size.height / 2,
                        width: size.width, height: size.height), display: true)
        alphaValue = 0
        makeKeyAndOrderFront(nil)
        fade(to: 1, duration: 0.15)
    }

    /// Some aos poucos e só então chama `completion`, já com o teclado de volta no app da frente.
    func dismiss(then completion: @escaping () -> Void) {
        guard phase == .presented else {
            assertionFailure("o painel já foi dispensado")
            return
        }
        phase = .dismissed
        ignoresMouseEvents = true
        fade(to: 0, duration: 0.12) {
            self.orderOut(nil)
            completion()
        }
    }

    private func fade(to alpha: CGFloat, duration: TimeInterval, completion: @escaping () -> Void = {}) {
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = duration
            animator().alphaValue = alpha
        }, completionHandler: completion)
    }

    /// Clicar fora ou trocar de app fecha.
    override func resignKey() {
        super.resignKey()
        if phase == .presented { onClose() }
    }

    /// As teclas passam por aqui antes de chegar no campo de busca.
    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, phase == .dismissed { return }
        guard event.type == .keyDown, !isComposingText, let key = HistoryBrowser.Key(event) else {
            super.sendEvent(event)
            return
        }
        switch model.update({ $0.handle(key) }) {
        case .handled: break
        case .ignored: super.sendEvent(event)
        case .close: onClose()
        case let .run(action, id): onRun(action, id)
        }
    }

    /// No meio de um acento (´ + a), as teclas são do campo de texto.
    private var isComposingText: Bool {
        (firstResponder as? NSTextView)?.hasMarkedText() ?? false
    }
}

private extension HistoryBrowser.Key {
    init?(_ event: NSEvent) {
        guard event.modifierFlags.isDisjoint(with: [.command, .control, .option]) else { return nil }
        switch Int(event.keyCode) {
        case kVK_UpArrow: self = .up
        case kVK_DownArrow: self = .down
        case kVK_LeftArrow: self = .left
        case kVK_RightArrow: self = .right
        case kVK_Tab: self = event.modifierFlags.contains(.shift) ? .previousAction : .nextAction
        case kVK_Return, kVK_ANSI_KeypadEnter: self = .confirm
        case kVK_Escape: self = .escape
        case kVK_Delete, kVK_ForwardDelete: self = .delete
        default:
            guard let character = event.charactersIgnoringModifiers?.lowercased().first else { return nil }
            self = .character(character)
        }
    }
}
