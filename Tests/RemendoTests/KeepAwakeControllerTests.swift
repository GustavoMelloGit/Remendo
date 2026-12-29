import Foundation
import Testing
@testable import Remendo

private final class FakeBlocker: SleepBlocking {
    var isBlocked = false
    var renewals = 0
    var unblocks = 0
    var blockError: SleepBlockerError?
    var renewError: SleepBlockerError?
    var unblockError: SleepBlockerError?
    var leftover = false

    func block() throws {
        if let blockError { throw blockError }
        isBlocked = true
    }

    func renew() throws {
        if let renewError { throw renewError }
        renewals += 1
    }

    func unblock() throws {
        unblocks += 1
        if let unblockError { throw unblockError }
        isBlocked = false
    }

    func recover() throws -> Bool { leftover }
}

@MainActor
struct KeepAwakeControllerTests {
    private final class Mac {
        var now = Date(timeIntervalSince1970: 1_000_000)
        var power = PowerSource.charger
        var thermal = ProcessInfo.ThermalState.nominal
        var saved: AwakeEnding?
    }

    private let blocker = FakeBlocker()
    private let mac = Mac()

    private func makeController() -> KeepAwakeController {
        let mac = mac
        return KeepAwakeController(
            blocker: blocker, lastEnding: mac.saved,
            conditions: { AwakeConditions(now: mac.now, power: mac.power, thermal: mac.thermal) },
            batteryLimit: { 20 }, saveEnding: { mac.saved = $0 }
        )
    }

    @Test("quando o tempo acaba, o sleep volta e o motivo fica salvo")
    func endsOnTime() throws {
        let controller = makeController()
        try controller.start(.oneHour)
        mac.now += 3599
        try controller.check()
        #expect(blocker.isBlocked)
        #expect(blocker.renewals == 1)

        mac.now += 1
        try controller.check()
        let ending = AwakeEnding(reason: .timeUp, date: mac.now)
        #expect(controller.state == .ended(ending))
        #expect(mac.saved == ending)
        #expect(!blocker.isBlocked)
    }

    @Test("recusa do sistema não vira sessão ativa")
    func systemRefusal() throws {
        blocker.blockError = .system(code: 7)
        let controller = makeController()
        try controller.start(.oneHour)
        #expect(controller.state == .refused(.system(code: 7)))
    }

    @Test("com a bateria no limite nem chega a bloquear")
    func lowBatteryRefusal() throws {
        mac.power = .battery(percent: 15)
        let controller = makeController()
        try controller.start(.oneHour)
        #expect(controller.state == .refused(.batteryLow(percent: 15)))
        #expect(!blocker.isBlocked)
    }

    @Test("começar de novo é erro e não mexe na sessão que está ativa")
    func rejectsSecondStart() throws {
        let controller = makeController()
        try controller.start(.oneHour)
        let active = controller.state
        #expect(throws: AwakeState.InvalidTransition.self) { try controller.start(.eightHours) }
        #expect(controller.state == active)
        #expect(blocker.isBlocked)
    }

    @Test("trocar a duração conta do momento da troca e nunca libera o sleep")
    func replaces() throws {
        let controller = makeController()
        try controller.start(.oneHour)
        mac.now += 1800
        try controller.replace(with: .fourHours)
        #expect(controller.state == .active(AwakeSession(endsAt: Date(timeIntervalSince1970: 1_016_200))))
        #expect(blocker.isBlocked)
        #expect(blocker.unblocks == 0)
        #expect(mac.saved == nil)
    }

    @Test("sem sessão, trocar é erro e não bloqueia o sleep")
    func rejectsReplaceWhenStopped() {
        let controller = makeController()
        #expect(throws: AwakeState.InvalidTransition.self) { try controller.replace(with: .oneHour) }
        #expect(!blocker.isBlocked)
    }

    @Test("se o bloqueio cai, a sessão encerra em vez de fingir que continua")
    func lostBlock() throws {
        let controller = makeController()
        try controller.start(.untilStopped)
        blocker.renewError = .system(code: 9)
        try controller.check()
        #expect(mac.saved?.reason == .blockLost(code: 9))
        #expect(!blocker.isBlocked)
    }

    @Test("falha ao religar o sleep aparece no encerramento")
    func restoreFailure() throws {
        let controller = makeController()
        try controller.start(.oneHour)
        blocker.unblockError = .system(code: 5)
        try controller.end(.stopped)
        #expect(mac.saved?.restoreFailure == 5)
    }

    @Test("depois de um crash abre parado, com o motivo")
    func crash() {
        blocker.leftover = true
        #expect(makeController().state == .ended(AwakeEnding(reason: .crashed, date: mac.now)))
    }
}
