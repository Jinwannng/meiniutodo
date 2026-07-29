# Complete a manual Session lifecycle end to end

Status: ready-for-human

User stories: 9–13, 19–23, 51

## What to build

Allow the user to start a Session immediately from the menu bar, observe its remaining time, let it complete, or stop it manually. This slice establishes the deterministic Session lifecycle and connects it end to end through the menu bar UI.

The Session behavior must be driven by injected time so exact boundaries can be tested without real-time waits. Manual Stop produces a cancelled outcome. There is no pause/resume control and no reminder work in this slice.

## Acceptance criteria

- [x] The menu exposes current state, Start, Stop when applicable, Settings, and Quit.
- [x] Manual Start immediately begins a Session without an Activation Window.
- [x] A new Session uses the default 40-minute duration.
- [x] Remaining time appears in the menu bar while Running.
- [x] Reaching the Session deadline produces exactly one completed outcome and returns to a non-running state.
- [x] Manual Stop produces exactly one cancelled outcome and no completion behavior.
- [x] No pause/resume control or state is introduced.
- [x] Behavior-level tests use a controllable clock and assert external state and outcomes rather than timer implementation.

## Blocked by

- [01 — Validate private Activity detection in a menu bar shell](./01-validate-private-activity-detection.md)

## Comments

- 2026-07-29: Implemented `SessionEngine` with timestamp-driven `start`, `advance`, and `stop` commands. Added behavior tests for the default duration, countdown, exact deadline precedence, exactly-once completion/cancellation, and preserving the original deadline when Start is repeated. Connected the engine to the menu bar with a one-second refresh, current state, remaining time, Start/Stop, Settings, and Quit. Focused tests and package build pass; real-device menu bar acceptance remains pending with Issue 01's manual gate.
- 2026-07-29: Manual validation requested that the menu-bar surface remain open after clicking Stop and dismiss only when focus leaves. Switched `MenuBarExtra` from the native pull-down menu style to the popover-like window style; fresh-bundle interaction retest is pending.
- 2026-07-29: Follow-up visual validation found the window-style popover too centered and button-heavy. Reworked the content into a fixed-width, left-aligned layout with compact state sections and plain action rows; session behavior is unchanged.
- 2026-07-29: Follow-up interaction validation found that the plain action rows provided no hover or pressed feedback. Added full-width hover highlighting plus pressed accent-color, scale, and opacity feedback while preserving the accepted layout and popover dismissal behavior. Full XCTest (27/27) and production build pass; fresh-bundle visual retest is pending.
