import Foundation

/// Which Nest model a thermostat's face is drawn after. The SDM API can't tell, so the user picks.
enum FaceStyle: String, CaseIterable, Identifiable {
    case nest2020
    case learning
    case e

    static let standard: FaceStyle = .nest2020

    var id: String { rawValue }

    /// The face the popover draws for this style. Every style has its own.
    var drawn: FaceStyle { self }
}

/// The face chosen for each thermostat, by thermostat id.
struct FaceStyleChoice {
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    private func key(_ id: String) -> String { "faceStyle.\(id)" }

    func style(for id: String) -> FaceStyle {
        defaults.string(forKey: key(id)).flatMap(FaceStyle.init(rawValue:)) ?? .standard
    }

    func set(_ style: FaceStyle, for id: String) {
        defaults.set(style.rawValue, forKey: key(id))
    }
}

/// The thermostat that cools during meetings. One key, so it is on for at most one thermostat.
struct MeetingCoolChoice {
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    private static let key = "meetingCool.thermostat"

    var thermostatID: String? { defaults.string(forKey: Self.key) }

    func isOn(for id: String) -> Bool { thermostatID == id }

    /// Turning it on for one thermostat turns it off for any other.
    func set(_ on: Bool, for id: String) {
        if on {
            defaults.set(id, forKey: Self.key)
        } else if isOn(for: id) {
            defaults.removeObject(forKey: Self.key)
        }
    }
}

/// What a face shows and allows for one thermostat. Views draw it; it holds no SwiftUI.
struct FaceModel {
    enum Ring: Hashable { case heat, cool, heatCool, eco, off, offline }
    enum Handle { case heat, cool }

    enum MenuItem: Equatable {
        case mode(ThermostatMode, selected: Bool)
        case eco(on: Bool)
        case fan(running: Bool)
        case meetingCool(on: Bool)
        case looksLike(FaceStyle)
    }

    let thermostat: Thermostat
    let style: FaceStyle
    /// Whether this thermostat cools during meetings.
    var meetingCool = false

    private var t: Thermostat { thermostat }
    private var scale: TemperatureScale { t.scale }

    var ring: Ring {
        guard t.isOnline else { return .offline }
        if t.ecoOn { return .eco }
        switch t.mode {
        case .heat: return .heat
        case .cool: return .cool
        case .heatCool: return .heatCool
        case .off: return .off
        }
    }

    /// What the system is doing, as the menu bar label names it.
    enum Status: Equatable {
        case heating, cooling, eco, idle, off, offline

        var word: String {
            switch self {
            case .heating: return "Heating"
            case .cooling: return "Cooling"
            case .eco: return "Eco"
            case .idle: return "Idle"
            case .off: return "Off"
            case .offline: return "Offline"
            }
        }
    }

    /// Offline wins, so a stale state never shows. Then running over Eco, Eco over off, off over idle.
    var status: Status {
        guard t.isOnline else { return .offline }
        switch t.hvac {
        case .heating: return .heating
        case .cooling: return .cooling
        case .off: break
        }
        if t.ecoOn { return .eco }
        return t.mode == .off ? .off : .idle
    }

    var isAdjustable: Bool { t.isOnline && !t.ecoOn && t.mode != .off }

    /// The setpoints the user can move in the current mode.
    var handles: [Handle] {
        guard isAdjustable else { return [] }
        switch t.mode {
        case .heat: return [.heat]
        case .cool: return [.cool]
        case .heatCool: return [.heat, .cool]
        case .off: return []
        }
    }

    /// Heat setpoint shown, in display units: Eco's while Eco is on, else the one in use.
    var heat: Double? { shown(eco: t.ecoHeatC, live: t.heatC, handle: .heat) }

    /// Cool setpoint shown, in display units.
    var cool: Double? { shown(eco: t.ecoCoolC, live: t.coolC, handle: .cool) }

    /// Room temperature in display units.
    var room: Double? { t.isOnline ? t.ambientC.map(scale.display) : nil }

    private func shown(eco: Double?, live: Double?, handle: Handle) -> Double? {
        guard t.isOnline else { return nil }
        if t.ecoOn { return eco.map(scale.display) }
        return handles.contains(handle) ? live.map { scale.snap(scale.display($0)) } : nil
    }

    // MARK: Setting

    /// Nest's minimum Auto gap in display degrees.
    private var gap: Double { scale.display(TemperatureScale.rangeGapC) - scale.display(0) }

    private var limitsC: ClosedRange<Double> {
        scale.celsius(scale.range.lowerBound)...scale.celsius(scale.range.upperBound)
    }

    /// Keeps a setpoint inside the Nest limits. In Auto it stops a gap short of the far end.
    private func limited(_ value: Double, for h: Handle) -> Double {
        var lo = scale.range.lowerBound, hi = scale.range.upperBound
        if t.mode == .heatCool {
            if h == .heat { hi -= gap } else { lo += gap }
        }
        return min(max(value, lo), hi)
    }

    /// The Celsius setpoints after moving `handle` one display step, pushing the other one in Auto.
    /// Nil when the face can't be adjusted or `handle` isn't in use.
    func stepped(_ handle: Handle, by direction: Double) -> (heatC: Double?, coolC: Double?)? {
        guard handles.contains(handle), let c = handle == .heat ? t.heatC : t.coolC else { return nil }
        let v = limited(scale.snap(scale.display(scale.nudged(c, by: direction))), for: handle)
        return set(scale.celsius(v), handle)
    }

    /// The Celsius setpoints after dragging `handle` to a display temperature, snapped and limited.
    /// Nil when the face can't be adjusted or `handle` isn't in use.
    func dragged(_ handle: Handle, to display: Double) -> (heatC: Double?, coolC: Double?)? {
        guard handles.contains(handle) else { return nil }
        return set(scale.celsius(limited(scale.snap(display), for: handle)), handle)
    }

    /// The Celsius setpoints after moving `handle` to `celsius`, pushing the other one in Auto.
    func set(_ celsius: Double, _ handle: Handle) -> (heatC: Double?, coolC: Double?) {
        switch (handle, t.mode) {
        case (.heat, .heatCool):
            let p = SetpointRules.pushHeat(celsius, cool: t.coolC, limitsC: limitsC)
            return (p.heat, p.cool)
        case (.cool, .heatCool):
            let p = SetpointRules.pushCool(celsius, heat: t.heatC, limitsC: limitsC)
            return (p.heat, p.cool)
        case (.heat, _):
            return (celsius, t.coolC)
        case (.cool, _):
            return (t.heatC, celsius)
        }
    }

    // MARK: Menu

    var menu: [MenuItem] {
        var items = t.availableModes.map { MenuItem.mode($0, selected: !t.ecoOn && t.mode == $0) }
        if t.ecoAvailable { items.append(.eco(on: t.ecoOn)) }
        if t.hasFan { items.append(.fan(running: t.fanRunning)) }
        if t.availableModes.contains(.cool) { items.append(.meetingCool(on: meetingCool)) }
        items.append(.looksLike(style))
        return items
    }
}
