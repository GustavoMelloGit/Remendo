import Foundation
import IOKit

/// Quanto de um recurso do Mac está ocupado, de 0 a 1.
struct ResourceUsage: Equatable {
    enum Level {
        case normal, high, critical
    }

    let fraction: Double

    init(fraction: Double) {
        self.fraction = min(max(fraction, 0), 1)
    }

    var percent: Int { Int((fraction * 100).rounded()) }

    /// Sai da porcentagem arredondada, pra cor nunca discordar do número mostrado.
    var level: Level {
        switch percent {
        case ..<75: .normal
        case ..<90: .high
        default: .critical
        }
    }
}

/// Tempo acumulado do processador desde que o Mac ligou, somando os núcleos.
struct ProcessorTicks {
    let user: UInt32
    let system: UInt32
    let nice: UInt32
    let idle: UInt32

    /// `nil` se não passou tempo entre as leituras. Os contadores dão a volta no máximo, por isso o `&-`.
    func usage(since previous: ProcessorTicks) -> ResourceUsage? {
        let busy = [user &- previous.user, system &- previous.system, nice &- previous.nice]
            .reduce(0.0) { $0 + Double($1) }
        let total = busy + Double(idle &- previous.idle)
        guard total > 0 else { return nil }
        return ResourceUsage(fraction: busy / total)
    }
}

// MARK: - Leituras do macOS

extension ProcessorTicks {
    static func current() -> ProcessorTicks? {
        var info = host_cpu_load_info()
        guard readHostStatistics(HOST_CPU_LOAD_INFO, into: &info, using: host_statistics) else { return nil }
        // Na ordem de CPU_STATE_USER, _SYSTEM, _IDLE e _NICE.
        let (user, system, idle, nice) = info.cpu_ticks
        return ProcessorTicks(user: user, system: system, nice: nice, idle: idle)
    }
}

extension ResourceUsage {
    /// A "Memória Usada" do Monitor de Atividade: apps, memória fixa e comprimida. O cache de arquivos fica de fora.
    static func memory() -> ResourceUsage? {
        var info = vm_statistics64()
        guard readHostStatistics(HOST_VM_INFO64, into: &info, using: host_statistics64) else { return nil }
        let pages = Double(info.internal_page_count) - Double(info.purgeable_count)
            + Double(info.wire_count) + Double(info.compressor_page_count)
        return ResourceUsage(
            fraction: pages * Double(vm_kernel_page_size) / Double(ProcessInfo.processInfo.physicalMemory)
        )
    }

    /// O uso da GPU no instante da leitura, pra quando não há `GraphicsCounter`: entre um quadro e outro dá 0%.
    /// Com mais de uma GPU, vale a mais ocupada. `nil` se o driver não informa o uso.
    static func instantGraphics() -> ResourceUsage? {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &iterator) == KERN_SUCCESS
        else { return nil }
        defer { IOObjectRelease(iterator) }

        var percents: [Int] = []
        while case let service = IOIteratorNext(iterator), service != 0 {
            defer { IOObjectRelease(service) }
            let statistics = IORegistryEntryCreateCFProperty(
                service, "PerformanceStatistics" as CFString, kCFAllocatorDefault, 0
            )?.takeRetainedValue() as? [String: Any]
            if let percent = statistics?["Device Utilization %"] as? Int {
                percents.append(percent)
            }
        }
        return percents.max().map { ResourceUsage(fraction: Double($0) / 100) }
    }

    /// Espaço ocupado no disco principal. Conta como livre o que o macOS apaga sozinho, igual ao Finder.
    static func disk() -> ResourceUsage? {
        let keys: Set<URLResourceKey> = [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey]
        guard let values = try? URL(fileURLWithPath: NSHomeDirectory()).resourceValues(forKeys: keys),
              let total = values.volumeTotalCapacity, total > 0,
              let free = values.volumeAvailableCapacityForImportantUsage
        else { return nil }
        return ResourceUsage(fraction: 1 - Double(free) / Double(total))
    }
}

private typealias HostStatistics = (host_t, host_flavor_t, host_info_t?, UnsafeMutablePointer<mach_msg_type_number_t>?)
    -> kern_return_t

private func readHostStatistics<Info>(_ flavor: Int32, into info: inout Info, using read: HostStatistics) -> Bool {
    let host = mach_host_self()
    // Cada chamada a `mach_host_self` cria uma referência nova à porta.
    defer { mach_port_deallocate(mach_task_self_, host) }

    let capacity = MemoryLayout<Info>.size / MemoryLayout<integer_t>.size
    var count = mach_msg_type_number_t(capacity)
    return withUnsafeMutablePointer(to: &info) { pointer in
        pointer.withMemoryRebound(to: integer_t.self, capacity: capacity) {
            read(host, flavor, $0, &count) == KERN_SUCCESS
        }
    }
}
