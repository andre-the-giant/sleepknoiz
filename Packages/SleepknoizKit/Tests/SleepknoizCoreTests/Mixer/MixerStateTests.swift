import Testing
@testable import SleepknoizCore

struct MixerStateTests {
    @Test func addsAtTheDefaultVolume() {
        var mixer = MixerState()
        let r1 = mixer.add("rain")
        #expect(r1 == .added)
        #expect(mixer.volume(for: "rain") == MixerState.defaultVolume)
        let r2 = mixer.add("rain")
        #expect(r2 == .alreadyActive)
        #expect(mixer.count == 1)
    }

    @Test func refusesTheSixthSound() {
        var mixer = MixerState()
        for id in ["a", "b", "c", "d", "e"] { let added = mixer.add(id); #expect(added == .added) }
        #expect(mixer.isFull)
        let r3 = mixer.add("f")
        #expect(r3 == .limitReached)
        #expect(!mixer.contains("f"))
        let r4 = mixer.add("a")
        #expect(r4 == .alreadyActive)
        mixer.remove("c")
        let r5 = mixer.add("f")
        #expect(r5 == .added)
        #expect(mixer.soundIDs == ["a", "b", "d", "e", "f"])
    }

    @Test func volumesAreClamped() {
        var mixer = MixerState()
        _ = mixer.add("rain", volume: 3)
        #expect(mixer.volume(for: "rain") == 1)
        let r6 = mixer.setVolume(-1, for: "rain")
        #expect(r6 == 0)
        let r7 = mixer.setVolume(.nan, for: "rain")
        #expect(r7 == 0)
        let r8 = mixer.setVolume(0.4, for: "missing")
        #expect(r8 == nil)
        let r9 = mixer.setMasterVolume(1.5)
        #expect(r9 == 1)
        let r10 = mixer.setMasterVolume(0.25)
        #expect(r10 == 0.25)
    }

    @Test func removeReportsWhetherSomethingChanged() {
        var mixer = MixerState()
        _ = mixer.add("rain")
        let r11 = mixer.remove("rain")
        #expect(r11)
        let removedAgain = mixer.remove("rain")
        #expect(!removedAgain)
        #expect(mixer.isEmpty)
    }

    @Test func initFromItemsAppliesTheRules() {
        let items = (0..<7).map { MixItem(soundID: "s\($0)", volume: 2) }
        let mixer = MixerState(items: items, masterVolume: -3)
        #expect(mixer.count == 5)
        #expect(mixer.items.allSatisfy { $0.volume == 1 })
        #expect(mixer.masterVolume == 0)
    }
}
