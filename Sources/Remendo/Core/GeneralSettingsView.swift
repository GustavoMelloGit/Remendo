import AppKit
import SwiftUI

/// Ajustes do app, que não são de nenhum fix.
struct GeneralSettingsView: View {
    let fixes: [Fix]

    @AppStorage(Settings.Key.glassTransparency) private var transparency = GlassTransparency.system
    @State private var launchesAtLogin = LaunchAtLogin.isEnabled
    @State private var language = Settings.language

    var body: some View {
        SettingsHeader(symbol: "gearshape.fill", tint: .gray, title: String(localized: "General"),
                       summary: String(localized: "How Remendo starts and what its menu looks like."))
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
        }
        Section {
            Picker("Language", selection: Binding {
                language
            } set: { chosen in
                Settings.language = chosen
                refresh()
            }) {
                ForEach(AppLanguage.allCases, id: \.self) { option in
                    option.name.map { Text(verbatim: $0) } ?? Text("Same as the Mac")
                }
            }
            if language.needsReopening(running: .running, systemPreferences: Settings.systemLanguages) {
                LabeledContent {
                    Button("Reopen") {
                        do {
                            try Relauncher.relaunch()
                        } catch {
                            NSLog("Remendo: %@", String(describing: error))
                            NSSound.beep()
                        }
                    }
                } label: {
                    Caption("Reopen Remendo to change the language",
                            detail: "This erases the copies you haven't pinned and ends the Keep awake session.")
                }
            }
        }
        .onAppear(perform: refresh)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            // Também dá pra mudar nos Ajustes do Sistema, fora daqui.
            refresh()
        }
        if MenuGlassTuner.isSupported {
            Section {
                Slider(value: $transparency, in: 0...1) {
                    Caption("Transparency", detail: "For the menu and floating windows. The middle is the macOS default.")
                }
            }
        }
        Section {
            PanelArrangementList(fixes: fixes)
        } header: {
            Caption("Show in the menu", detail: "Drag to reorder. Hiding a fix doesn't turn it off.")
        }
    }

    private func refresh() {
        launchesAtLogin = LaunchAtLogin.isEnabled
        language = Settings.language
    }
}

/// Lista dos itens do painel. Arrastar muda a ordem e a chave esconde.
private struct PanelArrangementList: View {
    /// Medidas das linhas do `Form`, pra lista não destoar das outras seções.
    private static let rowHeight: CGFloat = 37
    private static let rowMargin: CGFloat = 4

    let fixes: [Fix]

    @State private var arrangement = Settings.panelArrangement

    private var items: [PanelItem] {
        arrangement.sorted([.meters] + fixes.map(PanelItem.fix))
    }

    var body: some View {
        // O `Form` não deixa arrastar linhas; só a `List`.
        List {
            ForEach(items, id: \.self) { item in
                HStack {
                    DragHandle()
                    title(of: item)
                    Spacer()
                    Toggle(isOn: isShown(item)) { title(of: item) }
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.mini)
                }
                .frame(height: Self.rowHeight)
                .overlay(alignment: .bottom) {
                    if item != items.last { Divider() }
                }
                .padding(.horizontal, Self.rowMargin)
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
                .accessibilityElement(children: .combine)
                .accessibilityAction(named: Text("Move up")) { move(item, by: -1) }
                .accessibilityAction(named: Text("Move down")) { move(item, by: 1) }
            }
            .onMove { source, destination in
                var order = items
                order.move(fromOffsets: source, toOffset: destination)
                save(order: order)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollDisabled(true)
        .environment(\.defaultMinListRowHeight, Self.rowHeight)
        .frame(height: Self.rowHeight * CGFloat(items.count))
    }

    private func title(of item: PanelItem) -> Text {
        fixes.first { .fix($0) == item }.map { Text($0.title) } ?? Text("CPU, memory and disk")
    }

    private func isShown(_ item: PanelItem) -> Binding<Bool> {
        Binding {
            !arrangement.hidden.contains(item)
        } set: { isShown in
            if isShown {
                arrangement.hidden.remove(item)
            } else {
                arrangement.hidden.insert(item)
            }
            Settings.panelArrangement = arrangement
        }
    }

    private func move(_ item: PanelItem, by offset: Int) {
        var order = items
        guard let index = order.firstIndex(of: item), order.indices.contains(index + offset) else { return }
        order.swapAt(index, index + offset)
        save(order: order)
    }

    private func save(order: [PanelItem]) {
        arrangement.order = order
        Settings.panelArrangement = arrangement
    }
}

/// Os seis pontinhos que indicam que dá pra arrastar. Os SF Symbols não têm esse ícone na vertical.
private struct DragHandle: View {
    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<2, id: \.self) { _ in
                VStack(spacing: 3) {
                    ForEach(0..<3, id: \.self) { _ in
                        Circle().frame(width: 3, height: 3)
                    }
                }
            }
        }
        .foregroundStyle(.tertiary)
        .padding(.trailing, 4)
        .accessibilityHidden(true)
    }
}
