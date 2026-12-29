import AppKit
import SwiftUI

/// Ajustes da limpeza do teclado, mostrados na janela de ajustes.
struct KeyboardCleaningSettingsView: View {
    let fix: KeyboardCleaningFix

    @AppStorage(Settings.Key.keyboardCleaningLimit) private var limit = KeyboardCleaningFix.defaultLimit
    @State private var isTrusted = Accessibility.isTrusted

    var body: some View {
        Group {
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

            Section("Accessibility") {
                if isTrusted {
                    Label {
                        Text("Remendo can lock the keyboard")
                    } icon: {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    }
                } else {
                    LabeledContent {
                        Button("Allow…") {
                            Accessibility.requestAccess()
                        }
                    } label: {
                        Caption("Remendo can't lock the keyboard",
                                detail: "If it already shows as on there, remove it (−) and allow it again.")
                    }
                }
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
