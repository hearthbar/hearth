import Foundation

/// Where meeting cool sends its changes. ThermostatStore in the app.
@MainActor
protocol MeetingCoolSink: AnyObject {
    var thermostats: [Thermostat] { get }
    func apply(_ changes: [MeetingCoolChange], to id: String)
}

/// Runs the planner on the watcher's events for the thermostat that has "Cool during meetings" on.
/// Whenever no meeting is detected and a saved state exists, it reverts. That covers a meeting's end,
/// a launch or wake after a quit or sleep mid-meeting, and a thermostat that was offline at the end.
@MainActor
final class MeetingCoolRunner {
    static let interval: Duration = .seconds(10)

    private let sink: MeetingCoolSink
    private let mic: MicSource
    private let planner: MeetingCoolPlanner
    private let choice: MeetingCoolChoice
    private var watcher: MeetingWatcher

    init(sink: MeetingCoolSink, mic: MicSource, planner: MeetingCoolPlanner = MeetingCoolPlanner(),
         choice: MeetingCoolChoice = MeetingCoolChoice()) {
        self.sink = sink
        self.mic = mic
        self.planner = planner
        self.choice = choice
        self.watcher = MeetingWatcher(mic: mic)
    }

    func tick(now: Date = Date()) {
        if watcher.check(now: now) == .started,
           let id = choice.thermostatID, let t = sink.thermostats.first(where: { $0.id == id }) {
            send(planner.start(t), to: id)
        }
        guard !watcher.inMeeting, !mic.isInUse, let saved = planner.saved,
              let t = sink.thermostats.first(where: { $0.id == saved.thermostatID }) else { return }
        send(planner.end(t), to: t.id)
    }

    /// Ticks until the task is cancelled.
    func run() async {
        while !Task.isCancelled {
            tick()
            try? await Task.sleep(for: Self.interval)
        }
    }

    private func send(_ changes: [MeetingCoolChange], to id: String) {
        guard !changes.isEmpty else { return }
        sink.apply(changes, to: id)
    }
}

extension ThermostatStore: MeetingCoolSink {}
