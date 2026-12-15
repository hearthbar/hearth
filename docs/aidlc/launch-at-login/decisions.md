# Decisions

- [decided] 2026-12-15 What should change about the existing "Open at login" switch: turn it on by default. Hearth turns it on once; the switch stays for turning it off.
- [decided] 2026-12-15 Users signed in before this update: turn it on for them too, once, on the first launch after the update.
- [decided] 2026-12-15 When it fires: the first time Hearth is signed in on this Mac (at launch or right after sign-in) and has not done this before. It records that it did, and never does it again, even after sign-out and sign-in or if the user turns it off.
- [decided] 2026-12-15 Demo mode never turns it on.
- [decided] 2026-12-15 If registering fails: no error shown, the attempt still counts as done. The switch shows the real status.
