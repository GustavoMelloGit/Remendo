import Foundation
import Testing
@testable import Remendo

private final class FakeKeyboard: KeyboardBlocking {
    var isBlocked = false
    var blockError: KeyboardBlockerError?
    var renewError: KeyboardBlockerError?

    func block() throws {
        if let blockError { throw blockError }
        isBlocked = true
    }

    func renew() throws {
        if let renewError { throw renewError }
    }

    func unblock() { isBlocked = false }
}

@MainActor
struct CleaningControllerTests {
    private final class Clock {
        var now = Date(timeIntervalSince1970: 1_000_000)
    }

    private let keyboard = FakeKeyboard()
    private let clock = Clock()

    private func makeController() -> CleaningController {
        let clock = clock
        return CleaningController(blocker: keyboard, now: { clock.now }, limit: { 120 })
    }

    @Test("no limite de tempo o teclado volta sozinho, não antes")
    func endsOnTime() throws {
        let controller = makeController()
        try controller.start()
        clock.now += 119
        try controller.check()
        #expect(keyboard.isBlocked)

        clock.now += 1
        try controller.check()
        #expect(controller.state == .idle)
        #expect(!keyboard.isBlocked)
    }

    @Test("desbloquear antes do limite devolve o teclado")
    func endsEarly() throws {
        let controller = makeController()
        try controller.start()
        try controller.end()
        #expect(controller.state == .idle)
        #expect(!keyboard.isBlocked)
    }

    @Test("se o teclado não pode ser bloqueado, a limpeza não começa")
    func refusal() {
        keyboard.blockError = .notAllowed
        let controller = makeController()
        #expect(throws: KeyboardBlockerError.notAllowed) { try controller.start() }
        #expect(controller.state == .idle)
    }

    @Test("se o bloqueio cai no meio, a limpeza acaba e o motivo é avisado uma vez, já com o teclado de volta")
    func lostBlock() throws {
        let controller = makeController()
        var reported: [KeyboardBlockerError] = []
        controller.onInterruption = { error in
            #expect(controller.state == .idle)
            reported.append(error as! KeyboardBlockerError)
        }
        try controller.start()
        keyboard.renewError = .secureInput
        try controller.check()
        try controller.check()
        #expect(controller.state == .idle)
        #expect(!keyboard.isBlocked)
        #expect(reported == [.secureInput])
    }

    @Test("acabar pelo tempo ou pelo usuário não é interrupção")
    func plannedEndings() throws {
        let controller = makeController()
        controller.onInterruption = { Issue.record("avisou \($0)") }
        try controller.start()
        try controller.end()
        try controller.start()
        clock.now += 120
        try controller.check()
        #expect(controller.state == .idle)
    }

    @Test("começar de novo é erro e não estica o limite")
    func rejectsSecondStart() throws {
        let controller = makeController()
        try controller.start()
        let active = controller.state
        clock.now += 60
        #expect(throws: CleaningState.InvalidTransition.self) { try controller.start() }
        #expect(controller.state == active)
        #expect(keyboard.isBlocked)
    }

    @Test("sem limpeza não há o que encerrar")
    func rejectsEndWhenIdle() {
        #expect(throws: CleaningState.InvalidTransition.self) { try makeController().end() }
    }
}
