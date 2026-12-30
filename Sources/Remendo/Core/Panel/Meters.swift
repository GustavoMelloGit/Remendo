import SwiftUI

enum Meter: String, CaseIterable {
    case processor, graphics, memory, disk

    var title: String {
        switch self {
        case .processor: "CPU"
        case .graphics: "GPU"
        case .memory: String(localized: "Memory")
        case .disk: String(localized: "Disk")
        }
    }

    /// Curto, pra caber no anel.
    var abbreviation: LocalizedStringKey {
        switch self {
        case .processor: "CPU"
        case .graphics: "GPU"
        case .memory: "MEM"
        case .disk: "DISK"
        }
    }

    var symbol: String {
        switch self {
        case .processor: "cpu"
        case .graphics: "display"
        case .memory: "memorychip"
        case .disk: "internaldrive"
        }
    }

    var activityTab: ActivityMonitor.Tab {
        switch self {
        // O Monitor de Atividade não tem aba de GPU. O uso por app é uma coluna da aba de CPU.
        case .processor, .graphics: .processor
        case .memory: .memory
        case .disk: .disk
        }
    }
}

/// As leituras dos medidores. Só mede com o painel aberto, e só o que aparece nele.
final class MetersModel: ObservableObject {
    private static let interval: TimeInterval = 2
    /// O uso do processador e o da GPU são a diferença entre duas leituras, então a segunda vem logo depois de abrir.
    private static let firstInterval: TimeInterval = 0.4

    /// Medidor sem leitura fica de fora.
    @Published private(set) var usages: [Meter: ResourceUsage] = [:]

    private var ticks: ProcessorTicks?
    private var graphicsTime: GraphicsTime?
    private lazy var graphicsCounter = GraphicsCounter()
    private var timer: Timer?

    func start(_ meters: [Meter]) {
        stop()
        // O último uso fica na tela até sair o novo. Já a leitura antiga não serve de base, porque daria
        // a média de todo o tempo com o painel fechado.
        ticks = nil
        graphicsTime = nil
        read(meters)
        let timer = Timer(fire: Date(timeIntervalSinceNow: Self.firstInterval), interval: Self.interval, repeats: true) {
            [weak self] _ in self?.read(meters)
        }
        // `common` continua disparando com o menu aberto.
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func read(_ meters: [Meter]) {
        for meter in meters {
            switch meter {
            case .processor: usages[meter] = readProcessor() ?? usages[meter]
            case .graphics: usages[meter] = readGraphics() ?? usages[meter]
            case .memory: usages[meter] = .memory()
            case .disk: usages[meter] = .disk()
            }
        }
    }

    private func readProcessor() -> ResourceUsage? {
        let current = ProcessorTicks.current()
        defer { ticks = current }
        guard let current, let ticks else { return nil }
        return current.usage(since: ticks)
    }

    private func readGraphics() -> ResourceUsage? {
        guard let graphicsCounter else { return .instantGraphics() }
        let current = graphicsCounter.current()
        defer { graphicsTime = current }
        guard let current, let graphicsTime else { return nil }
        return current.usage(since: graphicsTime)
    }
}

struct MetersView: View {
    @ObservedObject var model: MetersModel
    let meters: [Meter]
    let showActivity: (ActivityMonitor.Tab) -> Void

    var body: some View {
        // Com três ou quatro, os anéis vão de margem a margem. Com menos, ficam juntos no centro.
        let size: MeterRing.Size = meters.count > 3 ? .compact : .regular
        HStack(spacing: size.spacing) {
            ForEach(meters, id: \.self) { meter in
                MeterRing(meter: meter, size: size, usage: model.usages[meter]) { showActivity(meter.activityTab) }
            }
        }
        .padding(.horizontal, PanelLayout.margin)
        .padding(.vertical, 10)
    }
}

/// Anel com o ícone do recurso. Com o mouse em cima, a porcentagem toma o lugar do ícone.
private struct MeterRing: View {
    /// Medidas pra largura do painel: três anéis no tamanho normal ou quatro no compacto.
    struct Size {
        static let regular = Size(diameter: 66, spacing: 15, lineWidth: 5, symbol: 16, percent: 13, name: 9, gap: 3)
        static let compact = Size(diameter: 51, spacing: 8, lineWidth: 4, symbol: 13, percent: 11, name: 8, gap: 0)

        let diameter: CGFloat
        let spacing: CGFloat
        let lineWidth: CGFloat
        /// Tamanhos de fonte.
        let symbol: CGFloat
        let percent: CGFloat
        let name: CGFloat
        /// Entre o ícone e o nome.
        let gap: CGFloat
    }

    let meter: Meter
    let size: Size
    /// `nil` enquanto não há leitura.
    let usage: ResourceUsage?
    let action: () -> Void

    @State private var isHovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) { ring }
            .buttonStyle(.plain)
            .onHover { isHovered = $0 }
            .accessibilityLabel(Text(meter.title))
            .accessibilityValue(usage.map { "\($0.percent)%" } ?? "")
    }

    private var ring: some View {
        ZStack {
            Circle().stroke(Color.primary.opacity(0.15), lineWidth: size.lineWidth)
            Circle()
                .trim(from: 0, to: usage?.fraction ?? 0)
                .stroke(usage?.level.color ?? .clear, style: StrokeStyle(lineWidth: size.lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.5), value: usage)
            VStack(spacing: size.gap) {
                Group {
                    if isHovered, let usage {
                        Text("\(usage.percent)%").font(.system(size: size.percent, weight: .semibold).monospacedDigit())
                    } else {
                        Image(systemName: meter.symbol).font(.system(size: size.symbol))
                    }
                }
                .frame(height: 18)
                Text(meter.abbreviation).font(.system(size: size.name, weight: .medium))
            }
        }
        .padding(size.lineWidth / 2)
        .frame(width: size.diameter, height: size.diameter)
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
