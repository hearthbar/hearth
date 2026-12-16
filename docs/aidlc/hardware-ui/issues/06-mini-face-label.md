# 06 – Menu bar label shows the temperature and a colored state word
blocked_by: [01, 02]
mode: HITL
stories: [6]
acceptance:
  - test: `cd mac && swift test` passes
  - check: the state word is Heating or Cooling while the system runs, else Eco when Eco is on, else Off when the mode is off, else Idle
  - check: the word's color is orange for Heating, blue for Cooling, green for Eco, gray for Idle and Off, and comes from FaceModel
  - check: the temperature is in the menu bar's own text color, not colored
  - check: no mini face is drawn
  - check: an offline thermostat shows its last room temperature and the word Offline in gray
  - check: with no thermostat, the label shows the plain thermometer as today
  - check: legible in light and dark menu bars
notes: MenuBarLabel in HearthApp.swift. MenuBarExtra strips color from plain Text, so render the word as a non-template image. Replaces the mini face built earlier on branch hardware-ui-06, which is not merged.
