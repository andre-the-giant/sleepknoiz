import Testing
@testable import SleepknoizCore

@Test func appGroupMatchesBundlePrefix() {
    #expect(SleepknoizCore.appGroupID == "group.com.yourwebsquad.sleepknoiz")
}
