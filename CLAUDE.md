# Commands

- Check: `scripts/check`. Ship: `scripts/ship`.
- Test: `cd mac && swift test`

# Conventions

# Gotchas

- The MenuBarExtra popover keeps SwiftUI @State across opens. Reset transient UI (menus, overlays) on window resign-key.

# AI-DLC

Main branch: `main`. Planning docs live in docs/aidlc/<feature>/. Don't correct work in chat; change the doc and re-flow (/aidlc change).
