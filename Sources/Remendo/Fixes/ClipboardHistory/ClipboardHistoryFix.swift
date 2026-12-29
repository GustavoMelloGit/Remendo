import AppKit
import Carbon.HIToolbox
import SwiftUI

/// Fix 3: um atalho abre as últimas cópias (texto ou imagem) e cola a escolhida.
/// O histórico fica só na memória: some ao sair do app ou desligar o fix.
final class ClipboardHistoryFix: Fix {
    let id = "clipboardHistory"
    let title = String(localized: "Clipboard history")
    let symbol = "doc.on.clipboard"
    let summary = String(localized: "A shortcut shows the last \(ClipboardHistory.limit) things you copied. Choose one to paste it.")

    static let defaultShortcut = Shortcut(keyCode: kVK_ANSI_V, modifiers: [.control, .command], key: "V")

    private let clipboard = Clipboard()
    private let hotKeys = HotKeys()
    private var history = ClipboardHistory()
    private var panel: HistoryPanel?

    /// Fica true enquanto a página de ajustes grava o atalho, pra tecla chegar no gravador.
    var isPaused = false {
        didSet { registerHotKey() }
    }

    func start() {
        applyEnabled()
    }

    /// Relê se o fix está ligado e começa ou para de guardar o que é copiado.
    func applyEnabled() {
        if Settings.clipboardHistoryEnabled {
            // O que já estava copiado também entra, mas não dá pra saber de onde veio.
            record(types: clipboard.types, source: nil)
            clipboard.watch { [weak self] types in self?.record(types: types, source: Self.currentSource()) }
        } else {
            clipboard.stopWatching()
            history.clear()
            closePanel()
        }
        registerHotKey()
    }

    /// Relê os ajustes e registra o atalho de novo.
    func registerHotKey() {
        guard Settings.clipboardHistoryEnabled, !isPaused, let shortcut = Settings.clipboardHistoryShortcut else {
            hotKeys.set([])
            return
        }
        hotKeys.set([(shortcut, { [weak self] in self?.togglePanel() })])
    }

    func clearHistory() {
        history.clear()
    }

    private func record(types: [String], source: ClipSource?) {
        guard ClipboardHistoryRule.shouldRecord(types: types),
              let clip = Clip.read(text: clipboard.text, data: clipboard.data)
        else { return }
        history.add(HistoryEntry(clip: clip, source: source, date: Date()))
    }

    /// Quem copiou é o app da frente.
    private static func currentSource() -> ClipSource? {
        guard let app = NSWorkspace.shared.frontmostApplication, let name = app.localizedName else { return nil }
        let title = Accessibility.isTrusted ? AXWindow.focused()?.title : nil
        return ClipSource(appName: name, appURL: app.bundleURL, windowTitle: title)
    }

    // MARK: - Painel

    private func togglePanel() {
        guard panel == nil else {
            closePanel()
            return
        }
        let model = HistoryPanelModel(entries: history.entries)
        let panel = HistoryPanel(model: model, onRun: { [weak self, weak model] action, id in
            guard let self, let model else { return }
            run(action, on: id, in: model)
        }, onClose: { [weak self] in
            self?.closePanel()
        })
        self.panel = panel
        panel.show()
    }

    private func closePanel(then completion: @escaping () -> Void = {}) {
        let closing = panel
        panel = nil
        closing?.dismiss(then: completion)
    }

    private func run(_ action: ClipAction, on id: HistoryEntry.ID, in model: HistoryPanelModel) {
        guard let entry = history.entries.first(where: { $0.id == id }) else { return }
        switch (action, entry.clip) {
        case (.remove, _):
            history.remove(id)
            model.update { $0.remove(id) }
        case let (.pastePlain, .text(text, _)):
            paste(entry, as: .text(text, formats: [:]))
        case (.paste, _), (.pastePlain, .image):
            paste(entry, as: entry.clip)
        }
    }

    /// O histórico guarda sempre a cópia original, com a formatação.
    /// Sem a permissão, o conteúdo fica copiado e dá pra colar com ⌘V.
    private func paste(_ entry: HistoryEntry, as version: Clip) {
        clipboard.write(version.representations)
        history.add(entry)
        closePanel { [clipboard] in
            guard Accessibility.isTrusted else {
                Accessibility.requestAccess()
                return
            }
            // Espera o teclado voltar pro app da frente, senão o ⌘V se perde.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                clipboard.paste()
            }
        }
    }

    // MARK: - Painel e ajustes

    func panelControl() -> PanelControl {
        .toggle(isOn: Settings.clipboardHistoryEnabled) { [weak self] isOn in
            Settings.clipboardHistoryEnabled = isOn
            self?.applyEnabled()
        }
    }

    func settingsView() -> AnyView {
        AnyView(ClipboardHistorySettingsView(fix: self))
    }
}
