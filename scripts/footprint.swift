// Chamado pelo check-footprint.sh. Mede um processo e imprime "<cpu em ‰> <despertares por minuto> <memória em MB>".
//   swift scripts/footprint.swift <pid> <segundos>
import Darwin
import Foundation

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("\(message)\n".utf8))
    exit(1)
}

guard CommandLine.arguments.count == 3, let pid = pid_t(CommandLine.arguments[1]),
      let seconds = Double(CommandLine.arguments[2]), seconds > 0
else { fail("uso: footprint.swift <pid> <segundos>") }

func usage() -> rusage_info_v4 {
    var info = rusage_info_v4()
    let result = withUnsafeMutablePointer(to: &info) { pointer in
        pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
            proc_pid_rusage(pid, RUSAGE_INFO_V4, $0)
        }
    }
    guard result == 0 else { fail("o processo \(pid) não está rodando") }
    return info
}

var timebase = mach_timebase_info_data_t()
mach_timebase_info(&timebase)

let start = Date()
let before = usage()
Thread.sleep(forTimeInterval: seconds)
let after = usage()
let elapsed = Date().timeIntervalSince(start)

let ticks = (after.ri_user_time + after.ri_system_time) - (before.ri_user_time + before.ri_system_time)
let busy = Double(ticks) * Double(timebase.numer) / Double(timebase.denom) / 1e9
let wakeups = (after.ri_pkg_idle_wkups + after.ri_interrupt_wkups) - (before.ri_pkg_idle_wkups + before.ri_interrupt_wkups)

print(String(format: "%.2f %.0f %.1f", locale: Locale(identifier: "en_US_POSIX"),
             busy / elapsed * 1000, Double(wakeups) / elapsed * 60, Double(after.ri_phys_footprint) / 1_048_576))
