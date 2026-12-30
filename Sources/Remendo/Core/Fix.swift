import AppKit
import SwiftUI

/// Cada "remendo" do app implementa este protocolo.
/// Pra adicionar um fix novo: crie uma classe que conforma com `Fix`
/// e registre ela em `AppDelegate.fixes`.
protocol Fix: AnyObject {
    /// Identifica o fix nas preferências. Não muda com a língua nem entre versões.
    var id: String { get }

    /// Nome que aparece no painel e na barra lateral da janela de ajustes.
    var title: String { get }

    /// SF Symbol do fix.
    var symbol: String { get }

    /// Cor do ícone nos ajustes. Cada fix tem a sua, pra ser achado de relance.
    var tint: Color { get }

    /// Uma frase explicando o que o fix faz. Aparece no topo dos ajustes.
    var summary: String { get }

    /// Seções (`Section`) com os ajustes do fix. A janela embrulha tudo num `Form`.
    func settingsView() -> AnyView

    /// Chamado uma vez quando o app termina de iniciar.
    func start()

    /// Como a linha do fix no painel o controla. Lido toda vez que o painel abre.
    func panelControl() -> PanelControl

    /// Chamado quando o app vai sair.
    func stop()
}

extension Fix {
    func start() {}
    func stop() {}
}

/// O controle de um fix na linha dele no painel.
enum PanelControl {
    /// `closesPanel` fecha o painel antes de chamar `set`.
    case toggle(isOn: Bool, closesPanel: Bool = false, set: (Bool) -> Void)
    /// `status` aparece ao lado do nome.
    case submenu(status: String?, items: [NSMenuItem])
}

/// NSMenuItem que executa uma closure. Evita espalhar @objc selectors pelo código.
final class ActionMenuItem: NSMenuItem {
    private let handler: () -> Void

    init(_ title: String, key: String = "", handler: @escaping () -> Void) {
        self.handler = handler
        super.init(title: title, action: #selector(fire), keyEquivalent: key)
        target = self
    }

    required init(coder: NSCoder) {
        fatalError("init(coder:) não é usado")
    }

    @objc private func fire() {
        handler()
    }
}
