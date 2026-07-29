# ADR 0001: Elapsed-input Activity detector and native menu bar shell

Status: amended on 2026-07-29

## Context

The MVP needs to recognize sustained device Activity without reading key values, pointer positions, application names, or screen content. The first gate is to validate this platform adapter before building the Session state machine.

## Decision

- Use `CGEventSource.secondsSinceLastEventType(_:eventType:)` with the combined session state.
- Qualifying event types are key down, mouse movement, mouse buttons, mouse drags, and scroll wheel events.
- Poll the input ages on the main run loop at approximately 1 Hz with 0.25 seconds of timer tolerance.
- Keep the platform adapter behind `InputAgeSource` and `ActivityDetectorEvaluator` so tests can provide elapsed ages without touching CoreGraphics.
- Observe `NSWorkspace` sleep, display sleep, and session activity notifications. Use session inactive/active as the public, coarse-grained lock/session signal; do not make undocumented lock notification names a production dependency.
- Use `NSStatusItem` for the shell, backed by `LSUIElement` and `.accessory` activation policy so the app does not present a normal Dock item.
- Route left click to an `NSPopover` containing the SwiftUI status surface and right click to a native `NSMenu` containing Start/Stop, Settings, and Quit.
- Keep App Sandbox enabled and request no Accessibility entitlement or event tap.

## Consequences

This design keeps the recurring work small and privacy-preserving. It intentionally reports only an `ActivityObservation`; Session qualification, away grace, deadlines, persistence, and notifications remain separate modules for later issues.

The initial Issue 01 shell used SwiftUI `MenuBarExtra`. Manual validation later required different left-click and right-click behavior, which `MenuBarExtra` did not expose at its scene label. The shell therefore moved to `NSStatusItem` as anticipated by this ADR. This changes only presentation and input routing; the Activity evaluator and Session policy remain unchanged.

The CoreGraphics query and native status item still require manual validation on a real macOS 14+ run. Exact screen-lock notifications are intentionally not treated as a stable public API; the session lifecycle signal is the supported fallback.

## Validation status

The app target and local signed bundle build successfully. Automated evaluator tests pass with Xcode 26.6 (build 17F113) and Swift 6.3.3. The `NSStatusItem` left-click popover and right-click menu require a fresh-bundle interaction pass on the target hardware; see [`docs/validation/activity-detector.md`](../validation/activity-detector.md).
