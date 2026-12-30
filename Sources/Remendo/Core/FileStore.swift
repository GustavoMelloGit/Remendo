import Foundation

/// Arquivos do Remendo em disco, que só o usuário do Mac consegue ler.
struct FileStore {
    let directory: URL

    static let applicationSupport = FileStore(
        directory: URL.applicationSupportDirectory.appendingPathComponent("Remendo", isDirectory: true))

    /// `nil` quando o arquivo ainda não existe.
    func read(_ name: String) throws -> Data? {
        do {
            return try Data(contentsOf: url(name))
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        }
    }

    func write(_ data: Data, to name: String) throws {
        let manager = FileManager.default
        try manager.createDirectory(at: directory, withIntermediateDirectories: true,
                                    attributes: [.posixPermissions: 0o700])
        try data.write(to: url(name), options: .atomic)
        try manager.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url(name).path)
    }

    /// Tira do caminho um arquivo ilegível, sem apagar, pra próxima gravação não passar por cima dele.
    func setAside(_ name: String) throws {
        try FileManager.default.moveItem(at: url(name), to: url("\(name).\(UUID().uuidString).invalid"))
    }

    private func url(_ name: String) -> URL {
        directory.appendingPathComponent(name)
    }
}
