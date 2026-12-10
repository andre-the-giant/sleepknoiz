import AVFoundation
import Foundation
import SleepknoizCore
import Testing
@testable import Sleepknoiz

/// Drives the real AVAudioEngine in the simulator: generated noise and a decoded file.
@MainActor
@Suite(.serialized)
struct AudioEngineSmokeTests {
    private static func makeToneFile(seconds: Double = 2) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: "smoke-\(UUID().uuidString).caf")
        let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        let frames = AVAudioFrameCount(44_100 * seconds)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        for i in 0..<Int(frames) {
            buffer.floatChannelData![0][i] = 0.2 * sin(Float(i) * 0.05)
        }
        try file.write(from: buffer)
        if #available(iOS 18, *) { file.close() }
        return url
    }

    @Test func playsGeneratedNoiseAndAFile() async throws {
        let tone = try Self.makeToneFile()
        defer { try? FileManager.default.removeItem(at: tone) }
        let engine = AVAudioEngineService(session: AudioSessionController()) { name in
            name == "tone.caf" ? tone : nil
        }

        try await engine.start(soundID: "pink", source: .generated(.pink), volume: 0.5)
        try await engine.start(soundID: "tone", source: .file("tone.caf"), volume: 0.5)
        try await Task.sleep(for: .milliseconds(400))
        engine.setVolume(0.2, for: "pink")
        engine.setMasterVolume(0.8)
        engine.pause()
        try await Task.sleep(for: .milliseconds(250))
        try engine.resume()
        engine.stop(soundID: "pink")
        try await Task.sleep(for: .milliseconds(300))
        engine.stopAll()
    }

    /// PLAN §4: CPU with five sounds. Simulator numbers only; the device target is < 5 %.
    @Test func cpuWithFiveSounds() async throws {
        let engine = AVAudioEngineService(session: AudioSessionController()) { name in
            Bundle.main.url(forResource: name, withExtension: nil)
        }
        try await engine.start(soundID: "white", source: .generated(.white), volume: 0.5)
        try await engine.start(soundID: "pink", source: .generated(.pink), volume: 0.5)
        try await engine.start(soundID: "brown", source: .generated(.brown), volume: 0.5)
        try await engine.start(soundID: "rain", source: .file("rain.m4a"), volume: 0.5)
        try await engine.start(soundID: "cloudburst", source: .file("cloudburst.m4a"), volume: 0.5)
        try await Task.sleep(for: .seconds(2))
        let cpuStart = CPUMeter.processCPUSeconds(), wallStart = ContinuousClock.now
        try await Task.sleep(for: .seconds(5))
        let percent = (CPUMeter.processCPUSeconds() - cpuStart) / ((ContinuousClock.now - wallStart) / .seconds(1)) * 100
        Attachment.record("five sounds: \(String(format: "%.1f", percent))% of one core (simulator)", named: "cpu.txt")
        engine.stopAll()
        #expect(percent < 50, "\(percent)% of one core")
    }

    /// Worst case for memory: the five longest loops (90 s stereo) decoded to float at once.
    @Test func memoryWithFiveLongLoops() async throws {
        let engine = AVAudioEngineService(session: AudioSessionController()) { name in
            Bundle.main.url(forResource: name, withExtension: nil)
        }
        let before = CPUMeter.footprintMB()
        for id in ["cloudburst", "summer-storm", "canyon-storm", "peak-storm", "amazon-night"] {
            try await engine.start(soundID: id, source: .file("\(id).m4a"), volume: 0.5)
        }
        try await Task.sleep(for: .seconds(1))
        let added = CPUMeter.footprintMB() - before
        Attachment.record("five 90 s loops: +\(Int(added)) MB (simulator)", named: "memory.txt")
        engine.stopAll()
        #expect(added < 400, "\(added) MB")
    }

    @Test func missingFileThrows() async {
        let engine = AVAudioEngineService(session: AudioSessionController()) { _ in nil }
        await #expect(throws: AudioEngineError.fileNotFound("nope.m4a")) {
            try await engine.start(soundID: "nope", source: .file("nope.m4a"), volume: 1)
        }
    }

    @Test func loaderShortensTheLoopByTheCrossfade() async throws {
        let tone = try Self.makeToneFile(seconds: 2)
        defer { try? FileManager.default.removeItem(at: tone) }
        let length = Int(try AVAudioFile(forReading: tone).length)
        let fade = LoopCrossfader.fadeFrames(totalFrames: length, sampleRate: 44_100)
        let buffer = try await LoopBufferLoader.load(url: tone)
        #expect(fade > 0)
        #expect(Int(buffer.frameLength) == length - fade)
    }
}
