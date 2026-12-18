import Foundation
import Testing
@testable import Hearth

private func thermostat(mode: String, heat: Double? = nil, cool: Double? = nil, ambient: Double = 25.0,
                        eco: Bool = false, online: Bool = true) throws -> Thermostat {
    var setpoint: [String] = []
    if let heat { setpoint.append(#""heatCelsius":\#(heat)"#) }
    if let cool { setpoint.append(#""coolCelsius":\#(cool)"#) }
    let json = """
    {"name":"enterprises/p/devices/d1","type":"sdm.devices.types.THERMOSTAT","traits":{
     "sdm.devices.traits.Connectivity":{"status":"\(online ? "ONLINE" : "OFFLINE")"},
     "sdm.devices.traits.ThermostatMode":{"availableModes":["HEAT","COOL","HEATCOOL","OFF"],"mode":"\(mode)"},
     "sdm.devices.traits.ThermostatEco":{"availableModes":["OFF","MANUAL_ECO"],"mode":"\(eco ? "MANUAL_ECO" : "OFF")"},
     "sdm.devices.traits.Settings":{"temperatureScale":"FAHRENHEIT"},
     "sdm.devices.traits.ThermostatTemperatureSetpoint":{\(setpoint.joined(separator: ","))},
     "sdm.devices.traits.Temperature":{"ambientTemperatureCelsius":\(ambient)}}}
    """
    return Thermostat(device: try JSONDecoder().decode(SDMDevice.self, from: Data(json.utf8)))
}

private func planner() -> MeetingCoolPlanner {
    MeetingCoolPlanner(defaults: UserDefaults(suiteName: "MeetingCoolPlannerTests-\(UUID().uuidString)")!)
}

/// 25.0°C is 77°F, so the meeting setpoint is 75°F.
private let target = (75.0 - 32) * 5 / 9

@Suite("Meeting cool planner")
struct MeetingCoolPlannerTests {
    @Test func coolLowersCoolSetpoint() throws {
        let p = planner()
        #expect(p.start(try thermostat(mode: "COOL", cool: 25.5)) == [.setCool(target)])
        #expect(p.saved?.coolC == 25.5)
    }

    @Test func coolAlreadyLowerDoesNothing() throws {
        let p = planner()
        #expect(p.start(try thermostat(mode: "COOL", cool: 22.0)) == [])
        #expect(p.saved == nil)
    }

    @Test func heatCoolWithGapKeepsHeat() throws {
        let p = planner()
        #expect(p.start(try thermostat(mode: "HEATCOOL", heat: 20.0, cool: 25.5)) == [.setRange(heat: 20.0, cool: target)])
    }

    @Test func heatCoolWithoutGapPushesHeatDown() throws {
        let p = planner()
        let changes = p.start(try thermostat(mode: "HEATCOOL", heat: 23.0, cool: 25.5))
        #expect(changes == [.setRange(heat: target - TemperatureScale.rangeGapC, cool: target)])
    }

    @Test func heatSwitchesToCool() throws {
        let p = planner()
        #expect(p.start(try thermostat(mode: "HEAT", heat: 21.0)) == [.setMode(.cool), .setCool(target)])
    }

    @Test func offSwitchesToCool() throws {
        let p = planner()
        #expect(p.start(try thermostat(mode: "OFF")) == [.setMode(.cool), .setCool(target)])
    }

    @Test func ecoOnDoesNothing() throws {
        let p = planner()
        #expect(p.start(try thermostat(mode: "COOL", cool: 25.5, eco: true)) == [])
        #expect(p.saved == nil)
    }

    @Test func offlineDoesNothing() throws {
        let p = planner()
        #expect(p.start(try thermostat(mode: "COOL", cool: 25.5, online: false)) == [])
        #expect(p.saved == nil)
    }

    @Test func revertCool() throws {
        let p = planner()
        _ = p.start(try thermostat(mode: "COOL", cool: 25.5))
        #expect(p.end(try thermostat(mode: "COOL", cool: target)) == [.setCool(25.5)])
        #expect(p.saved == nil)
    }

    @Test func revertHeatCool() throws {
        let p = planner()
        _ = p.start(try thermostat(mode: "HEATCOOL", heat: 23.0, cool: 25.5))
        let during = try thermostat(mode: "HEATCOOL", heat: target - TemperatureScale.rangeGapC, cool: target)
        #expect(p.end(during) == [.setRange(heat: 23.0, cool: 25.5)])
    }

    @Test func revertHeat() throws {
        let p = planner()
        _ = p.start(try thermostat(mode: "HEAT", heat: 21.0))
        #expect(p.end(try thermostat(mode: "COOL", heat: 21.0, cool: target)) == [.setMode(.heat), .setHeat(21.0)])
    }

    @Test func revertOff() throws {
        let p = planner()
        _ = p.start(try thermostat(mode: "OFF"))
        #expect(p.end(try thermostat(mode: "COOL", cool: target)) == [.setMode(.off)])
    }

    @Test func noRevertAfterSetpointChangedByHand() throws {
        let p = planner()
        _ = p.start(try thermostat(mode: "COOL", cool: 25.5))
        #expect(p.end(try thermostat(mode: "COOL", cool: 22.0)) == [])
        #expect(p.saved == nil)
    }

    @Test func noRevertAfterModeChangedByHand() throws {
        let p = planner()
        _ = p.start(try thermostat(mode: "HEAT", heat: 21.0))
        #expect(p.end(try thermostat(mode: "OFF")) == [])
    }

    @Test func offlineAtEndKeepsSavedState() throws {
        let p = planner()
        _ = p.start(try thermostat(mode: "COOL", cool: 25.5))
        #expect(p.end(try thermostat(mode: "COOL", cool: target, online: false)) == [])
        #expect(p.saved != nil)
    }

    @Test func savedStateSurvivesNewPlanner() throws {
        let defaults = UserDefaults(suiteName: "MeetingCoolPlannerTests-\(UUID().uuidString)")!
        _ = MeetingCoolPlanner(defaults: defaults).start(try thermostat(mode: "COOL", cool: 25.5))
        let fresh = MeetingCoolPlanner(defaults: defaults)
        #expect(fresh.saved?.thermostatID == "enterprises/p/devices/d1")
        #expect(fresh.end(try thermostat(mode: "COOL", cool: target)) == [.setCool(25.5)])
    }
}
