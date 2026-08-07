# Menu Bar Session MVP

Status: ready-for-human

Current implementation: `0.5.0` on the `05` acceptance branch. This document
is the product baseline; the current delivery model and human checks are kept
in the [roadmap](roadmap.md) and [acceptance checklist](../../docs/acceptance/0.5-roadmap-completion.md).

## Problem Statement

People can spend long stretches using a Mac without deliberately starting a timer. Traditional focus timers require an explicit action before every Session, so they are easy to forget and add friction. A useful menu bar app should quietly recognize sustained Activity, start a Session automatically, tolerate brief absences, and end the Session predictably without demanding ongoing interaction.

The app must remain lightweight, native, private, and calm. It must not inspect what the user types, which applications they use, or what appears on screen.

## Solution

Build a native macOS menu bar app that observes only the elapsed time since qualifying device input.

When Activity remains valid for a configurable Activation Window, the app starts a configurable Session automatically. A Session keeps counting down during a brief absence. If input returns before the Away Grace Period expires, the same Session continues with its original deadline. If the away deadline is reached first, the Session ends with an away outcome. If the Session deadline is reached first, it ends with a completed outcome.

The app runs quietly:

- no announcement when a Session starts;
- no pause/resume workflow;
- no automatic next Session while Activity remains continuous;
- a minimal menu bar status;
  - a calm end signal for completed and away-ended Sessions, delivered through
    either the HUD or Notification Center;
  - an optional Meiniu Signature sound for completed Sessions;
- local storage only, with no analytics or network service.

Default values are a 1-minute Activation Window, a 40-minute Session, and a 1-minute Away Grace Period.

## User Stories

1. As a Mac user, I want the app to run from the menu bar, so that it stays available without occupying the Dock or requiring a normal app window.
2. As a Mac user, I want the app to remain quiet while waiting, so that it does not compete for my attention.
3. As a Mac user, I want qualifying keyboard, mouse, and scrolling input to count as Activity, so that normal computer use can trigger a Session.
4. As a privacy-conscious user, I want the app to observe only elapsed input time, so that it never records key values, pointer positions, application names, or screen content.
5. As a Mac user, I want sustained Activity to enter an Activation Window, so that a single accidental input does not immediately start a Session.
6. As a Mac user, I want the Activation Window to default to one minute, so that automatic start happens quickly without being instantaneous.
7. As a Mac user, I want interrupted qualification to reset, so that automatic start represents continuous Activity.
8. As a Mac user, I want a completed Activation Window to start a Session silently, so that the app does not interrupt my flow.
9. As a Mac user, I want to start a Session manually, so that I can begin immediately when I choose.
10. As a Mac user, I want manual start to bypass the Activation Window, so that explicit intent is acted on immediately.
11. As a Mac user, I want manually and automatically started Sessions to follow the same away and completion rules, so that Session behavior is predictable.
12. As a Mac user, I want the Session duration to default to 40 minutes, so that the initial behavior matches my preferred focus length.
13. As a Mac user, I want the remaining Session time in the menu bar, so that I can check it without opening the menu.
14. As a Mac user, I want a distinct but subtle away indicator, so that I can understand why a running Session may end early.
15. As a Mac user, I want a brief absence to preserve the same Session, so that stepping away momentarily does not require restarting.
16. As a Mac user, I want the countdown to continue during Away Grace, so that the Session keeps its original wall-clock deadline.
17. As a Mac user, I want returning before the away deadline to resume the Running state, so that the temporary absence is tolerated.
18. As a Mac user, I want reaching the away deadline to end the Session, so that time away from the computer is not treated as continued focus.
19. As a Mac user, I want a Session whose own deadline arrives first to count as completed, so that normal completion is not misclassified as away-ended.
20. As a Mac user, I want an exact deadline tie to count as completed, so that boundary behavior is deterministic.
21. As a Mac user, I want to stop a Session manually, so that I retain direct control.
22. As a Mac user, I want manual Stop to produce a cancelled outcome without a completion reminder, so that cancellation is not reported as success.
23. As a low-interaction user, I do not want pause/resume controls, so that the product remains simple and mostly automatic.
24. As a Mac user, I do not want a new Session to start automatically immediately after completion, so that the app does not create an endless cycle.
25. As a Mac user, I want auto-start suppressed after completion or manual cancellation until a genuine Activity break occurs, so that continuous use cannot trigger a disguised automatic next Session.
26. As a Mac user, I want manual Start to remain available while auto-start is suppressed, so that I can intentionally begin another Session.
27. As a Mac user, I want lock, display sleep, and system sleep treated as being away, so that the lifecycle matches actual device availability.
28. As a Mac user, I want a short lock or sleep to preserve the Session if the away deadline has not passed, so that brief interruptions behave consistently.
29. As a Mac user, I want a long lock or sleep to end the Session as away-ended unless completion occurred first, so that elapsed absence is handled correctly.
30. As a Mac user, I want a basic reminder when a Session completes, so that I know the Session has ended.
31. As a Mac user, I want a different reminder when a Session ends because I was away, so that I can distinguish completion from interruption.
32. As a Mac user, I do not want a notification when a Session starts, so that automatic behavior remains silent.
33. As a Mac user, I do not want notification action buttons in the MVP, so that reminders remain informational.
34. As a privacy-conscious user, I want notification permission requested only after I explicitly enable reminders, so that the app does not prompt unexpectedly at launch.
35. As a user who denies notification permission, I want Session behavior to continue normally, so that reminders are not a hard dependency.
36. As a Mac user, I want to configure Session duration, so that the app matches my working rhythm.
37. As a Mac user, I want to configure the Activation Window, so that I control how quickly automatic start occurs.
38. As a Mac user, I want to configure the Away Grace Period, so that I control how much absence a Session tolerates.
39. As a Mac user, I want to disable auto-start, so that I can use only manual Sessions when preferred.
40. As a Mac user, I want to hide remaining time from the menu bar, so that I can reduce visual pressure.
41. As a Mac user, I want running Session settings snapshotted at start, so that editing Settings cannot move a live deadline unexpectedly.
42. As a Mac user, I want changing the Activation Window during qualification to restart qualification, so that the new rule applies cleanly.
43. As a Mac user, I want changing Away Grace during a Session to affect only the next Session, so that current Session semantics remain stable.
44. As a Mac user, I want an optional launch-at-login setting, so that the app can be available without manual startup.
45. As a Mac user, I want launch at login to require explicit opt-in, so that installing the app does not silently change login behavior.
46. As a Mac user, I want an unexpectedly interrupted app to restore a still-valid Session, so that a crash or update does not lose state.
47. As a Mac user, I want expired restored state finalized once, so that relaunch cannot duplicate outcomes or reminders.
48. As a Mac user, I want explicit Quit during a Session to act as cancellation, so that quitting has a clear meaning.
49. As a Mac user, I want settings and active state stored locally, so that the app does not require an account or internet connection.
50. As a privacy-conscious user, I want no analytics or remote requests, so that device-use information remains on my Mac.
51. As a Mac user, I want the menu to expose current state, Start or Stop, Settings, and Quit, so that necessary control remains easy to find.
52. As a Mac user, I want the app to avoid third-party runtime dependencies, so that it remains small and maintainable.

## Implementation Decisions

- Build a greenfield native macOS app targeting macOS 14 or later.
- Use only Apple frameworks: Swift, SwiftUI, AppKit where needed, CoreGraphics, UserNotifications, ServiceManagement, Foundation, and OSLog.
- Enable App Sandbox and request no unnecessary entitlements.
- Prefer `MenuBarExtra` for the menu bar scene. Validate lifecycle and label updates in a prototype; use `NSStatusItem` only if the prototype reveals a material reliability problem.
- Implement device-use detection independently through a low-frequency `CGEventSource` query. Do not copy Aware source or assets.
- Prefer elapsed-input polling over a global keyboard event monitor in the MVP to reduce Accessibility and privacy burden.
- Begin activity polling at approximately 1 Hz with timer tolerance. Measure idle CPU and energy impact before accepting the implementation.
- Treat keyboard input, mouse clicks/movement, and scrolling as qualifying Activity without retaining event details.
- Separate platform observation from product policy:
  - `ActivityDetector` converts system input age and sleep/lock signals into Activity updates.
  - `SessionEngine` owns all state transitions, deadlines, outcomes, and auto-start eligibility.
  - `SettingsStore` owns validated user preferences.
  - `SessionStore` owns the minimal recovery snapshot.
  - `NotificationClient` owns authorization state and end reminders.
  - `MenuBarUI` renders state and exposes Start, Stop, Settings, and Quit.
- Make `SessionEngine` deterministic and independent of AppKit. Inject time and Activity updates rather than reading global clocks or system APIs directly.
- Model Waiting, Qualifying, Running, Away Grace, and an internal Suppressed state. Model completed, away, and cancelled as Session outcomes.
- Begin Away Grace from the most recent qualifying input time. Returning strictly before its deadline preserves the Session; reaching or passing it ends the Session.
- Resolve competing deadlines by earliest deadline. Resolve an exact tie as completed.
- Snapshot Session duration and Away Grace when a Session starts.
- Reset qualification if its configured duration changes.
- After completed or cancelled outcomes, suppress auto-start until Activity ends and a new Activity begins. Away-ended Sessions are already re-armed because Activity has ended.
- Allow manual Start to bypass qualification and suppression.
- Persist preferences with `UserDefaults`.
- Persist only the minimum active Session snapshot required for crash/update recovery: identity, start and end times, most recent Activity time, start mode, state, and relevant setting snapshot.
- Restore valid state after an unexpected relaunch. Explicit Quit cancels and clears active state.
- Request notification permission only in response to an explicit user action enabling reminders.
- Send minimal local notifications for completed and away outcomes. Do not notify for start or cancellation.
- If notification permission is unavailable, preserve Session behavior and reflect the result in menu bar state without repeated prompts.
- Treat HUD and Notification Center as mutually exclusive end-feedback modes;
  if Notification Center permission is denied, fall back to HUD delivery.
- Keep completed sound policy independent from the visual delivery mode; away
  and cancelled outcomes are quiet by default.
- Allow direct keyboard editing of timing values while retaining native stepper
  controls.
- Keep a passive recent-outcome marker and daily aggregate summary available
  without building a full event-history database.
- Use aggregate power assertions only as an opt-in experimental signal during an
  existing Session; never use them to identify an app or trigger a Session.
- Use `SMAppService` for the explicit launch-at-login setting.
- Use privacy-safe `OSLog` entries for lifecycle and error diagnosis. Do not log input details.
- Do not add history, analytics, a database, or network services in the MVP.
- Aware is reference material only because its repository is all-rights-reserved. TomatoBar is MIT, but the MVP should remain dependency-free and must not reuse separately licensed sound assets.

## Testing Decisions

- Use `SessionEngine` as the primary and highest behavior-testing seam. Tests should supply time, Activity changes, commands, and setting snapshots, then assert externally visible state, outcomes, and requested effects.
- Test product behavior rather than timer implementation. Do not assert polling loops, task counts, internal enum layout, or specific framework calls.
- Cover automatic qualification, reset, manual start, manual cancellation, Away Grace return, away expiration, normal completion, exact deadline ties, sleep/wake elapsed time, suppression, and re-arming.
- Use injected controllable clocks to test exact boundaries without wall-clock sleeps.
- Test that a running Session preserves its settings snapshot while new Sessions receive updated settings.
- Test persistence through the highest available seam: serialize a live Session snapshot, recreate the application model, and assert one correct restored or finalized outcome.
- Test notification behavior through a replaceable notification interface, asserting requested completed/away notifications and absence of start/cancelled notifications.
- Test permission-denied behavior without invoking the real system prompt.
- Validate `ActivityDetector` separately with a small macOS integration prototype:
  - verify qualifying event coverage;
  - verify behavior inside App Sandbox;
  - verify that no Accessibility permission is required for the chosen query;
  - verify lock, display sleep, and system sleep signals;
  - measure idle CPU and energy impact at the proposed polling frequency.
- Perform a focused manual menu bar acceptance pass for icon state, countdown updates, Settings, Start, Stop, and Quit.
- There is no prior test suite in this greenfield repository. Aware's clock-driven state tests are useful conceptual prior art, but no source should be copied.

## Out of Scope

- Notification action buttons
- Pause/resume
- Automatic next Session
- Break Sessions or Pomodoro cycles
- Global keyboard shortcuts
- Detailed Session history and statistics
- Data export
- Accounts, sync, cloud storage, analytics, or telemetry
- Per-application tracking
- Key values, pointer positions, screen capture, or content inspection
- iOS, iPadOS, visionOS, or Windows versions
- App Store packaging, notarization, and public release automation

## Further Notes

- The app is intentionally action-light. Automatic start, away detection, and end behavior should work without ongoing user interaction.
- “No automatic continuation” requires explicit auto-start suppression after completed and cancelled outcomes; simply returning to Waiting would restart qualification while the user remains active.
- Proposed setting defaults:
  - Auto-start: on
  - Activation Window: 1 minute
  - Session duration: 40 minutes
  - Away Grace Period: 1 minute
  - Show remaining time: on
  - End delivery: HUD
  - Sound: off in the default HUD mode
  - Launch at login: off
- Suggested configurable ranges:
  - Activation Window: 10 seconds to 30 minutes
  - Session duration: 1 to 180 minutes
  - Away Grace Period: 10 seconds to 30 minutes
- The initial ActivityDetector/menu bar gate is complete. The current release
  gate is unified human acceptance of Session boundaries, feedback delivery,
  accessibility, and multi-display HUD behavior.
