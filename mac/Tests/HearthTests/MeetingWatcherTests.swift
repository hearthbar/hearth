import Foundation
import Testing
@testable import Hearth

final class FakeMic: MicSource {
    var isInUse = false
}

@Suite("Meeting watcher")
struct MeetingWatcherTests {
    let t0 = Date(timeIntervalSince1970: 1_000_000)

    func at(_ seconds: TimeInterval) -> Date { t0.addingTimeInterval(seconds) }

    @Test func startsAtTwoMinutesNotBefore() {
        let mic = FakeMic()
        var w = MeetingWatcher(mic: mic)
        mic.isInUse = true
        #expect(w.check(now: at(0)) == nil)
        #expect(w.check(now: at(119)) == nil)
        #expect(!w.inMeeting)
        #expect(w.check(now: at(120)) == .started)
        #expect(w.inMeeting)
        #expect(w.check(now: at(200)) == nil)
    }

    @Test func breakResetsTheWait() {
        let mic = FakeMic()
        var w = MeetingWatcher(mic: mic)
        mic.isInUse = true
        #expect(w.check(now: at(0)) == nil)
        #expect(w.check(now: at(90)) == nil)
        mic.isInUse = false
        #expect(w.check(now: at(100)) == nil)
        mic.isInUse = true
        #expect(w.check(now: at(110)) == nil)
        #expect(w.check(now: at(229)) == nil)
        #expect(w.check(now: at(230)) == .started)
    }

    @Test func endsWhenMicIsFree() {
        let mic = FakeMic()
        var w = MeetingWatcher(mic: mic)
        mic.isInUse = true
        _ = w.check(now: at(0))
        #expect(w.check(now: at(120)) == .started)
        mic.isInUse = false
        #expect(w.check(now: at(300)) == .ended)
        #expect(!w.inMeeting)
        #expect(w.check(now: at(310)) == nil)
    }

    @Test func idleMicReportsNothing() {
        let mic = FakeMic()
        var w = MeetingWatcher(mic: mic)
        #expect(w.check(now: at(0)) == nil)
        #expect(w.check(now: at(600)) == nil)
    }
}
