import Foundation
import Testing
@testable import Hearth

private func thermostat(mode: String = "HEAT", modes: String = #"["HEAT","COOL","HEATCOOL","OFF"]"#,
                        eco: String = "OFF", online: Bool = true, fan: Bool = true,
                        scale: String = "FAHRENHEIT", setpoint: String = #"{"heatCelsius":20.0}"#,
                        id: String = "enterprises/p/devices/d1") -> Thermostat {
    let fanTrait = fan ? #""sdm.devices.traits.Fan":{"timerMode":"OFF"},"# : ""
    let json = """
    {"name":"\(id)","type":"sdm.devices.types.THERMOSTAT","traits":{
     \(fanTrait)
     "sdm.devices.traits.Connectivity":{"status":"\(online ? "ONLINE" : "OFFLINE")"},
     "sdm.devices.traits.ThermostatMode":{"availableModes":\(modes),"mode":"\(mode)"},
     "sdm.devices.traits.ThermostatEco":{"availableModes":["OFF","MANUAL_ECO"],"mode":"\(eco)","heatCelsius":15.5,"coolCelsius":26.6},
     "sdm.devices.traits.Settings":{"temperatureScale":"\(scale)"},
     "sdm.devices.traits.ThermostatTemperatureSetpoint":\(setpoint),
     "sdm.devices.traits.Temperature":{"ambientTemperatureCelsius":21.0}}}
    """
    return Thermostat(device: try! JSONDecoder().decode(SDMDevice.self, from: Data(json.utf8)))
}

private func face(_ t: Thermostat) -> FaceModel { FaceModel(thermostat: t, style: .nest2020) }

@Suite("Face ring color")
struct FaceRingTests {
    @Test func eachStateHasItsOwnColor() {
        let rings: [FaceModel.Ring] = [
            face(thermostat(mode: "HEAT")).ring,
            face(thermostat(mode: "COOL", setpoint: #"{"coolCelsius":24.0}"#)).ring,
            face(thermostat(mode: "HEATCOOL", setpoint: #"{"heatCelsius":20.0,"coolCelsius":24.0}"#)).ring,
            face(thermostat(mode: "HEAT", eco: "MANUAL_ECO")).ring,
            face(thermostat(mode: "OFF", setpoint: "{}")).ring,
            face(thermostat(online: false)).ring,
        ]
        #expect(rings == [.heat, .cool, .heatCool, .eco, .off, .offline])
        #expect(Set(rings).count == 6)
    }
}

@Suite("Face setpoint")
struct FaceSetpointTests {
    @Test func fahrenheitStepsOneDegree() throws {
        // 20.0 °C shows as 68 °F; one step up is 69 °F.
        let next = try #require(face(thermostat()).stepped(.heat, by: 1))
        #expect(abs(TemperatureScale.fahrenheit.display(try #require(next.heatC)) - 69) < 0.001)
    }

    @Test func celsiusStepsHalfADegree() throws {
        let next = try #require(face(thermostat(scale: "CELSIUS", setpoint: #"{"heatCelsius":21.5}"#)).stepped(.heat, by: -1))
        #expect(abs(try #require(next.heatC) - 21.0) < 0.001)
    }

    @Test func coolStepsTheCoolPoint() throws {
        let next = try #require(face(thermostat(mode: "COOL", scale: "CELSIUS", setpoint: #"{"coolCelsius":24.0}"#)).stepped(.cool, by: 1))
        #expect(abs(try #require(next.coolC) - 24.5) < 0.001)
    }

    @Test func autoKeepsTheMinimumGap() throws {
        // Heat 21.0 °C, cool 22.5 °C: exactly the 1.5 °C gap. Raising heat pushes cool up.
        let f = face(thermostat(mode: "HEATCOOL", scale: "CELSIUS", setpoint: #"{"heatCelsius":21.0,"coolCelsius":22.5}"#))
        let up = try #require(f.stepped(.heat, by: 1))
        #expect(abs(try #require(up.heatC) - 21.5) < 0.001)
        #expect(abs(try #require(up.coolC) - 23.0) < 0.001)

        let down = try #require(f.stepped(.cool, by: -1))
        #expect(abs(try #require(down.coolC) - 22.0) < 0.001)
        #expect(abs(try #require(down.heatC) - 20.5) < 0.001)
    }

    @Test func notAdjustableWhenOffEcoOrOffline() {
        #expect(face(thermostat(mode: "OFF", setpoint: "{}")).stepped(.heat, by: 1) == nil)
        #expect(face(thermostat(eco: "MANUAL_ECO")).stepped(.heat, by: 1) == nil)
        #expect(face(thermostat(online: false)).stepped(.heat, by: 1) == nil)
        #expect(!face(thermostat(mode: "OFF", setpoint: "{}")).isAdjustable)
        #expect(face(thermostat()).isAdjustable)
    }

    @Test func showsSetpointsAndRoomInDisplayUnits() {
        let f = face(thermostat(mode: "HEATCOOL", scale: "CELSIUS", setpoint: #"{"heatCelsius":20.0,"coolCelsius":24.0}"#))
        #expect(f.heat == 20.0)
        #expect(f.cool == 24.0)
        #expect(f.room == 21.0)
        let eco = face(thermostat(eco: "MANUAL_ECO", scale: "CELSIUS"))
        #expect(eco.heat == 15.5)
        #expect(eco.cool == 26.6)
    }
}

@Suite("Face menu")
struct FaceMenuTests {
    @Test func listsAvailableModesEcoFanAndLooksLike() {
        let f = FaceModel(thermostat: thermostat(mode: "COOL", setpoint: #"{"coolCelsius":24.0}"#), style: .learning)
        #expect(f.menu == [
            .mode(.heat, selected: false),
            .mode(.cool, selected: true),
            .mode(.heatCool, selected: false),
            .mode(.off, selected: false),
            .eco(on: false),
            .fan(running: false),
            .meetingCool(on: false),
            .looksLike(.learning),
        ])
    }

    @Test func meetingCoolShowsWhetherItIsOn() {
        let on = FaceModel(thermostat: thermostat(), style: .nest2020, meetingCool: true)
        #expect(on.menu.contains(.meetingCool(on: true)))
        #expect(face(thermostat()).menu.contains(.meetingCool(on: false)))
    }

    @Test func noMeetingCoolItemWithoutCool() {
        let f = face(thermostat(mode: "HEAT", modes: #"["HEAT","OFF"]"#))
        #expect(!f.menu.contains { if case .meetingCool = $0 { return true } else { return false } })
    }

    @Test func modesComeFromAvailableModes() {
        let f = face(thermostat(mode: "HEAT", modes: #"["HEAT","OFF"]"#))
        #expect(f.menu.contains(.mode(.heat, selected: true)))
        #expect(f.menu.contains(.mode(.off, selected: false)))
        #expect(!f.menu.contains(.mode(.cool, selected: false)))
        #expect(!f.menu.contains(.mode(.heatCool, selected: false)))
    }

    @Test func ecoOnSelectsEcoNotTheMode() {
        let f = face(thermostat(mode: "HEAT", eco: "MANUAL_ECO"))
        #expect(f.menu.contains(.mode(.heat, selected: false)))
        #expect(f.menu.contains(.eco(on: true)))
    }

    @Test func noFanItemWithoutTheFanTrait() {
        let f = face(thermostat(fan: false))
        #expect(!f.menu.contains { if case .fan = $0 { return true } else { return false } })
        #expect(f.menu.last == .looksLike(.nest2020))
    }
}

@Suite("Face style choice")
struct FaceStyleChoiceTests {
    let defaults = UserDefaults(suiteName: "FaceStyleChoiceTests-\(UUID().uuidString)")!

    @Test func defaultsToNest2020() {
        #expect(FaceStyleChoice(defaults: defaults).style(for: "enterprises/p/devices/d1") == .nest2020)
    }

    @Test func storedChoiceReadsBackPerThermostat() {
        let choice = FaceStyleChoice(defaults: defaults)
        choice.set(.learning, for: "enterprises/p/devices/d1")
        choice.set(.e, for: "enterprises/p/devices/d2")
        let again = FaceStyleChoice(defaults: defaults)
        #expect(again.style(for: "enterprises/p/devices/d1") == .learning)
        #expect(again.style(for: "enterprises/p/devices/d2") == .e)
        #expect(again.style(for: "enterprises/p/devices/d3") == .nest2020)
    }
}

@Suite("Meeting cool choice")
struct MeetingCoolChoiceTests {
    let defaults = UserDefaults(suiteName: "MeetingCoolChoiceTests-\(UUID().uuidString)")!

    @Test func offByDefault() {
        let choice = MeetingCoolChoice(defaults: defaults)
        #expect(!choice.isOn(for: "enterprises/p/devices/d1"))
        #expect(choice.thermostatID == nil)
    }

    @Test func turningItOnForOneTurnsItOffForTheOther() {
        let choice = MeetingCoolChoice(defaults: defaults)
        choice.set(true, for: "enterprises/p/devices/d1")
        choice.set(true, for: "enterprises/p/devices/d2")
        #expect(!choice.isOn(for: "enterprises/p/devices/d1"))
        #expect(choice.isOn(for: "enterprises/p/devices/d2"))
    }

    @Test func turningItOffLeavesItOffEverywhere() {
        let choice = MeetingCoolChoice(defaults: defaults)
        choice.set(true, for: "enterprises/p/devices/d1")
        choice.set(false, for: "enterprises/p/devices/d2")
        #expect(choice.isOn(for: "enterprises/p/devices/d1"))
        choice.set(false, for: "enterprises/p/devices/d1")
        #expect(choice.thermostatID == nil)
    }

    @Test func choiceSurvivesANewInstance() {
        MeetingCoolChoice(defaults: defaults).set(true, for: "enterprises/p/devices/d2")
        let again = MeetingCoolChoice(defaults: defaults)
        #expect(again.isOn(for: "enterprises/p/devices/d2"))
        #expect(!again.isOn(for: "enterprises/p/devices/d1"))
    }
}
