/// Small, fast PRNG for audio noise. Not for anything security related.
/// No allocation, safe to call on the audio thread.
public struct Xorshift128Plus: Sendable {
    private var s0: UInt64
    private var s1: UInt64

    public init(seed: UInt64) {
        var sm = seed
        s0 = Self.splitMix64(&sm)
        s1 = Self.splitMix64(&sm)
        if s0 == 0 && s1 == 0 { s1 = 0x9E37_79B9_7F4A_7C15 }
    }

    @inline(__always)
    public mutating func next() -> UInt64 {
        var x = s0
        let y = s1
        s0 = y
        x ^= x << 23
        s1 = x ^ y ^ (x >> 17) ^ (y >> 26)
        return s1 &+ y
    }

    /// Uniform value in [-1, 1).
    @inline(__always)
    public mutating func nextBipolar() -> Float {
        Float(next() >> 40) * (1.0 / 8_388_608.0) - 1.0
    }

    private static func splitMix64(_ state: inout UInt64) -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
