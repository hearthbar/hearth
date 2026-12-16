import Foundation

/// What the menu bar label shows for the selected thermostat.
enum MenuBarContent: Equatable {
    /// No thermostat yet: the plain thermometer.
    case thermometer
    /// The room temperature, then the state word.
    case reading(temperature: String, status: FaceModel.Status)

    init(thermostat: Thermostat?) {
        guard let t = thermostat else { self = .thermometer; return }
        // The state doesn't depend on the face, so any style will do.
        self = .reading(temperature: t.scale.format(t.ambientC),
                        status: FaceModel(thermostat: t, style: .standard).status)
    }
}
