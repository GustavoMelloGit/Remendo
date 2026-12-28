import AppKit
import Carbon.HIToolbox

/// A área de transferência do sistema: avisa quando muda, escreve e cola no app da frente.
final class Clipboard {
    private let pasteboard: NSPasteboard
    private var timer: Timer?
    private var lastChange = 0

    init(pasteboard: NSPasteboard = .general) {
        self.pasteboard = pasteboard
    }

    /// Chama `onChange` com os tipos do conteúdo a cada cópia feita daqui pra frente, menos as do próprio `write`.
    /// O macOS não avisa quando a área de transferência muda, então o jeito é olhar o contador.
    func watch(_ onChange: @escaping (_ types: [String]) -> Void) {
        stopWatching()
        lastChange = pasteboard.changeCount
        let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.check(onChange)
        }
        timer.tolerance = 0.1
        // `.common` pra continuar olhando com um menu aberto.
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    /// Quem copia primeiro limpa e só depois grava, sem mexer no contador de novo.
    /// Vazio pode ser o meio disso, então a mudança só conta como vista quando tem conteúdo.
    func check(_ onChange: (_ types: [String]) -> Void) {
        let types = types
        guard pasteboard.changeCount != lastChange, !types.isEmpty else { return }
        lastChange = pasteboard.changeCount
        onChange(types)
    }

    func stopWatching() {
        timer?.invalidate()
        timer = nil
    }

    var types: [String] {
        (pasteboard.types ?? []).map(\.rawValue)
    }

    var text: String? {
        pasteboard.string(forType: .string)
    }

    func data(_ type: String) -> Data? {
        pasteboard.data(forType: NSPasteboard.PasteboardType(type))
    }

    /// Troca o conteúdo. São versões da mesma coisa, da mais completa pra mais simples.
    func write(_ representations: [(type: String, data: Data)]) {
        pasteboard.clearContents()
        for (type, data) in representations {
            pasteboard.setData(data, forType: NSPasteboard.PasteboardType(type))
        }
        lastChange = pasteboard.changeCount
    }

    /// Aperta ⌘V no app da frente. Precisa da permissão de Acessibilidade.
    func paste() {
        let source = CGEventSource(stateID: .combinedSessionState)
        for keyDown in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: keyDown)
            event?.flags = .maskCommand
            event?.post(tap: .cghidEventTap)
        }
    }
}
