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
                if let version {
                    Text("Version \(version)")
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
                Text("Small fixes for everyday annoyances on your Mac.")
                    .multilineTextAlignment(.center)
                    .padding(.top, 8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
        Section {
            Button("Check for updates…", action: checkForUpdates)
            Link("View on GitHub", destination: URL(string: "https://github.com/GustavoMelloGit/Remendo")!)
        }
    }
}
