# 06 – Menu bar label shows a mini face
blocked_by: [01, 02]
mode: HITL
stories: [6]
acceptance:
  - test: `cd mac && swift test` passes
  - check: the label draws a tiny version of the selected thermostat's face, ring in its FaceModel color, temperature beside it
  - check: with no thermostat, the label shows the plain thermometer as today
  - check: legible in light and dark menu bars
notes: MenuBarLabel in HearthApp.swift.
