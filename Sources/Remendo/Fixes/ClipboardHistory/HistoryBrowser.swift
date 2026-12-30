import Foundation

/// O que dá pra fazer com uma cópia.
enum ClipAction: Hashable {
    case paste, pastePlain, pin, unpin, remove

    static func available(for entry: HistoryEntry) -> [ClipAction] {
        let pinning: ClipAction = entry.isPinned ? .unpin : .pin
        return switch entry.clip {
        case .text: [.paste, .pastePlain, pinning, .remove]
        case .image: [.paste, pinning, .remove]
        }
    }
}

/// Estado do painel aberto: o que está na lista, o que está selecionado e o que cada tecla faz.
struct HistoryBrowser {
    enum Mode: Equatable {
        /// As letras são atalhos.
        case browsing
        /// As letras vão pra busca.
        case searching(query: String)
    }

    enum Key: Equatable {
        case up, down, nextAction, previousAction, left, right, confirm, escape, delete
        case character(Character)
    }

    enum Outcome: Equatable {
        case handled
        /// A tecla não é do painel neste modo: segue pro campo de busca ou pro sistema.
        case ignored
        case close
        case run(ClipAction, HistoryEntry.ID)
    }

    private(set) var mode = Mode.browsing
    private(set) var entries: [HistoryEntry]
    private(set) var selectedID: HistoryEntry.ID?
    private(set) var action = ClipAction.paste

    init(entries: [HistoryEntry]) {
        self.entries = entries
        // A última cópia, e não a primeira fixada: abrir e dar enter sempre cola o que acabou de ser copiado.
        selectedID = (entries.first { !$0.isPinned } ?? entries.first)?.id
    }

    var visible: [HistoryEntry] {
        guard case let .searching(query) = mode else { return entries }
        return entries.filter { ClipboardHistoryRule.matches($0, query: query) }
    }

    private var selected: HistoryEntry? {
        visible.first { $0.id == selectedID }
    }

    // MARK: - Teclado

    /// Todas as transições pelo teclado, por modo.
    mutating func handle(_ key: Key) -> Outcome {
        switch (mode, key) {
        case (_, .up): return moveSelection(by: -1)
        case (_, .down): return moveSelection(by: 1)
        case (_, .nextAction), (.browsing, .right): return moveAction(by: 1)
        case (_, .previousAction), (.browsing, .left): return moveAction(by: -1)
        case (_, .confirm): return run(action)

        case (.browsing, .escape): return .close
        case (.browsing, .delete): return run(.remove)
        case (.browsing, .character("s")): return startSearch()
        case (.browsing, .character("o")): return run(.paste)
        case (.browsing, .character("p")): return run(.pastePlain)
        case (.browsing, .character("f")): return run(selected?.isPinned == true ? .unpin : .pin)
        case let (.browsing, .character(digit)):
            guard let number = digit.wholeNumberValue, entries.indices.contains(number - 1) else { return .ignored }
            return .run(.paste, entries[number - 1].id)

        case (.searching, .escape):
            mode = .browsing
            keepSelectionVisible()
            return .handled
        case (.searching, .left), (.searching, .right), (.searching, .delete), (.searching, .character):
            return .ignored
        }
    }

    // MARK: - Mouse e busca

    /// Começa a busca. Com ela já aberta, não mexe no que foi digitado.
    @discardableResult
    mutating func startSearch() -> Outcome {
        guard mode == .browsing else { return .ignored }
        mode = .searching(query: "")
        return .handled
    }

    /// O campo de busca ainda escreve uma última vez ao sair da tela; fora da busca não há o que filtrar.
    @discardableResult
    mutating func search(_ query: String) -> Outcome {
        guard case .searching = mode else { return .ignored }
        mode = .searching(query: query)
        keepSelectionVisible()
        return .handled
    }

    mutating func select(_ id: HistoryEntry.ID) {
        selectedID = id
        action = .paste
    }

    /// Troca a lista depois de fixar ou desafixar, sem perder a seleção.
    mutating func reload(_ entries: [HistoryEntry]) {
        self.entries = entries
        action = .paste
        keepSelectionVisible()
    }

    /// Tira a cópia da lista e seleciona a que ficou no lugar dela.
    mutating func remove(_ id: HistoryEntry.ID) {
        let index = visible.firstIndex { $0.id == id }
        entries.removeAll { $0.id == id }
        guard id == selectedID, let index else { return }
        let rest = visible
        selectedID = rest.isEmpty ? nil : rest[min(index, rest.count - 1)].id
        action = .paste
    }

    // MARK: -

    private func run(_ action: ClipAction) -> Outcome {
        guard let selected, ClipAction.available(for: selected).contains(action) else { return .ignored }
        return .run(action, selected.id)
    }

    private mutating func moveSelection(by step: Int) -> Outcome {
        let visible = visible
        guard let index = visible.firstIndex(where: { $0.id == selectedID }) else { return .handled }
        let target = min(max(index + step, 0), visible.count - 1)
        if target != index { select(visible[target].id) }
        return .handled
    }

    private mutating func moveAction(by step: Int) -> Outcome {
        guard let selected else { return .handled }
        let actions = ClipAction.available(for: selected)
        let index = actions.firstIndex(of: action) ?? 0
        action = actions[(index + step + actions.count) % actions.count]
        return .handled
    }

    private mutating func keepSelectionVisible() {
        guard selected == nil else { return }
        selectedID = visible.first?.id
        action = .paste
    }
}
