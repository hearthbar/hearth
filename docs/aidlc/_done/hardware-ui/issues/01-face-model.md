# 01 – Face view model and per-thermostat face choice
blocked_by: []
mode: AFK
stories: [2, 4]
acceptance:
  - test: `cd mac && swift test` passes, including new FaceModel tests
  - check: ring color is distinct for heat, cool, heat-cool, Eco, off and offline
  - check: setpoint steps by the scale's increment and keeps Auto's minimum gap
  - check: menu items list modes from availableModes, Eco, fan timer only when the fan trait is present, and Looks like
  - check: a thermostat with no stored choice uses nest2020
  - check: a stored choice is read back per thermostat id, and two thermostats keep different choices
notes: new FaceStyle enum and FaceModel (no SwiftUI) under mac/Sources/Hearth/Store or UI/Face. Choice in injected UserDefaults. No view changes.
