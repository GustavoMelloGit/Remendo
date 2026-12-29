import Foundation
import Testing
@testable import Remendo

private let now = Date(timeIntervalSince1970: 1_000_000)
private let session = AwakeSession(endsAt: now.addingTimeInterval(60))
private let ending = AwakeEnding(reason: .stopped, date: now)

struct AwakeStateTests {
    private static let stopped: [AwakeState] = [.idle, .ended(ending), .refused(.overheated)]

    @Test("de todo estado parado dá pra começar ou ser recusado", arguments: stopped)
    func startsFromStopped(state: AwakeState) throws {
        #expect(try state.after(.start(session)) == .active(session))
        #expect(try state.after(.refuse(.system(code: 1))) == .refused(.system(code: 1)))
    }

    @Test("sessão ativa encerra")
    func ends() throws {
        #expect(try AwakeState.active(session).after(.end(ending)) == .ended(ending))
    }

    @Test("sessão ativa troca de duração")
    func replaces() throws {
        let longer = AwakeSession(endsAt: now.addingTimeInterval(3600))
        #expect(try AwakeState.active(session).after(.replace(longer)) == .active(longer))
    }

    @Test("sem sessão não há o que trocar", arguments: stopped)
    func rejectsReplaceWhenStopped(state: AwakeState) {
        #expect(throws: AwakeState.InvalidTransition(state: state, event: .replace(session))) {
            try state.after(.replace(session))
        }
    }

    @Test("sem sessão não há o que encerrar", arguments: stopped)
    func rejectsEndWhenStopped(state: AwakeState) {
        #expect(throws: AwakeState.InvalidTransition(state: state, event: .end(ending))) {
            try state.after(.end(ending))
        }
    }

    @Test("sessão ativa não começa outra nem é recusada", arguments: [
        AwakeState.Event.start(session), .refuse(.overheated),
    ])
    func rejectsWhenActive(event: AwakeState.Event) {
        #expect(throws: AwakeState.InvalidTransition.self) {
            try AwakeState.active(session).after(event)
        }
    }
}

struct KeepAwakeRuleTests {
    private func reason(
        after seconds: TimeInterval = 0, power: PowerSource = .charger,
        thermal: ProcessInfo.ThermalState = .nominal, session: AwakeSession = session
    ) -> AwakeEndReason? {
        let conditions = AwakeConditions(now: now.addingTimeInterval(seconds), power: power, thermal: thermal)
        return KeepAwakeRule.endReason(for: session, conditions, batteryLimit: 20)
    }

    @Test("encerra na hora marcada, não antes")
    func time() {
        #expect(reason(after: 59) == nil)
        #expect(reason(after: 60) == .timeUp)
    }

    @Test("até eu desligar não tem hora pra acabar")
    func untilStopped() {
        let endless = AwakeSession(endsAt: AwakeDuration.untilStopped.end(from: now))
        #expect(reason(after: 30 * 24 * 3600, session: endless) == nil)
    }

    @Test("encerra ao chegar no limite da bateria")
    func battery() {
        #expect(reason(power: .battery(percent: 21)) == nil)
        #expect(reason(power: .battery(percent: 20)) == .batteryLow(percent: 20))
    }

    @Test("só a temperatura crítica encerra")
    func thermal() {
        #expect(reason(thermal: .serious) == nil)
        #expect(reason(thermal: .critical) == .overheated)
    }
}
