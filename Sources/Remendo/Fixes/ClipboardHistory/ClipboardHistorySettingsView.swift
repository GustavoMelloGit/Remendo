import AppKit
import SwiftUI

/// Ajustes do histórico, mostrados na janela de ajustes.
struct ClipboardHistorySettingsView: View {
    let fix: ClipboardHistoryFix

    @AppStorage(Settings.Key.clipboardHistoryEnabled) private var enabled = true

    @State private var shortcut = Settings.clipboardHistoryShortcut
    @State private var isRecording = false
    @State private var isTrusted = Accessibility.isTrusted

    var body: some View {
        Group {
            Section {
                Toggle(isOn: $enabled) {
                    Caption("Remember what I copy",
                            detail: "Text and images, kept only in memory: quitting or turning this off erases them. What you pin is saved to disk and stays until you unpin it. Passwords marked as private by the app you copy from are skipped.")
                }
                Button("Clear history") {
                    fix.clearHistory()
                }
            }

            Section("Accessibility") {
                if isTrusted {
                    Label {
                        Text("Remendo can paste for you")
                    } icon: {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    }
                } else {
                    LabeledContent {
                        Button("Allow…") {
                            Accessibility.requestAccess()
                        }
                    } label: {
                        Caption("Remendo can't paste for you",
                                detail: "What you choose is only copied, and you paste it with ⌘V.")
                    }
                }
            }

            Section {
                LabeledContent("Show history") {
                    ShortcutRecorder(shortcut: $shortcut, isRecording: $isRecording)
                }
            } header: {
                Text("Shortcut")
            } footer: {
                HStack {
                    Text("Click and press the shortcut. Esc cancels, ⌫ clears.")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Restore default") {
                        shortcut = ClipboardHistoryFix.defaultShortcut
                    }
                }
            }
            .disabled(!enabled)
        }
        .onChange(of: enabled) { _ in
            fix.applyEnabled()
        }
        .onChange(of: shortcut) { new in
            Settings.clipboardHistoryShortcut = new
            fix.registerHotKey()
        }
        .onChange(of: isRecording) { recording in
            fix.isPaused = recording
        }
        .onDisappear {
            fix.isPaused = false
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
