import Foundation

/// Conduz a limpeza: bloqueia o teclado ao começar e devolve quando o usuário pede ou o tempo acaba.
/// Só na thread principal.
final class CleaningController: ObservableObject {
    @Published private(set) var state = CleaningState.idle {
        didSet { updateTimer() }
    }

    /// Chamado quando o bloqueio cai e a limpeza acaba antes da hora, já com ela encerrada.
    var onInterruption: (Error) -> Void = { _ in }

    private let blocker: KeyboardBlocking
    private let now: () -> Date
    private let limit: () -> TimeInterval
    private var timer: Timer?

    init(blocker: KeyboardBlocking, now: @escaping () -> Date, limit: @escaping () -> TimeInterval) {
        self.blocker = blocker
        self.now = now
        self.limit = limit
    }

    deinit {
        timer?.invalidate()
    }

    /// Lança se já houver limpeza ou se o teclado não puder ser bloqueado.
    func start() throws {
        let started = try state.after(.start(endsAt: now().addingTimeInterval(limit())))
        try blocker.block()
        state = started
    }

    /// Lança se não houver limpeza.
    func end() throws {
        let ended = try state.after(.end)
        try blocker.unblock()
        state = ended
    }

    /// Encerra se o tempo acabou ou se o teclado deixou de estar bloqueado.
    func check() throws {
        guard case let .active(endsAt) = state else { return }
        guard now() < endsAt else {
            try end()
            return
        }
        do {
            try blocker.renew()
        } catch {
            try end()
            onInterruption(error)
        }
    }

    private func updateTimer() {
        timer?.invalidate()
        timer = nil
        guard case .active = state else { return }
        let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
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
}
