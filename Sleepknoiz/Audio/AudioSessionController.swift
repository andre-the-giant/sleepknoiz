import AVFoundation
import os

/// Owns the `AVAudioSession`: the playback category (plays with the screen locked and the
/// silent switch on) and the system notifications the engine must react to.
///
/// One instance lives for the whole app, so its observers are never removed.
@MainActor
final class AudioSessionController {
    enum Event: Equatable {
        case interruptionBegan
        case interruptionEnded(shouldResume: Bool)
        case routeLost
        case mediaServicesReset
    }

    var onEvent: ((Event) -> Void)?
    private(set) var isActive = false
    private var observers: [NSObjectProtocol] = []
    private let log = Logger(subsystem: "com.yourwebsquad.sleepknoiz", category: "AudioSession")

    init() {
        observeNotifications()
    }

    /// Hardware sample rate, so the engine never resamples generated noise.
    var sampleRate: Double {
        let rate = AVAudioSession.sharedInstance().sampleRate
        return rate > 0 ? rate : 48_000
    }

    func activate() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .default, options: [])
        // Larger buffers mean fewer wake-ups per second: kinder to the battery.
        do { try session.setPreferredIOBufferDuration(0.1) } catch {
            log.notice("Preferred IO buffer duration refused: \(error.localizedDescription)")
        }
        try session.setActive(true)
        isActive = true
    }

    func deactivate() {
        do {
            try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        } catch {
            log.notice("Session deactivation failed: \(error.localizedDescription)")
        }
        isActive = false
    }

    private func observeNotifications() {
        let center = NotificationCenter.default
        let session = AVAudioSession.sharedInstance()

        observers.append(center.addObserver(
            forName: AVAudioSession.interruptionNotification, object: session, queue: .main
        ) { [weak self] note in
            let type = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt)
                .flatMap(AVAudioSession.InterruptionType.init(rawValue:))
            let options = (note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt)
                .map(AVAudioSession.InterruptionOptions.init(rawValue:)) ?? []
            MainActor.assumeIsolated {
                switch type {
                case .began: self?.onEvent?(.interruptionBegan)
                case .ended: self?.onEvent?(.interruptionEnded(shouldResume: options.contains(.shouldResume)))
                default: break
                }
            }
        })

        observers.append(center.addObserver(
            forName: AVAudioSession.routeChangeNotification, object: session, queue: .main
        ) { [weak self] note in
            let reason = (note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt)
                .flatMap(AVAudioSession.RouteChangeReason.init(rawValue:))
            guard reason == .oldDeviceUnavailable else { return }
            MainActor.assumeIsolated { self?.onEvent?(.routeLost) }
        })

        observers.append(center.addObserver(
            forName: AVAudioSession.mediaServicesWereResetNotification, object: session, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.isActive = false
                self?.onEvent?(.mediaServicesReset)
            }
        })
    }
}
