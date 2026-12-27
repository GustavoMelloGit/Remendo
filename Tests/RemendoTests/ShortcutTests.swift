import Carbon.HIToolbox
import Testing
@testable import Remendo

@Suite struct ShortcutTests {
    @Test("atalho gravado em português aparece na língua atual")
    func savedKeyNameFollowsCurrentLanguage() {
        let saved = Shortcut(keyCode: kVK_Space, modifiers: [.option], key: "Espaço")
        #expect(saved.description == "⌥Space")
    }
}
