import Foundation

/// Tempo acumulado da GPU desde que o Mac ligou.
struct GraphicsTime {
    let idle: Int64
    let total: Int64

    /// `nil` se não passou tempo entre as leituras.
    func usage(since previous: GraphicsTime) -> ResourceUsage? {
        let elapsed = total - previous.total
        guard elapsed > 0 else { return nil }
        return ResourceUsage(fraction: 1 - Double(idle - previous.idle) / Double(elapsed))
    }
}

extension GraphicsTime {
    /// O contador diz quanto tempo a GPU passou em cada frequência, e desligada é uma delas.
    init(residencies: [(state: String, time: Int64)]) {
        idle = residencies.filter { ["OFF", "IDLE", "DOWN"].contains($0.state) }.reduce(0) { $0 + $1.time }
        total = residencies.reduce(0) { $0 + $1.time }
    }
}

/// Lê o tempo da GPU pela IOReport, a biblioteca do `powermetrics`. Ela não é pública, por isso é carregada
/// em tempo de execução: se faltar algo, o `init` devolve `nil` e o app continua abrindo.
final class GraphicsCounter {
    private typealias CopyChannels = @convention(c) (CFString, CFString?, UInt64, UInt64, UInt64)
        -> Unmanaged<CFMutableDictionary>?
    private typealias Subscribe = @convention(c) (
        UnsafeRawPointer?, CFMutableDictionary, UnsafeMutablePointer<Unmanaged<CFMutableDictionary>?>, UInt64, CFTypeRef?
    ) -> Unmanaged<CFTypeRef>?
    private typealias CreateSamples = @convention(c) (CFTypeRef, CFMutableDictionary, CFTypeRef?)
        -> Unmanaged<CFDictionary>?
    private typealias ChannelName = @convention(c) (CFDictionary) -> Unmanaged<CFString>?
    private typealias StateCount = @convention(c) (CFDictionary) -> Int32
    private typealias StateName = @convention(c) (CFDictionary, Int32) -> Unmanaged<CFString>?
    private typealias StateResidency = @convention(c) (CFDictionary, Int32) -> Int64

    private let createSamples: CreateSamples
    private let channelName: ChannelName
    private let stateCount: StateCount
    private let stateName: StateName
    private let stateResidency: StateResidency
    private let subscription: CFTypeRef
    private let channels: CFMutableDictionary

    init?() {
        guard let library = dlopen("/usr/lib/libIOReport.dylib", RTLD_LAZY) else { return nil }
        func function<T>(_ name: String, as type: T.Type) -> T? {
            dlsym(library, name).map { unsafeBitCast($0, to: type) }
        }
        guard let copyChannels = function("IOReportCopyChannelsInGroup", as: CopyChannels.self),
              let subscribe = function("IOReportCreateSubscription", as: Subscribe.self),
              let createSamples = function("IOReportCreateSamples", as: CreateSamples.self),
              let channelName = function("IOReportChannelGetChannelName", as: ChannelName.self),
              let stateCount = function("IOReportStateGetCount", as: StateCount.self),
              let stateName = function("IOReportStateGetNameForIndex", as: StateName.self),
              let stateResidency = function("IOReportStateGetResidency", as: StateResidency.self),
              let available = copyChannels("GPU Stats" as CFString, "GPU Performance States" as CFString, 0, 0, 0)?
                  .takeRetainedValue()
        else { return nil }

        var subscribed: Unmanaged<CFMutableDictionary>?
        let subscription = subscribe(nil, available, &subscribed, 0, nil)?.takeRetainedValue()
        let channels = subscribed?.takeRetainedValue()
        guard let subscription, let channels else { return nil }

        self.createSamples = createSamples
        self.channelName = channelName
        self.stateCount = stateCount
        self.stateName = stateName
        self.stateResidency = stateResidency
        self.subscription = subscription
        self.channels = channels
        // Mac com Intel tem a biblioteca, mas não o contador.
        guard current() != nil else { return nil }
    }

    func current() -> GraphicsTime? {
        guard let sample = createSamples(subscription, channels, nil)?.takeRetainedValue() as? [String: Any],
              let reports = sample["IOReportChannels"] as? [NSDictionary],
              let report = reports.first(where: { channelName($0)?.takeUnretainedValue() as String? == "GPUPH" })
        else { return nil }
        let time = GraphicsTime(residencies: (0..<max(stateCount(report), 0)).map {
            (stateName(report, $0)?.takeUnretainedValue() as String? ?? "", stateResidency(report, $0))
        })
        return time.total > 0 ? time : nil
    }
}
