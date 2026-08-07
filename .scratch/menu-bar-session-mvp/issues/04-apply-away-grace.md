# Apply Away Grace across input, lock, and sleep

Status: ready-for-human

User stories: 14–20, 27–29, 38, 43

## What to build

Extend a Running Session with Away Grace behavior. When qualifying input stops, the Session remains valid until the away deadline while its original countdown continues. Input returning before the deadline restores Running; reaching the away deadline first ends with an away outcome.

Use the same elapsed-away rule for lock, display sleep, and system sleep. Resolve competing Session and away deadlines deterministically.

## Acceptance criteria

- [x] A Running Session enters a visibly distinct Away Grace state when input stops.
- [x] Remaining Session time continues to decrease during Away Grace.
- [x] Input returning strictly before the away deadline restores the same Session and original end time.
- [x] Reaching or passing the away deadline ends the Session exactly once with an away outcome.
- [x] If the Session deadline occurs first, the outcome is completed.
- [x] An exact tie between Session and away deadlines resolves as completed.
- [x] Lock, display sleep, and system sleep use the same away rule after wake.
- [x] The default Away Grace Period is one minute and is configurable.
- [x] Changing Away Grace while a Session is active applies only to the next Session.
- [x] Clock-driven tests cover return, expiration, completion-first, tie, short sleep, and long sleep.

## Blocked by

- [03 — Auto-start after a valid Activation Window](./03-auto-start-after-activation-window.md)

## Implementation notes

- Added the `Away Grace` state to the deterministic `SessionEngine`; the original Session deadline continues while the Away deadline is evaluated.
- Added explicit system-away/system-available commands so input, lock, display sleep, and system sleep share the same lifecycle policy.
- Added a configurable Away Grace Period control in Settings, with active-session setting snapshots preserved for the next Session.
- Added clock-driven behavior tests for return, expiration, exact boundaries, system away/wake, and setting snapshots.

## Comments

- 2026-07-29: Implemented Issue 04. Full XCTest (24/24) and production build pass; fresh-bundle manual validation of Away Grace and sleep/wake behavior remains pending.
- 2026-07-29: Manual validation found the Settings window clipped the Away Grace current value because the view still had a fixed 220pt height. Removed the fixed height, enabled vertical content sizing, and increased the scene's default height. Full XCTest (24/24) and production build pass; fresh-bundle visual retest is required.
