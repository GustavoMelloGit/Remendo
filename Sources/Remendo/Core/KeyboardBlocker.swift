import AppKit
import Carbon.HIToolbox

/// Impede que as teclas cheguem a qualquer app.
protocol KeyboardBlocking: AnyObject {
    /// Se falhar, nada fica bloqueado.
    func block() throws

    /// Confere o bloqueio e o reafirma se o macOS o desligou. Lança se ele não vale mais.
    func renew() throws

    /// Lança se não houver bloqueio.
    func unblock() throws
}

enum KeyboardBlockerError: Error, Equatable {
    /// Falta a permissão de Acessibilidade.
    case notAllowed
    /// Um app protege o que é digitado (campo de senha, por exemplo) e aí as teclas passam por fora do bloqueio.
    case secureInput
    case refused
    case alreadyBlocking
    case notBlocking
}

/// Um event tap engole as teclas antes dos apps. O macOS o remove se o processo morrer.
/// O botão de energia e o Touch ID não passam por aqui.
final class KeyboardBlocker: KeyboardBlocking {
    private enum State {
        case unblocked
        case blocking(CFMachPort, CFRunLoopSource)
    }

    /// Brilho, volume e mídia chegam como `systemDefined` deste subtipo. Outros subtipos são do mouse.
    private static let mediaKeySubtype: Int16 = 8

    private var state = State.unblocked

    deinit {
        if case let .blocking(tap, source) = state { Self.release(tap, source) }
    }

    func block() throws {
        guard case .unblocked = state else { throw KeyboardBlockerError.alreadyBlocking }
        try Self.checkAvailability()

        let types = [CGEventType.keyDown.rawValue, CGEventType.keyUp.rawValue, CGEventType.flagsChanged.rawValue,
                     UInt32(NSEvent.EventType.systemDefined.rawValue)]
        let tap = CGEvent.tapCreate(
            tap: .cghidEventTap, place: .headInsertEventTap, options: .defaultTap,
            eventsOfInterest: types.reduce(0) { $0 | (1 << CGEventMask($1)) },
            callback: { _, type, event, _ in
                KeyboardBlocker.swallows(type, event) ? nil : Unmanaged.passUnretained(event)
            },
            userInfo: nil
        )
        guard let tap, let source = CFMachPortCreateRunLoopSource(nil, tap, 0) else {
            throw KeyboardBlockerError.refused
        }
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        state = .blocking(tap, source)
    }

    func renew() throws {
        guard case let .blocking(tap, _) = state else { throw KeyboardBlockerError.notBlocking }
        try Self.checkAvailability()
        // O macOS desliga o tap que demora a responder.
        if !CGEvent.tapIsEnabled(tap: tap) {
            CGEvent.tapEnable(tap: tap, enable: true)
        }
    }

    func unblock() throws {
        guard case let .blocking(tap, source) = state else { throw KeyboardBlockerError.notBlocking }
        Self.release(tap, source)
        state = .unblocked
    }

    private static func release(_ tap: CFMachPort, _ source: CFRunLoopSource) {
        CGEvent.tapEnable(tap: tap, enable: false)
        CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        CFMachPortInvalidate(tap)
    }

    private static func checkAvailability() throws {
        guard Accessibility.isTrusted else { throw KeyboardBlockerError.notAllowed }
        guard !IsSecureEventInputEnabled() else { throw KeyboardBlockerError.secureInput }
    }

    private static func swallows(_ type: CGEventType, _ event: CGEvent) -> Bool {
        switch type {
        case .keyDown, .keyUp, .flagsChanged:
            return true
        default:
            guard type.rawValue == UInt32(NSEvent.EventType.systemDefined.rawValue) else { return false }
            return NSEvent(cgEvent: event)?.subtype.rawValue == mediaKeySubtype
        }
    }
}
