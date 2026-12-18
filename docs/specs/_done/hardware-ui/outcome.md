# hardware-ui outcome

## Shipped
- 01: face view model, with a per-thermostat face choice saved in UserDefaults. Nest Thermostat (2020) is the default.
- 02: the Nest Thermostat (2020) face replaces the channel panel.
- 03: clicking the face opens its menu: mode, Eco, fan and Looks like. Setpoint input is blocked while the menu is open.
- 04: Learning Thermostat face.
- 05: Thermostat E face.
- 06: the menu bar label shows the temperature and a colored state word: Heating, Cooling, Eco, Idle, Off or Offline.
- 07: removed the channel panel, the day/night theme, the ZIP items and the Fan row.
- Shipped under the old process, which shipped after each land. No release version was recorded. `mac/VERSION` reads 1.1.1.

## Changed along the way
- 569a679: 07 removes the Fan row. 03 blocks setpoint input while the menu is open.
- c15c575: the menu bar shows the temperature and a colored state word, not a mini face. 06 was rebuilt. The mini-face branch was dropped.
- 27b8050: the menu bar says Offline when the thermostat is offline.

## Left open
Release QA by hand in the running app:
- Escape in the real popover closes the face menu, not the popover.
- A menu left open is closed the next time the popover opens.
- Thermostat E's Fan and Looks like pages have enough contrast.
- An offline thermostat looks right in the menu bar.
