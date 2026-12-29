import Foundation
import Testing
@testable import Remendo

/// Não toca no disco, e os testes em paralelo não se atrapalham.
private final class MemoryDefaults: UserDefaults {
    private var values: [String: Any] = [:]

    override func string(forKey key: String) -> String? { values[key] as? String }
    override func set(_ value: Any?, forKey key: String) { values[key] = value }
    override func synchronize() -> Bool { true }
}

/// O ajuste da tampa é simulado: os testes não mexem no sleep do Mac.
struct SleepBlockerTests {
    private final class Lid {
        var writes: [Bool] = []
        var fails = false
    }

    private let lid = Lid()
    private let defaults = MemoryDefaults()

    private func launch(boot: String = "A") -> SleepBlocker {
        let lid = lid
        return SleepBlocker(defaults: defaults, bootSession: boot) { disabled in
            if lid.fails { throw SleepBlockerError.system(code: 3) }
            lid.writes.append(disabled)
        }
    }

    @Test("sem marca do Remendo, abrir o app não mexe no ajuste de ninguém")
    func leavesOthersAlone() throws {
        #expect(try !launch().recover())
        #expect(lid.writes.isEmpty)
    }

    @Test("abrir depois de um crash religa o sleep da tampa, uma vez só")
    func recoversAfterCrash() throws {
        let crashed = launch()
        try crashed.block()
        #expect(try launch().recover())
        #expect(lid.writes == [true, false])
        #expect(try !launch().recover())
        try crashed.unblock()
    }

    @Test("se o Mac reiniciou depois do crash, o ajuste já voltou sozinho")
    func ignoresMarkFromOldBoot() throws {
        let crashed = launch()
        try crashed.block()
        #expect(try launch(boot: "B").recover())
        #expect(lid.writes == [true])
        try crashed.unblock()
    }

    @Test("bloqueio recusado não deixa marca")
    func refusedBlockLeavesNothing() throws {
        lid.fails = true
        #expect(throws: SleepBlockerError.system(code: 3)) { try launch().block() }
        lid.fails = false
        #expect(try !launch().recover())
    }

    @Test("desbloqueio que falhou é refeito na próxima abertura")
    func retriesFailedUnblock() throws {
        let blocker = launch()
        try blocker.block()
        lid.fails = true
        #expect(throws: SleepBlockerError.self) { try blocker.unblock() }
        lid.fails = false
        #expect(try launch().recover())
        #expect(lid.writes == [true, false])
    }

    @Test("bloquear duas vezes ou desbloquear sem bloqueio é erro")
    func rejectsInvalidCalls() throws {
        let blocker = launch()
        #expect(throws: SleepBlockerError.notBlocking) { try blocker.unblock() }
        #expect(throws: SleepBlockerError.notBlocking) { try blocker.renew() }
        try blocker.block()
        #expect(throws: SleepBlockerError.alreadyBlocking) { try blocker.block() }
        try blocker.unblock()
    }
}
