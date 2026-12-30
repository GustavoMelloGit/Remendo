import SwiftUI

enum Meter: String, CaseIterable {
    case processor, memory, disk

    var title: String {
        switch self {
        case .processor: "CPU"
        case .memory: String(localized: "Memory")
        case .disk: String(localized: "Disk")
        }
    }

    /// Curto, pra caber no anel.
    var abbreviation: LocalizedStringKey {
        switch self {
        case .processor: "CPU"
        case .memory: "MEM"
        case .disk: "DISK"
        }
    }

    var symbol: String {
        switch self {
        case .processor: "cpu"
        case .memory: "memorychip"
        case .disk: "internaldrive"
        }
    }

    var activityTab: ActivityMonitor.Tab {
        switch self {
        case .processor: .processor
        case .memory: .memory
        case .disk: .disk
        }
    }
}

/// As leituras dos medidores. Só mede com o painel aberto, e só o que aparece nele.
final class MetersModel: ObservableObject {
    private static let interval: TimeInterval = 2
    /// O uso do processador é a diferença entre duas leituras, então a segunda vem logo depois de abrir.
    private static let firstInterval: TimeInterval = 0.4

    /// Medidor sem leitura fica de fora.
    @Published private(set) var usages: [Meter: ResourceUsage] = [:]

    private var ticks: ProcessorTicks?
    private var timer: Timer?

    func start(_ meters: [Meter]) {
        stop()
        // O último uso do processador fica na tela até sair o novo. Já a leitura antiga não serve
        // de base, porque daria a média de todo o tempo com o painel fechado.
        ticks = nil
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
}

struct MetersView: View {
    @ObservedObject var model: MetersModel
    let meters: [Meter]
    let showActivity: (ActivityMonitor.Tab) -> Void

    var body: some View {
        // Com os três, os anéis vão de margem a margem. Com menos, ficam juntos no centro.
        HStack(spacing: 15) {
            ForEach(meters, id: \.self) { meter in
                MeterRing(meter: meter, usage: model.usages[meter]) { showActivity(meter.activityTab) }
            }
        }
        .padding(.horizontal, PanelLayout.margin)
        .padding(.vertical, 10)
    }
}

/// Anel com o ícone do recurso. Com o mouse em cima, a porcentagem toma o lugar do ícone.
private struct MeterRing: View {
    private static let lineWidth: CGFloat = 5

    let meter: Meter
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
                        Image(systemName: meter.symbol).font(.system(size: 16))
                    }
                }
                .frame(height: 18)
                Text(meter.abbreviation).font(.system(size: 9, weight: .medium))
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
