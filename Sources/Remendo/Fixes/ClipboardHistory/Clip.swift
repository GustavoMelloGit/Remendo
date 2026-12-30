import Foundation
import ImageIO

/// Uma cópia guardada no histórico.
enum Clip: Codable {
    /// `formats` são as versões formatadas do mesmo texto (tipo → dados).
    case text(String, formats: [String: Data])
    case image(ClipImage)

    static let plainTextType = "public.utf8-plain-text"
    /// Do mais completo pro mais simples: é nessa ordem que o app de destino escolhe.
    private static let richTypes = ["public.rtf", "public.html"]
    /// PNG primeiro: o TIFF da área de transferência costuma vir sem compressão.
    private static let imageTypes = ["public.png", "public.tiff"]

    /// Texto ganha de imagem: planilhas e editores copiam junto uma foto do trecho.
    static func read(text: String?, data: (_ type: String) -> Data?) -> Clip? {
        if let text, !text.allSatisfy(\.isWhitespace) {
            let formats = richTypes.compactMap { type in data(type).map { (type, $0) } }
            return .text(text, formats: Dictionary(uniqueKeysWithValues: formats))
        }
        for type in imageTypes {
            if let data = data(type), let image = ClipImage(type: type, data: data) { return .image(image) }
        }
        return nil
    }

    /// O que vai pra área de transferência na hora de colar.
    var representations: [(type: String, data: Data)] {
        switch self {
        case let .text(text, formats):
            Self.richTypes.compactMap { type in formats[type].map { (type, $0) } } + [(Self.plainTextType, Data(text.utf8))]
        case let .image(image):
            [(image.type, image.data)]
        }
    }

    var byteCount: Int {
        representations.reduce(0) { $0 + $1.data.count }
    }

    /// O mesmo texto com outra formatação ainda é a mesma cópia.
    func isSameContent(as other: Clip) -> Bool {
        switch (self, other) {
        case let (.text(a, _), .text(b, _)): a == b
        case let (.image(a), .image(b)): a.data == b.data
        default: false
        }
    }
}

struct ClipImage {
    let type: String
    let data: Data
    let width: Int
    let height: Int
    /// Gerada na cópia, pra abrir o painel não ter que decodificar 20 imagens.
    let thumbnail: CGImage

    init?(type: String, data: Data) {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int,
              let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                  kCGImageSourceCreateThumbnailFromImageAlways: true,
                  kCGImageSourceThumbnailMaxPixelSize: 720,
              ] as CFDictionary)
        else { return nil }
        self.type = type
        self.data = data
        self.width = width
        self.height = height
        self.thumbnail = thumbnail
    }
}

/// Só os dados originais são salvos. O resto sai deles de novo.
extension ClipImage: Codable {
    private enum CodingKeys: CodingKey {
        case type, data
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let data = try container.decode(Data.self, forKey: .data)
        guard let image = ClipImage(type: try container.decode(String.self, forKey: .type), data: data) else {
            throw DecodingError.dataCorruptedError(forKey: .data, in: container, debugDescription: "imagem ilegível")
        }
        self = image
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(type, forKey: .type)
        try container.encode(data, forKey: .data)
    }
}
