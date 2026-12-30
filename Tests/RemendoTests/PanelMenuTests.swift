import AppKit
import SwiftUI
import Testing
@testable import Remendo

@MainActor
@Suite struct PanelMenuTests {
    private let fixes = [FakeFix(id: "a"), FakeFix(id: "b")]

    /// Linhas entre separadores, sem o item do vidro nem os atalhos escondidos.
    private func groups(order: [PanelItem] = [], hiding hidden: Set<PanelItem> = []) -> [Int] {
        let menu = PanelMenu(fixes: fixes, arrangement: { PanelArrangement(order: order, hidden: hidden) }, showSettings: { _ in })
        menu.menuNeedsUpdate(menu)
        return menu.items.dropFirst()
            .filter { !$0.isHidden }
            .split(omittingEmptySubsequences: false) { $0.isSeparatorItem }
            .map(\.count)
    }

    @Test("sem nada escondido, mostra medidores, fixes e rodapé")
    func showsEverything() {
        #expect(groups(hiding: []) == [1, 2, 1])
    }

    @Test("esconder um fix tira só a linha dele")
    func hidesOneFix() {
        #expect(groups(hiding: [PanelItem(id: "a")]) == [1, 1, 1])
    }

    @Test("grupo todo escondido leva o separador junto")
    func hiddenGroupLeavesNoSeparator() {
        let allFixes = Set(fixes.map { PanelItem.fix($0) })
        #expect(groups(hiding: [.meters]) == [2, 1])
        #expect(groups(hiding: allFixes) == [1, 1])
        #expect(groups(hiding: allFixes.union([.meters])) == [1])
    }

    @Test("medidores ficam entre separadores em qualquer posição")
    func metersKeepSeparatorsAnywhere() {
        let a = PanelItem(id: "a"), b = PanelItem(id: "b")
        #expect(groups(order: [a, .meters, b]) == [1, 1, 1, 1])
        #expect(groups(order: [a, b, .meters]) == [2, 1, 1])
    }
}

private final class FakeFix: Fix {
    let id: String
    let title = "Fix"
    let symbol = "bandage"
    let tint = Color.accentColor
    let summary = ""

    init(id: String) {
        self.id = id
    }

    func settingsView() -> AnyView { AnyView(EmptyView()) }
    func panelControl() -> PanelControl { .toggle(isOn: true) { _ in } }
}
