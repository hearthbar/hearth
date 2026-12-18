import Foundation
import Testing
@testable import Hearth

private let d1 = "enterprises/p/devices/d1"

private func thermostat(id: String = d1, mode: String = "COOL", cool: Double = 25.5) throws -> Thermostat {
    let json = """
    {"name":"\(id)","type":"sdm.devices.types.THERMOSTAT","traits":{
     "sdm.devices.traits.Connectivity":{"status":"ONLINE"},
     "sdm.devices.traits.ThermostatMode":{"availableModes":["HEAT","COOL","HEATCOOL","OFF"],"mode":"\(mode)"},
     "sdm.devices.traits.ThermostatEco":{"availableModes":["OFF","MANUAL_ECO"],"mode":"OFF"},
     "sdm.devices.traits.Settings":{"temperatureScale":"FAHRENHEIT"},
     "sdm.devices.traits.ThermostatTemperatureSetpoint":{"coolCelsius":\(cool)},
     "sdm.devices.traits.Temperature":{"ambientTemperatureCelsius":25.0}}}
    """
    return Thermostat(device: try JSONDecoder().decode(SDMDevice.self, from: Data(json.utf8)))
}

/// Stands in for ThermostatStore: records what is sent and applies it, as the store does locally.
@MainActor
private final class FakeStore: MeetingCoolSink {
    var thermostats: [Thermostat]
    var sent: [(String, [MeetingCoolChange])] = []

    init(_ thermostats: [Thermostat]) { self.thermostats = thermostats }

    func apply(_ changes: [MeetingCoolChange], to id: String) {
        sent.append((id, changes))
        guard let i = thermostats.firstIndex(where: { $0.id == id }) else { return }
        for change in changes {
            switch change {
            case .setMode(let m): thermostats[i].mode = m
            case .setHeat(let h): thermostats[i].heatC = h
            case .setCool(let c): thermostats[i].coolC = c
            case .setRange(let h, let c): thermostats[i].heatC = h; thermostats[i].coolC = c
            }
        }
    }
}

/// 25.0°C is 77°F, so the meeting setpoint is 75°F.
private let target = (75.0 - 32) * 5 / 9

@Suite("Meeting cool runner")
@MainActor
struct MeetingCoolRunnerTests {
    let defaults = UserDefaults(suiteName: "MeetingCoolRunnerTests-\(UUID().uuidString)")!
    let mic = FakeMic()
    let t0 = Date(timeIntervalSince1970: 1_000_000)

    private func runner(_ store: FakeStore) -> MeetingCoolRunner {
        MeetingCoolRunner(sink: store, mic: mic, planner: MeetingCoolPlanner(defaults: defaults),
                          choice: MeetingCoolChoice(defaults: defaults))
    }

    @Test func coolsAtMeetingStartAndRevertsAtEnd() throws {
        let store = FakeStore([try thermostat(id: "enterprises/p/devices/d0"), try thermostat()])
        MeetingCoolChoice(defaults: defaults).set(true, for: d1)
        let r = runner(store)

        mic.isInUse = true
        r.tick(now: t0)
        r.tick(now: t0.addingTimeInterval(119))
        #expect(store.sent.isEmpty)

        r.tick(now: t0.addingTimeInterval(120))
        #expect(store.sent.count == 1)
        #expect(store.sent.last?.0 == d1)
        #expect(store.sent.last?.1 == [.setCool(target)])

        r.tick(now: t0.addingTimeInterval(600))
        #expect(store.sent.count == 1)

        mic.isInUse = false
        r.tick(now: t0.addingTimeInterval(601))
        #expect(store.sent.count == 2)
        #expect(store.sent.last?.0 == d1)
        #expect(store.sent.last?.1 == [.setCool(25.5)])

        r.tick(now: t0.addingTimeInterval(700))
        #expect(store.sent.count == 2)
    }

    @Test func doesNothingWhenNoThermostatHasTheSwitchOn() throws {
        let store = FakeStore([try thermostat()])
        let r = runner(store)
        mic.isInUse = true
        r.tick(now: t0)
        r.tick(now: t0.addingTimeInterval(120))
        mic.isInUse = false
        r.tick(now: t0.addingTimeInterval(200))
        #expect(store.sent.isEmpty)
    }

    @Test func revertsAtLaunchWhenAStateWasSavedAndNoMeetingIsDetected() throws {
        // A meeting that started before Hearth quit.
        let before = FakeStore([try thermostat()])
        MeetingCoolChoice(defaults: defaults).set(true, for: d1)
        let first = runner(before)
        mic.isInUse = true
        first.tick(now: t0)
        first.tick(now: t0.addingTimeInterval(120))

        // Next launch: the thermostat shows what Hearth set, the mic is free.
        mic.isInUse = false
        let store = FakeStore([try thermostat(cool: target)])
        let r = runner(store)
        r.tick(now: t0.addingTimeInterval(3600))
        #expect(store.sent.count == 1)
        #expect(store.sent.last?.0 == d1)
        #expect(store.sent.last?.1 == [.setCool(25.5)])
    }

    @Test func waitsForTheThermostatBeforeRevertingAtLaunch() throws {
        let before = FakeStore([try thermostat()])
        MeetingCoolChoice(defaults: defaults).set(true, for: d1)
        let first = runner(before)
        mic.isInUse = true
        first.tick(now: t0)
        first.tick(now: t0.addingTimeInterval(120))

        mic.isInUse = false
        let store = FakeStore([])
        let r = runner(store)
        r.tick(now: t0.addingTimeInterval(3600))
        #expect(store.sent.isEmpty)

        store.thermostats = [try thermostat(cool: target)]
        r.tick(now: t0.addingTimeInterval(3610))
        #expect(store.sent.last?.1 == [.setCool(25.5)])
    }

    @Test func doesNotRevertAtLaunchWhileTheMicIsInUse() throws {
        let before = FakeStore([try thermostat()])
        MeetingCoolChoice(defaults: defaults).set(true, for: d1)
        let first = runner(before)
        mic.isInUse = true
        first.tick(now: t0)
        first.tick(now: t0.addingTimeInterval(120))

        let store = FakeStore([try thermostat(cool: target)])
        let r = runner(store)
        r.tick(now: t0.addingTimeInterval(3600))
        r.tick(now: t0.addingTimeInterval(3720))
        #expect(store.sent.isEmpty)

        mic.isInUse = false
        r.tick(now: t0.addingTimeInterval(3800))
        #expect(store.sent.last?.1 == [.setCool(25.5)])
    }
}
