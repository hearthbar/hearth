import Foundation
import Testing
@testable import Hearth

private func thermostat(mode: String = "HEAT", eco: String = "OFF", fan: Bool = true,
                        id: String = "enterprises/p/devices/d1") -> Thermostat {
    let json = """
    {"name":"\(id)","type":"sdm.devices.types.THERMOSTAT","traits":{
     "sdm.devices.traits.Connectivity":{"status":"ONLINE"},
     \(fan ? #""sdm.devices.traits.Fan":{"timerMode":"OFF"},"# : "")
     "sdm.devices.traits.ThermostatMode":{"availableModes":["HEAT","COOL","HEATCOOL","OFF"],"mode":"\(mode)"},
     "sdm.devices.traits.ThermostatEco":{"availableModes":["OFF","MANUAL_ECO"],"mode":"\(eco)","heatCelsius":15.5,"coolCelsius":26.6},
     "sdm.devices.traits.Settings":{"temperatureScale":"FAHRENHEIT"},
     "sdm.devices.traits.ThermostatTemperatureSetpoint":{"heatCelsius":20.0},
     "sdm.devices.traits.Temperature":{"ambientTemperatureCelsius":21.0}}}
    """
    return Thermostat(device: try! JSONDecoder().decode(SDMDevice.self, from: Data(json.utf8)))
}

/// Records what the menu sends to the store.
private final class MenuSpy: FaceMenuSink {
    var calls: [String] = []
    func setMode(_ mode: ThermostatMode) { calls.append("mode \(mode.rawValue)") }
    func setEco(_ on: Bool) { calls.append("eco \(on)") }
    func setFan(minutes: Int?) { calls.append("fan \(minutes.map(String.init) ?? "stop")") }
}

@Suite("Face menu overlay")
@MainActor
struct FaceMenuOverlayTests {
    let defaults = UserDefaults(suiteName: "FaceMenuTests-\(UUID().uuidString)")!

    private func model(_ t: Thermostat = thermostat()) -> FaceModel {
        FaceModel(thermostat: t, style: FaceStyleChoice(defaults: defaults).style(for: t.id),
                  meetingCool: MeetingCoolChoice(defaults: defaults).isOn(for: t.id))
    }

    // MARK: Opening

    @Test func startsClosed() {
        #expect(!FaceMenu().isOpen)
    }

    @Test func clickingTheFaceOpensTheMainList() {
        var menu = FaceMenu()
        menu.clickFace()
        #expect(menu.isOpen)
        #expect(menu.page == .main)
    }

    @Test func mainListShowsTheItemsFaceModelLists() {
        var menu = FaceMenu()
        menu.clickFace()
        #expect(menu.items(for: model()) == [
            .mode(.heat, selected: true), .mode(.cool, selected: false),
            .mode(.heatCool, selected: false), .mode(.off, selected: false),
            .eco(on: false), .fan(running: false), .meetingCool(on: false), .looksLike(.nest2020),
        ])
    }

    @Test func mainListWithoutAFanHasNoFanItem() {
        var menu = FaceMenu()
        menu.clickFace()
        #expect(!menu.items(for: model(thermostat(fan: false))).contains(.fan(running: false)))
    }

    @Test func closedMenuShowsNothing() {
        #expect(FaceMenu().items(for: model()).isEmpty)
    }

    // MARK: Choosing

    @Test func choosingAModeCallsSetMode() {
        let spy = MenuSpy()
        var menu = FaceMenu()
        menu.clickFace()
        menu.choose(.mode(.cool), for: model(), sink: spy, styles: FaceStyleChoice(defaults: defaults))
        #expect(spy.calls == ["mode COOL"])
        #expect(!menu.isOpen)
    }

    @Test func choosingEcoCallsSetEco() {
        let spy = MenuSpy()
        var menu = FaceMenu()
        menu.clickFace()
        menu.choose(.eco(true), for: model(), sink: spy, styles: FaceStyleChoice(defaults: defaults))
        #expect(spy.calls == ["eco true"])
    }

    @Test func choosingAFanDurationCallsSetFan() {
        let spy = MenuSpy()
        var menu = FaceMenu()
        menu.clickFace()
        menu.show(.fan)
        menu.choose(.fan(minutes: 60), for: model(), sink: spy, styles: FaceStyleChoice(defaults: defaults))
        #expect(spy.calls == ["fan 60"])
        #expect(!menu.isOpen)
    }

    @Test func stoppingTheFanCallsSetFanWithNoDuration() {
        let spy = MenuSpy()
        var menu = FaceMenu()
        menu.clickFace()
        menu.choose(.fan(minutes: nil), for: model(), sink: spy, styles: FaceStyleChoice(defaults: defaults))
        #expect(spy.calls == ["fan stop"])
    }

    @Test func fanDurationsMatchTheDevice() {
        #expect(FaceMenu.fanMinutes == [15, 30, 60, 120, 240, 480, 720])
    }

    // MARK: Looks like

    @Test func looksLikeStoresTheChoiceForTheSelectedThermostatAndTheFaceChanges() {
        let spy = MenuSpy()
        let styles = FaceStyleChoice(defaults: defaults)
        let t = thermostat()
        var menu = FaceMenu()
        menu.clickFace()
        menu.show(.looksLike)
        menu.choose(.looksLike(.learning), for: model(t), sink: spy, styles: styles)
        #expect(styles.style(for: t.id) == .learning)
        #expect(styles.style(for: "enterprises/p/devices/other") == .nest2020)
        #expect(model(t).style == .learning)
        #expect(model(t).menu.last == .looksLike(.learning))
        #expect(spy.calls.isEmpty)
        #expect(!menu.isOpen)
    }

    @Test func looksLikeListsEveryFaceWithItsName() {
        #expect(FaceStyle.allCases.map(\.title) == ["Nest Thermostat", "Learning Thermostat", "Thermostat E"])
    }

    // MARK: Cool during meetings

    @Test func coolDuringMeetingsIsOnForAtMostOneThermostat() {
        let spy = MenuSpy()
        let styles = FaceStyleChoice(defaults: defaults)
        let meetingCool = MeetingCoolChoice(defaults: defaults)
        let one = thermostat(), two = thermostat(id: "enterprises/p/devices/d2")
        var menu = FaceMenu()
        menu.clickFace()
        menu.choose(.meetingCool(true), for: model(one), sink: spy, styles: styles, meetingCool: meetingCool)
        #expect(model(one).menu.contains(.meetingCool(on: true)))
        #expect(model(two).menu.contains(.meetingCool(on: false)))
        #expect(!menu.isOpen)

        menu.clickFace()
        menu.choose(.meetingCool(true), for: model(two), sink: spy, styles: styles, meetingCool: meetingCool)
        #expect(model(one).menu.contains(.meetingCool(on: false)))
        #expect(model(two).menu.contains(.meetingCool(on: true)))

        menu.clickFace()
        menu.choose(.meetingCool(false), for: model(two), sink: spy, styles: styles, meetingCool: meetingCool)
        #expect(model(two).menu.contains(.meetingCool(on: false)))
        #expect(spy.calls.isEmpty)
    }

    // MARK: Closing

    @Test func escapeClosesTheMenu() {
        var menu = FaceMenu()
        menu.clickFace()
        menu.show(.looksLike)
        menu.escape()
        #expect(!menu.isOpen)
        #expect(menu.page == .main)
    }

    @Test func clickingOutsideClosesTheMenu() {
        var menu = FaceMenu()
        menu.clickFace()
        menu.clickOutside()
        #expect(!menu.isOpen)
    }

    @Test func closingThePopoverClosesTheMenuOnItsMainPage() {
        var menu = FaceMenu()
        menu.clickFace()
        menu.show(.fan)
        menu.popoverClosed()
        #expect(!menu.isOpen)
        #expect(menu.items(for: model()).isEmpty)
        menu.clickFace()
        #expect(menu.page == .main)
    }

    @Test func theStoreTakesMenuChoices() {
        // A type check: touching ThermostatStore.shared reads the Keychain.
        let _: any FaceMenuSink.Type = ThermostatStore.self
    }
}
