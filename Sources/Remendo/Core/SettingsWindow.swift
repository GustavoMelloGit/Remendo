import AppKit
import SwiftUI

/// Janela de ajustes: barra lateral com os fixes e, embaixo, as páginas do app; ao lado, a página selecionada.
final class SettingsWindow {
    private let fixes: [Fix]
    private let checkForUpdates: () -> Void
    private let navigation = SettingsNavigation()
    private var window: NSWindow?

    init(fixes: [Fix], checkForUpdates: @escaping () -> Void) {
        self.fixes = fixes
        self.checkForUpdates = checkForUpdates
    }

    /// Abre a janela (ou traz pra frente) mostrando `fix`, ou a última página vista.
    func show(_ fix: Fix? = nil) {
        if let fix {
            navigation.selection = .fix(id: fix.id)
        } else if navigation.selection == nil {
            navigation.selection = .general
        }

        let window = self.window ?? makeWindow()
        self.window = window
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func makeWindow() -> NSWindow {
        let root = SettingsView(fixes: fixes, checkForUpdates: checkForUpdates, navigation: navigation)
        let host = NSHostingController(rootView: root)
        if #available(macOS 14, *) {
            // Senão o SwiftUI volta a mostrar o título quando a janela perde o foco.
            host.sceneBridgingOptions = []
        }
        let window = NSWindow(contentViewController: host)
        window.title = "Remendo"
        // Cada página já mostra o próprio nome no topo.
        window.titleVisibility = .hidden
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        window.toolbar = NSToolbar()
        window.toolbarStyle = .unified
        window.isReleasedWhenClosed = false
        window.setContentSize(NSSize(width: 740, height: 580))
        window.center()
        window.setFrameAutosaveName("Ajustes")
        return window
    }
}

private enum SettingsPage: Hashable {
    case general
    case fix(id: String)
    case about
}

/// Qual página está selecionada na barra lateral. A lista usa `nil` quando não há seleção.
private final class SettingsNavigation: ObservableObject {
    @Published var selection: SettingsPage? = .general
}

private struct SettingsView: View {
    let fixes: [Fix]
    let checkForUpdates: () -> Void
    @ObservedObject var navigation: SettingsNavigation

    var body: some View {
        NavigationSplitView {
            List(selection: $navigation.selection) {
                Section("Fixes") {
                    ForEach(fixes, id: \.id) { fix in
                        row(Text(fix.title), symbol: fix.symbol, tint: fix.tint)
                            .tag(SettingsPage.fix(id: fix.id))
                    }
                }
                Section {
                    row(Text("General"), symbol: "gearshape.fill", tint: .gray).tag(SettingsPage.general)
                    row(Text("About"), symbol: "info", tint: .gray).tag(SettingsPage.about)
                } header: {
                    VStack(alignment: .leading, spacing: 10) {
                        // O cabeçalho vai até a borda da barra; a margem iguala os dois lados.
                        Divider().padding(.trailing, 12)
                        Text(verbatim: "Remendo")
                    }
                    .padding(.bottom, 5)
                }
            }
            .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 260)
        } detail: {
            Form {
                switch navigation.selection {
                case .general:
                    GeneralSettingsView(fixes: fixes)
                case let .fix(id):
                    if let fix = fixes.first(where: { $0.id == id }) {
                        SettingsHeader(symbol: fix.symbol, tint: fix.tint, title: fix.title, summary: fix.summary)
                        fix.settingsView()
                    }
                case .about:
                    AboutSettingsView(checkForUpdates: checkForUpdates)
                case nil:
                    EmptyView()
                }
            }
            .formStyle(.grouped)
        }
        .frame(minWidth: 660, minHeight: 460)
    }

    private func row(_ title: Text, symbol: String, tint: Color) -> some View {
        Label {
            title
        } icon: {
            SymbolTile(symbol: symbol, tint: tint, size: 20)
        }
    }
}
