import AppKit
import SwiftUI
import Testing
@testable import Remendo

@MainActor
struct HistoryPanelViewTests {
    @Test("com a primeira cópia selecionada a lista fica no topo, sem cortar a borda dela")
    func firstEntryIsFullyVisible() async throws {
        let entries = (1...30).map { HistoryEntry(clip: .text("cópia \($0)", formats: [:]), source: nil, date: Date()) }
        let model = HistoryPanelModel(entries: entries)
        let view = NSHostingView(rootView: HistoryPanelView(model: model, onRun: { _, _ in }))
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: HistoryPanelView.width, height: 640),
                              styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = view

        // Ao abrir, depois da animação.
        try await settle()
        let scroll = try #require(scrollView(in: view))
        #expect(scroll.contentView.bounds.minY == 0)

        // Ao voltar pra ela com a lista rolada.
        model.update { $0.select(entries[29].id) }
        try await settle()
        #expect(scroll.contentView.bounds.minY > 0)
        model.update { $0.select(entries[0].id) }
        try await settle()
        #expect(scroll.contentView.bounds.minY == 0)
    }

    private func settle() async throws {
        try await Task.sleep(for: .seconds(1))
    }

    private func scrollView(in view: NSView) -> NSScrollView? {
        (view as? NSScrollView) ?? view.subviews.lazy.compactMap { scrollView(in: $0) }.first
    }
}
