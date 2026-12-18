import CoreGraphics
import Foundation
import Testing
@testable import Hearth

private func thermostat(mode: String = "HEAT", setpoint: String = #"{"heatCelsius":20.0}"#) -> Thermostat {
    let json = """
    {"name":"enterprises/p/devices/d1","type":"sdm.devices.types.THERMOSTAT","traits":{
     "sdm.devices.traits.Connectivity":{"status":"ONLINE"},
     "sdm.devices.traits.Fan":{"timerMode":"OFF"},
     "sdm.devices.traits.ThermostatMode":{"availableModes":["HEAT","COOL","HEATCOOL","OFF"],"mode":"\(mode)"},
     "sdm.devices.traits.ThermostatEco":{"availableModes":["OFF","MANUAL_ECO"],"mode":"OFF","heatCelsius":15.5,"coolCelsius":26.6},
     "sdm.devices.traits.Settings":{"temperatureScale":"FAHRENHEIT"},
     "sdm.devices.traits.ThermostatTemperatureSetpoint":\(setpoint),
     "sdm.devices.traits.Temperature":{"ambientTemperatureCelsius":21.0}}}
    """
    return Thermostat(device: try! JSONDecoder().decode(SDMDevice.self, from: Data(json.utf8)))
}

/// Records what a face sends to the store.
private final class SinkSpy: SetpointSink {
    var sent: [(heatC: Double?, coolC: Double?)] = []
    func setTargets(heatC: Double?, coolC: Double?) { sent.append((heatC, coolC)) }
}

@Suite("Learning face")
@MainActor
struct LearningFaceTests {
    @Test func learningStyleDrawsTheLearningFace() {
        #expect(FaceStyle.learning.drawn == .learning)
        #expect(FaceStyle.nest2020.drawn == .nest2020)
    }

    @Test func menuOpensOnTheLearningDisplay() {
        #expect(FaceCard.display(for: .learning) == LearningFace.display)
        #expect(FaceCard.display(for: .nest2020) == Nest2020Face.display)
    }

    @Test func sameInputsAsThe2020Face() {
        // Arrow steps, a scroll past the threshold and a ring drag send the same setpoints from both faces.
        let auto = thermostat(mode: "HEATCOOL", setpoint: #"{"heatCelsius":20.0,"coolCelsius":23.333}"#)
        let dial = Dial(scale: .fahrenheit, size: CGSize(width: 200, height: 200))
        func inputs(_ style: FaceStyle, menuOpen: Bool = false) -> [[Double?]] {
            let spy = SinkSpy()
            for t in [thermostat(), auto] {
                let controls = FaceControls(model: FaceModel(thermostat: t, style: style), sink: spy, menuOpen: menuOpen)
                controls.step(1)
                controls.step(-1, handle: .cool)
                var scroll = ScrollSteps()
                if let d = scroll.add(8) { controls.step(d) }
                controls.drag(to: CGPoint(x: 100, y: 10), on: dial, handle: .heat)
            }
            return spy.sent.map { [$0.heatC, $0.coolC] }
        }
        let learning = inputs(.learning)
        #expect(learning.count == 7)
        #expect(learning == inputs(.nest2020))
        #expect(inputs(.learning, menuOpen: true).isEmpty)
    }

    @Test func sameMenuAsThe2020Face() {
        let t = thermostat()
        let learning = FaceModel(thermostat: t, style: .learning).menu
        #expect(learning == [.mode(.heat, selected: true), .mode(.cool, selected: false),
                             .mode(.heatCool, selected: false), .mode(.off, selected: false),
                             .eco(on: false), .fan(running: false), .meetingCool(on: false), .looksLike(.learning)])
        var menu = FaceMenu()
        menu.clickFace()
        #expect(menu.items(for: FaceModel(thermostat: t, style: .learning)) == learning)
    }
}
