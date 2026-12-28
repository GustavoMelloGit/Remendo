import AppKit
import SwiftUI

/// Conteúdo do painel: busca em cima e as cópias em cartões, com as ações embaixo da selecionada.
struct HistoryPanelView: View {
    static let width: CGFloat = 420

    @ObservedObject var model: HistoryPanelModel
    let onRun: (ClipAction, HistoryEntry.ID) -> Void

    var body: some View {
        let entries = model.browser.visible
        VStack(spacing: 8) {
            SearchBar(model: model)
                .padding(.horizontal, 10)

            if entries.isEmpty {
                Text(model.browser.entries.isEmpty ? "Nothing copied yet" : "Nothing found")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .glass(cornerRadius: 23)
                    .padding(.horizontal, 10)
            } else {
                list(entries)
            }
            Spacer(minLength: 0)
        }
        .font(.system(size: 13.5))
        .foregroundStyle(.white)
        .padding(.vertical, 10)
        .frame(width: Self.width)
    }

    private func list(_ entries: [HistoryEntry]) -> some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 8) {
                    ForEach(entries) { entry in
                        let isSelected = entry.id == model.browser.selectedID
                        VStack(spacing: 5) {
                            Button {
                                model.browser.select(entry.id)
                            } label: {
                                EntryCard(entry: entry, isSelected: isSelected)
                            }
                            if isSelected { actions(for: entry) }
                        }
                        .id(entry.id)
                    }
                }
                .buttonStyle(.plain)
                .focusable(false)
                // Espaço pra borda não ser cortada pela rolagem.
                .padding(.horizontal, 10)
                .padding(.vertical, 1)
            }
            .onChange(of: model.browser.selectedID) { id in
                withAnimation(.easeOut(duration: 0.15)) { proxy.scrollTo(id) }
            }
        }
    }

    private func actions(for entry: HistoryEntry) -> some View {
        ForEach(ClipAction.available(for: entry.clip), id: \.self) { action in
            Button {
                onRun(action, entry.id)
            } label: {
                HStack {
                    Text(action.title)
                    Spacer()
                    Text(action.keyHint)
                }
                .padding(.horizontal, 16)
                .frame(height: 35)
                .glass(cornerRadius: 17.5, isHighlighted: model.browser.action == action)
            }
            .onHover { if $0 { model.browser.highlight(action) } }
            .padding(.leading, 16)
        }
    }
}

private struct SearchBar: View {
    @ObservedObject var model: HistoryPanelModel
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.white.opacity(0.7))
            switch model.browser.mode {
            case .browsing:
                Text("Press S to search")
                    .foregroundStyle(.white.opacity(0.5))
                Spacer()
            case let .searching(query):
                TextField("Search", text: Binding(get: { query }, set: { model.browser.search($0) }))
                    .textFieldStyle(.plain)
                    .focused($isFocused)
                    .onAppear { isFocused = true }
            }
        }
        .padding(.horizontal, 17)
        .frame(height: 46)
        .glass(cornerRadius: 23)
        .contentShape(Rectangle())
        .onTapGesture { model.browser.startSearch() }
    }
}

private struct EntryCard: View {
    let entry: HistoryEntry
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 0) {
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 15)

            if isSelected {
                Divider().overlay(.white.opacity(0.1))
                footer
                    .padding(.horizontal, 16)
                    .frame(height: 52)
            }
        }
        .glass(cornerRadius: 23, isHighlighted: isSelected)
        .contentShape(Rectangle())
    }

    @ViewBuilder private var content: some View {
        switch entry.clip {
        case let .text(text, _):
            Text(verbatim: ClipboardHistoryRule.label(for: text))
                .lineLimit(isSelected ? 3 : 1)
                .multilineTextAlignment(.leading)
        case let .image(image):
            let layout = isSelected
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                : AnyLayout(HStackLayout(spacing: 10))
            layout {
                Image(decorative: image.thumbnail, scale: 2)
                    .resizable()
                    .aspectRatio(contentMode: isSelected ? .fit : .fill)
                    .frame(width: isSelected ? nil : 44, height: isSelected ? nil : 28)
                    .frame(maxHeight: isSelected ? 150 : nil)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                Text("Image \("\(image.width) × \(image.height)")")
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 9) {
            if let source = entry.source {
                if let url = source.appURL {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                        .resizable()
                        .frame(width: 24, height: 24)
                }
                Text(verbatim: source.appName)
                    .lineLimit(1)
                    .layoutPriority(1)
                if let title = source.windowTitle {
                    Text(verbatim: "(\(title))")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.6))
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            Text(entry.date, style: .time)
                .foregroundStyle(.white.opacity(0.6))
                .fixedSize()
        }
    }
}

private extension ClipAction {
    var title: LocalizedStringKey {
        switch self {
        case .paste: "Paste"
        case .pastePlain: "Paste as plain text"
        case .remove: "Remove from history"
        }
    }

    var keyHint: String {
        switch self {
        case .paste: "O"
        case .pastePlain: "P"
        case .remove: "⌫"
        }
    }
}

// MARK: - Vidro

private extension View {
    /// Vidro azulado com borda; a borda acende no que está selecionado.
    func glass(cornerRadius: CGFloat, isHighlighted: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return background {
            ZStack {
                Blur(cornerRadius: cornerRadius)
                shape.fill(Color(red: 0.05, green: 0.12, blue: 0.5).opacity(isHighlighted ? 0.6 : 0.4))
            }
        }
        .overlay {
            shape.strokeBorder(
                LinearGradient(colors: [Color(red: 0.3, green: 0.75, blue: 1), Color(red: 0.15, green: 0.5, blue: 1)],
                               startPoint: .top, endPoint: .bottom)
                    .opacity(isHighlighted ? 1 : 0.3),
                lineWidth: 1
            )
        }
    }
}

/// Desfoca o que está atrás do painel. Os materiais do SwiftUI só desfocam o que está na própria janela.
private struct Blur: NSViewRepresentable {
    let cornerRadius: CGFloat

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .hudWindow
        view.blendingMode = .behindWindow
        // O Remendo nunca é o app ativo com o painel aberto; sem isto o vidro fica apagado.
        view.state = .active
        view.maskImage = Self.mask(cornerRadius)
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {}

    /// Só o miolo estica, então os cantos valem pra qualquer tamanho.
    private static func mask(_ radius: CGFloat) -> NSImage {
        let side = radius * 2 + 1
        let image = NSImage(size: NSSize(width: side, height: side), flipped: false) { rect in
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
    }
}
