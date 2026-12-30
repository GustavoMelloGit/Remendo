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

    @Test("esconder um medidor mantém os outros")
    func hidesOneMeter() {
        var arrangement = PanelArrangement()
        arrangement.hide(.disk)
        #expect(arrangement.visibleMeters == [.processor, .graphics, .memory])
        #expect(arrangement.visible([.meters]) == [.meters])
        arrangement.show(.disk)
        #expect(arrangement.visibleMeters == [.processor, .graphics, .memory, .disk])
    }

    @Test("esconder o último medidor esconde o item, que volta com ele")
    func hidingLastMeterHidesItem() {
        var arrangement = PanelArrangement()
        Meter.allCases.forEach { arrangement.hide($0) }
        #expect(arrangement.visible([.meters]).isEmpty)
        arrangement.hidden.remove(.meters)
        #expect(arrangement.visibleMeters == [.disk])
    }
}
