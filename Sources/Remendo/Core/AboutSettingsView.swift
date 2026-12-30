import AppKit
import SwiftUI

/// Página "Sobre" dos ajustes: ícone, versão, busca de atualização e link do projeto.
struct AboutSettingsView: View {
    let checkForUpdates: () -> Void

    private let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String

    var body: some View {
        Section {
            VStack(spacing: 2) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 112, height: 112)
                    .accessibilityHidden(true)
                Text(verbatim: "Remendo")
                    .font(.title.bold())
                Text("Small fixes for everyday annoyances on your Mac.")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
        Section {
            LabeledContent("Version") {
                HStack(spacing: 12) {
                    if let version {
                        Text(version).textSelection(.enabled)
                    }
                    Button("Check for updates…", action: checkForUpdates)
                }
            }
            LabeledContent("Source code") {
                Link("GitHub", destination: URL(string: "https://github.com/GustavoMelloGit/Remendo")!)
            }
        }
    }
}
