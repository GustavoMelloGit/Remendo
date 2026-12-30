import AppKit
import SwiftUI

/// Janela de ajustes: barra lateral com as páginas do app, separadas dos fixes, e, ao lado, a página selecionada.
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
        let window = NSWindow(contentViewController: NSHostingController(rootView: root))
        window.title = "Remendo"
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        window.toolbar = NSToolbar()
        window.toolbarStyle = .unified
        window.isReleasedWhenClosed = false
        window.setContentSize(NSSize(width: 720, height: 560))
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
                Section {
                    Label("General", systemImage: "gearshape").tag(SettingsPage.general)
                    Label("About", systemImage: "info.circle").tag(SettingsPage.about)
                }
                Section("Fixes") {
                    ForEach(fixes, id: \.id) { fix in
                        Label(fix.title, systemImage: fix.symbol).tag(SettingsPage.fix(id: fix.id))
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 200, max: 260)
        } detail: {
            Form {
                switch navigation.selection {
                case .general:
                    GeneralSettingsView(fixes: fixes)
                case let .fix(id):
                    if let fix = fixes.first(where: { $0.id == id }) {
                        FixHeader(fix: fix)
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
        .frame(minWidth: 640, minHeight: 460)
    }
}

/// Topo dos ajustes de cada fix, no estilo dos Ajustes do Sistema.
private struct FixHeader: View {
    let fix: Fix

    var body: some View {
        Section {
            HStack(spacing: 12) {
                Image(systemName: fix.symbol)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.accentColor.gradient, in: RoundedRectangle(cornerRadius: 10))

                VStack(alignment: .leading, spacing: 2) {
                    Text(fix.title)
                        .font(.headline)
                    Text(fix.summary)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.vertical, 4)
        }
    }
}
