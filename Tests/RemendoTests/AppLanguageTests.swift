import Testing
@testable import Remendo

@Suite struct AppLanguageTests {
    @Test("sem escolha guardada, segue o Mac")
    func noPreferenceFollowsSystem() {
        #expect(AppLanguage(preferences: nil) == .system)
    }

    @Test("o que é guardado volta como a mesma escolha", arguments: AppLanguage.allCases)
    func roundTrip(language: AppLanguage) {
        #expect(AppLanguage(preferences: language.preferences) == language)
    }

    @Test("variante regional, como a que os Ajustes do Sistema gravam, cai no idioma dela", arguments: [
        (["es-MX"], AppLanguage.spanish), (["pt-PT"], .portuguese), (["en-GB"], .english),
        (["fr-FR", "es-ES"], .spanish), (["fr-FR"], .english),
    ])
    func regionalVariants(preferences: [String], expected: AppLanguage) {
        #expect(AppLanguage(preferences: preferences) == expected)
    }

    @Test("só pede pra reabrir quando o idioma na tela mudaria", arguments: [
        (AppLanguage.spanish, AppLanguage.portuguese, true),
        (.portuguese, .portuguese, false),
        (.system, .portuguese, false),
        (.system, .spanish, true),
    ])
    func needsReopening(chosen: AppLanguage, running: AppLanguage, expected: Bool) {
        #expect(chosen.needsReopening(running: running, systemPreferences: ["pt-BR"]) == expected)
    }
}
