# Questions: meeting-cool

Goal so far: an option that, while Wispr Flow records a meeting, sets the thermostat's max temperature 2 degrees below the current room temperature, then reverts when recording stops.

Each question lists my recommendation first.

## 1. How does Hearth know Wispr is recording?
Wispr Flow has no public signal, and Hearth is sandboxed, so it can't read Wispr's state.
- (Recommended) The microphone has been in use for 2 minutes or more while Wispr Flow is running. Dictation is short, so it won't trigger. A Zoom call with Wispr open would also count.
- The microphone is in use at all, by any app. Simpler, but dictation would trigger it.
- A manual "Meeting" switch in Hearth that you turn on and off.

Answer:

## 2. What happens in each mode?
- (Recommended) Cool: lower the cool setpoint. Heat · Cool: lower the cool setpoint, and lower the heat setpoint too if needed to keep the minimum gap. Heat, Off or Eco on: do nothing.
- Same as above, but Heat or Off switches to Cool for the meeting, then switches back.

Answer:

## 3. If you change the temperature during the meeting, should Hearth still revert?
- (Recommended) No. A change you make by hand wins, and Hearth leaves it alone when the meeting ends.
- Yes. Always put back the setpoint from before the meeting.

Answer:

## 4. Which thermostat?
- (Recommended) One you pick in the option, defaulting to the one shown now.
- Always the one currently shown in the popover.

Answer:

## 5. Where does the option live?
- (Recommended) A "Cool during meetings" switch in the face menu, per thermostat.
- In the account window.

Answer:

## 6. "2 degrees" in which unit?
- (Recommended) The unit Hearth shows (°F or °C), so 2°F or 2°C.
- Always 2°F.

Answer:

## 7. If Hearth quits or the Mac sleeps mid-meeting?
- (Recommended) Hearth saves the old setpoint, and reverts on the next launch or wake once no meeting is detected.
- Don't handle it. The setpoint stays lowered until you change it.

Answer:
