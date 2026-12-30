import AppKit
import Testing
@testable import Remendo

struct PinnedClipsTests {
    private let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    private var pinnedClips: PinnedClips { PinnedClips(store: FileStore(directory: directory)) }

    @Test("texto formatado e imagem voltam do disco inteiros e na ordem")
    func roundTrip() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        #expect(try pinnedClips.load().isEmpty)

        let bitmap = try #require(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: 4, pixelsHigh: 2, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        let png = try #require(bitmap.representation(using: .png, properties: [:]))
        let image = try #require(ClipImage(type: "public.png", data: png))
        let source = ClipSource(appName: "Notas", appURL: nil, windowTitle: "Lista")
        let saved = [HistoryEntry(clip: .text("a", formats: ["public.rtf": Data([1])]), source: source, date: Date()),
                     HistoryEntry(clip: .image(image), source: nil, date: Date())]
        try pinnedClips.save(saved)

        let loaded = try pinnedClips.load()
        #expect(loaded.map { $0.clip.representations.map(\.data) } == saved.map { $0.clip.representations.map(\.data) })
        #expect(loaded[0].source?.windowTitle == "Lista")
        #expect(loaded[0].date == saved[0].date)
    }

    @Test("arquivo ilegível dá erro uma vez e fica guardado de lado")
    func unreadableFileIsKept() throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("lixo".utf8).write(to: directory.appendingPathComponent("pinned-clips.plist"))
        #expect(throws: (any Error).self) { try pinnedClips.load() }
        #expect(try pinnedClips.load().isEmpty)
        let kept = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        #expect(try kept.map { try Data(contentsOf: $0) } == [Data("lixo".utf8)])
    }
}
