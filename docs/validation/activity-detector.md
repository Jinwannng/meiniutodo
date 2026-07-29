# Issue 01 validation protocol

This is a reproducible manual protocol for the native Activity detector gate. It records observations only; it must not be used to collect input content.

## Build and launch

1. Use macOS 14 or later with the full Apple Swift/Xcode toolchain selected.
2. From the repository root, run `swift test` and then `./scripts/build-app.sh`.
3. Launch the result with `open .build/MeiniuTodo.app`.
4. Confirm that no normal app window or Dock icon appears. The menu bar icon should be a hollow circle while Waiting.

## Input coverage

With the app menu open only when checking the result:

1. Leave the Mac untouched for at least 5 seconds; confirm the menu reports Waiting.
2. Press and release a key; confirm the icon changes to the Activity symbol for the configured recent-input window.
3. Move the pointer without clicking; confirm Activity is refreshed.
4. Click the primary and secondary mouse buttons; confirm Activity is refreshed.
5. Press a modifier key by itself; confirm it is treated as keyboard Activity.
6. Scroll; confirm Activity is refreshed.
7. Confirm that no key value, pointer coordinate, foreground application, or screen content is displayed or written to logs.

## Permission and sandbox check

1. Ensure the app is not listed as requiring Accessibility access in System Settings > Privacy & Security > Accessibility.
2. Run the packaged app with App Sandbox enabled and repeat the input coverage checks.
3. Confirm the detector continues to update without an event tap and without an Accessibility prompt.

## Lifecycle signals

Repeat with the menu open after each transition:

- lock and unlock the screen;
- let the display sleep and wake it;
- put the system to sleep and wake it.

The menu should report Waiting while the system/session is unavailable and should expose the latest lifecycle signal after wake/unlock. Treat `sessionDidResignActive`/`sessionDidBecomeActive` as the supported coarse-grained lock/session signal; do not require undocumented exact lock notification names. A later SessionEngine will use these signals as Away input; this tracer does not yet run a Session.

## Idle energy check

1. Quit unrelated CPU-heavy applications.
2. Open Activity Monitor and record the app's CPU percentage and Energy Impact after five minutes of untouched Waiting.
3. Repeat for five minutes while the app menu is left closed and again while it is opened once per minute.
4. Record the macOS version, machine, polling interval, tolerance, CPU percentage, and Energy Impact in the Issue 01 log before marking the gate complete.

The implementation target is approximately 1 Hz polling with tolerance. No numeric energy claim is made until this protocol has been run on the target hardware.

## Current local run record

- `swift build`: passed on 2026-07-29.
- Release app bundle and ad-hoc signature verification: passed.
- Launch smoke check: passed; the process stayed alive and macOS emitted menu bar status-item scene updates.
- `swift test`: the app/core targets compile, but the local Command Line Tools installation does not provide the XCTest module. Run the test target with the full Xcode toolchain.
- Real keyboard/mouse/sandbox/lock/sleep/energy measurements: pending manual execution.
