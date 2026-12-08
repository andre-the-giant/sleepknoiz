import Foundation
import Observation
import SleepknoizCore
import os

/// What is playing, and the only object that talks to the audio engine.
///
/// Step 7 moves the rules (at most five sounds, volumes) into the pure `MixerState`.
@MainActor
@Observable
final class PlayerModel {
    static let defaultVolume: Float = 0.7

    /// Active sounds and their volumes, whether playing or paused.
    private(set) var volumes: [String: Float] = [:]
    private(set) var isPlaying = false

    @ObservationIgnored private let engine: AudioEngineService
    @ObservationIgnored private var eventsTask: Task<Void, Never>?
    @ObservationIgnored private let log = Logger(subsystem: "com.yourwebsquad.sleepknoiz", category: "Player")

    init(engine: AudioEngineService) {
        self.engine = engine
        let events = engine.events
        eventsTask = Task { [weak self] in
            for await event in events {
                self?.handle(event)
            }
        }
    }

    func isActive(_ soundID: String) -> Bool {
        volumes[soundID] != nil
    }

    /// Plays the sound, or stops it if it is already in the mix.
    func toggle(_ soundID: String, source: SoundSource) async {
        if isActive(soundID) {
            volumes[soundID] = nil
            engine.stop(soundID: soundID)
            if volumes.isEmpty { isPlaying = false }
            return
        }
        volumes[soundID] = Self.defaultVolume
        isPlaying = true
        do {
            try await engine.start(soundID: soundID, source: source, volume: Self.defaultVolume)
        } catch {
            log.error("Could not start \(soundID): \(error.localizedDescription)")
            volumes[soundID] = nil
            if volumes.isEmpty { isPlaying = false }
        }
    }

    /// Pauses or resumes the whole mix.
    func togglePlayback() {
        if isPlaying {
            engine.pause()
            isPlaying = false
        } else if !volumes.isEmpty {
            do {
                try engine.resume()
                isPlaying = true
            } catch {
                log.error("Could not resume: \(error.localizedDescription)")
            }
        }
    }

    func stopAll() {
        engine.stopAll()
        volumes.removeAll()
        isPlaying = false
    }

    private func handle(_ event: AudioEngineEvent) {
        switch event {
        case .interrupted, .routeLost: isPlaying = false
        case .resumed: isPlaying = !volumes.isEmpty
        case .mediaReset: break
        }
    }
}
