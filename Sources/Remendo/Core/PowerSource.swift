import Foundation
import IOKit.ps

/// De onde vem a energia agora. Mac sem bateria está sempre na tomada.
enum PowerSource: Equatable {
    case charger
    case battery(percent: Int)

    static func current() -> PowerSource {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let type = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String?,
              type == kIOPSBatteryPowerValue
        else { return .charger }

        let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] ?? []
        for source in sources {
            guard let details = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  details[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let charge = details[kIOPSCurrentCapacityKey] as? Int,
                  let max = details[kIOPSMaxCapacityKey] as? Int, max > 0
            else { continue }
            return .battery(percent: charge * 100 / max)
        }
        // Na bateria, mas sem conseguir ler a carga: melhor supor o pior.
        return .battery(percent: 0)
    }
}
