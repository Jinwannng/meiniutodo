# ADR 0001: Elapsed-input Activity detector and SwiftUI menu bar shell

Status: accepted for Issue 01 validation

## Context

The MVP needs to recognize sustained device Activity without reading key values, pointer positions, application names, or screen content. The first gate is to validate this platform adapter before building the Session state machine.

## Decision

- Use `CGEventSource.secondsSinceLastEventType(_:eventType:)` with the combined session state.
- Qualifying event types are key down, mouse movement, mouse buttons, mouse drags, and scroll wheel events.
- Poll the input ages on the main run loop at approximately 1 Hz with 0.25 seconds of timer tolerance.
- Keep the platform adapter behind `InputAgeSource` and `ActivityDetectorEvaluator` so tests can provide elapsed ages without touching CoreGraphics.
- Observe `NSWorkspace` sleep, display sleep, and session activity notifications. Use session inactive/active as the public, coarse-grained lock/session signal; do not make undocumented lock notification names a production dependency.
- Use SwiftUI `MenuBarExtra` for the shell, backed by `LSUIElement` and `.accessory` activation policy so the app does not present a normal Dock item.
- Keep App Sandbox enabled and request no Accessibility entitlement or event tap.

## Consequences

This design keeps the recurring work small and privacy-preserving. It intentionally reports only an `ActivityObservation`; Session qualification, away grace, deadlines, persistence, and notifications remain separate modules for later issues.

`MenuBarExtra` and the CoreGraphics query still require manual validation on a real macOS 14+ run. If the menu label does not refresh reliably or the sandbox behavior differs from the prototype, the shell can move to an `NSStatusItem` without changing the Activity evaluator or later Session policy. Exact screen-lock notifications are intentionally not treated as a stable public API; the session lifecycle signal is the supported fallback.

## Validation status

The app target and local signed bundle build successfully, and automated evaluator tests are included. XCTest execution plus the manual sandbox, lifecycle, menu bar, and idle-energy checks remain pending until a matching full Apple toolchain is available on macOS 14+; see [`docs/validation/activity-detector.md`](../validation/activity-detector.md).
