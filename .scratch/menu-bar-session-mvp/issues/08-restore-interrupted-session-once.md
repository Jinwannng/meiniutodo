# Restore interrupted Sessions exactly once

Status: ready-for-human

User stories: 46–49

## What to build

Persist the minimum active Session snapshot needed to recover from a crash, update, or unexpected process termination. On relaunch, restore a still-valid Session or finalize the correct elapsed outcome once. Explicit Quit during a Session means cancellation and clears recoverable state.

Recovery must preserve setting snapshots, auto-start suppression, and notification exactly-once behavior without introducing Session history.

## Acceptance criteria

- [x] A live Session persists only the state required for recovery, not history.
- [x] Relaunch restores a still-valid Running or Away Grace Session with its original deadlines and setting snapshot.
- [x] Relaunch after elapsed deadlines chooses the same completed-versus-away outcome as uninterrupted execution.
- [x] A restored or finalized outcome occurs exactly once across repeated launches.
- [x] Reminder delivery is not duplicated by recovery.
- [x] Explicit Quit during a Session produces cancellation and clears active recoverable state.
- [x] Corrupt or incomplete persisted state fails safely to Waiting without crashing.
- [x] Recovery uses local storage only and does not retain input contents.
- [x] End-to-end tests recreate the application model from persisted snapshots and assert visible state, outcome, and effects.

## Blocked by

- [05 — Re-arm auto-start only after a new Activity](./05-rearm-after-new-activity.md)
- [06 — Persist configurable Session behavior](./06-persist-configurable-session-behavior.md)
- [07 — Deliver minimal end reminders](./07-deliver-minimal-end-reminders.md)

## Implementation notes

- Added a deep `SessionRuntime` module over `SessionEngine` and a replaceable
  `SessionStore` seam.
- The UserDefaults adapter persists only the active Session identity, original
  timing deadlines, start mode, state, last Activity time, and relevant timing
  snapshot. No Session history or input content is stored.
- Active Running and Away Grace Sessions restore through the same deterministic
  deadline rules used during uninterrupted execution.
- Finalization replaces the active snapshot before exposing its outcome, so
  subsequent launches cannot repeat the outcome or reminder.
- A minimal suppression marker survives recovery until a genuine Activity break.
- All graceful application termination routes cancel the active Session and clear
  recovery state; crashes and force termination retain it.
- Malformed or semantically invalid persisted data is removed and falls back to
  Waiting.

## Verification

- `SessionRecoveryTests`: 10 end-to-end recovery tests passed.
- `swift test`: 45 tests passed, 0 failures.
- `./scripts/build-app.sh`: production app built and ad-hoc signed successfully.
- Manual verification remains for real process force-termination versus graceful
  Quit behavior.
