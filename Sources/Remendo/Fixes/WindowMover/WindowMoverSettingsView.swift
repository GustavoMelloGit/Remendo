import AppKit
import SwiftUI

/// Ajustes do "mover entre telas", mostrados na janela de ajustes.
struct WindowMoverSettingsView: View {
    let fix: WindowMoverFix

    @AppStorage(Settings.Key.windowMoverEnabled) private var enabled = true

    @State private var shortcuts = Settings.windowMoverShortcuts
    @State private var recording: Direction?
    @State private var isTrusted = Accessibility.isTrusted

    var body: some View {
        Group {
            Section {
                Toggle(isOn: $enabled) {
                    Caption("Move with a shortcut",
                            detail: "While on, these shortcuts don't reach other apps.")
                }
            }

            Section("Accessibility") {
                if isTrusted {
                    Label {
                        Text("Remendo can move windows")
                    } icon: {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    }
                } else {
                    LabeledContent {
                        Button("Allow…") {
                            Accessibility.requestAccess()
                        }
                    } label: {
                        Caption("Remendo can't move windows",
                                detail: "If it already shows as on there, remove it (−) and allow it again.")
                    }
                }
            }

            Section {
                ForEach(Direction.allCases, id: \.self) { direction in
                    LabeledContent(direction.screenName) {
                        ShortcutRecorder(shortcut: shortcut(for: direction), isRecording: isRecording(direction))
                    }
                }
            } header: {
                Text("Shortcuts")
            } footer: {
                HStack {
                    Text("Click and press the shortcut. Esc cancels, ⌫ clears.")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Restore defaults") {
                        save(WindowMoverFix.defaultShortcuts)
                    }
                }
            }
            .disabled(!enabled)
        }
        .onChange(of: enabled) { _ in
            fix.registerHotKeys()
        }
        .onChange(of: recording) { direction in
            fix.isPaused = direction != nil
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

    private func shortcut(for direction: Direction) -> Binding<Shortcut?> {
        Binding {
            shortcuts[direction]
        } set: { new in
            // Cada atalho move pra uma direção só.
            var updated = shortcuts.filter { $0.value != new }
            updated[direction] = new
            save(updated)
        }
    }

    private func isRecording(_ direction: Direction) -> Binding<Bool> {
        Binding {
            recording == direction
        } set: { on in
            if on {
                recording = direction
            } else if recording == direction {
                recording = nil
            }
        }
    }

    private func save(_ new: [Direction: Shortcut]) {
        shortcuts = new
        Settings.windowMoverShortcuts = new
        fix.registerHotKeys()
    }

    private func refresh() {
        isTrusted = Accessibility.isTrusted
    }
}

private extension Direction {
    var screenName: LocalizedStringKey {
        switch self {
        case .left: "Display on the left"
        case .right: "Display on the right"
        case .up: "Display above"
        case .down: "Display below"
        }
    }
}
