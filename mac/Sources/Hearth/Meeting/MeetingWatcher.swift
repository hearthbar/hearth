import Foundation

/// Says whether any app is using a microphone right now.
protocol MicSource: AnyObject {
    var isInUse: Bool { get }
}

enum MeetingEvent: Equatable {
    case started
    case ended
}

/// Turns mic use into meeting start and end. A meeting starts after the mic has been
/// in use without a break for `startAfter`, and ends as soon as the mic is free.
/// Call `check` on a timer; it reports each change once.
struct MeetingWatcher {
    static let startAfter: TimeInterval = 120

    let mic: MicSource
    private(set) var inMeeting = false
    private var inUseSince: Date?

    init(mic: MicSource) { self.mic = mic }

    mutating func check(now: Date = Date()) -> MeetingEvent? {
        guard mic.isInUse else {
            inUseSince = nil
            guard inMeeting else { return nil }
            inMeeting = false
            return .ended
        }
        let since = inUseSince ?? now
        inUseSince = since
        guard !inMeeting, now.timeIntervalSince(since) >= Self.startAfter else { return nil }
        inMeeting = true
        return .started
    }
}
