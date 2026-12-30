import AppKit
import SwiftUI

/// Ajustes da limpeza do teclado, mostrados na janela de ajustes.
struct KeyboardCleaningSettingsView: View {
    let fix: KeyboardCleaningFix

    @AppStorage(Settings.Key.keyboardCleaningLimit) private var limit = KeyboardCleaningFix.defaultLimit
    @State private var isTrusted = Accessibility.isTrusted

    var body: some View {
        Group {
            if !isTrusted {
                PermissionNotice(title: "Keyboard cleaning isn't enabled",
                                 detail: "Allow Remendo to use Accessibility to enable it.",
                                 button: "Enable") {
                    Accessibility.requestAccess()
                }
            }

            Section {
                Picker(selection: $limit) {
                    ForEach(KeyboardCleaningFix.limits, id: \.self) { minutes in
                        Text(Duration.seconds(minutes * 60).formatted(.units(allowed: [.minutes], width: .wide)))
                            .tag(minutes)
                    }
                } label: {
                    Caption("Unlock by itself after", detail: "You can unlock it earlier with the mouse.")
                }
                Button("Lock keyboard") {
                    fix.startCleaning()
                }
            } footer: {
                Text("The power button and Touch ID can't be locked.")
                    .foregroundStyle(.secondary)
            }
        }
        .onAppear(perform: refresh)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            // A permissão é dada nos Ajustes do Sistema, fora daqui.
            refresh()
        }
    }

    private func refresh() {
        isTrusted = Accessibility.isTrusted
    }
}
