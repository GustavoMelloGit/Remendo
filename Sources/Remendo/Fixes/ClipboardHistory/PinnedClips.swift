import Foundation

/// As cópias fixadas, salvas em disco pra sobreviver ao app fechar.
struct PinnedClips {
    private static let fileName = "pinned-clips.plist"

    var store = FileStore.applicationSupport

    func load() throws -> [HistoryEntry] {
        guard let data = try store.read(Self.fileName) else { return [] }
        do {
            return try PropertyListDecoder().decode([HistoryEntry].self, from: data)
        } catch {
            try store.setAside(Self.fileName)
            throw error
        }
    }

    func save(_ entries: [HistoryEntry]) throws {
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        try store.write(encoder.encode(entries), to: Self.fileName)
    }
}
