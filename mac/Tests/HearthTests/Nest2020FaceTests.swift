import CoreGraphics
import Foundation
import SwiftUI
import Testing
@testable import Hearth

private func thermostat(mode: String = "HEAT", eco: String = "OFF", online: Bool = true,
                        scale: String = "FAHRENHEIT", setpoint: String = #"{"heatCelsius":20.0}"#) -> Thermostat {
    let json = """
    {"name":"enterprises/p/devices/d1","type":"sdm.devices.types.THERMOSTAT","traits":{
     "sdm.devices.traits.Connectivity":{"status":"\(online ? "ONLINE" : "OFFLINE")"},
     "sdm.devices.traits.ThermostatMode":{"availableModes":["HEAT","COOL","HEATCOOL","OFF"],"mode":"\(mode)"},
     "sdm.devices.traits.ThermostatEco":{"availableModes":["OFF","MANUAL_ECO"],"mode":"\(eco)","heatCelsius":15.5,"coolCelsius":26.6},
     "sdm.devices.traits.Settings":{"temperatureScale":"\(scale)"},
     "sdm.devices.traits.ThermostatTemperatureSetpoint":\(setpoint),
     "sdm.devices.traits.Temperature":{"ambientTemperatureCelsius":21.0}}}
    """
    return Thermostat(device: try! JSONDecoder().decode(SDMDevice.self, from: Data(json.utf8)))
}

private func face(_ t: Thermostat) -> FaceModel { FaceModel(thermostat: t, style: .nest2020) }

/// Records what the face sends to the store.
private final class SinkSpy: SetpointSink {
    var sent: [(heatC: Double?, coolC: Double?)] = []
    func setTargets(heatC: Double?, coolC: Double?) { sent.append((heatC, coolC)) }
}

private func f(_ celsius: Double?) -> Double? { celsius.map(TemperatureScale.fahrenheit.display) }

@Suite("2020 dial")
struct DialTests {
    // The ring sweeps 270° clockwise from lower left (135°) to lower right (45°), colder to warmer.
    let dial = Dial(scale: .fahrenheit, size: CGSize(width: 200, height: 200))

    @Test func middleOfTheRangeIsAtTheTop() {
        #expect(abs(dial.angle(for: 70) - 270) < 0.001)
    }

    @Test func endsSitLowerLeftAndLowerRight() {
        #expect(abs(dial.angle(for: 50) - 135) < 0.001)
        #expect(abs(dial.angle(for: 90) - 405) < 0.001)
    }

    @Test func pointAboveTheCenterReadsTheMiddle() {
        #expect(abs(dial.value(at: CGPoint(x: 100, y: 10)) - 70) < 0.001)
    }

    @Test func pointToTheRightReadsWarmer() {
        // 0° is east, 225° into the 270° sweep: 50 + 40 × 225/270.
        #expect(abs(dial.value(at: CGPoint(x: 190, y: 100)) - 83.333) < 0.001)
    }

    @Test func gapAtTheBottomSnapsToTheNearerEnd() {
        #expect(dial.value(at: CGPoint(x: 95, y: 190)) == 50)
        #expect(dial.value(at: CGPoint(x: 105, y: 190)) == 90)
    }
}

@Suite("2020 face controls")
@MainActor
struct FaceControlsTests {
    @Test func arrowUpRaisesHeatOneDegree() throws {
        let spy = SinkSpy()
        FaceControls(model: face(thermostat()), sink: spy).step(1)
        let heat = try #require(f(spy.sent.first?.heatC))
        #expect(abs(heat - 69) < 0.001)
    }

    @Test func arrowDownLowersCool() throws {
        let spy = SinkSpy()
        FaceControls(model: face(thermostat(mode: "COOL", setpoint: #"{"coolCelsius":24.0}"#)), sink: spy).step(-1)
        // 24 °C shows as 75 °F.
        let cool = try #require(f(spy.sent.first?.coolC))
        #expect(abs(cool - 74) < 0.001)
    }

    @Test func smallScrollsAddUpToOneStep() throws {
        let spy = SinkSpy()
        var scroll = ScrollSteps()
        let controls = FaceControls(model: face(thermostat()), sink: spy)
        for _ in 0..<2 { if let d = scroll.add(3) { controls.step(d) } }
        #expect(spy.sent.count == 1)
        let heat = try #require(f(spy.sent.first?.heatC))
        #expect(abs(heat - 69) < 0.001)
    }

    @Test func scrollBelowTheThresholdSendsNothing() {
        var scroll = ScrollSteps()
        #expect(scroll.add(2) == nil)
        #expect(scroll.add(-1) == nil)
    }

    @Test func scrollDownStepsDown() {
        var scroll = ScrollSteps()
        #expect(scroll.add(-8) == -1)
    }

    @Test func dragOnTheRingSetsHeatWhereItLands() throws {
        let spy = SinkSpy()
        let dial = Dial(scale: .fahrenheit, size: CGSize(width: 200, height: 200))
        let controls = FaceControls(model: face(thermostat()), sink: spy)
        controls.drag(to: CGPoint(x: 100, y: 10), on: dial, handle: .heat)
        let heat = try #require(f(spy.sent.first?.heatC))
        #expect(abs(heat - 70) < 0.001)
    }

    @Test func dragHeatInAutoPushesCool() throws {
        // Heat 68 °F, cool 74 °F. Drag heat to 74: cool moves up by the 1.5 °C gap.
        let spy = SinkSpy()
        let t = thermostat(mode: "HEATCOOL", setpoint: #"{"heatCelsius":20.0,"coolCelsius":23.333}"#)
        let dial = Dial(scale: .fahrenheit, size: CGSize(width: 200, height: 200))
        let at74 = dial.point(for: 74, radius: 90)
        FaceControls(model: face(t), sink: spy).drag(to: at74, on: dial, handle: .heat)
        let sent = try #require(spy.sent.first)
        #expect(abs(try #require(f(sent.heatC)) - 74) < 0.001)
        #expect(abs(try #require(sent.coolC) - (TemperatureScale.fahrenheit.celsius(74) + 1.5)) < 0.001)
    }

    @Test func nearestHandleInAuto() {
        let t = thermostat(mode: "HEATCOOL", setpoint: #"{"heatCelsius":20.0,"coolCelsius":23.333}"#)
        let controls = FaceControls(model: face(t), sink: SinkSpy())
        #expect(controls.handle(near: 66) == .heat)
        #expect(controls.handle(near: 77) == .cool)
    }

    @Test func ecoAndOffIgnoreInput() {
        let spy = SinkSpy()
        let dial = Dial(scale: .fahrenheit, size: CGSize(width: 200, height: 200))
        for t in [thermostat(eco: "MANUAL_ECO"), thermostat(mode: "OFF", setpoint: "{}"), thermostat(online: false)] {
            let controls = FaceControls(model: face(t), sink: spy)
            controls.step(1)
            controls.drag(to: CGPoint(x: 100, y: 10), on: dial, handle: .heat)
        }
        #expect(spy.sent.isEmpty)
    }

    @Test func openMenuHoldsTheSetpoint() {
        // While the face menu is open, arrow keys, scroll and drag on the ring send nothing.
        let spy = SinkSpy()
        let dial = Dial(scale: .fahrenheit, size: CGSize(width: 200, height: 200))
        let t = thermostat(mode: "HEATCOOL", setpoint: #"{"heatCelsius":20.0,"coolCelsius":23.333}"#)
        for model in [face(thermostat()), face(t)] {
            let controls = FaceControls(model: model, sink: spy, menuOpen: true)
            controls.step(1)
            controls.step(-1, handle: .cool)
            var scroll = ScrollSteps()
            if let d = scroll.add(8) { controls.step(d) }
            controls.drag(to: CGPoint(x: 100, y: 10), on: dial, handle: .heat)
        }
        #expect(spy.sent.isEmpty)
    }

    @Test func theStoreTakesSetpoints() {
        // A type check: touching ThermostatStore.shared reads the Keychain.
        let _: any SetpointSink.Type = ThermostatStore.self
    }
}

@Suite("2020 face color")
struct FacePaletteTests {
    @Test func eachRingHasItsOwnColor() {
        let rings: [FaceModel.Ring] = [.heat, .cool, .heatCool, .eco, .off, .offline]
        let colors = rings.map(FacePalette.ring)
        #expect(Set(colors.map { "\($0)" }).count == rings.count)
    }

    @Test func colorFollowsTheModel() {
        #expect(FacePalette.ring(face(thermostat()).ring) == FacePalette.ring(.heat))
        #expect(FacePalette.ring(face(thermostat(eco: "MANUAL_ECO")).ring) == FacePalette.ring(.eco))
        #expect(FacePalette.ring(face(thermostat(mode: "COOL", setpoint: #"{"coolCelsius":24.0}"#)).ring) == FacePalette.ring(.cool))
    }
}
