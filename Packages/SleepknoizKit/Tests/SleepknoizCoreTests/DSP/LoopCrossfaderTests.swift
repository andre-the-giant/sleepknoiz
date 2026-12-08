import Foundation
import Testing
@testable import SleepknoizCore

struct LoopCrossfaderTests {
    @Test func fadeIsOneSecondByDefault() {
        #expect(LoopCrossfader.fadeFrames(totalFrames: 44_100 * 60, sampleRate: 44_100) == 44_100)
    }

    @Test func fadeIsCappedAtAQuarterOfTheFile() {
        #expect(LoopCrossfader.fadeFrames(totalFrames: 44_100 * 2, sampleRate: 44_100) == 22_050)
    }

    @Test func emptyOrInvalidInputHasNoFade() {
        #expect(LoopCrossfader.fadeFrames(totalFrames: 0, sampleRate: 44_100) == 0)
        #expect(LoopCrossfader.fadeFrames(totalFrames: 100, sampleRate: 0) == 0)
    }

    @Test func zeroFadeLeavesTheBufferAlone() {
        var x: [Float] = [1, 2, 3, 4]
        let n = x.withUnsafeMutableBufferPointer {
            LoopCrossfader.apply(channels: [$0.baseAddress!], frameCount: 4, fadeFrames: 0)
        }
        #expect(n == 4)
        #expect(x == [1, 2, 3, 4])
    }

    @Test func loopIsShortenedByTheFadeAndTheMiddleIsUntouched() {
        let sampleRate = 1_000.0
        let x = (0..<10_000).map { Float(sin(Double($0) * 0.0123)) }
        let out = LoopCrossfader.apply(to: [x], sampleRate: sampleRate)[0]
        #expect(out.count == 9_000)
        #expect(Array(out[1_000..<9_000]) == Array(x[1_000..<9_000]))
    }

    /// A sine with a non-integer number of cycles clicks at the seam; after the crossfade it does not.
    @Test func seamIsContinuous() {
        let sampleRate = 8_000.0
        let step = 2 * Double.pi * 220 / sampleRate
        let x = (0..<16_123).map { Float(sin(Double($0) * step)) }
        let rawJump = abs(x[0] - x[x.count - 1])
        let out = LoopCrossfader.apply(to: [x], sampleRate: sampleRate)[0]
        let seamJump = abs(out[0] - out[out.count - 1])
        let maxStep = Float(step) * 1.05   // the largest sample-to-sample change of this sine
        #expect(rawJump > maxStep)
        #expect(seamJump <= maxStep)
    }

    /// Equal power: uncorrelated noise keeps its level through the fade.
    @Test func noiseKeepsItsLevelThroughTheFade() {
        var gen = NoiseGenerator(color: .white, sampleRate: 44_100, seed: 5)
        let x = gen.makeBuffers(frameCount: 44_100 * 8).left
        let out = LoopCrossfader.apply(to: [x], sampleRate: 44_100)[0]
        func rms(_ s: ArraySlice<Float>) -> Double {
            (s.reduce(0.0) { $0 + Double($1) * Double($1) } / Double(s.count)).squareRoot()
        }
        let fadeLevel = rms(out[0..<44_100])
        let bodyLevel = rms(out[88_200..<176_400])
        #expect(abs(fadeLevel / bodyLevel - 1) < 0.05)
    }

    @Test func everyChannelIsProcessed() {
        let a = (0..<4_000).map { Float($0 % 7) }
        let b = (0..<4_000).map { Float(-($0 % 5)) }
        let out = LoopCrossfader.apply(to: [a, b], sampleRate: 1_000)
        #expect(out.count == 2)
        #expect(out[0].count == 3_000 && out[1].count == 3_000)
        #expect(out[0][0] == a[3_000])
        #expect(out[1][0] == b[3_000])
    }
}
