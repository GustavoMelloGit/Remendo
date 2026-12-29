import AppKit
import Combine
import SwiftUI

/// Janelinha que fica na frente de tudo durante a limpeza, com o tempo que falta e o botão de desbloquear.
/// Aparece e some junto com o estado da limpeza.
final class CleaningPanel: NSPanel {
    private let onUnlock: () -> Void
    private var subscription: AnyCancellable?

    init(onUnlock: @escaping () -> Void) {
        self.onUnlock = onUnlock
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isOpaque = false
        backgroundColor = .clear
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isMovableByWindowBackground = true
    }

    func follow(_ controller: CleaningController) {
        subscription = controller.$state.removeDuplicates().sink { [weak self] state in
            switch state {
            case let .active(endsAt): self?.show(endsAt: endsAt)
            case .idle: self?.orderOut(nil)
            }
        }
    }

    /// No meio da tela onde está o ponteiro.
    private func show(endsAt: Date) {
        contentView = FirstClickHostingView(rootView: CleaningPanelView(endsAt: endsAt, onUnlock: onUnlock))
        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        guard let area = screen?.visibleFrame else { return }
        let size = CleaningPanelView.size
        setFrame(NSRect(x: area.midX - size.width / 2, y: area.midY - size.height / 2,
                        width: size.width, height: size.height), display: true)
        orderFrontRegardless()
    }
}

/// A janela nunca é a ativa, e sem isto o primeiro clique no botão se perderia.
private final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

struct CleaningPanelView: View {
    static let size = CGSize(width: 280, height: 190)

    let endsAt: Date
    let onUnlock: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "keyboard").font(.system(size: 30))
            Text("Keyboard locked").font(.headline)
            Text(timerInterval: Date()...max(Date(), endsAt), countsDown: true)
                .font(.system(size: 28, weight: .medium).monospacedDigit())
            Button("Unlock", action: onUnlock)
                .controlSize(.large)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .glass(cornerRadius: 16)
    }
}
