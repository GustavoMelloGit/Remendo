import AppKit
import SwiftUI

/// Ajustes do roteador de links, mostrados na janela de ajustes.
struct LinkRouterSettingsView: View {
    let fix: LinkRouterFix

    @AppStorage(Settings.Key.routerEnabled) private var routerEnabled = true
    @AppStorage(Settings.Key.preferredBrowser) private var preferredBrowser: String?

    @State private var browsers: [Browser] = []
    @State private var isReceivingLinks = false

    var body: some View {
        Group {
            Section {
                Toggle(isOn: $routerEnabled) {
                    Caption("Open in the browser that's already open",
                            detail: "When off, every link goes to the default browser.")
                }

                if browsers.isEmpty {
                    LabeledContent("Default browser", value: String(localized: "No browser found"))
                } else {
                    Picker(selection: $preferredBrowser) {
                        ForEach(browsers, id: \.bundleID) { browser in
                            Label {
                                Text(browser.name)
                            } icon: {
                                Image(nsImage: browser.icon)
                            }
                            .tag(Optional(browser.bundleID))
                        }
                    } label: {
                        Caption("Default browser",
                                detail: "To the system, Remendo becomes the browser. Yours is stored here.")
                    }
                }
            }

            Section("System browser") {
                if isReceivingLinks {
                    Label {
                        Text("Remendo is receiving links")
                    } icon: {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    }
                } else {
                    LabeledContent {
                        Button("Receive links…") {
                            fix.becomeSystemDefault { refresh() }
                        }
                    } label: {
                        Caption("Remendo isn't receiving links",
                                detail: "Without this, links go straight to the system browser.")
                    }
                }
            }

            if routerEnabled {
                Section("Where each link goes") {
                    LabeledContent("No browser open", value: String(localized: "Default browser"))
                    LabeledContent("Only one open", value: String(localized: "That one"))
                    LabeledContent("Several, including the default", value: String(localized: "Default browser"))
                    LabeledContent("Several, without the default", value: String(localized: "The last one used"))
                }
            }
        }
        .onAppear(perform: refresh)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            // O usuário pode ter trocado o navegador nos Ajustes do Sistema.
            refresh()
        }
    }

    private func refresh() {
        browsers = BrowserCatalog.installed()
        isReceivingLinks = BrowserCatalog.isRemendoSystemDefault()
    }
}
