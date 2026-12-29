import AppKit
import SwiftUI

/// Linha de um fix que liga e desliga. O nome abre os ajustes dele.
struct PanelToggleRow: View {
    let title: String
    @State var isOn: Bool
    let set: (Bool) -> Void
    let showSettings: () -> Void

    var body: some View {
        HStack {
            Button(action: showSettings) {
                Text(title)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Toggle(title, isOn: Binding {
                isOn
            } set: { value in
                isOn = value
                set(value)
            })
            .toggleStyle(PanelSwitchStyle())
        }
        .padding(.horizontal, PanelLayout.margin)
        .frame(height: PanelLayout.rowHeight)
    }
}

/// O switch do macOS fica cinza em janela inativa, e a do menu nunca é a ativa. Este mantém a cor de ligado.
private struct PanelSwitchStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Capsule()
            .fill(configuration.isOn ? Color(nsColor: .controlAccentColor) : Color.primary.opacity(0.15))
            .frame(width: 38, height: 22)
            .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                Circle()
                    .fill(.white)
                    .shadow(color: .black.opacity(0.2), radius: 1, y: 0.5)
                    .padding(2)
            }
            .contentShape(Capsule())
            .onTapGesture {
                withAnimation(.easeOut(duration: 0.15)) { configuration.isOn.toggle() }
            }
            .accessibilityRepresentation {
                Toggle(isOn: configuration.$isOn) { configuration.label }
            }
    }
}

/// Linha de um fix com opções. Clicar abre os ajustes dele. O macOS abre o submenu quando o mouse passa e avisa pra redesenhar o destaque.
final class PanelSubmenuRow: NSView {
    private let host: NSHostingView<PanelSubmenuLabel>
    private let title: String
    private let status: String?
    private let showSettings: () -> Void

    init(title: String, status: String?, showSettings: @escaping () -> Void) {
        self.title = title
        self.status = status
        self.showSettings = showSettings
        host = NSHostingView(rootView: PanelSubmenuLabel(title: title, status: status, isHighlighted: false))
        super.init(frame: NSRect(x: 0, y: 0, width: PanelLayout.width, height: PanelLayout.rowHeight))
        host.frame = bounds
        host.autoresizingMask = [.width, .height]
        addSubview(host)
        setAccessibilityElement(true)
        setAccessibilityRole(.menuItem)
        setAccessibilityLabel([title, status].compactMap { $0 }.joined(separator: ", "))
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) não é usado")
    }

    /// O conteúdo não tem botões, então todo clique é da linha.
    override func hitTest(_ point: NSPoint) -> NSView? {
        super.hitTest(point) == nil ? nil : self
    }

    override func mouseUp(with event: NSEvent) {
        showSettings()
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        let isHighlighted = enclosingMenuItem?.isHighlighted ?? false
        guard host.rootView.isHighlighted != isHighlighted else { return }
        host.rootView = PanelSubmenuLabel(title: title, status: status, isHighlighted: isHighlighted)
    }
}

struct PanelSubmenuLabel: View {
    let title: String
    let status: String?
    let isHighlighted: Bool

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            if let status {
                Text(status).foregroundStyle(.secondary)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, PanelLayout.margin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.primary.opacity(isHighlighted ? 0.1 : 0))
                .padding(.horizontal, 6)
        }
    }
}

struct PanelFooter: View {
    let showSettings: () -> Void
    let quit: () -> Void

    var body: some View {
        HStack {
            Button("Settings", action: showSettings)
            Spacer()
            Button("Quit", action: quit)
        }
        .buttonStyle(FooterButtonStyle())
        .padding(.horizontal, PanelLayout.margin)
        .frame(height: 26)
        .padding(.bottom, 3)
    }
}

private struct FooterButtonStyle: ButtonStyle {
    @State private var isHovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isHovered ? .primary : .secondary)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .contentShape(Rectangle())
            .onHover { isHovered = $0 }
    }
}
