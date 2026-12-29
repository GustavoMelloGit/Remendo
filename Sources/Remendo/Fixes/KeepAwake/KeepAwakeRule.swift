import Foundation

enum AwakeDuration: CaseIterable {
    case oneHour, fourHours, eightHours, untilStopped

    /// `nil` é "até eu desligar".
    func end(from start: Date) -> Date? {
        switch self {
        case .oneHour: start.addingTimeInterval(3600)
        case .fourHours: start.addingTimeInterval(4 * 3600)
        case .eightHours: start.addingTimeInterval(8 * 3600)
        case .untilStopped: nil
        }
    }
}

struct AwakeSession: Equatable {
    /// `nil` é "até eu desligar".
    let endsAt: Date?
}

enum AwakeEndReason: Codable, Equatable {
    case stopped
    case timeUp
    case batteryLow(percent: Int)
    case overheated
    /// Alguém pôs o Mac pra dormir no meio da sessão: o usuário, ou outro app.
    case macSlept
    /// O macOS parou de aceitar o bloqueio.
    case blockLost(code: Int32)
    case quit
    /// O app morreu sem encerrar a sessão. Só se descobre na abertura seguinte.
    case crashed
}

struct AwakeEnding: Codable, Equatable {
    let reason: AwakeEndReason
    /// Quando se soube do fim. No `crashed`, é a hora da abertura seguinte.
    let date: Date
    /// Código do erro, se o sleep da tampa não pôde ser religado.
    var restoreFailure: Int32?
}

enum AwakeRefusal: Equatable {
    case system(code: Int32)
    case batteryLow(percent: Int)
    case overheated
}

/// O ciclo de vida da sessão. Não há estado terminal: de todo estado parado dá pra começar outra.
enum AwakeState: Equatable {
    /// Nunca houve sessão.
    case idle
    case active(AwakeSession)
    case ended(AwakeEnding)
    /// A última tentativa de começar não deu certo.
    case refused(AwakeRefusal)

    enum Event: Equatable {
        case start(AwakeSession)
        /// Outra duração pra sessão em andamento.
        case replace(AwakeSession)
        case refuse(AwakeRefusal)
        case end(AwakeEnding)
    }

    struct InvalidTransition: Error, Equatable {
        let state: AwakeState
        let event: Event
    }

    /// O único lugar que decide se uma transição vale.
    func after(_ event: Event) throws -> AwakeState {
        switch (self, event) {
        case let (.idle, .start(session)), let (.ended, .start(session)), let (.refused, .start(session)):
            return .active(session)
        case let (.active, .replace(session)):
            return .active(session)
        case let (.idle, .refuse(refusal)), let (.ended, .refuse(refusal)), let (.refused, .refuse(refusal)):
            return .refused(refusal)
        case let (.active, .end(ending)):
            return .ended(ending)
        case (.active, .start), (.active, .refuse),
             (.idle, .replace), (.ended, .replace), (.refused, .replace),
             (.idle, .end), (.ended, .end), (.refused, .end):
            throw InvalidTransition(state: self, event: event)
        }
    }
}

/// O que se mede do Mac pra decidir se a sessão continua.
struct AwakeConditions {
    let now: Date
    let power: PowerSource
    let thermal: ProcessInfo.ThermalState
}

enum KeepAwakeRule {
    static let defaultBatteryLimit = 20
    static let batteryLimits = 5...50

    /// Por que não dá pra começar agora, ou `nil` se dá.
    static func refusal(_ conditions: AwakeConditions, batteryLimit: Int) -> AwakeRefusal? {
        if conditions.thermal == .critical { return .overheated }
        return lowBattery(conditions.power, limit: batteryLimit).map { .batteryLow(percent: $0) }
    }

    /// Por que a sessão deve acabar agora, ou `nil` se continua.
    static func endReason(
        for session: AwakeSession, _ conditions: AwakeConditions, batteryLimit: Int
    ) -> AwakeEndReason? {
        if conditions.thermal == .critical { return .overheated }
        if let percent = lowBattery(conditions.power, limit: batteryLimit) { return .batteryLow(percent: percent) }
        if let endsAt = session.endsAt, conditions.now >= endsAt { return .timeUp }
        return nil
    }

    /// A carga, se ela já chegou no limite sem carregador.
    private static func lowBattery(_ power: PowerSource, limit: Int) -> Int? {
        guard case let .battery(percent) = power, percent <= limit else { return nil }
        return percent
    }
}
