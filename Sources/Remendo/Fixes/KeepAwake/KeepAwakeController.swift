import Foundation

/// Conduz a sessão: bloqueia o sleep ao começar, vigia as condições e desbloqueia ao encerrar.
/// Só na thread principal.
final class KeepAwakeController: ObservableObject {
    /// De quanto em quanto tempo o bloqueio é reafirmado e as condições são conferidas.
    private static let interval: TimeInterval = 5

    @Published private(set) var state: AwakeState {
        didSet { updateTimer() }
    }

    private let blocker: SleepBlocking
    private let conditions: () -> AwakeConditions
    private let batteryLimit: () -> Int
    private let saveEnding: (AwakeEnding) -> Void
    private var timer: Timer?

    init(
        blocker: SleepBlocking,
        lastEnding: AwakeEnding?,
        conditions: @escaping () -> AwakeConditions,
        batteryLimit: @escaping () -> Int,
        saveEnding: @escaping (AwakeEnding) -> Void
    ) {
        self.blocker = blocker
        self.conditions = conditions
        self.batteryLimit = batteryLimit
        self.saveEnding = saveEnding

        var restoreFailure: Int32?
        var crashed = false
        do {
            crashed = try blocker.recover()
        } catch {
            crashed = true
            restoreFailure = Self.code(of: error)
        }
        if crashed {
            let ending = AwakeEnding(reason: .crashed, date: conditions().now, restoreFailure: restoreFailure)
            saveEnding(ending)
            state = .ended(ending)
        } else {
            state = lastEnding.map(AwakeState.ended) ?? .idle
        }
    }

    deinit {
        timer?.invalidate()
    }

    /// Só lança se já houver sessão. Recusa do sistema ou das condições vira o estado `refused`.
    func start(_ duration: AwakeDuration) throws {
        let current = conditions()
        let started = try state.after(.start(AwakeSession(endsAt: duration.end(from: current.now))))

        if let refusal = KeepAwakeRule.refusal(current, batteryLimit: batteryLimit()) {
            state = try state.after(.refuse(refusal))
            return
        }
        do {
            try blocker.block()
        } catch {
            state = try state.after(.refuse(.system(code: Self.code(of: error))))
            return
        }
        state = started
    }

    /// Troca a duração a partir de agora, sem desbloquear o sleep. Lança se não houver sessão.
    func replace(with duration: AwakeDuration) throws {
        state = try state.after(.replace(AwakeSession(endsAt: duration.end(from: conditions().now))))
    }

    /// Lança se não houver sessão, sem tocar no sleep.
    func end(_ reason: AwakeEndReason) throws {
        var ending = AwakeEnding(reason: reason, date: conditions().now)
        _ = try state.after(.end(ending))
        do {
            try blocker.unblock()
        } catch {
            ending.restoreFailure = Self.code(of: error)
        }
        state = try state.after(.end(ending))
        saveEnding(ending)
    }

    /// Encerra a sessão se chegou a hora ou se as condições pedem. Senão, reafirma o bloqueio.
    func check() throws {
        guard case let .active(session) = state else { return }
        if let reason = KeepAwakeRule.endReason(for: session, conditions(), batteryLimit: batteryLimit()) {
            try end(reason)
            return
        }
        do {
            try blocker.renew()
        } catch {
            try end(.blockLost(code: Self.code(of: error)))
        }
    }

    private func updateTimer() {
        timer?.invalidate()
        timer = nil
        guard case .active = state else { return }
        let timer = Timer(timeInterval: Self.interval, repeats: true) { [weak self] _ in
            do {
                try self?.check()
            } catch {
                NSLog("Remendo: %@", String(describing: error))
            }
        }
        // `common` continua disparando com o menu aberto.
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private static func code(of error: Error) -> Int32 {
        if case let SleepBlockerError.system(code) = error { return code }
        return Int32(truncatingIfNeeded: (error as NSError).code)
    }
}
