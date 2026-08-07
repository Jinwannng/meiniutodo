# Persist configurable Session behavior

Status: ready-for-human

User stories: 36–45, 49

## What to build

Complete the Settings experience for Session duration, Activation Window, Away Grace Period, auto-start, menu bar countdown visibility, end reminders, and launch at login. Settings must persist locally and apply at predictable lifecycle boundaries.

A running Session snapshots its duration and Away Grace. Changing those values must not move its live deadlines. Launch at login must use the native system service and remain opt-in.

## Acceptance criteria

- [x] Settings expose Session duration, Activation Window, Away Grace Period, auto-start, countdown visibility, end reminders, and launch at login.
- [x] Defaults are 40 minutes, one minute, one minute, auto-start on, countdown visible, and launch at login off.
- [x] Duration values are validated against the ranges approved in the PRD.
- [x] Settings survive app relaunch using local storage only.
- [x] Running Session duration and Away Grace remain unchanged after Settings edits.
- [x] New Sessions receive updated values.
- [x] Qualifying restarts when its Activation Window changes.
- [x] Hiding countdown text preserves icon state and Session behavior.
- [x] Launch at login registers and unregisters through the native system API after explicit user action.
- [x] Tests cover defaults, persistence, validation, and Session setting snapshots.

## Blocked by

- [04 — Apply Away Grace across input, lock, and sleep](./04-apply-away-grace.md)

## Implementation notes

- Added persisted Session duration, countdown visibility, and end-reminder preferences alongside the existing Activation Window, Away Grace, and auto-start settings.
- Centralized approved-range validation in the settings module: Session duration is 1–180 minutes; Activation Window and Away Grace are 10 seconds–30 minutes.
- Kept running Session deadlines stable when duration or Away Grace changes; new Sessions use the updated values.
- Added a compact, scrollable 360pt Settings window so all controls remain reachable without widening the window.
- Added a native `SMAppService.mainApp` adapter for explicit launch-at-login registration and status/error feedback.
- End-reminder preference persistence is included here; notification authorization and delivery remain Issue 07.

## Comments

- 2026-07-29: Issue 06 implementation is complete. Full XCTest passes (31/31) and the production app bundle builds successfully. Fresh-bundle manual validation of Settings layout, relaunch persistence, countdown visibility, and native launch-at-login behavior is pending.
- 2026-07-29: Manual validation found the fixed-height Settings `ScrollView` visually unnecessary and confirmed that `MenuBarExtra` provided no right-click response. Removed the Settings scroll container so the window sizes to all content, and replaced `MenuBarExtra` with `NSStatusItem`: left click opens the existing SwiftUI popover and right click opens a native Start/Stop, Settings, and Quit menu. Full XCTest (31/31) and production build pass; fresh-bundle layout and left/right-click validation is pending.
- 2026-07-29: Reworked the settings interaction using the MIT-licensed `ivoronin/TomatoBar` popover structure as a reference: a full-width primary Session action, segmented Timing/Settings/Activity tabs, a stable GroupBox content area, and inline Stepper labels with current values. Right-click Settings now opens the left-click popover directly on its Settings tab. No TomatoBar dependencies or Pomodoro-specific behavior were copied. Full XCTest (31/31) and production build pass; fresh-bundle visual validation is pending.
- 2026-07-29: Manual validation found that starting a Session expanded the variable-length status item with countdown text and moved the visible popover's anchor. Status-item icon/title updates are now deferred while the popover is visible and synchronized immediately after it closes; the popover's internal countdown continues updating. Full XCTest (31/31) and production build pass; fresh-bundle position validation is pending.
