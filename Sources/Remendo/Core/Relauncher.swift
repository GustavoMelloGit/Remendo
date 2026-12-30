import AppKit

/// Fecha o app e abre de novo, já na janela de ajustes.
enum Relauncher {
    private static let settingsArgument = "--settings"

    /// Se o app foi reaberto por aqui.
    static var wasRelaunched: Bool {
        CommandLine.arguments.contains(settingsArgument)
    }

    static func relaunch() throws {
        // Quem reabre é outro processo, que espera este terminar: dois Remendos ao mesmo tempo
        // disputariam os atalhos e o bloqueio do sleep.
        let waiter = Process()
        waiter.executableURL = URL(fileURLWithPath: "/bin/sh")
        waiter.arguments = [
            "-c", #"while kill -0 "$0" 2>/dev/null; do sleep 0.1; done; open "$1" --args "$2""#,
            String(ProcessInfo.processInfo.processIdentifier), Bundle.main.bundlePath, settingsArgument,
        ]
        try waiter.run()
        NSApp.terminate(nil)
    }
}
