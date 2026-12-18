# 01 – Hearth turns open-at-login on once, the first time it is signed in
blocked_by: []
mode: AFK
stories: [all three in prd.md]
acceptance:
  - test: `swift test` in mac/ passes, including new LaunchAtLogin tests
  - check: first call while signed in registers the login item and sets the flag
  - check: a second call does not register again
  - check: with the flag set and the item unregistered (user turned it off), a call does not register
  - check: demo mode never registers
  - check: when register throws, the flag is still set and no error surfaces
  - check: it runs at launch when already signed in, and after a successful sign-in
notes: new mac/Sources/Hearth/LaunchAtLogin.swift (or under Store/), protocol seam over SMAppService.mainApp, injected UserDefaults. Wire into HearthApp launch and the sign-in success path. AccountView unchanged.
