import Foundation

/// Preferências do Remendo, guardadas no UserDefaults.
enum Settings {
    private static let defaults = UserDefaults.standard

    /// Também usadas pelo `@AppStorage` das telas de ajustes.
    enum Key {
        /// Do macOS, por isso sem o prefixo.
        static let language = "AppleLanguages"
        static let glassTransparency = "general.glassTransparency"
        static let panelOrder = "general.panelOrder"
        static let hiddenPanelItems = "general.hiddenPanelItems"
        static let hiddenMeters = "general.hiddenMeters"
        static let preferredBrowser = "linkRouter.preferredBrowserBundleID"
        static let routerEnabled = "linkRouter.enabled"
        static let windowMoverEnabled = "windowMover.enabled"
        static let windowMoverShortcuts = "windowMover.shortcuts"
        static let clipboardHistoryEnabled = "clipboardHistory.enabled"
        static let clipboardHistoryShortcut = "clipboardHistory.shortcut"
        static let keepAwakeBatteryLimit = "keepAwake.batteryLimit"
        static let keepAwakeLastEnding = "keepAwake.lastEnding"
        static let keyboardCleaningLimit = "keyboardCleaning.limit"
    }

    static var language: AppLanguage {
        get {
            // Direto do domínio do app: a leitura comum cairia na lista do Mac.
            let own = Bundle.main.bundleIdentifier.flatMap(defaults.persistentDomain(forName:))
            return AppLanguage(preferences: own?[Key.language] as? [String])
        }
        set {
            if let preferences = newValue.preferences {
                defaults.set(preferences, forKey: Key.language)
            } else {
                defaults.removeObject(forKey: Key.language)
            }
        }
    }

    /// Os idiomas do Mac, em ordem de preferência.
    static var systemLanguages: [String] {
        defaults.persistentDomain(forName: UserDefaults.globalDomain)?[Key.language] as? [String] ?? []
    }

    /// De 0 (opaco) a 1. No meio, o vidro do macOS.
    static var glassTransparency: Double {
        get { defaults.object(forKey: Key.glassTransparency) as? Double ?? GlassTransparency.system }
        set { defaults.set(newValue, forKey: Key.glassTransparency) }
    }

    static var panelArrangement: PanelArrangement {
        get {
            PanelArrangement(
                order: (defaults.stringArray(forKey: Key.panelOrder) ?? []).map(PanelItem.init),
                hidden: Set((defaults.stringArray(forKey: Key.hiddenPanelItems) ?? []).map(PanelItem.init)),
                hiddenMeters: Set((defaults.stringArray(forKey: Key.hiddenMeters) ?? []).compactMap(Meter.init))
            )
        }
        set {
            defaults.set(newValue.order.map(\.id), forKey: Key.panelOrder)
            defaults.set(newValue.hidden.map(\.id).sorted(), forKey: Key.hiddenPanelItems)
            defaults.set(newValue.hiddenMeters.map(\.rawValue).sorted(), forKey: Key.hiddenMeters)
        }
    }

    /// O navegador "padrão" do ponto de vista do usuário.
    /// O padrão do sistema passa a ser o próprio Remendo, então guardamos
    /// aqui qual navegador de verdade ele considera o principal.
    static var preferredBrowserBundleID: String? {
        get { defaults.string(forKey: Key.preferredBrowser) }
        set { defaults.set(newValue, forKey: Key.preferredBrowser) }
    }

    /// Quando desligado, todo link vai direto pro navegador padrão.
    static var linkRouterEnabled: Bool {
        get { defaults.object(forKey: Key.routerEnabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.routerEnabled) }
    }

    /// Quando desligado, os atalhos de mover janela voltam pros outros apps.
    static var windowMoverEnabled: Bool {
        get { defaults.object(forKey: Key.windowMoverEnabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.windowMoverEnabled) }
    }

    /// Atalho de cada direção. Direção fora do dicionário não tem atalho.
    static var windowMoverShortcuts: [Direction: Shortcut] {
        get {
            guard let data = defaults.data(forKey: Key.windowMoverShortcuts),
                  let saved = try? JSONDecoder().decode([Direction: Shortcut].self, from: data)
            else { return WindowMoverFix.defaultShortcuts }
            return saved
        }
        set { defaults.set(try? JSONEncoder().encode(newValue), forKey: Key.windowMoverShortcuts) }
    }

    /// Quando desligado, nada do que é copiado fica guardado.
    static var clipboardHistoryEnabled: Bool {
        get { defaults.object(forKey: Key.clipboardHistoryEnabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.clipboardHistoryEnabled) }
    }

    /// `nil` é "sem atalho", guardado como lista vazia pra não se confundir com "nunca mexeu".
    static var clipboardHistoryShortcut: Shortcut? {
        get {
            guard let data = defaults.data(forKey: Key.clipboardHistoryShortcut),
                  let saved = try? JSONDecoder().decode([Shortcut].self, from: data)
            else { return ClipboardHistoryFix.defaultShortcut }
            return saved.first
        }
        set {
            let list = newValue.map { [$0] } ?? []
            defaults.set(try? JSONEncoder().encode(list), forKey: Key.clipboardHistoryShortcut)
        }
    }

    /// Fora da tomada, a sessão acordada encerra quando a bateria chega a esta porcentagem.
    static var keepAwakeBatteryLimit: Int {
        get { defaults.object(forKey: Key.keepAwakeBatteryLimit) as? Int ?? KeepAwakeRule.defaultBatteryLimit }
        set { defaults.set(newValue, forKey: Key.keepAwakeBatteryLimit) }
    }

    /// Em minutos. Depois disso o teclado volta sozinho.
    static var keyboardCleaningLimit: Int {
        get { defaults.object(forKey: Key.keyboardCleaningLimit) as? Int ?? KeyboardCleaningFix.defaultLimit }
        set { defaults.set(newValue, forKey: Key.keyboardCleaningLimit) }
    }

    /// Só pra mostrar por que a última sessão acabou. Não recomeça nada.
    static var keepAwakeLastEnding: AwakeEnding? {
        get {
            defaults.data(forKey: Key.keepAwakeLastEnding)
                .flatMap { try? JSONDecoder().decode(AwakeEnding.self, from: $0) }
        }
        set { defaults.set(try? JSONEncoder().encode(newValue), forKey: Key.keepAwakeLastEnding) }
    }
}
