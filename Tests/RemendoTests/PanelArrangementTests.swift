import Testing
@testable import Remendo

@Suite struct PanelArrangementTests {
    private let a = PanelItem(id: "a"), b = PanelItem(id: "b"), c = PanelItem(id: "c")

    @Test("item que a ordem salva não conhece vai pro fim")
    func newItemGoesLast() {
        #expect(PanelArrangement(order: [c, a]).sorted([a, b, c]) == [c, a, b])
    }

    @Test("item salvo que não existe mais é ignorado")
    func removedItemIsIgnored() {
        #expect(PanelArrangement(order: [c, b, a]).sorted([a, b]) == [b, a])
    }

    @Test("item escondido volta pro mesmo lugar")
    func hiddenItemKeepsItsPlace() {
        var arrangement = PanelArrangement(order: [c, b, a], hidden: [b])
        #expect(arrangement.visible([a, b, c]) == [c, a])
        arrangement.hidden = []
        #expect(arrangement.visible([a, b, c]) == [c, b, a])
    }
}
