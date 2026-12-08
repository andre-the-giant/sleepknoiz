import Foundation

/// The colors of generated noise in the free pack.
public enum NoiseColor: String, CaseIterable, Codable, Sendable {
    /// Flat spectrum.
    case white
    /// −3 dB per octave (Paul Kellet's refined filter).
    case pink
    /// −6 dB per octave (leaky integrator).
    case brown
}

/// Stereo noise generator, safe for a real-time render callback:
/// `render` never allocates, locks or calls into the Swift runtime.
///
/// The two channels use independent PRNG streams, so they are decorrelated and sound wide.
/// Every color is scaled to the same RMS level (``targetRMS``), so switching colors
/// does not jump in loudness.
public struct NoiseGenerator: Sendable {
    /// −18 dBFS RMS: leaves headroom for five sounds mixed together.
    public static let targetRMS: Float = 0.125

    /// Corner frequency of the brown-noise leak. Below it the spectrum flattens,
    /// which keeps the integrator from drifting.
    public static let brownCornerHz: Double = 20

    public let color: NoiseColor
    public let sampleRate: Double
    private var left: Channel
    private var right: Channel

    public init(color: NoiseColor, sampleRate: Double, seed: UInt64 = 0x5EED_5EED) {
        precondition(sampleRate > 0, "sampleRate must be positive")
        self.color = color
        self.sampleRate = sampleRate
        let leak = Float(exp(-2 * Double.pi * Self.brownCornerHz / sampleRate))
        left = Channel(color: color, seed: seed, brownLeak: leak)
        right = Channel(color: color, seed: seed ^ 0xD1B5_4A32_D192_ED03, brownLeak: leak)
    }

    /// Fills `frameCount` samples per channel. Pass `nil` for `right` to render mono.
    public mutating func render(
        left leftOut: UnsafeMutablePointer<Float>,
        right rightOut: UnsafeMutablePointer<Float>?,
        frameCount: Int
    ) {
        left.render(into: leftOut, count: frameCount)
        if let rightOut {
            right.render(into: rightOut, count: frameCount)
        }
    }

    /// Convenience for tests and offline use. Allocates: not for the audio thread.
    public mutating func makeBuffers(frameCount: Int) -> (left: [Float], right: [Float]) {
        var l = [Float](repeating: 0, count: frameCount)
        var r = [Float](repeating: 0, count: frameCount)
        l.withUnsafeMutableBufferPointer { lp in
            r.withUnsafeMutableBufferPointer { rp in
                render(left: lp.baseAddress!, right: rp.baseAddress!, frameCount: frameCount)
            }
        }
        return (l, r)
    }
}

extension NoiseGenerator {
    /// RMS of the uniform [-1, 1) source.
    static let whiteRMS: Float = 1 / Float(3).squareRoot()

    /// Pink filter coefficients (Paul Kellet, "refined" version).
    static let pinkPoles: (Float, Float, Float, Float, Float, Float) =
        (0.99886, 0.99332, 0.96900, 0.86650, 0.55000, -0.7616)
    static let pinkGains: (Float, Float, Float, Float, Float, Float) =
        (0.0555179, 0.0750759, 0.1538520, 0.3104856, 0.5329522, -0.0168980)

    /// RMS gain of the pink filter for unit-variance input: sqrt(Σ h[n]²) of its impulse response.
    static let pinkFilterRMSGain: Float = {
        var c = Channel.PinkState()
        var energy: Double = 0
        for n in 0..<40_000 {
            let y = Double(c.process(n == 0 ? 1 : 0))
            energy += y * y
        }
        return Float(energy.squareRoot())
    }()

    struct Channel: Sendable {
        struct PinkState: Sendable {
            var b0: Float = 0, b1: Float = 0, b2: Float = 0, b3: Float = 0
            var b4: Float = 0, b5: Float = 0, b6: Float = 0

            @inline(__always)
            mutating func process(_ w: Float) -> Float {
                let p = NoiseGenerator.pinkPoles, g = NoiseGenerator.pinkGains
                b0 = p.0 * b0 + w * g.0
                b1 = p.1 * b1 + w * g.1
                b2 = p.2 * b2 + w * g.2
                b3 = p.3 * b3 + w * g.3
                b4 = p.4 * b4 + w * g.4
                b5 = p.5 * b5 + w * g.5
                let out = b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * 0.5362
                b6 = w * 0.115926
                return out
            }
        }

        let color: NoiseColor
        var rng: Xorshift128Plus
        var pink = PinkState()
        var brown: Float = 0
        let brownLeak: Float
        let gain: Float

        init(color: NoiseColor, seed: UInt64, brownLeak: Float) {
            self.color = color
            self.rng = Xorshift128Plus(seed: seed)
            self.brownLeak = brownLeak
            let target = NoiseGenerator.targetRMS
            let sigma = NoiseGenerator.whiteRMS
            switch color {
            case .white:
                gain = target / sigma
            case .pink:
                gain = target / (sigma * NoiseGenerator.pinkFilterRMSGain)
            case .brown:
                // y = a·y + (1 − a)·w has variance σ²(1 − a)/(1 + a).
                let a = brownLeak
                gain = target / (sigma * ((1 - a) / (1 + a)).squareRoot())
            }
            // Start the filters in their steady state so the first second is not quieter.
            if color != .white {
                for _ in 0..<Int(4 / (1 - Double(max(brownLeak, NoiseGenerator.pinkPoles.0)))) {
                    _ = next()
                }
            }
        }

        @inline(__always)
        mutating func next() -> Float {
            let w = rng.nextBipolar()
            switch color {
            case .white:
                return w * gain
            case .pink:
                return pink.process(w) * gain
            case .brown:
                brown = brownLeak * brown + (1 - brownLeak) * w
                return brown * gain
            }
        }

        mutating func render(into out: UnsafeMutablePointer<Float>, count: Int) {
            for i in 0..<count {
                out[i] = next()
            }
        }
    }
}
