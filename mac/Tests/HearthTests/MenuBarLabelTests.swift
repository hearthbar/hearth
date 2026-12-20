import AppKit
import Foundation
import SwiftUI
import Testing
@testable import Hearth

private func thermostat(mode: String = "HEAT", hvac: String = "OFF", eco: String = "OFF",
                        online: Bool = true) -> Thermostat {
    let json = """
    {"name":"enterprises/p/devices/d1","type":"sdm.devices.types.THERMOSTAT","traits":{
     "sdm.devices.traits.Connectivity":{"status":"\(online ? "ONLINE" : "OFFLINE")"},
     "sdm.devices.traits.ThermostatMode":{"availableModes":["HEAT","COOL","HEATCOOL","OFF"],"mode":"\(mode)"},
     "sdm.devices.traits.ThermostatEco":{"availableModes":["OFF","MANUAL_ECO"],"mode":"\(eco)","heatCelsius":15.5,"coolCelsius":26.6},
     "sdm.devices.traits.ThermostatHvac":{"status":"\(hvac)"},
     "sdm.devices.traits.Settings":{"temperatureScale":"FAHRENHEIT"},
     "sdm.devices.traits.ThermostatTemperatureSetpoint":{"heatCelsius":21.0,"coolCelsius":24.0},
     "sdm.devices.traits.Temperature":{"ambientTemperatureCelsius":20.0}}}
    """
    return Thermostat(device: try! JSONDecoder().decode(SDMDevice.self, from: Data(json.utf8)))
}

private func status(_ t: Thermostat) -> FaceModel.Status { FaceModel(thermostat: t, style: .nest2020).status }

@Suite("Menu bar state word")
struct MenuBarStateTests {
    @Test func runningWinsThenEcoThenOffThenIdle() {
        #expect(status(thermostat(mode: "HEAT", hvac: "HEATING")) == .heating)
        #expect(status(thermostat(mode: "COOL", hvac: "COOLING")) == .cooling)
        #expect(status(thermostat(mode: "HEATCOOL", hvac: "HEATING", eco: "MANUAL_ECO")) == .heating)
        #expect(status(thermostat(mode: "HEAT", eco: "MANUAL_ECO")) == .eco)
        #expect(status(thermostat(mode: "OFF", eco: "MANUAL_ECO")) == .eco)
        #expect(status(thermostat(mode: "OFF")) == .off)
        #expect(status(thermostat(mode: "HEAT")) == .idle)
        #expect(status(thermostat(mode: "HEATCOOL")) == .idle)
    }

    @Test func offlineWinsOverEveryLastKnownState() {
        #expect(status(thermostat(mode: "HEAT", hvac: "HEATING", online: false)) == .offline)
        #expect(status(thermostat(mode: "COOL", hvac: "COOLING", online: false)) == .offline)
        #expect(status(thermostat(eco: "MANUAL_ECO", online: false)) == .offline)
        #expect(status(thermostat(mode: "OFF", online: false)) == .offline)
    }

    @Test func wordsReadAsTheSpecNamesThem() {
        let words = [FaceModel.Status.heating, .cooling, .eco, .idle, .off, .offline].map(\.word)
        #expect(words == ["Heating", "Cooling", "Eco", "Idle", "Off", "Offline"])
    }
}

/// Hue in degrees and saturation of a color, in sRGB.
private func hueAndSaturation(_ color: Color) -> (hue: Double, saturation: Double) {
    let c = NSColor(color).usingColorSpace(.sRGB)!
    return (c.hueComponent * 360, c.saturationComponent)
}

@Suite("Menu bar state color")
struct MenuBarStateColorTests {
    @Test func heatingIsOrangeCoolingBlueEcoGreen() {
        let heating = hueAndSaturation(FacePalette.status(.heating))
        let cooling = hueAndSaturation(FacePalette.status(.cooling))
        let eco = hueAndSaturation(FacePalette.status(.eco))
        #expect((15...45).contains(heating.hue) && heating.saturation > 0.5)
        #expect((195...235).contains(cooling.hue) && cooling.saturation > 0.5)
        #expect((95...160).contains(eco.hue) && eco.saturation > 0.4)
    }

    @Test func idleOffAndOfflineAreGray() {
        #expect(hueAndSaturation(FacePalette.status(.idle)).saturation < 0.05)
        #expect(hueAndSaturation(FacePalette.status(.off)).saturation < 0.05)
        #expect(hueAndSaturation(FacePalette.status(.offline)).saturation < 0.05)
    }
}

@Suite("Menu bar label content")
struct MenuBarContentTests {
    @Test func noThermostatShowsThePlainThermometer() {
        #expect(MenuBarContent(thermostat: nil) == .thermometer)
    }

    @Test func heatShowsTheRoomThenTheHeatSetPointThenTheStateWord() {
        #expect(MenuBarContent(thermostat: thermostat(hvac: "HEATING")) == .reading(temperature: "68° \u{2192} 70°", status: .heating))
        #expect(MenuBarContent(thermostat: thermostat()) == .reading(temperature: "68° \u{2192} 70°", status: .idle))
    }

    @Test func coolShowsTheCoolSetPoint() {
        #expect(MenuBarContent(thermostat: thermostat(mode: "COOL", hvac: "COOLING")) == .reading(temperature: "68° \u{2192} 75°", status: .cooling))
    }

    @Test func heatCoolShowsTheRange() {
        #expect(MenuBarContent(thermostat: thermostat(mode: "HEATCOOL")) == .reading(temperature: "68° \u{2192} 70\u{2013}75°", status: .idle))
    }

    @Test func ecoShowsEcoSetPoints() {
        #expect(MenuBarContent(thermostat: thermostat(mode: "HEAT", eco: "MANUAL_ECO")) == .reading(temperature: "68° \u{2192} 60\u{2013}80°", status: .eco))
        #expect(MenuBarContent(thermostat: thermostat(mode: "OFF", eco: "MANUAL_ECO")) == .reading(temperature: "68° \u{2192} 60\u{2013}80°", status: .eco))
    }

    @Test func offShowsTheRoomTemperature() {
        #expect(MenuBarContent(thermostat: thermostat(mode: "OFF")) == .reading(temperature: "68°", status: .off))
    }

    @Test func offlineKeepsTheLastRoomTemperature() {
        #expect(MenuBarContent(thermostat: thermostat(hvac: "HEATING", online: false)) == .reading(temperature: "68°", status: .offline))
        #expect(MenuBarContent(thermostat: thermostat(eco: "MANUAL_ECO", online: false)) == .reading(temperature: "68°", status: .offline))
    }
}

/// Opaque pixels of an image, as sRGB colors.
private func inkColors(_ image: NSImage) -> [NSColor] {
    let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil)!
    let w = cg.width, h = cg.height
    var bytes = [UInt8](repeating: 0, count: w * h * 4)
    let ctx = CGContext(data: &bytes, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
    return stride(from: 0, to: bytes.count, by: 4).compactMap { i in
        guard bytes[i + 3] > 240 else { return nil }
        return NSColor(srgbRed: Double(bytes[i]) / 255, green: Double(bytes[i + 1]) / 255,
                       blue: Double(bytes[i + 2]) / 255, alpha: 1)
    }
}

@Suite("Menu bar state word image")
@MainActor
struct StatusWordImageTests {
    private static let all: [FaceModel.Status] = [.heating, .cooling, .eco, .idle, .off, .offline]

    @Test func fitsTheMenuBarAndKeepsItsColor() {
        for status in Self.all {
            let image = StatusWord.image(status)
            #expect(!image.isTemplate)
            #expect((10...22).contains(image.size.height), "\(status)")
            #expect(image.size.width > image.size.height, "\(status)")
        }
    }

    @Test func wordIsDrawnInItsStateColor() {
        for status in Self.all {
            let want = NSColor(FacePalette.status(status)).usingColorSpace(.sRGB)!
            let ink = inkColors(StatusWord.image(status))
            let matching = ink.filter {
                abs($0.redComponent - want.redComponent) < 0.06 && abs($0.greenComponent - want.greenComponent) < 0.06
                    && abs($0.blueComponent - want.blueComponent) < 0.06
            }
            #expect(matching.count >= 20, "\(status): \(matching.count) of \(ink.count)")
            #expect(matching.count == ink.count, "\(status): only the word's color is drawn")
        }
    }
}
