import AppKit
import SwiftUI

/// Quanto o vidro do Remendo deixa ver do que está atrás, de 0 (opaco) a 1.
struct GlassTransparency: Equatable {
    /// O vidro do macOS, sem mexer em nada.
    static let system = 0.5

    /// Mesmo no máximo sobra um pouco de vidro, senão o texto some no que está atrás.
    private static let minimumGlass = 0.55

    /// Opacidade do vidro do macOS.
    let glass: Double
    /// Opacidade do fundo liso por cima do vidro.
    let solid: Double

    init(_ value: Double) {
        let value = min(max(value, 0), 1)
        solid = max(0, 1 - value / Self.system)
        glass = 1 - max(0, value - Self.system) / (1 - Self.system) * (1 - Self.minimumGlass)
    }

    /// "Reduzir transparência", nos Ajustes do Sistema, vale mais que a preferência do Remendo.
    static func current(_ preference: Double = Settings.glassTransparency) -> GlassTransparency {
        GlassTransparency(NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency ? system : preference)
    }
}

// MARK: - Janelas do Remendo

extension View {
    /// Vidro do sistema: Liquid Glass no macOS 26, desfoque nos anteriores.
    func glass(cornerRadius: CGFloat) -> some View {
        modifier(Glass(shape: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous), cornerRadius: cornerRadius))
    }
}

private struct Glass: ViewModifier {
    let shape: RoundedRectangle
    let cornerRadius: CGFloat

    @AppStorage(Settings.Key.glassTransparency) private var preference = GlassTransparency.system

    func body(content: Content) -> some View {
        let transparency = GlassTransparency.current(preference)
        content.background {
            ZStack {
                material.opacity(transparency.glass)
                shape.fill(Color(nsColor: .windowBackgroundColor)).opacity(transparency.solid)
            }
        }
    }

    @ViewBuilder private var material: some View {
        #if compiler(>=6.2)
        if #available(macOS 26, *) {
            Color.clear.glassEffect(.regular, in: shape)
        } else {
            blur
        }
        #else
        blur
        #endif
    }

    private var blur: some View {
        Blur(cornerRadius: cornerRadius)
            .overlay { shape.strokeBorder(.primary.opacity(0.12)) }
    }
}

/// Desfoca o que está atrás da janela. Os materiais do SwiftUI só desfocam o que está na própria janela.
private struct Blur: NSViewRepresentable {
    let cornerRadius: CGFloat

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .hudWindow
        view.blendingMode = .behindWindow
        // O Remendo nunca é o app ativo com essas janelas abertas; sem isto o vidro fica apagado.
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

// MARK: - Menus

/// Dentro de um menu, aplica a transparência ao vidro que o macOS põe na janela dele.
/// Antes do macOS 26 o vidro do menu contém os itens e não dá pra mexer nele sem apagar o texto.
final class MenuGlassTuner: NSView {
    static let isSupported: Bool = {
        #if compiler(>=6.2)
        if #available(macOS 26, *) { return true }
        #endif
        return false
    }()

    private var solid: NSView?

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        solid?.removeFromSuperview()
        solid = nil
        #if compiler(>=6.2)
        guard #available(macOS 26, *), let frame = window?.contentView?.superview,
              let glass = frame.subviews.lazy.compactMap({ $0 as? NSGlassEffectView }).first
        else { return }
        let transparency = GlassTransparency.current()
        glass.alphaValue = transparency.glass

        let solid = SolidBackground(frame: glass.frame)
        solid.cornerRadius = glass.cornerRadius
        solid.alphaValue = transparency.solid
        solid.autoresizingMask = [.width, .height]
        frame.addSubview(solid, positioned: .above, relativeTo: glass)
        self.solid = solid
        #endif
    }
}

/// Desenha em vez de usar a cor da camada, pra acompanhar o modo claro e o escuro.
private final class SolidBackground: NSView {
    var cornerRadius: CGFloat = 0

    override func draw(_ dirtyRect: NSRect) {
        NSColor.windowBackgroundColor.setFill()
        NSBezierPath(roundedRect: bounds, xRadius: cornerRadius, yRadius: cornerRadius).fill()
    }
}
