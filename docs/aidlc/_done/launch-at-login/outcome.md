# launch-at-login outcome

## Shipped
- 01: Hearth turns open-at-login on once, the first time the user signs in. `LaunchAtLogin.enableOnce(signedIn:)` keeps a flag in UserDefaults. Wired at launch and on sign-in.
- Shipped under the old process, which shipped after each land. No release version was recorded. `mac/VERSION` reads 1.1.1.

## Changed along the way
No change commits.

## Left open
- Manual QA on a signed app build was still to do when the slice passed.
