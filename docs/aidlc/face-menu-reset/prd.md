# face-menu-reset PRD
Tier: Patch · Status: approved

Serves PRODUCT.md goal: full control of what the SDM API exposes.

## Problem
A face menu left open when the popover closes is still open the next time the popover opens. The user has to close it before they can use the face.

## Solution
Each time the popover closes, the face menu closes and goes back to its main page. The next open shows the face with no menu.

## User stories
- As a user, I open the popover and see the face with its menu closed, even if I left the menu open last time.

## Implementation decisions
- `FaceMenu` (`mac/Sources/Hearth/UI/Face/FaceMenu.swift`) gets a `popoverClosed()` that closes the menu and resets the page to main, like `escape()`.
- `FaceCard` calls it when the popover window closes. The MenuBarExtra window keeps its SwiftUI state across opens, so `@State` alone doesn't reset it. The worker picks the hook, such as the window resigning key or the scene phase changing, as long as it fires on every close.

## Testing decisions
- Unit test in `FaceMenuTests`: open the menu, go to the Fan page, call `popoverClosed()`. The menu is closed, its items are empty, and the next `clickFace()` opens on the main page.
- Manual QA in the running app: open the face menu, close the popover, reopen it. The menu is closed.

## Out of scope
- Any other popover state, such as the selected thermostat or a face picked under Looks like.
- Changes to how Escape or clicking outside behave.

## Open questions
None.
