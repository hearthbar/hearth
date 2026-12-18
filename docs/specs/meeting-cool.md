# meeting-cool
Goal: An option to run the AC during meetings. While the microphone is in use, set the max temperature 2 degrees lower than the current temperature until recording stops, then revert.
Out of scope: reading Wispr Flow's own state, any setting for the 2°F offset or the 2-minute wait, more than one thermostat at a time, changing the setpoint again as the room cools during a meeting.

Decisions:
- A meeting starts when any app has had the microphone in use for 2 minutes without a break, and ends when the microphone is free.
- At the start, Hearth sets the cool setpoint once, to the room temperature minus 2°F (1.11°C). Cool: lower the cool setpoint. Heat · Cool: lower the cool setpoint, and the heat setpoint too if needed to keep Nest's minimum gap. Heat or Off: switch to Cool with that setpoint. Eco on or offline: do nothing.
- At the end, Hearth puts back the mode and setpoints from before the meeting, unless the user changed the mode or a setpoint during the meeting. A change made by hand wins.
- A "Cool during meetings" switch in the face menu turns it on for that thermostat. Only one thermostat has it on at a time. Turning it on for one turns it off for the other.
- Hearth saves the state from before the meeting. If it quits or the Mac sleeps mid-meeting, it reverts on the next launch or wake once no meeting is detected, with the same rule for hand changes.

Approved: 2026-12-18
Ship: yes
Shipped: 2026-12-18 v1.1.1-63-gfe66814

## Steps
- [x] 01 A microphone watcher reports meeting started after 2 minutes of continuous mic use by any app, and meeting ended when the mic is free. It runs in the sandboxed app with no microphone prompt; if CoreAudio can't do that, report a question. Done when: unit tests with a fake mic source and clock show start at 2:00 and not at 1:59, a break resets the wait, and end fires when the mic is free.
- [x] 02 A meeting-cool planner works out the changes to send at meeting start and end for each mode, as Decisions says, and saves the state from before the meeting in UserDefaults. Done when: unit tests through the planner cover Cool, Heat · Cool with and without the gap, Heat, Off, Eco on, offline, revert, no revert after a hand change, and the saved state surviving a new planner instance.
- [x] 03 The face menu shows a "Cool during meetings" switch, stored per thermostat, on for at most one thermostat. Done when: FaceMenu and FaceModel tests show the item, that turning it on for one thermostat turns it off for the other, and that the choice survives a new store instance.
- [x] 04 Hearth runs the planner on the watcher's events for the thermostat that has the switch on, sends its changes through ThermostatStore, and reverts on launch or wake when a saved state exists and no meeting is detected. Done when: an integration test with a fake mic and a fake store sees the cool setpoint sent at meeting start and the old state sent at meeting end, and a test with a saved state and no meeting sees the revert at launch. (after 01, 02, 03)
