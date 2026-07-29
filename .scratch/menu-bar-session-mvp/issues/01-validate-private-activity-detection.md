# Validate private Activity detection in a menu bar shell

Status: ready-for-human

User stories: 1–4, 50, 52

## What to build

Build a production-shaped native macOS menu bar tracer that distinguishes Waiting from current Activity using elapsed input time only. It should establish the application target, sandbox posture, menu bar presentation, and platform adapter needed by later Session slices.

The tracer must validate the riskiest assumptions before the full MVP proceeds: qualifying keyboard, mouse, and scrolling coverage; behavior without Accessibility permission; menu bar label update reliability; and acceptable idle energy use. It must not retain input content, inspect applications, or perform network requests.

## Acceptance criteria

- [ ] The app builds and runs as a macOS 14+ menu bar utility without a normal Dock presence.
- [ ] The menu bar presents a quiet Waiting state and a distinguishable Activity state.
- [ ] Keyboard input, mouse clicks/movement, and scrolling can refresh Activity without recording event contents.
- [ ] The selected `CGEventSource` approach works inside App Sandbox without requesting Accessibility permission.
- [ ] Activity observation runs at approximately 1 Hz with tolerance and has documented idle CPU/energy measurements.
- [ ] Lock, display sleep, and system sleep signals are observable for later lifecycle integration.
- [ ] The implementation uses no third-party runtime packages and performs no network requests.
- [ ] A small integration test or reproducible manual test protocol covers the platform adapter.
- [ ] The result records whether `MenuBarExtra` is reliable enough to keep or whether `NSStatusItem` is required.

## Blocked by

None - can start immediately.

## Implementation notes

- Added a Swift Package native macOS 14+ shell with MenuBarExtra, LSUIElement, and App Sandbox enabled.
- Added CGEventInputAgeSource using elapsed-time queries for key, modifier, mouse, drag, and scroll events; no event tap or input content is retained.
- Added a utility-queue approximately 1 Hz poller with timer tolerance and NSWorkspace lifecycle signals.
- Added evaluator tests and the manual sandbox/menu bar/lifecycle/energy protocol at docs/validation/activity-detector.md.
- Exact screen-lock distributed notification names are intentionally not used; session inactive/active is the supported coarse-grained lifecycle signal.
- The app target builds and the local app bundle signs successfully. All five XCTest cases pass with Xcode 26.6 (build 17F113) and Swift 6.3.3 selected from the external SSD.

## Comments

- 2026-07-29: User confirmed the fresh-bundle manual retest is acceptable: Activity updates normally, Settings opens from the menu bar, and the compact Settings layout shows all content. No numeric idle-energy measurement was supplied in this acceptance pass.
