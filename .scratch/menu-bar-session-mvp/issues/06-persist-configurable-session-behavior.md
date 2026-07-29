# Persist configurable Session behavior

Status: ready-for-agent

User stories: 36–45, 49

## What to build

Complete the Settings experience for Session duration, Activation Window, Away Grace Period, auto-start, menu bar countdown visibility, end reminders, and launch at login. Settings must persist locally and apply at predictable lifecycle boundaries.

A running Session snapshots its duration and Away Grace. Changing those values must not move its live deadlines. Launch at login must use the native system service and remain opt-in.

## Acceptance criteria

- [ ] Settings expose Session duration, Activation Window, Away Grace Period, auto-start, countdown visibility, end reminders, and launch at login.
- [ ] Defaults are 40 minutes, one minute, one minute, auto-start on, countdown visible, and launch at login off.
- [ ] Duration values are validated against the ranges approved in the PRD.
- [ ] Settings survive app relaunch using local storage only.
- [ ] Running Session duration and Away Grace remain unchanged after Settings edits.
- [ ] New Sessions receive updated values.
- [ ] Qualifying restarts when its Activation Window changes.
- [ ] Hiding countdown text preserves icon state and Session behavior.
- [ ] Launch at login registers and unregisters through the native system API after explicit user action.
- [ ] Tests cover defaults, persistence, validation, and Session setting snapshots.

## Blocked by

- [04 — Apply Away Grace across input, lock, and sleep](./04-apply-away-grace.md)
