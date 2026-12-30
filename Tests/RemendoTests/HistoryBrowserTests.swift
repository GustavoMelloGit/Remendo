import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import Remendo

struct HistoryBrowserTests {
    private let entries = ["maçã", "banana", "uva"].map {
        HistoryEntry(clip: .text($0, formats: [:]), source: nil, date: Date())
    }

    private func imageEntry() throws -> HistoryEntry {
        let context = try #require(CGContext(data: nil, width: 2, height: 2, bitsPerComponent: 8, bytesPerRow: 0,
                                             space: CGColorSpaceCreateDeviceRGB(),
                                             bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data, "public.png" as CFString, 1, nil))
        CGImageDestinationAddImage(destination, try #require(context.makeImage()), nil)
        CGImageDestinationFinalize(destination)
        let image = try #require(ClipImage(type: "public.png", data: data as Data))
        return HistoryEntry(clip: .image(image), source: nil, date: Date())
    }

    @Test("letras são atalhos navegando e texto buscando")
    func lettersDependOnMode() {
        var browser = HistoryBrowser(entries: entries)
        #expect(browser.handle(.character("o")) == .run(.paste, entries[0].id))
        #expect(browser.handle(.character("p")) == .run(.pastePlain, entries[0].id))
        #expect(browser.handle(.delete) == .run(.remove, entries[0].id))

        #expect(browser.handle(.character("s")) == .handled)
        #expect(browser.mode == .searching(query: ""))
        for key in [HistoryBrowser.Key.character("o"), .character("s"), .character("1"), .delete, .left] {
            #expect(browser.handle(key) == .ignored)
        }
    }

    @Test("esc sai da busca primeiro e só depois fecha")
    func escape() {
        var browser = HistoryBrowser(entries: entries)
        browser.startSearch()
        browser.search("uva")
        #expect(browser.handle(.escape) == .handled)
        #expect(browser.mode == .browsing)
        #expect(browser.visible.count == 3)
        #expect(browser.handle(.escape) == .close)
    }

    @Test("buscar fora da busca é recusado, e reabrir não apaga o que foi digitado")
    func invalidSearchTransitions() {
        var browser = HistoryBrowser(entries: entries)
        #expect(browser.search("uva") == .ignored)
        #expect(browser.mode == .browsing)
        browser.startSearch()
        browser.search("uva")
        #expect(browser.startSearch() == .ignored)
        #expect(browser.mode == .searching(query: "uva"))
    }

    @Test("a seleção acompanha o filtro, e enter sem resultado não faz nada")
    func selectionFollowsFilter() {
        var browser = HistoryBrowser(entries: entries)
        browser.startSearch()
        browser.search("banana")
        #expect(browser.handle(.confirm) == .run(.paste, entries[1].id))
        browser.search("nada disso")
        #expect(browser.handle(.confirm) == .ignored)
        browser.search("")
        #expect(browser.selectedID == entries[0].id)
    }

    @Test("as setas param nas pontas")
    func arrowsStopAtEnds() {
        var browser = HistoryBrowser(entries: entries)
        _ = browser.handle(.up)
        #expect(browser.selectedID == entries[0].id)
        for _ in 0..<5 { _ = browser.handle(.down) }
        #expect(browser.selectedID == entries[2].id)
    }

    @Test("tab dá a volta nas ações, e trocar de cópia recomeça em colar")
    func tabCyclesActions() {
        var browser = HistoryBrowser(entries: entries)
        _ = browser.handle(.previousAction)
        #expect(browser.action == .remove)
        _ = browser.handle(.nextAction)
        #expect(browser.action == .paste)
        _ = browser.handle(.nextAction)
        _ = browser.handle(.down)
        #expect(browser.action == .paste)
    }

    @Test("remover seleciona a que ficou no lugar")
    func removeKeepsPlace() {
        var browser = HistoryBrowser(entries: entries)
        browser.select(entries[1].id)
        browser.remove(entries[1].id)
        #expect(browser.selectedID == entries[2].id)
        browser.remove(entries[2].id)
        #expect(browser.selectedID == entries[0].id)
        browser.remove(entries[0].id)
        #expect(browser.selectedID == nil)
    }

    @Test("número cola direto, e número sem cópia não faz nada")
    func digits() {
        var browser = HistoryBrowser(entries: entries)
        #expect(browser.handle(.character("3")) == .run(.paste, entries[2].id))
        #expect(browser.handle(.character("4")) == .ignored)
        #expect(browser.handle(.character("0")) == .ignored)
    }

    @Test("com fixadas em cima, abre na última cópia, e F fixa ou desafixa")
    func pinning() {
        var history = ClipboardHistory(pinned: [entries[0]])
        history.add(entries[1])
        var browser = HistoryBrowser(entries: history.entries)
        #expect(browser.selectedID == entries[1].id)
        #expect(browser.handle(.character("f")) == .run(.pin, entries[1].id))
        _ = browser.handle(.up)
        #expect(browser.handle(.character("f")) == .run(.unpin, entries[0].id))
    }

    @Test("imagem não cola como texto")
    func imageHasNoPlainText() throws {
        var browser = HistoryBrowser(entries: [try imageEntry()])
        #expect(browser.handle(.character("p")) == .ignored)
        _ = browser.handle(.nextAction)
        #expect(browser.action == .pin)
    }
}
