import Foundation

/// What the menu bar label shows for the selected thermostat.
enum MenuBarContent: Equatable {
    /// No thermostat yet: the plain thermometer.
    case thermometer
    /// The room temperature, an arrow and the set point the face shows (room alone when there is none), then the state word.
    case reading(temperature: String, status: FaceModel.Status)

    init(thermostat: Thermostat?) {
        guard let t = thermostat else { self = .thermometer; return }
        // The set points and state don't depend on the face, so any style will do.
        let model = FaceModel(thermostat: t, style: .standard)
        let room = t.scale.format(t.ambientC)
        self = .reading(temperature: Self.setPoint(model).map { "\(room) \u{2192} \($0)" } ?? room, status: model.status)
    }

    /// One set point, or the range when both show. Nil when the face shows none (off, offline).
    private static func setPoint(_ model: FaceModel) -> String? {
        let scale = model.thermostat.scale
        let shown = [model.heat, model.cool].compactMap { $0.map { scale.format(scale.celsius($0)) } }
        guard !shown.isEmpty else { return nil }
        return shown.map { $0.dropLast() }.joined(separator: "\u{2013}") + "°"
    }
}
