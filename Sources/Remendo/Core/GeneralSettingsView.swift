import AppKit
import SwiftUI

/// Ajustes do app, que não são de nenhum fix.
struct GeneralSettingsView: View {
    let fixes: [Fix]
    let checkForUpdates: () -> Void

    @AppStorage(Settings.Key.glassTransparency) private var transparency = GlassTransparency.system
    @State private var hiddenPanelItems = Settings.hiddenPanelItems
    @State private var launchesAtLogin = LaunchAtLogin.isEnabled

    var body: some View {
        if MenuGlassTuner.isSupported {
            Section {
                Slider(value: $transparency, in: 0...1) {
                    Caption("Transparency", detail: "For the menu and floating windows. The middle is the macOS default.")
                }
            }
        }
        Section {
            Toggle("CPU, memory and disk", isOn: isShown(.meters))
            ForEach(fixes, id: \.id) { fix in
                Toggle(fix.title, isOn: isShown(.fix(fix)))
            }
        } header: {
            Caption("Show in the menu", detail: "Hiding a fix doesn't turn it off.")
        }
        Section {
            Toggle("Open at login", isOn: Binding {
                launchesAtLogin
            } set: { enabled in
                do {
                    try LaunchAtLogin.set(enabled)
                } catch {
                    NSLog("Remendo: %@", String(describing: error))
                    NSSound.beep()
                }
                refresh()
            })
            Button("Check for updates…", action: checkForUpdates)
        }
        .onAppear(perform: refresh)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            // Também dá pra mudar nos Ajustes do Sistema, fora daqui.
            refresh()
        }
    }

    private func isShown(_ item: PanelItem) -> Binding<Bool> {
        Binding {
            !hiddenPanelItems.contains(item)
        } set: { isShown in
            if isShown {
                hiddenPanelItems.remove(item)
            } else {
                hiddenPanelItems.insert(item)
            }
            Settings.hiddenPanelItems = hiddenPanelItems
        }
    }

    private func refresh() {
        launchesAtLogin = LaunchAtLogin.isEnabled
    }
}
