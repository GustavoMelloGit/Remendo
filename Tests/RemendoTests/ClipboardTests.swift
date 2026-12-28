import AppKit
import Testing
@testable import Remendo

struct ClipboardTests {
    /// Área de transferência só do teste, pra não mexer na do usuário.
    private let pasteboard = NSPasteboard.withUniqueName()

    @Test("dados que chegam depois da limpeza não se perdem")
    func lateData() {
        let clipboard = Clipboard(pasteboard: pasteboard)
        var seen: [[String]] = []
        pasteboard.clearContents()
        clipboard.check { seen.append($0) }
        #expect(seen.isEmpty)

        pasteboard.setData(Data([1]), forType: .png)
        clipboard.check { seen.append($0) }
        clipboard.check { seen.append($0) }
        #expect(seen.count == 1)
        #expect(seen.first?.contains("public.png") == true)
    }

    @Test("o que o próprio Remendo escreve não conta como cópia")
    func ownWrite() {
        let clipboard = Clipboard(pasteboard: pasteboard)
        clipboard.write([("public.utf8-plain-text", Data("oi".utf8))])
        clipboard.check { _ in Issue.record("viu a própria escrita") }
        #expect(clipboard.text == "oi")
    }
}
