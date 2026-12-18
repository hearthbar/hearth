# 05 – Thermostat E face
blocked_by: [02]
mode: HITL
stories: [1, 2, 4]
acceptance:
  - test: `cd mac && swift test` passes
  - check: with Looks like set to e, the popover shows a frosted white face drawn by Hearth, no Google marks or fonts
  - check: same inputs and menu as the 2020 face
notes: new view on the shared FaceModel and input handling.
