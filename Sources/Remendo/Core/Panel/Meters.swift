import SwiftUI

/// As leituras dos três medidores. Só mede com o painel aberto.
final class MetersModel: ObservableObject {
    private static let interval: TimeInterval = 2
    /// O uso do processador é a diferença entre duas leituras, então a segunda vem logo depois de abrir.
    private static let firstInterval: TimeInterval = 0.4

    @Published private(set) var processor: ResourceUsage?
    @Published private(set) var memory: ResourceUsage?
    @Published private(set) var disk: ResourceUsage?

    private var ticks: ProcessorTicks?
    private var timer: Timer?

    func start() {
        stop()
        // O último uso do processador fica na tela até sair o novo. Já a leitura antiga não serve
        // de base, porque daria a média de todo o tempo com o painel fechado.
        ticks = nil
        read()
        let timer = Timer(fire: Date(timeIntervalSinceNow: Self.firstInterval), interval: Self.interval, repeats: true) {
            [weak self] _ in self?.read()
        }
        // `common` continua disparando com o menu aberto.
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func read() {
        let current = ProcessorTicks.current()
        if let current, let ticks {
            processor = current.usage(since: ticks) ?? processor
        }
        ticks = current
        memory = .memory()
        disk = .disk()
    }
}

struct MetersView: View {
    @ObservedObject var model: MetersModel
    let showActivity: (ActivityMonitor.Tab) -> Void

    var body: some View {
        HStack {
            Meter(name: "CPU", symbol: "cpu", usage: model.processor) { showActivity(.processor) }
            Spacer()
            Meter(name: "MEM", symbol: "memorychip", usage: model.memory) { showActivity(.memory) }
            Spacer()
            Meter(name: "DISK", symbol: "internaldrive", usage: model.disk) { showActivity(.disk) }
        }
        .padding(.horizontal, PanelLayout.margin)
        .padding(.vertical, 10)
    }
}

/// Anel com o ícone do recurso. Com o mouse em cima, a porcentagem toma o lugar do ícone.
struct Meter: View {
    private static let lineWidth: CGFloat = 5

    let name: LocalizedStringKey
    let symbol: String
    /// `nil` enquanto não há leitura.
    let usage: ResourceUsage?
    let action: () -> Void

    @State private var isHovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) { ring }
            .buttonStyle(.plain)
            .onHover { isHovered = $0 }
            .accessibilityLabel(Text(name))
            .accessibilityValue(usage.map { "\($0.percent)%" } ?? "")
    }

    private var ring: some View {
        ZStack {
            Circle().stroke(Color.primary.opacity(0.15), lineWidth: Self.lineWidth)
            Circle()
                .trim(from: 0, to: usage?.fraction ?? 0)
                .stroke(usage?.level.color ?? .clear, style: StrokeStyle(lineWidth: Self.lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.5), value: usage)
            VStack(spacing: 3) {
                Group {
                    if isHovered, let usage {
                        Text("\(usage.percent)%").font(.system(size: 13, weight: .semibold).monospacedDigit())
                    } else {
                        Image(systemName: symbol).font(.system(size: 16))
                    }
                }
                .frame(height: 18)
                Text(name).font(.system(size: 9, weight: .medium))
            }
        }
        .padding(Self.lineWidth / 2)
        .frame(width: 66, height: 66)
        .contentShape(Circle())
    }
}

private extension ResourceUsage.Level {
    var color: Color {
        switch self {
        case .normal: .green
        case .high: .orange
        case .critical: .red
        }
    }
}
