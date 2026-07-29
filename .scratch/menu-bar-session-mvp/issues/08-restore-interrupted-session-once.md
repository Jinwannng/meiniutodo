# Restore interrupted Sessions exactly once

Status: ready-for-agent

User stories: 46–49

## What to build

Persist the minimum active Session snapshot needed to recover from a crash, update, or unexpected process termination. On relaunch, restore a still-valid Session or finalize the correct elapsed outcome once. Explicit Quit during a Session means cancellation and clears recoverable state.

Recovery must preserve setting snapshots, auto-start suppression, and notification exactly-once behavior without introducing Session history.

## Acceptance criteria

- [ ] A live Session persists only the state required for recovery, not history.
- [ ] Relaunch restores a still-valid Running or Away Grace Session with its original deadlines and setting snapshot.
- [ ] Relaunch after elapsed deadlines chooses the same completed-versus-away outcome as uninterrupted execution.
- [ ] A restored or finalized outcome occurs exactly once across repeated launches.
- [ ] Reminder delivery is not duplicated by recovery.
- [ ] Explicit Quit during a Session produces cancellation and clears active recoverable state.
- [ ] Corrupt or incomplete persisted state fails safely to Waiting without crashing.
- [ ] Recovery uses local storage only and does not retain input contents.
- [ ] End-to-end tests recreate the application model from persisted snapshots and assert visible state, outcome, and effects.

## Blocked by

- [05 — Re-arm auto-start only after a new Activity](./05-rearm-after-new-activity.md)
- [06 — Persist configurable Session behavior](./06-persist-configurable-session-behavior.md)
- [07 — Deliver minimal end reminders](./07-deliver-minimal-end-reminders.md)
