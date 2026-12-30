import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private let updater = Updater()

    // Registre fixes novos aqui. A ordem é a inicial do painel, que o usuário pode mudar: os com chave primeiro, os com submenu no fim.
    private let linkRouter = LinkRouterFix()
    private lazy var fixes: [Fix] = [linkRouter, WindowMoverFix(), ClipboardHistoryFix(), KeyboardCleaningFix(),
                                    KeepAwakeFix()]
    private lazy var settingsWindow = SettingsWindow(fixes: fixes) { [updater] in
        updater.checkForUpdates()
    }

    func applicationWillFinishLaunching(_ notification: Notification) {
        // Roda antes de qualquer link chegar, inclusive quando o app
        // é aberto a frio por um clique num link.
        fixes.forEach { $0.start() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = MenuBarIcon.make()

        item.menu = PanelMenu(fixes: fixes, arrangement: { Settings.panelArrangement }) { [weak self] fix in
            self?.settingsWindow.show(fix)
        }
        statusItem = item

        NSApp.mainMenu = Self.makeMainMenu()

        if Relauncher.wasRelaunched {
            settingsWindow.show()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        fixes.forEach { $0.stop() }
    }

    /// Abrir o Remendo de novo (Finder, Spotlight) mostra a janela de ajustes.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        settingsWindow.show()
        return false
    }

    /// O macOS chama isto quando um link http/https é aberto e o Remendo é o navegador padrão.
    func application(_ application: NSApplication, open urls: [URL]) {
        linkRouter.route(urls)
    }

    // MARK: - Menu

    /// Não aparece (o app não tem Dock), mas é ele que faz ⌘W e ⌘Q funcionarem na janela.
    private static func makeMainMenu() -> NSMenu {
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: String(localized: "Close window"), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        appMenu.addItem(withTitle: String(localized: "Quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        let appItem = NSMenuItem()
        appItem.submenu = appMenu
        let main = NSMenu()
        main.addItem(appItem)
        return main
    }
}
