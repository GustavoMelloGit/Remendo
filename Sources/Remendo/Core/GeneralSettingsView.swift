import AppKit
import SwiftUI

/// Ajustes do app, que não são de nenhum fix.
struct GeneralSettingsView: View {
    let checkForUpdates: () -> Void

    @AppStorage(Settings.Key.glassTransparency) private var transparency = GlassTransparency.system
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

    private func refresh() {
        launchesAtLogin = LaunchAtLogin.isEnabled
    }
}
