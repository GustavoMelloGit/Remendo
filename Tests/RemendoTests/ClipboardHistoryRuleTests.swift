import Testing
@testable import Remendo

struct ClipboardHistoryRuleTests {
    private func history(_ texts: [String], maxBytes: Int = ClipboardHistory.maxBytes) -> [String] {
        var history = ClipboardHistory()
        texts.forEach { history.add(.text($0, formats: [:]), maxBytes: maxBytes) }
        return history.items.map { String(decoding: $0.representations[0].data, as: UTF8.self) }
    }

    @Test("a 21ª cópia empurra a mais antiga pra fora")
    func dropsOldest() {
        let items = history((1...21).map(String.init))
        #expect(items.count == 20)
        #expect(items.first == "21")
        #expect(items.last == "2")
    }

    @Test("copiar de novo leva pro topo sem duplicar")
    func repeatedMovesToTop() {
        #expect(history(["a", "b", "c", "a"]) == ["a", "c", "b"])
    }

    @Test("remover tira só a cópia escolhida")
    func removesOne() {
        var history = ClipboardHistory()
        ["a", "b", "c"].forEach { history.add(.text($0, formats: [:])) }
        history.remove(.text("b", formats: [:]))
        #expect(history.items.count == 2)
        #expect(!history.items.contains { $0.isSameContent(as: .text("b", formats: [:])) })
    }

    @Test("passando do limite de memória saem as mais antigas, nunca a nova")
    func respectsMemoryLimit() {
        #expect(history(["aaaa", "bbbb", "cccc"], maxBytes: 8) == ["cccc", "bbbb"])
        #expect(history(["a", "bbbbbbbbbb"], maxBytes: 8) == ["bbbbbbbbbb"])
    }

    @Test("senha e arquivo não entram, texto formatado entra")
    func recordableTypes() {
        let text = "public.utf8-plain-text"
        #expect(ClipboardHistoryRule.shouldRecord(types: [text, "public.rtf"]))
        #expect(!ClipboardHistoryRule.shouldRecord(types: [text, "org.nspasteboard.ConcealedType"]))
        #expect(!ClipboardHistoryRule.shouldRecord(types: [text, "public.file-url"]))
    }

    @Test("o rótulo junta as linhas e só corta o que não cabe")
    func label() {
        #expect(ClipboardHistoryRule.label(for: "  um\n\tdois  \n") == "um dois")
        #expect(ClipboardHistoryRule.label(for: "abcde", maxLength: 5) == "abcde")
        #expect(ClipboardHistoryRule.label(for: "abcdef", maxLength: 5) == "abcde…")
        #expect(ClipboardHistoryRule.label(for: "a" + String(repeating: " ", count: 50) + "b", maxLength: 5) == "a…")
    }
}
