import AppKit
import SwiftUI

/// Conteúdo do painel: busca em cima e as cópias em cartões, com as ações embaixo da selecionada.
struct HistoryPanelView: View {
    static let width: CGFloat = 420

    @ObservedObject var model: HistoryPanelModel
    let onRun: (ClipAction, HistoryEntry.ID) -> Void

    @Namespace private var highlight
    @State private var isShown = false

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
        .padding(.vertical, 10)
        .frame(width: Self.width)
        .scaleEffect(isShown ? 1 : 0.92)
        .onAppear {
            withAnimation(HistoryPanelModel.animation) { isShown = true }
        }
    }

    private func list(_ entries: [HistoryEntry]) -> some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 8) {
                    ForEach(entries) { entry in
                        let isSelected = entry.id == model.browser.selectedID
                        VStack(spacing: 5) {
                            Button {
                                model.update { $0.select(entry.id) }
                            } label: {
                                EntryCard(entry: entry, isSelected: isSelected)
                            }
                            if isSelected { actions(for: entry) }
                        }
                        .id(entry.id)
                        .transition(.scale(scale: 0.9).combined(with: .opacity))
                    }
                }
                .buttonStyle(PressStyle())
                .focusable(false)
                // Espaço pra borda não ser cortada pela rolagem.
                .padding(.horizontal, 10)
                .padding(.vertical, 1)
            }
            .onChange(of: model.browser.selectedID) { id in
                withAnimation(HistoryPanelModel.animation) { proxy.scrollTo(id) }
            }
        }
    }

    private func actions(for entry: HistoryEntry) -> some View {
        ForEach(ClipAction.available(for: entry.clip), id: \.self) { action in
            ActionRow(action: action, isSelected: model.browser.action == action, highlight: highlight, entryID: entry.id) {
                onRun(action, entry.id)
            }
            .padding(.leading, 16)
            // Saem de trás do cartão.
            .transition(.scale(scale: 0.85, anchor: .top).combined(with: .offset(y: -20)).combined(with: .opacity))
        }
    }
}

private struct ActionRow: View {
    let action: ClipAction
    let isSelected: Bool
    /// O realce desliza de uma ação pra outra da mesma cópia.
    let highlight: Namespace.ID
    let entryID: HistoryEntry.ID
    let onRun: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: onRun) {
            HStack {
                Text(action.title)
                Spacer()
                Text(action.keyHint)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .frame(height: 35)
            .background {
                if isSelected {
                    Highlight(cornerRadius: 17.5)
                        .matchedGeometryEffect(id: entryID, in: highlight)
                }
            }
            .background(Color.primary.opacity(isHovered ? 0.08 : 0), in: Capsule())
            .contentShape(Capsule())
            .glass(cornerRadius: 17.5)
        }
        .onHover { hovering in
            withAnimation(HistoryPanelModel.animation) { isHovered = hovering }
        }
    }
}

private struct SearchBar: View {
    @ObservedObject var model: HistoryPanelModel
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            switch model.browser.mode {
            case .browsing:
                Text("Press S to search")
                    .foregroundStyle(.secondary)
                Spacer()
            case let .searching(query):
                TextField("Search", text: Binding(get: { query }, set: { text in _ = model.update { $0.search(text) } }))
                    .textFieldStyle(.plain)
                    .focused($isFocused)
                    .onAppear { isFocused = true }
            }
        }
        .padding(.horizontal, 17)
        .frame(height: 46)
        .glass(cornerRadius: 23)
        .contentShape(Rectangle())
        .onTapGesture { _ = model.update { $0.startSearch() } }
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
                VStack(spacing: 0) {
                    Divider()
                    footer
                        .padding(.horizontal, 16)
                        .frame(height: 52)
                }
                .transition(.opacity)
            }
        }
        .background {
            if isSelected { Highlight(cornerRadius: 23).transition(.opacity) }
        }
        .clipShape(RoundedRectangle(cornerRadius: 23, style: .continuous))
        .glass(cornerRadius: 23)
        .contentShape(Rectangle())
    }

    @ViewBuilder private var content: some View {
        switch entry.clip {
        case let .text(text, _):
            Text(verbatim: ClipboardHistoryRule.label(for: text))
                .lineLimit(isSelected ? 3 : 1)
                .multilineTextAlignment(.leading)
                // Sem isto, ao mudar o número de linhas o SwiftUI desliza letra por letra entre as linhas.
                .contentTransition(.identity)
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
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            Text(entry.date, style: .time)
                .foregroundStyle(.secondary)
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
    /// Vidro do sistema: Liquid Glass no macOS 26, desfoque nos anteriores.
    @ViewBuilder func glass(cornerRadius: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        #if compiler(>=6.2)
        if #available(macOS 26, *) {
            glassEffect(.regular, in: shape)
        } else {
            blurred(shape, cornerRadius: cornerRadius)
        }
        #else
        blurred(shape, cornerRadius: cornerRadius)
        #endif
    }

    private func blurred(_ shape: RoundedRectangle, cornerRadius: CGFloat) -> some View {
        background(Blur(cornerRadius: cornerRadius))
            .overlay { shape.strokeBorder(.primary.opacity(0.12)) }
    }
}

/// Realce do que está selecionado, por cima do vidro.
private struct Highlight: View {
    let cornerRadius: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        shape.fill(.primary.opacity(0.1))
            .overlay { shape.strokeBorder(.primary.opacity(0.3)) }
    }
}

/// Afunda um pouco ao clicar.
private struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(HistoryPanelModel.animation, value: configuration.isPressed)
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
