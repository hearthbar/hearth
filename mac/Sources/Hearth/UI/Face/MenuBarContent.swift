import Foundation

/// What the menu bar label shows for the selected thermostat.
enum MenuBarContent: Equatable {
    /// No thermostat yet: the plain thermometer.
    case thermometer
    /// The set point the face shows (or the room temperature when there is none), then the state word.
    case reading(temperature: String, status: FaceModel.Status)

    init(thermostat: Thermostat?) {
        guard let t = thermostat else { self = .thermometer; return }
        // The set points and state don't depend on the face, so any style will do.
        let model = FaceModel(thermostat: t, style: .standard)
        self = .reading(temperature: Self.setPoint(model) ?? t.scale.format(t.ambientC), status: model.status)
    }

    /// One set point, or the range when both show. Nil when the face shows none (off, offline).
    private static func setPoint(_ model: FaceModel) -> String? {
        let scale = model.thermostat.scale
        let shown = [model.heat, model.cool].compactMap { $0.map { scale.format(scale.celsius($0)) } }
        guard !shown.isEmpty else { return nil }
        return shown.map { $0.dropLast() }.joined(separator: "\u{2013}") + "°"
    }
}
