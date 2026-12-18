import Foundation

/// One command to send to the thermostat.
enum MeetingCoolChange: Equatable {
    case setMode(ThermostatMode)
    case setHeat(Double)
    case setCool(Double)
    case setRange(heat: Double, cool: Double)
}

/// The state from before a meeting, plus what Hearth set at its start so a hand change can be told apart.
struct MeetingCoolSaved: Codable, Equatable {
    var thermostatID: String
    var mode: String
    var heatC: Double?
    var coolC: Double?
    var sentMode: String
    var sentHeatC: Double?
    var sentCoolC: Double?
}

/// Works out what to send at meeting start and end. Saves the state from before the meeting
/// in UserDefaults so a revert still happens after a quit or sleep.
final class MeetingCoolPlanner {
    /// Room temperature minus 2°F.
    static let offsetC = 2.0 * 5 / 9
    /// How far a setpoint can drift from what Hearth sent before it counts as a hand change.
    static let toleranceC = 0.3
    static let key = "meetingCoolSaved"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var saved: MeetingCoolSaved? {
        get { defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(MeetingCoolSaved.self, from: $0) } }
        set {
            if let newValue, let data = try? JSONEncoder().encode(newValue) {
                defaults.set(data, forKey: Self.key)
            } else {
                defaults.removeObject(forKey: Self.key)
            }
        }
    }

    /// Changes for meeting start. Empty when there is nothing to do; nothing is saved then.
    func start(_ t: Thermostat) -> [MeetingCoolChange] {
        guard saved == nil, t.isOnline, !t.ecoOn, let ambientC = t.ambientC else { return [] }
        let limits = t.scale.celsius(t.scale.range.lowerBound)...t.scale.celsius(t.scale.range.upperBound)
        let target = min(max(t.scale.celsius(t.scale.snap(t.scale.display(ambientC - Self.offsetC))),
                             limits.lowerBound), limits.upperBound)

        var changes: [MeetingCoolChange]
        var sentHeat = t.heatC
        let sentMode: ThermostatMode
        switch t.mode {
        case .cool:
            if let cool = t.coolC, cool <= target { return [] }
            changes = [.setCool(target)]
            sentMode = .cool
        case .heatCool:
            if let cool = t.coolC, cool <= target { return [] }
            let pushed = SetpointRules.pushCool(target, heat: t.heatC, limitsC: limits)
            sentHeat = pushed.heat
            changes = pushed.heat.map { [.setRange(heat: $0, cool: pushed.cool)] } ?? [.setCool(pushed.cool)]
            sentMode = .heatCool
        case .heat, .off:
            changes = [.setMode(.cool), .setCool(target)]
            sentMode = .cool
        }

        saved = MeetingCoolSaved(thermostatID: t.id, mode: t.mode.rawValue, heatC: t.heatC, coolC: t.coolC,
                                 sentMode: sentMode.rawValue, sentHeatC: sentHeat,
                                 sentCoolC: changes.lazy.compactMap(\.coolC).first)
        return changes
    }

    /// Changes for meeting end. Clears the saved state, unless the thermostat is offline so it can try again.
    func end(_ t: Thermostat) -> [MeetingCoolChange] {
        guard let s = saved, s.thermostatID == t.id, t.isOnline else { return [] }
        saved = nil
        guard !handChanged(t, since: s), let mode = ThermostatMode(rawValue: s.mode) else { return [] }

        var changes: [MeetingCoolChange] = mode.rawValue == s.sentMode ? [] : [.setMode(mode)]
        switch mode {
        case .cool:
            if let c = s.coolC { changes.append(.setCool(c)) }
        case .heatCool:
            if let h = s.heatC, let c = s.coolC { changes.append(.setRange(heat: h, cool: c)) }
        case .heat:
            if let h = s.heatC { changes.append(.setHeat(h)) }
        case .off:
            break
        }
        return changes
    }

    private func handChanged(_ t: Thermostat, since s: MeetingCoolSaved) -> Bool {
        func differs(_ a: Double?, _ b: Double?) -> Bool {
            guard let a, let b else { return false }
            return abs(a - b) > Self.toleranceC
        }
        return t.ecoOn
            || t.mode.rawValue != s.sentMode
            || differs(t.coolC, s.sentCoolC)
            || (t.mode == .heatCool && differs(t.heatC, s.sentHeatC))
    }
}

private extension MeetingCoolChange {
    var coolC: Double? {
        switch self {
        case .setCool(let c), .setRange(_, let c): return c
        default: return nil
        }
    }
}
