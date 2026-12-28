import ApplicationServices

/// Permissão de Acessibilidade: sem ela o macOS não deixa mexer nas janelas nem digitar em outros apps
/// (Ajustes do Sistema → Privacidade e Segurança).
enum Accessibility {
    static var isTrusted: Bool {
        AXIsProcessTrusted()
    }

    /// Mostra o pedido de permissão do macOS, que tem o botão pra abrir os Ajustes do Sistema.
    static func requestAccess() {
        AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    }
}
