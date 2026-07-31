# MeiniuTodo

<img width="1254" height="1254" alt="exec-545d8416-bba2-4446-8daa-5bdaf381ffc0" src="https://github.com/user-attachments/assets/27295120-1d1f-47d5-b10f-df8acab644d2" />


MeiniuTodo is a privacy-first native macOS menu bar app for lightweight focus
Sessions. It observes whether the user is actively using the Mac, waits for a
configurable Activation Window, and starts a Session without recording input
content.

Current release: **0.2 Demo** (build 2)

## What it does

- Detects keyboard, modifier-key, mouse, drag, and scroll Activity using only
  elapsed time since the last qualifying input.
- Starts Sessions manually or automatically after the Activation Window.
- Shows a compact countdown in the menu bar while a Session is Running. The
  visible label is only the remaining time, such as `39:59`.
- Shows a default-on start, completed, away, and cancel HUD near the
  bottom-center of the active display, above the Dock, using Liquid Glass on
  macOS 26 and a system-material fallback on macOS 14+.
- Applies Away Grace when input stops, the user session becomes inactive, or
  the display/system sleeps. Returning before the deadline preserves the
  original Session deadline.
- Persists Session settings, language, launch-at-login preference, and the HUD
  preference locally.
- Provides English and Simplified Chinese UI.
- Delivers optional local end reminders only after the user enables them.
- Restores a still-valid interrupted Session once after an unexpected process
  termination.

## Session behavior

The app uses four visible states:

| State | Meaning |
| --- | --- |
| Waiting | No qualifying Session is currently being prepared. |
| Qualifying | Activity has continued inside the Activation Window. |
| Running | A Session countdown is active. |
| Away Grace | The user is temporarily away while the Session deadline continues. |

Default values are:

- Session duration: 40 minutes
- Activation Window: 1 minute
- Away Grace Period: 1 minute
- Automatic start: enabled
- Menu bar countdown: enabled
- Session HUD: enabled
- End reminders: disabled
- Launch at login: disabled

Completion and manual cancellation suppress automatic re-start until a genuine
Activity break occurs. Manual Start always remains available. There is no
pause/resume state.

## Menu bar interaction

- Left-click the menu bar icon to open the popover.
- Right-click the icon to open the native context menu with About and Quit.
- The popover contains Timing, Settings, and Activity tabs.
- The Activity tab explains that only elapsed input time is checked; input
  content is never recorded.
- Disable “Show remaining time in menu bar” to show only the Session state icon
  while keeping full state labels inside the popover and context menu.

## HUD

The Session HUD is a brief, non-interactive notification surface:

- Started: green containerless timer symbol and localized start copy.
- Completed: blue checkmark and factual localized duration copy.
- Away-ended: orange walking symbol and factual localized duration copy.
- Cancelled: neutral xmark and localized cancellation copy.
- Position: horizontally centered near the bottom of the active display, with a
  safe distance above the Dock.
- Behavior: does not activate the app, take focus, intercept input, or move an
  open popover; it dismisses automatically after a short interval.
- Accessibility: reduced motion uses fade-only transitions; reduced
  transparency uses an opaque system background.

The detailed manual protocol is in
[`docs/validation/session-hud.md`](docs/validation/session-hud.md).

## Privacy and platform posture

MeiniuTodo:

- Uses `CGEventSource` elapsed-time queries instead of an event tap.
- Does not read key values, pointer coordinates, foreground applications, or
  screen contents.
- Does not request Accessibility permission for Activity detection.
- Stores settings and the minimum active-session recovery snapshot locally.
- Makes no network requests and includes no analytics, account, sync, or cloud
  service.
- Uses only Apple frameworks and runs as an accessory app without a Dock icon.
- Targets macOS 14 or later and uses App Sandbox.

## Development

Requirements:

- macOS 14+
- Apple Swift/Xcode toolchain

Run the test suite and build the signed local app bundle:

```sh
swift test
./scripts/build-app.sh
open .build/MeiniuTodo.app
```

The current validation result is **55 tests passed, 0 failures**. The project
status, issue order, and architecture notes are in
[`docs/project-status.md`](docs/project-status.md). Issue definitions are kept
as local Markdown files under
[`.scratch/menu-bar-session-mvp/issues/`](.scratch/menu-bar-session-mvp/issues/).

## Repository structure

- `Sources/MeiniuTodoCore/`: deterministic Activity, Session, settings,
  recovery, reminder, localization, and HUD behavior.
- `Sources/MeiniuTodo/`: AppKit menu bar integration, SwiftUI popover/settings,
  and the non-activating HUD panel.
- `Tests/MeiniuTodoCoreTests/`: behavior-level XCTest coverage.
- `docs/validation/`: real-device validation protocols.
- `.scratch/`: local PRD, issue, and implementation tracking files.
