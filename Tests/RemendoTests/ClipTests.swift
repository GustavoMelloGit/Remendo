import AppKit
import Testing
@testable import Remendo

struct ClipTests {
    private func png(width: Int, height: Int) throws -> Data {
        let bitmap = try #require(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        return try #require(bitmap.representation(using: .png, properties: [:]))
    }

    @Test("texto formatado cola do mais completo pro mais simples")
    func richTextOrder() throws {
        let clip = try #require(Clip.read(text: "oi") { ["public.html": Data("h".utf8), "public.rtf": Data("r".utf8)][$0] })
        #expect(clip.representations.map(\.type) == ["public.rtf", "public.html", "public.utf8-plain-text"])
    }

    @Test("texto que vem com uma imagem junto continua texto")
    func textWinsOverImage() throws {
        let image = try png(width: 4, height: 4)
        let clip = Clip.read(text: "célula") { $0 == "public.png" ? image : nil }
        guard case .text("célula", _) = clip else {
            Issue.record("virou \(String(describing: clip))")
            return
        }
    }

    @Test("imagem guarda os dados originais e uma miniatura pequena")
    func image() throws {
        let data = try png(width: 1440, height: 720)
        guard case let .image(image) = Clip.read(text: nil, data: { $0 == "public.png" ? data : nil }) else {
            Issue.record("não leu a imagem")
            return
        }
        #expect(image.data == data)
        #expect(image.width == 1440 && image.height == 720)
        #expect(image.thumbnail.width == 720 && image.thumbnail.height == 360)
    }

    @Test("texto em branco e imagem corrompida não entram")
    func ignoresUnusable() {
        #expect((Clip.read(text: " \n\t") { _ in nil }) == nil)
        #expect((Clip.read(text: nil) { _ in Data("lixo".utf8) }) == nil)
    }

    @Test("mesmo texto com outra formatação é a mesma cópia")
    func sameContent() {
        let plain = Clip.text("a", formats: [:])
        #expect(plain.isSameContent(as: .text("a", formats: ["public.rtf": Data([1])])))
        #expect(!plain.isSameContent(as: .text("b", formats: [:])))
    }
}
