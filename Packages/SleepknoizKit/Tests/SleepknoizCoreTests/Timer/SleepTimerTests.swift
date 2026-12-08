import Testing
@testable import SleepknoizCore

struct SleepTimerTests {
    let start = ContinuousClock.now

    func at(_ seconds: Double) -> ContinuousClock.Instant { start + .milliseconds(Int64(seconds * 1000)) }

    @Test func countsDownFromTheDeadline() {
        let timer = SleepTimer(duration: .seconds(600), now: start)
        #expect(timer.remaining(at: at(0)) == .seconds(600))
        #expect(timer.remaining(at: at(100)) == .seconds(500))
        #expect(timer.remaining(at: at(700)) == .zero)
        #expect(!timer.isFinished(at: at(599)))
        #expect(timer.isFinished(at: at(600)))
    }

    @Test func fullVolumeUntilTheLastThirtySeconds() {
        let timer = SleepTimer(duration: .seconds(600), now: start)
        #expect(timer.gain(at: at(0)) == 1)
        #expect(timer.gain(at: at(570)) == 1)
        #expect(timer.gain(at: at(600)) < 0.0001)
    }

    @Test func fadeIsEqualPower() {
        let timer = SleepTimer(duration: .seconds(600), now: start)
        let mid = timer.gain(at: at(585))
        #expect(abs(mid - 0.7071) < 0.001)
        var previous: Float = 1
        for second in stride(from: 570.0, through: 600, by: 1) {
            let gain = timer.gain(at: at(second))
            #expect(gain <= previous)
            previous = gain
        }
    }

    @Test func shortTimerFadesOverItsWholeLength() {
        let timer = SleepTimer(duration: .seconds(10), now: start)
        #expect(timer.fadeLength == .seconds(10))
        #expect(timer.gain(at: at(0)) == 1)
        #expect(abs(timer.gain(at: at(5)) - 0.7071) < 0.001)
    }

    @Test func pauseFreezesAndResumeExtendsTheDeadline() {
        var timer = SleepTimer(duration: .seconds(600), now: start)
        timer.pause(at: at(100))
        #expect(timer.isPaused)
        #expect(timer.remaining(at: at(400)) == .seconds(500))
        #expect(!timer.isFinished(at: at(5000)))
        #expect(timer.gain(at: at(5000)) == 1)
        timer.resume(at: at(1000))
        #expect(timer.remaining(at: at(1000)) == .seconds(500))
        #expect(timer.isFinished(at: at(1500)))
    }

    @Test func pauseAndResumeAreIdempotent() {
        var timer = SleepTimer(duration: .seconds(60), now: start)
        timer.resume(at: at(10))
        #expect(timer.remaining(at: at(10)) == .seconds(50))
        timer.pause(at: at(20))
        timer.pause(at: at(30))
        #expect(timer.remaining(at: at(40)) == .seconds(40))
    }

    @Test func customDurationIsClamped() {
        #expect(SleepTimer.clampedCustom(.seconds(60)) == .seconds(300))
        #expect(SleepTimer.clampedCustom(.seconds(20 * 3600)) == .seconds(12 * 3600))
        #expect(SleepTimer.clampedCustom(.seconds(3600)) == .seconds(3600))
        #expect(SleepTimer.presets.count == 5)
    }

    @Test func zeroDurationIsFinishedAndSilent() {
        let timer = SleepTimer(duration: .zero, now: start)
        #expect(timer.isFinished(at: start))
        #expect(timer.gain(at: start) == 0)
    }
}
