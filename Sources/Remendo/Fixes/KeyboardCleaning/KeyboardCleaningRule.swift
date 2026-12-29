import Foundation

/// O ciclo de vida da limpeza. Não há estado terminal: depois de uma dá pra começar outra.
enum CleaningState: Equatable {
    case idle
    case active(endsAt: Date)

    enum Event: Equatable {
        case start(endsAt: Date)
        case end
    }

    struct InvalidTransition: Error, Equatable {
        let state: CleaningState
        let event: Event
    }

    /// O único lugar que decide se uma transição vale.
    func after(_ event: Event) throws -> CleaningState {
        switch (self, event) {
        case let (.idle, .start(endsAt)):
            return .active(endsAt: endsAt)
        case (.active, .end):
            return .idle
        case (.active, .start), (.idle, .end):
            throw InvalidTransition(state: self, event: event)
        }
    }
}
