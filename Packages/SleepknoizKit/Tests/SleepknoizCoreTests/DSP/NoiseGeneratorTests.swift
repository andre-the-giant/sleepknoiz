import Foundation
import Testing
@testable import SleepknoizCore

struct NoiseGeneratorTests {
    static let sampleRate = 48_000.0

    /// Average power around `frequency` (8 neighbouring bins, Goertzel over many blocks).
    static func bandPower(_ x: [Float], frequency: Double, sampleRate: Double, blockSize: Int = 4096) -> Double {
        let binWidth = sampleRate / Double(blockSize)
        let centerBin = Int((frequency / binWidth).rounded())
        let bins = (centerBin - 4)..<(centerBin + 4)
        var total = 0.0
        var count = 0
        var start = 0
        while start + blockSize <= x.count {
            for k in bins {
                let w = 2 * Double.pi * Double(k) / Double(blockSize)
                let coeff = 2 * cos(w)
                var s1 = 0.0, s2 = 0.0
                for n in 0..<blockSize {
                    let s0 = Double(x[start + n]) + coeff * s1 - s2
                    s2 = s1
                    s1 = s0
                }
                total += s1 * s1 + s2 * s2 - coeff * s1 * s2
                count += 1
            }
            start += blockSize
        }
        return total / Double(count)
    }

    static func rms(_ x: [Float]) -> Double {
        (x.reduce(0.0) { $0 + Double($1) * Double($1) } / Double(x.count)).squareRoot()
    }

    /// Mean slope in dB per octave between 250 Hz and 4 kHz.
    static func slopePerOctave(_ color: NoiseColor) -> Double {
        var gen = NoiseGenerator(color: color, sampleRate: sampleRate, seed: 42)
        let x = gen.makeBuffers(frameCount: 4096 * 60).left
        let freqs = [250.0, 500, 1000, 2000, 4000]
        let db = freqs.map { 10 * log10(bandPower(x, frequency: $0, sampleRate: sampleRate)) }
        return (db.last! - db.first!) / Double(freqs.count - 1)
    }

    @Test func whiteIsFlat() {
        #expect(abs(Self.slopePerOctave(.white)) < 0.6)
    }

    @Test func pinkFallsThreeDecibelsPerOctave() {
        #expect(abs(Self.slopePerOctave(.pink) + 3.01) < 0.6)
    }

    @Test func brownFallsSixDecibelsPerOctave() {
        #expect(abs(Self.slopePerOctave(.brown) + 6.02) < 0.6)
    }

    @Test(arguments: NoiseColor.allCases)
    func everyColorHasTheSameLoudness(color: NoiseColor) {
        var gen = NoiseGenerator(color: color, sampleRate: Self.sampleRate, seed: 7)
        let x = gen.makeBuffers(frameCount: Int(Self.sampleRate) * 20).left
        let rms = Self.rms(x)
        #expect(abs(rms - Double(NoiseGenerator.targetRMS)) / Double(NoiseGenerator.targetRMS) < 0.1,
                "\(color) RMS \(rms)")
    }

    @Test(arguments: NoiseColor.allCases)
    func firstSecondIsAsLoudAsTheRest(color: NoiseColor) {
        var gen = NoiseGenerator(color: color, sampleRate: Self.sampleRate, seed: 3)
        let x = gen.makeBuffers(frameCount: Int(Self.sampleRate) / 10).left
        #expect(Self.rms(x) > Double(NoiseGenerator.targetRMS) * 0.6)
    }

    @Test(arguments: NoiseColor.allCases)
    func channelsAreDecorrelated(color: NoiseColor) {
        var gen = NoiseGenerator(color: color, sampleRate: Self.sampleRate, seed: 11)
        let (l, r) = gen.makeBuffers(frameCount: Int(Self.sampleRate) * 10)
        var lr = 0.0, ll = 0.0, rr = 0.0
        for i in l.indices {
            lr += Double(l[i]) * Double(r[i])
            ll += Double(l[i]) * Double(l[i])
            rr += Double(r[i]) * Double(r[i])
        }
        #expect(abs(lr / (ll * rr).squareRoot()) < 0.1)
    }

    @Test func sameSeedGivesTheSameNoise() {
        var a = NoiseGenerator(color: .pink, sampleRate: 44_100, seed: 99)
        var b = NoiseGenerator(color: .pink, sampleRate: 44_100, seed: 99)
        #expect(a.makeBuffers(frameCount: 512).left == b.makeBuffers(frameCount: 512).left)
    }

    @Test func monoRenderLeavesNoRightChannel() {
        var gen = NoiseGenerator(color: .white, sampleRate: 44_100)
        var left = [Float](repeating: 0, count: 256)
        left.withUnsafeMutableBufferPointer { gen.render(left: $0.baseAddress!, right: nil, frameCount: 256) }
        #expect(left.contains { $0 != 0 })
    }

    /// Ten minutes in render-callback-sized chunks: no NaN, no clipping, no DC drift,
    /// and the level at the end matches the level at the start.
    ///
    /// Pink and brown noise carry real energy near 0 Hz, so a 10 s average wanders by
    /// about ±0.005 even when nothing drifts. A drifting integrator would grow far past 0.05.
    @Test(arguments: NoiseColor.allCases)
    func tenMinutesStayClean(color: NoiseColor) {
        let sampleRate = 44_100.0
        var gen = NoiseGenerator(color: color, sampleRate: sampleRate, seed: 2026)
        let chunk = 4096
        var l = [Float](repeating: 0, count: chunk)
        var r = [Float](repeating: 0, count: chunk)
        let total = Int(sampleRate) * 600
        let window = Int(sampleRate) * 10
        var windowSums: [Double] = [], windowSquares: [Double] = []
        var sum = 0.0, squares = 0.0, inWindow = 0, totalSum = 0.0, rendered = 0
        var peak: Float = 0, badSample = false
        while rendered < total {
            l.withUnsafeMutableBufferPointer { lp in
                r.withUnsafeMutableBufferPointer { rp in
                    gen.render(left: lp.baseAddress!, right: rp.baseAddress!, frameCount: chunk)
                }
            }
            for s in l {
                if !s.isFinite { badSample = true }
                peak = max(peak, abs(s))
                sum += Double(s); squares += Double(s) * Double(s); inWindow += 1
                if inWindow == window {
                    windowSums.append(sum); windowSquares.append(squares)
                    totalSum += sum; sum = 0; squares = 0; inWindow = 0
                }
            }
            rendered += chunk
        }
        let worstMean = windowSums.map { abs($0) / Double(window) }.max() ?? 0
        let overallMean = abs(totalSum) / Double(windowSums.count * window)
        let firstMinute = windowSquares.prefix(6).reduce(0, +)
        let lastMinute = windowSquares.suffix(6).reduce(0, +)
        #expect(!badSample)
        #expect(peak < 1, "\(color) peak \(peak)")
        #expect(overallMean < 0.003, "\(color) 10 min mean \(overallMean)")
        #expect(worstMean < 0.05, "\(color) worst 10 s mean \(worstMean)")
        #expect(abs((lastMinute / firstMinute).squareRoot() - 1) < 0.1, "\(color) level changed")
    }
}
