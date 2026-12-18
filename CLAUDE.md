# Commands

- Check: `scripts/check`. Ship: `scripts/ship`.
- Test: `cd mac && swift test`

# Conventions

# Gotchas

- The MenuBarExtra popover keeps SwiftUI @State across opens. Reset transient UI (menus, overlays) on window resign-key.
