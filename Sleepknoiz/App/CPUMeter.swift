import Darwin
import Foundation
import os

/// Debug-only: logs the process CPU use every 10 seconds, so it can be read in Console.app
/// with the screen locked (PLAN §4 target: under 5 % of one core with five sounds).
enum CPUMeter {
    /// User + system CPU time used by the process so far, in seconds.
    static func processCPUSeconds() -> Double {
        var usage = rusage()
        getrusage(RUSAGE_SELF, &usage)
        func seconds(_ t: timeval) -> Double { Double(t.tv_sec) + Double(t.tv_usec) / 1_000_000 }
        return seconds(usage.ru_utime) + seconds(usage.ru_stime)
    }

    #if DEBUG
    @MainActor
    static func start(soundCount: @escaping @MainActor () -> Int) -> Task<Void, Never> {
        let log = Logger(subsystem: "com.yourwebsquad.sleepknoiz", category: "CPU")
        return Task {
            var lastCPU = processCPUSeconds()
            var lastWall = ContinuousClock.now
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(10))
                let cpu = processCPUSeconds(), wall = ContinuousClock.now
                let percent = (cpu - lastCPU) / ((wall - lastWall) / .seconds(1)) * 100
                let sounds = soundCount()
                if sounds > 0 {
                    log.info("CPU \(percent, format: .fixed(precision: 1))% of one core, \(sounds) sound(s)")
                }
                lastCPU = cpu
                lastWall = wall
            }
        }
    }
    #endif
}
