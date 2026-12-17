# face-menu-reset outcome

## Shipped
- 01: when the popover closes, the face menu closes and goes back to its main page. Shipped in 1.1.1, build 59 (`mac/build/Hearth-1.1.1.dmg`, signed, not notarized). The user confirmed it in the running app.

## Changed along the way
No change commits.

## Left open
- The resign-key observer isn't scoped to one window. In the demo window, a face menu closes when the window loses focus. Scope it to the popover window if that matters.
- No notarytool profile named "hearth" on this Mac, so the DMG isn't notarized.
