import Foundation
import Testing

/// Sem tradução, o app mostra o texto em inglês no meio dos outros, sem erro nenhum.
@Suite struct TranslationTests {
    private static let support = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Support")

    private static func translation(_ language: String) throws -> [String: String] {
        let file = support.appendingPathComponent("\(language).lproj/Localizable.strings")
        let strings = try PropertyListSerialization.propertyList(from: Data(contentsOf: file), format: nil)
        return try #require(strings as? [String: String])
    }

    private static func placeholders(in text: String) -> [String] {
        text.matches(of: #/%(lld|@|%)/#).map { String($0.output.0) }
    }

    @Test("as traduções cobrem os mesmos textos")
    func sameKeys() throws {
        let portuguese = Set(try Self.translation("pt").keys), spanish = Set(try Self.translation("es").keys)
        #expect(portuguese.symmetricDifference(spanish).isEmpty)
    }

    @Test("a tradução mantém os valores que o texto recebe", arguments: ["pt", "es"])
    func samePlaceholders(language: String) throws {
        for (english, translated) in try Self.translation(language) {
            #expect(Self.placeholders(in: translated) == Self.placeholders(in: english), "\(english)")
        }
    }
}
