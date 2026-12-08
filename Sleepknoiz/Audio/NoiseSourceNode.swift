import AVFoundation
import SleepknoizCore

/// Generator state read by the render block.
///
/// The generator sits behind a raw pointer so the real-time thread never goes through
/// Swift class property access (no exclusivity checks, no retain or release, no locks).
/// The render block keeps this object alive for as long as the node exists.
final class NoiseRenderState: @unchecked Sendable {
    let generator: UnsafeMutablePointer<NoiseGenerator>

    init(color: NoiseColor, sampleRate: Double) {
        generator = .allocate(capacity: 1)
        generator.initialize(to: NoiseGenerator(
            color: color,
            sampleRate: sampleRate,
            seed: UInt64.random(in: .min ... .max)
        ))
    }

    deinit {
        generator.deinitialize(count: 1)
        generator.deallocate()
    }
}

enum NoiseSourceNode {
    /// A source node that renders `color` noise in `format` (non-interleaved float, mono or stereo).
    static func make(color: NoiseColor, format: AVAudioFormat) -> AVAudioSourceNode {
        let state = NoiseRenderState(color: color, sampleRate: format.sampleRate)
        return AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList in
            let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)
            guard buffers.count > 0,
                  let left = buffers[0].mData?.assumingMemoryBound(to: Float.self) else { return noErr }
            let right = buffers.count > 1 ? buffers[1].mData?.assumingMemoryBound(to: Float.self) : nil
            state.generator.pointee.render(left: left, right: right, frameCount: Int(frameCount))
            return noErr
        }
    }
}
