# Auto-start after a valid Activation Window

Status: ready-for-human

User stories: 5–8, 39, 42

## What to build

Connect Activity observation to the Session lifecycle so sustained Activity enters Qualifying and silently starts a Session when the Activation Window completes. If Activity ends first, qualification resets. The user must be able to disable auto-start while preserving manual Start.

This slice should expose the Activation Window as a persisted setting because its value is needed to demonstrate and test automatic start without waiting for the production default every time.

## Acceptance criteria

- [x] The first qualifying Activity enters Qualifying without announcing Session start.
- [x] Sustained Activity for the configured Activation Window starts a Session exactly once.
- [x] The default Activation Window is one minute.
- [x] Activity ending before the deadline returns to Waiting and resets accumulated qualification.
- [x] Changing the Activation Window during Qualifying restarts qualification using the new value.
- [x] Auto-start is enabled by default and can be disabled in Settings.
- [x] Disabling auto-start prevents Qualifying and automatic Session start but leaves manual Start available.
- [x] Behavior tests cover success, reset, exact deadline, setting change, and disabled auto-start.

## Blocked by

- [02 — Complete a manual Session lifecycle end to end](./02-complete-manual-session-lifecycle.md)

## Comments

- 2026-07-29: Implemented timestamp-driven Activity qualification in `SessionEngine`, including exact Activation Window boundaries, reset on inactive Activity, setting-change restart, auto-start disablement, and post-completion suppression until a genuine Activity break. Added a UserDefaults-backed settings store and Settings controls for the Activation Window and auto-start. Full XCTest (18/18) and production build pass; Issue 01's real-device manual gate is still pending.
- 2026-07-29: Manual validation found that the Settings item did not visibly present its window from the accessory menu bar app. Replaced the plain `SettingsLink` with an explicit `openSettings` action after activating the app; full XCTest (18/18) and production build still pass. Fresh-bundle retest is pending.
- 2026-07-29: Follow-up manual validation found the Settings content clipped inside the narrow window. Replaced the two-column `Form` with an explicit layout, widened the window, and enabled explanatory-text wrapping. Full XCTest (18/18) and production build pass; fresh-bundle visual retest is pending.
- 2026-07-29: The 480pt layout was visually too wide because the adaptive root layout expanded with the Settings window. Switched to a compact 360pt layout, moved the current value below the stepper row, and constrained the Settings scene to content size. Full XCTest (18/18) and production build pass; fresh-bundle visual retest is pending.
