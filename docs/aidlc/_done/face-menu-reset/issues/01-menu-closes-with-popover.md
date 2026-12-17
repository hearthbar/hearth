# 01: The face menu is closed each time the popover opens
blocked_by: []
ask_before_ship: false
stories: [1]
acceptance:
  - test: `scripts/check` passes, with a FaceMenuTests case that opens the menu, shows the Fan page, calls popoverClosed(), and finds the menu closed, no items, and clickFace() opening on the main page
  - check: in the running app, open the face menu, close the popover, reopen it: the menu is closed
notes: FaceMenu.swift (add popoverClosed()), FaceCard.swift (call it when the popover window closes). No other module.
