import Foundation

/// Makes any recording loop without a click.
///
/// It blends the last F frames into the first F frames with an equal-power curve and drops
/// the tail, so the end of the shortened loop flows straight into its start. Runs once when
/// a file is loaded, in place, on non-interleaved float channels.
public enum LoopCrossfader {
    public static let defaultFadeSeconds: Double = 1
    /// The fade never takes more than this share of the file.
    public static let maxFadeFraction: Double = 0.25

    /// Fade length in frames: `fadeSeconds`, capped at 25 % of the file.
    public static func fadeFrames(
        totalFrames: Int,
        sampleRate: Double,
        fadeSeconds: Double = defaultFadeSeconds
    ) -> Int {
        guard totalFrames > 0, sampleRate > 0, fadeSeconds > 0 else { return 0 }
        let wanted = Int((fadeSeconds * sampleRate).rounded())
        let cap = Int(Double(totalFrames) * maxFadeFraction)
        return max(0, min(wanted, cap))
    }

    /// Crossfades in place and returns the new frame count (`frameCount − fadeFrames`).
    /// Every pointer must hold at least `frameCount` samples.
    @discardableResult
    public static func apply(
        channels: [UnsafeMutablePointer<Float>],
        frameCount: Int,
        fadeFrames requested: Int
    ) -> Int {
        let fade = min(max(requested, 0), Int(Double(frameCount) * maxFadeFraction))
        guard fade > 0 else { return frameCount }
        let newLength = frameCount - fade
        let quarterTurn = Double.pi / 2
        for channel in channels {
            for i in 0..<fade {
                // i = 0 → all tail (continues from the end of the loop),
                // i → fade → all head (continues into frame `fade`).
                let t = Double(i) / Double(fade)
                let headGain = Float(sin(quarterTurn * t))
                let tailGain = Float(cos(quarterTurn * t))
                channel[i] = channel[i] * headGain + channel[newLength + i] * tailGain
            }
        }
        return newLength
    }

    /// Array convenience: returns the crossfaded channels, shortened to the new length.
    public static func apply(to channels: [[Float]], sampleRate: Double,
                             fadeSeconds: Double = defaultFadeSeconds) -> [[Float]] {
        guard let count = channels.first?.count else { return channels }
        precondition(channels.allSatisfy { $0.count == count }, "channels must have the same length")
        let fade = fadeFrames(totalFrames: count, sampleRate: sampleRate, fadeSeconds: fadeSeconds)
        var copies = channels
        var newLength = count
        for index in copies.indices {
            copies[index].withUnsafeMutableBufferPointer { buffer in
                newLength = apply(channels: [buffer.baseAddress!], frameCount: count, fadeFrames: fade)
            }
        }
        return copies.map { Array($0.prefix(newLength)) }
    }
}
