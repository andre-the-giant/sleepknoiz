import MediaPlayer
import Testing
@testable import Sleepknoiz

@MainActor
struct NowPlayingTests {
    @Test func describesTheMix() {
        let info = NowPlayingController.info(
            for: .init(title: "Custom mix", soundNames: ["Rain", "Brown noise"], isPlaying: true, timer: nil),
            album: "Sleepknoiz")
        #expect(info[MPMediaItemPropertyTitle] as? String == "Custom mix")
        #expect(info[MPMediaItemPropertyArtist] as? String == "Rain · Brown noise")
        #expect(info[MPMediaItemPropertyAlbumTitle] as? String == "Sleepknoiz")
        #expect(info[MPNowPlayingInfoPropertyPlaybackRate] as? Double == 1)
        #expect(info[MPMediaItemPropertyPlaybackDuration] == nil)
    }

    @Test func showsTheTimerAsProgress() {
        let info = NowPlayingController.info(
            for: .init(title: "Custom mix", soundNames: ["Rain"], isPlaying: false,
                       timer: (duration: .seconds(1800), remaining: .seconds(600))),
            album: "Sleepknoiz")
        #expect(info[MPMediaItemPropertyPlaybackDuration] as? Double == 1800)
        #expect(info[MPNowPlayingInfoPropertyElapsedPlaybackTime] as? Double == 1200)
        #expect(info[MPNowPlayingInfoPropertyPlaybackRate] as? Double == 0)
    }
}
