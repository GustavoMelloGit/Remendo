import Foundation

/// Idioma do app: o do Mac ou um escolhido só pro Remendo.
///
/// Fica na chave `AppleLanguages` do próprio app, a mesma que Ajustes do Sistema → Idioma e Região
/// usa, então os dois lugares mostram a mesma escolha. O macOS só a lê quando o app abre.
enum AppLanguage: CaseIterable, Hashable {
    case system, english, portuguese, spanish

    /// O idioma em que o app está rodando. Lido uma vez, porque só muda ao reabrir.
    static let running = resolve(Bundle.main.preferredLocalizations)

    /// `preferences` é a lista guardada pro app; sem ela, vale o idioma do Mac.
    init(preferences: [String]?) {
        self = preferences.map(Self.resolve) ?? .system
    }

    /// O que guardar pro app. `nil` deixa por conta do Mac.
    var preferences: [String]? {
        code.map { [$0] }
    }

    /// Nome no próprio idioma, pra quem não entende o atual se achar. `nil` em `system`, que não é um idioma.
    var name: String? {
        switch self {
        case .system: nil
        case .english: "English"
        case .portuguese: "Português"
        case .spanish: "Español"
        }
    }

    /// Se a escolha só vai aparecer depois de reabrir o app.
    func needsReopening(running: AppLanguage, systemPreferences: [String]) -> Bool {
        (self == .system ? Self.resolve(systemPreferences) : self) != running
    }

    private var code: String? {
        switch self {
        case .system: nil
        case .english: "en"
        case .portuguese: "pt-BR"
        case .spanish: "es"
        }
    }

    /// A tradução que o macOS escolheria. Inglês pra quem não usa nenhuma das outras.
    private static func resolve(_ preferences: [String]) -> AppLanguage {
        let codes = allCases.compactMap(\.code)
        let chosen = Bundle.preferredLocalizations(from: codes, forPreferences: preferences).first
        return allCases.first { $0.code != nil && $0.code == chosen } ?? .english
    }
}
