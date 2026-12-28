import AppKit
import Carbon.HIToolbox
import SwiftUI

/// Fix 3: um atalho abre as últimas cópias (texto ou imagem) e cola a escolhida.
/// O histórico fica só na memória: some ao sair do app ou desligar o fix.
final class ClipboardHistoryFix: Fix {
    let title = String(localized: "Clipboard history")
    let symbol = "doc.on.clipboard"
    let summary = String(localized: "A shortcut shows the last \(ClipboardHistory.limit) things you copied. Choose one to paste it.")

    static let defaultShortcut = Shortcut(keyCode: kVK_ANSI_V, modifiers: [.control, .command], key: "V")

    private let clipboard = Clipboard()
    private let hotKeys = HotKeys()
    private var history = ClipboardHistory()
    private var openMenu: NSMenu?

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
            clipboard.watch { [weak self] types in self?.record(types: types) }
        } else {
            clipboard.stopWatching()
            history.clear()
        }
        registerHotKey()
    }

    /// Relê os ajustes e registra o atalho de novo.
    func registerHotKey() {
        guard Settings.clipboardHistoryEnabled, !isPaused, let shortcut = Settings.clipboardHistoryShortcut else {
            hotKeys.set([])
            return
        }
        hotKeys.set([(shortcut, { [weak self] in self?.toggleMenu() })])
    }

    private func record(types: [String]) {
        guard ClipboardHistoryRule.shouldRecord(types: types), let clip = Clip.read(text: clipboard.text, data: clipboard.data)
        else { return }
        history.add(clip)
    }

    // MARK: - Menu

    private func toggleMenu() {
        if let openMenu {
            openMenu.cancelTracking()
            return
        }
        let menu = makeMenu()
        openMenu = menu
        // `popUp` só volta quando o menu fecha, então sai antes do handler do atalho.
        DispatchQueue.main.async { [weak self] in
            menu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
            self?.openMenu = nil
        }
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        guard !history.items.isEmpty else {
            menu.addItem(withTitle: String(localized: "Nothing copied yet"), action: nil, keyEquivalent: "")
            return menu
        }

        for (index, clip) in history.items.enumerated() {
            // Os nove primeiros também colam direto pelo número.
            let number = index < 9 ? String(index + 1) : nil
            menu.addItem(makeItem(for: clip, number: number))
            if let number { menu.addItem(makeNumberKey(number, for: clip)) }
        }
        menu.addItem(.separator())
        menu.addItem(ActionMenuItem(String(localized: "Clear history")) { [weak self] in
            self?.history.clear()
        })
        return menu
    }

    /// Texto abre as opções de colagem; imagem só tem um jeito de colar, então cola direto.
    private func makeItem(for clip: Clip, number: String?) -> NSMenuItem {
        let prefix = number.map { "\($0)  " } ?? ""
        switch clip {
        case let .text(text, _):
            let options = NSMenu()
            options.addItem(ActionMenuItem(String(localized: "Paste")) { [weak self] in
                self?.paste(clip)
            })
            options.addItem(ActionMenuItem(String(localized: "Paste as plain text")) { [weak self] in
                self?.paste(clip, as: .text(text, formats: [:]))
            })
            let item = NSMenuItem(title: prefix + ClipboardHistoryRule.label(for: text), action: nil, keyEquivalent: "")
            item.submenu = options
            return item

        case let .image(image):
            let title = String(localized: "Image \("\(image.width) × \(image.height)")")
            let item = ActionMenuItem(prefix + title) { [weak self] in
                self?.paste(clip)
            }
            // A miniatura tem o dobro dos pontos, pra ficar nítida em tela Retina.
            item.image = NSImage(cgImage: image.thumbnail,
                                 size: NSSize(width: image.thumbnail.width / 2, height: image.thumbnail.height / 2))
            return item
        }
    }

    /// Item com submenu não responde a tecla, então o número fica num item escondido.
    private func makeNumberKey(_ number: String, for clip: Clip) -> NSMenuItem {
        let item = ActionMenuItem(number, key: number) { [weak self] in
            self?.paste(clip)
        }
        item.keyEquivalentModifierMask = []
        item.isHidden = true
        item.allowsKeyEquivalentWhenHidden = true
        return item
    }

    /// Cola `version`, ou a cópia como veio. O histórico guarda sempre a original, com a formatação.
    /// Sem a permissão, o conteúdo fica copiado e dá pra colar com ⌘V.
    private func paste(_ clip: Clip, as version: Clip? = nil) {
        clipboard.write((version ?? clip).representations)
        history.add(clip)
        guard Accessibility.isTrusted else {
            Accessibility.requestAccess()
            return
        }
        // Espera o menu fechar, senão o ⌘V cai nele.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [clipboard] in
            clipboard.paste()
        }
    }

    // MARK: - Ajustes

    func settingsView() -> AnyView {
        AnyView(ClipboardHistorySettingsView(fix: self))
    }
}
