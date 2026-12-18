# Hardware UI PRD
Tier: Initiative · Status: approved
Serves PRODUCT.md goals: current temperature always visible in the menu bar; full control of what the SDM API exposes.

## Problem
The popover's channel panel looks and works nothing like the thermostat on the wall. The user wants Hearth to feel like the device itself.

## Solution
The popover shows a face drawn to mirror the user's Nest model: its layout, ring, rotate-to-set and mode colors, in Hearth's own drawing with no Google marks or fonts. Three faces ship: Nest Thermostat (2020), the default, Learning Thermostat, and Thermostat E. The API can't tell which model a thermostat is, so each thermostat has a "Looks like" choice. Clicking the face opens a menu on the face for mode, Eco, fan and "Looks like", as the device does. The menu bar label shows the room temperature and the state as a colored word: Heating, Cooling, Eco, Idle or Off. The day/night theme is removed.

## User stories
- As a user, I open the popover and see a face that looks like my thermostat, with the room temperature and setpoint where the device shows them.
- As a user, I change the setpoint by scrolling, dragging the ring or pressing the arrow keys, and the face's color shows heating, cooling, Eco or off as the device does.
- As a user, I click the face to open its menu and change mode, Eco or the fan timer.
- As a user, I pick which model my thermostat looks like from the face menu, and Hearth remembers it per thermostat.
- As a user with several thermostats, I switch between them from the name above the face, and each shows its own chosen face.
- As a user, I glance at the menu bar and see the temperature and whether the system is heating, cooling, in Eco, idle or off, with the word in its color.

## Implementation decisions
- `FaceStyle` enum: `nest2020` (default), `learning`, `e`. Chosen style per thermostat id, stored in `UserDefaults`. No API change; the SDM API has no model field.
- A face view model, built from `Thermostat` plus `FaceStyle`: ring color by mode and Eco, displayed setpoint(s), room temperature, whether the setpoint is adjustable, and the menu items for the current state. Views read it; it holds no SwiftUI.
- One SwiftUI face view per style, sharing the view model and input handling (scroll, drag, arrow keys). Each replaces `ChannelCard` in `PopoverView`.
- Face menu: an overlay on the face with mode, Eco, fan timer and "Looks like". Calls the existing `ThermostatStore` actions (`setMode`, `setEco`, `setFan`).
- Thermostat switcher: name menu above the face, as `ChannelCard`'s header does today.
- `MenuBarLabel`: the room temperature in the menu bar's own text color, then the state word in its color. The word comes from FaceModel. Menu bar labels drop color from plain SwiftUI text, so the word is drawn into a non-template image.
- Removed: `ChannelView.swift`, `ThemeSchedule.swift`, the ZIP code menu items and theme state. `Theme.swift` keeps only what the remaining views use.

## Testing decisions
- Unit tests through the face view model: ring color for heat, cool, heat-cool, Eco, off and offline; setpoint stepping and Auto's minimum gap; menu contents per mode and when the fan trait is absent; default style; style stored and read back per thermostat.
- Existing `swift test` suites stay green.
- Manual QA, per face: the drawing reads as that model, every control works against a real thermostat, and the label is legible in light and dark menu bars.

## Out of scope
- Setup and account windows.
- Pixel-exact copies of Google's faces, Google logos or fonts.
- Detecting the model automatically.
- Features the SDM API doesn't expose (schedules, humidity control, sensors).

## Open questions
None.
