import AppKit

/// O Monitor de Atividade do macOS, aberto direto numa aba.
@MainActor
enum ActivityMonitor {
    /// Os números são os que o próprio app usa pra lembrar da aba. 2 é energia e 4 é rede.
    enum Tab: Int {
        case processor = 0
        case memory = 1
        case disk = 3
    }

    private static let bundleID = "com.apple.ActivityMonitor"

    static func open(_ tab: Tab) async {
        let workspace = NSWorkspace.shared
        guard let url = workspace.urlForApplication(withBundleIdentifier: bundleID) else { return }
        await quit()
        // Vale só pra esta abertura, sem mexer nas preferências do app.
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.arguments = ["-SelectedTab", String(tab.rawValue)]
        do {
            _ = try await workspace.openApplication(at: url, configuration: configuration)
        } catch {
            NSLog("Remendo: não abriu o Monitor de Atividade: \(error)")
        }
    }

    /// A aba só é lida quando ele abre. Se não fechar em 3 segundos, vem pra frente na aba em que estava.
    private static func quit() async {
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
        running.forEach { $0.terminate() }
        for _ in 0..<30 where running.contains(where: { !$0.isTerminated }) {
            try? await Task.sleep(nanoseconds: 100_000_000)
        }
    }
}
