# menubar-setpoint
Goal: show set point in menu bar. The set point replaces the room temperature, before the state word.
Out of scope: changing the state word or its colors, the popover, or adjusting the set point from the menu bar.
Approved: 2026-12-19

## Steps
- [ ] 01 The menu bar label shows the set point the face shows instead of the room temperature: one value in Heat or Cool (`70° Heating`), the range in Heat-cool (`68–75° Idle`), and Eco's set points while Eco is on. Off, offline, or no set point known falls back to the room temperature (`68° Off`). Done when: `MenuBarContentTests` in `mac/Tests` cover heat, cool, heat-cool, Eco, off and offline, and `cd mac && swift test` passes.
