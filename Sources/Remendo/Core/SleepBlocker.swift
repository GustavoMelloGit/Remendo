import Foundation
import IOKit
import IOKit.pwr_mgt

/// Impede o sleep do Mac, por inatividade e por tampa fechada.
protocol SleepBlocking: AnyObject {
    /// Se falhar, nada fica bloqueado.
    func block() throws

    /// Reafirma o bloqueio. O macOS religa sozinho o sleep da tampa em alguns eventos,
    /// como a troca de monitor, então quem bloqueia precisa chamar isto de tempos em tempos.
    func renew() throws

    func unblock() throws

    /// Desfaz o bloqueio de uma execução que morreu sem desbloquear. Diz se havia um.
    func recover() throws -> Bool
}

enum SleepBlockerError: Error, Equatable {
    case system(code: Int32)
    case alreadyBlocking
    case notBlocking
}

/// O sleep da tampa é um ajuste do kernel, único pro Mac todo: não conta quem ligou, não dá pra ler
/// e não volta quando o processo morre. Por isso, antes de mexer nele, deixamos uma marca em disco.
final class SleepBlocker: SleepBlocking {
    private enum State {
        case unblocked
        case blocking(IOPMAssertionID)
    }

    private static let markKey = "sleepBlocker.bootSession"

    private let defaults: UserDefaults
    private let bootSession: String
    private let setLidSleepDisabled: (Bool) throws -> Void
    private var state = State.unblocked

    init(
        defaults: UserDefaults = .standard,
        bootSession: String = SleepBlocker.currentBootSession(),
        setLidSleepDisabled: @escaping (Bool) throws -> Void = SleepBlocker.setSystemLidSleepDisabled
    ) {
        self.defaults = defaults
        self.bootSession = bootSession
        self.setLidSleepDisabled = setLidSleepDisabled
    }

    func block() throws {
        guard case .unblocked = state else { throw SleepBlockerError.alreadyBlocking }

        var assertion = IOPMAssertionID(0)
        let result = IOPMAssertionCreateWithName(
            kIOPMAssertPreventUserIdleSystemSleep as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn),
            "Remendo" as CFString, &assertion
        )
        guard result == kIOReturnSuccess else { throw SleepBlockerError.system(code: result) }

        // Pode haver a marca de um desbloqueio que falhou. Essa não é nossa pra apagar.
        let previousMark = defaults.string(forKey: Self.markKey)
        mark(bootSession)
        do {
            try setLidSleepDisabled(true)
        } catch {
            IOPMAssertionRelease(assertion)
            mark(previousMark)
            throw error
        }
        state = .blocking(assertion)
    }

    func renew() throws {
        guard case .blocking = state else { throw SleepBlockerError.notBlocking }
        try setLidSleepDisabled(true)
    }

    func unblock() throws {
        guard case let .blocking(assertion) = state else { throw SleepBlockerError.notBlocking }
        IOPMAssertionRelease(assertion)
        state = .unblocked
        // Se falhar, a marca fica e a próxima abertura do app tenta de novo.
        try setLidSleepDisabled(false)
        mark(nil)
    }

    func recover() throws -> Bool {
        guard case .unblocked = state else { throw SleepBlockerError.alreadyBlocking }
        guard let marked = defaults.string(forKey: Self.markKey) else { return false }
        // Reiniciar o Mac já desfaz o ajuste. Se ele estiver ligado agora, foi outro app.
        if marked == bootSession {
            try setLidSleepDisabled(false)
        }
        mark(nil)
        return true
    }

    private func mark(_ value: String?) {
        defaults.set(value, forKey: Self.markKey)
        // A marca precisa sobreviver a um crash logo em seguida.
        defaults.synchronize()
    }

    // MARK: - Sistema

    static func currentBootSession() -> String {
        var size = 0
        sysctlbyname("kern.bootsessionuuid", nil, &size, nil, 0)
        guard size > 0 else { return "" }
        var buffer = [CChar](repeating: 0, count: size)
        sysctlbyname("kern.bootsessionuuid", &buffer, &size, nil, 0)
        return String(cString: buffer)
    }

    /// Seletor `kPMSetClamshellSleepState` do IOPMrootDomain (IOPMLibDefs.h): uma entrada, 1 desliga
    /// o sleep da tampa e 0 religa. Não exige root.
    static func setSystemLidSleepDisabled(_ disabled: Bool) throws {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard service != IO_OBJECT_NULL else { throw SleepBlockerError.system(code: kIOReturnNotFound) }
        defer { IOObjectRelease(service) }

        var connection = io_connect_t(IO_OBJECT_NULL)
        let opened = IOServiceOpen(service, mach_task_self_, 0, &connection)
        guard opened == kIOReturnSuccess else { throw SleepBlockerError.system(code: opened) }
        defer { IOServiceClose(connection) }

        var input: UInt64 = disabled ? 1 : 0
        let result = IOConnectCallScalarMethod(connection, UInt32(kPMSetClamshellSleepState), &input, 1, nil, nil)
        guard result == kIOReturnSuccess else { throw SleepBlockerError.system(code: result) }
    }
}
