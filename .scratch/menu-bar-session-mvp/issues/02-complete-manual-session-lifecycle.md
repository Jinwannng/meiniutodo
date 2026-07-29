# Complete a manual Session lifecycle end to end

Status: ready-for-agent

User stories: 9–13, 19–23, 51

## What to build

Allow the user to start a Session immediately from the menu bar, observe its remaining time, let it complete, or stop it manually. This slice establishes the deterministic Session lifecycle and connects it end to end through the menu bar UI.

The Session behavior must be driven by injected time so exact boundaries can be tested without real-time waits. Manual Stop produces a cancelled outcome. There is no pause/resume control and no reminder work in this slice.

## Acceptance criteria

- [ ] The menu exposes current state, Start, Stop when applicable, Settings, and Quit.
- [ ] Manual Start immediately begins a Session without an Activation Window.
- [ ] A new Session uses the default 40-minute duration.
- [ ] Remaining time appears in the menu bar while Running.
- [ ] Reaching the Session deadline produces exactly one completed outcome and returns to a non-running state.
- [ ] Manual Stop produces exactly one cancelled outcome and no completion behavior.
- [ ] No pause/resume control or state is introduced.
- [ ] Behavior-level tests use a controllable clock and assert external state and outcomes rather than timer implementation.

## Blocked by

- [01 — Validate private Activity detection in a menu bar shell](./01-validate-private-activity-detection.md)
