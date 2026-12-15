# 03 – Clicking the face opens its menu
blocked_by: [01, 02]
mode: HITL
stories: [3, 4]
acceptance:
  - test: `cd mac && swift test` passes
  - check: clicking the face opens a menu on the face with the items FaceModel lists
  - check: choosing a mode, Eco or a fan duration calls setMode, setEco or setFan
  - check: Looks like stores the choice for the selected thermostat and the face changes
  - check: Escape or clicking outside closes the menu
  - check: while the menu is open, scroll, drag and arrow keys do not change the setpoint
notes: overlay on the face view, shared by all faces.
