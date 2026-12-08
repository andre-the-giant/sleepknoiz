import Foundation

/// The sleep timer as pure logic: a wall-clock deadline, pause / resume, and an
/// equal-power fade over the last 30 seconds. Time is always passed in, so tests can
/// drive it with any instant.
public struct SleepTimer: Equatable, Sendable {
    public typealias Instant = ContinuousClock.Instant

    public static let fadeDuration: Duration = .seconds(30)
    public static let presets: [Duration] = [15, 30, 45, 60, 90].map { .seconds($0 * 60) }
    public static let customRange: ClosedRange<Duration> = .seconds(5 * 60) ... .seconds(12 * 3600)

    public let duration: Duration
    /// Running: when it ends. Paused: `nil`.
    public private(set) var deadline: Instant?
    /// Paused: what was left. Running: `nil`.
    public private(set) var pausedRemaining: Duration?

    public init(duration: Duration, now: Instant) {
        self.duration = max(duration, .zero)
        self.deadline = now + self.duration
    }

    /// Clamps a custom duration to 5 minutes – 12 hours.
    public static func clampedCustom(_ duration: Duration) -> Duration {
        min(max(duration, customRange.lowerBound), customRange.upperBound)
    }

    public var isPaused: Bool { deadline == nil }

    /// The fade lasts 30 s, or the whole timer if it is shorter.
    public var fadeLength: Duration { min(Self.fadeDuration, duration) }

    public func remaining(at now: Instant) -> Duration {
        if let pausedRemaining { return pausedRemaining }
        guard let deadline else { return .zero }
        return max(deadline - now, .zero)
    }

    public func isFinished(at now: Instant) -> Bool {
        !isPaused && remaining(at: now) == .zero
    }

    /// 1 until the fade starts, then down to 0 on an equal-power (cosine) curve.
    public func gain(at now: Instant) -> Float {
        let fade = fadeLength
        guard fade > .zero else { return isFinished(at: now) ? 0 : 1 }
        let left = remaining(at: now)
        guard left < fade else { return 1 }
        let progress = 1 - left / fade   // 0 at the start of the fade, 1 at the end
        return Float(cos(progress * Double.pi / 2))
    }

    /// Freezes the remaining time.
    public mutating func pause(at now: Instant) {
        guard !isPaused else { return }
        pausedRemaining = remaining(at: now)
        deadline = nil
    }

    /// Moves the deadline by however long the timer was paused.
    public mutating func resume(at now: Instant) {
        guard let left = pausedRemaining else { return }
        deadline = now + left
        pausedRemaining = nil
    }
}
