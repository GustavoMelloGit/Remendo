import AppKit
import SwiftUI

/// O que abre ao clicar no ícone da barra de menus: medidores, uma linha por fix e o rodapé.
/// É um menu do macOS, e é ele que abre os submenus quando o mouse passa.
final class PanelMenu: NSMenu, NSMenuDelegate {
    private let fixes: [Fix]
    private let arrangement: () -> PanelArrangement
    private let showSettings: (Fix?) -> Void
    private let meters = MetersModel()

    /// `arrangement` é lido toda vez que o painel abre.
    init(fixes: [Fix], arrangement: @escaping () -> PanelArrangement, showSettings: @escaping (Fix?) -> Void) {
        self.fixes = fixes
        self.arrangement = arrangement
        self.showSettings = showSettings
        super.init(title: "")
        delegate = self
        autoenablesItems = false
    }

    required init(coder: NSCoder) {
        fatalError("init(coder:) não é usado")
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        removeAllItems()
        addItem(glassItem())
        // Os medidores ficam entre separadores, onde quer que estejam.
        var previous: PanelItem?
        for item in visibleItems() {
            if let previous, previous == .meters || item == .meters {
                addItem(.separator())
            }
            if item == .meters {
                addItem(metersItem())
            } else if let fix = fixes.first(where: { .fix($0) == item }) {
                addItem(row(for: fix))
            }
            previous = item
        }
        if previous != nil {
            addItem(.separator())
        }
        addItem(viewItem(PanelFooter(
            showSettings: { [weak self] in self?.closeAndRun { self?.showSettings(nil) } },
            quit: { [weak self] in self?.closeAndRun { NSApp.terminate(nil) } }
        )))
        addShortcut(",") { [weak self] in self?.showSettings(nil) }
        addShortcut("q") { NSApp.terminate(nil) }
    }

    func menuWillOpen(_ menu: NSMenu) {
        guard visibleItems().contains(.meters) else { return }
        meters.start(arrangement().visibleMeters)
    }

    func menuDidClose(_ menu: NSMenu) {
        meters.stop()
    }

    // MARK: - Itens

    private func visibleItems() -> [PanelItem] {
        arrangement().visible([.meters] + fixes.map(PanelItem.fix))
    }

    private func metersItem() -> NSMenuItem {
        viewItem(MetersView(model: meters, meters: arrangement().visibleMeters) { [weak self] tab in
            self?.closeAndRun { Task { await ActivityMonitor.open(tab) } }
        })
    }

    private func row(for fix: Fix) -> NSMenuItem {
        switch fix.panelControl() {
        case let .toggle(isOn, closesPanel, set):
            return viewItem(PanelToggleRow(title: fix.title, isOn: isOn, set: { [weak self] value in
                if closesPanel {
                    self?.closeAndRun { set(value) }
                } else {
                    set(value)
                }
            }, showSettings: { [weak self] in
                self?.closeAndRun { self?.showSettings(fix) }
            }))
        case let .submenu(status, items):
            let submenu = NSMenu()
            submenu.autoenablesItems = false
            submenu.addItem(glassItem())
            items.forEach(submenu.addItem)
            submenu.addItem(.separator())
            submenu.addItem(ActionMenuItem(String(localized: "Settings")) { [weak self] in
                self?.showSettings(fix)
            })
            let item = NSMenuItem(title: fix.title, action: nil, keyEquivalent: "")
            item.view = PanelSubmenuRow(title: fix.title, status: status) { [weak self] in
                self?.closeAndRun { self?.showSettings(fix) }
            }
            item.submenu = submenu
            return item
        }
    }

    /// Item sem altura, só pra alcançar a janela do menu.
    private func glassItem() -> NSMenuItem {
        let item = NSMenuItem()
        item.isEnabled = false
        item.view = MenuGlassTuner()
        return item
    }

    private func viewItem(_ content: some View) -> NSMenuItem {
        let item = NSMenuItem()
        // As setas do teclado pulam estes itens. Os cliques continuam chegando na view.
        item.isEnabled = false
        let view = NSHostingView(rootView: content.frame(width: PanelLayout.width))
        view.frame.size = view.fittingSize
        item.view = view
        return item
    }

    /// Os botões do rodapé não são itens de menu, então o atalho fica num item escondido.
    private func addShortcut(_ key: String, handler: @escaping () -> Void) {
        let item = ActionMenuItem("", key: key, handler: handler)
        item.isHidden = true
        item.allowsKeyEquivalentWhenHidden = true
        addItem(item)
    }

    /// Janela e alerta só funcionam direito depois que o menu termina de fechar.
    private func closeAndRun(_ action: @escaping () -> Void) {
        cancelTracking()
        RunLoop.main.perform(inModes: [.default], block: action)
    }
}

enum PanelLayout {
    static let width: CGFloat = 260
    static let margin: CGFloat = 16
    static let rowHeight: CGFloat = 32
}
