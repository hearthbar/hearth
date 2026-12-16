# Launch at login PRD
Tier: Patch · Status: approved
Serves PRODUCT.md goal: current temperature always visible in the menu bar.

## Problem
Open at login is off by default and sits in the account window. After a restart most users have no Hearth in the menu bar until they launch it by hand.

## Solution
The first time Hearth is signed in on a Mac, it registers itself as a login item once. The existing switch in the account window still turns it off.

## User stories
- As a new user, after my first successful sign-in Hearth opens at login without me changing anything.
- As a user signed in before this update, Hearth opens at login after my first launch of the new version.
- As a user who turned the switch off, Hearth never turns it back on.

## Implementation decisions
- A small policy type, e.g. `LaunchAtLogin`, with an injected login-item service (wrapping `SMAppService.mainApp`) and an injected defaults store. One entry point, called when signed in: registers once and records a flag in `UserDefaults`.
- Called from app launch when `auth.isSignedIn`, and when sign-in succeeds. Skipped in demo mode.
- `AccountView` keeps reading the real `SMAppService` status.

## Testing decisions
- Unit tests on the policy with a fake service and an in-memory defaults store: registers on first call when signed in, not on a second call, not after the user unregistered, not in demo mode, flag set even when register throws.
- Manual QA on the built app: fresh sign-in shows the switch on and Hearth in System Settings > General > Login Items.

## Out of scope
- Any onboarding step or prompt about it.
- Moving or restyling the switch.

## Open questions
None.
