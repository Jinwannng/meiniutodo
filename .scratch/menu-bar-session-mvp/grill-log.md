# Menu Bar Session MVP — Self-Grill Log

Date: 2026-07-29
Status: Draft for user review
Scope: Native, lightweight macOS menu bar app

## Legend

- **Confirmed** — explicitly accepted in conversation
- **Proposed** — recommendation from this self-grill, awaiting review
- **Experiment** — must be validated with a small prototype
- **Deferred** — intentionally outside MVP

## Product Contract

The app runs quietly in the menu bar. It recognizes sustained device use, starts a configurable Session, ends that Session when its duration expires or the user stays away beyond the configured Away Grace Period, and provides a minimal end reminder.

Default values:

- Activation Window: 1 minute
- Session duration: 40 minutes
- Away Grace Period: 1 minute

## Proposed State Model

| State | User-visible | Meaning |
| --- | --- | --- |
| Waiting | Yes | Auto-start is armed and waiting for Activity |
| Qualifying | Subtle | Activity is present and the Activation Window is accumulating |
| Running | Yes | A Session is active and its countdown is running |
| Away Grace | Yes | Input has stopped, but the Session remains valid until the grace deadline |
| Suppressed | No | Auto-start is temporarily disarmed after completion or manual cancellation |
| Ended event | Notification only | A Session produced a completed, away-ended, or manually-cancelled outcome |

Recommended transitions:

```text
Waiting -> Qualifying
  on first qualifying input

Qualifying -> Running
  when uninterrupted Activity reaches the Activation Window

Qualifying -> Waiting
  when Activity ends before the Activation Window completes

Running -> Away Grace
  when input stops

Away Grace -> Running
  when input returns before the away deadline

Running / Away Grace -> Ended(completed)
  when the Session deadline is the first deadline reached

Away Grace -> Ended(away)
  when the away deadline is the first deadline reached

Running / Away Grace -> Ended(cancelled)
  when the user manually stops

Ended(completed or cancelled) -> Suppressed
  until a genuine Activity break occurs

Ended(away) -> Waiting
  because the Activity has already ended
```

## Grill Decisions

### Session lifecycle

| ID | Question | Decision | Status |
| --- | --- | --- | --- |
| Q01 | Does automatic start require sustained Activity? | Yes. Activity must remain valid for the full Activation Window. | Confirmed |
| Q02 | What happens if Activity breaks during qualification? | Qualification resets to zero. | Confirmed |
| Q03 | Does manual start wait for the Activation Window? | No. Manual start begins immediately. | Confirmed |
| Q04 | Do manually and automatically started Sessions behave differently after starting? | No. They use identical countdown and away rules. | Confirmed |
| Q05 | Is pause/resume part of MVP? | No. The only direct controls are Start and Stop. | Confirmed |
| Q06 | What does manual Stop mean? | End immediately with outcome `cancelled`; do not show a completion reminder. | Confirmed |
| Q07 | Does Away Grace pause the countdown? | No. Wall-clock time continues to elapse. | Confirmed |
| Q08 | What happens if the user returns before the away deadline? | The same Session continues with its original end time. | Confirmed |
| Q09 | What happens at or after the away deadline? | The Session ends with outcome `away`. It cannot be revived. | Confirmed |
| Q10 | What if Session and away deadlines are close together? | Whichever deadline occurs first determines the outcome. A tie resolves as `completed`. | Proposed |
| Q11 | Do setting changes alter a running Session? | No. The Session snapshots timing settings at start. | Confirmed |
| Q12 | Does normal completion immediately start another Session? | No. Automatic continuation is disabled by default. | Confirmed |
| Q13 | How is “no automatic continuation” enforced while the user remains active? | After completion or manual cancellation, auto-start stays suppressed until Activity genuinely ends and a new Activity begins. Manual Start still works. | Proposed — critical review |

### Activity semantics

| ID | Question | Decision | Status |
| --- | --- | --- | --- |
| Q14 | Which inputs count as Activity? | Keyboard input, mouse clicks/movement, and trackpad or mouse scrolling. | Confirmed |
| Q15 | Is input content recorded? | No. Record only elapsed time since qualifying input; never record key values, pointer positions, or app names. | Confirmed |
| Q16 | What starts qualification after app launch? | The first qualifying input observed after launch; do not infer or backdate prior Activity. | Proposed |
| Q17 | What defines an Activity break before a Session starts? | No qualifying input for the configured Away Grace Period. | Proposed |
| Q18 | How are lock, display sleep, and system sleep treated? | Treat them as being away. On wake, compare elapsed time with the same Away Grace Period. | Confirmed |
| Q19 | Does a short sleep preserve the Session? | Yes, if the away deadline was not reached; countdown time still elapsed. | Confirmed |
| Q20 | Does a long sleep end the Session? | Yes, with outcome `away`, unless the Session completion deadline occurred first. | Confirmed plus Q10 |

### End reminders

| ID | Question | Decision | Status |
| --- | --- | --- | --- |
| Q21 | Is Session start announced? | No. Start is silent. | Confirmed |
| Q22 | Is normal completion announced? | Yes, with a minimal “Session completed” system notification. | Confirmed in roadmap; implementation boundary proposed |
| Q23 | Is away-ended announced? | Yes, with distinct “Session ended because you were away” wording. | Confirmed |
| Q24 | Is manual cancellation announced? | No. | Confirmed |
| Q25 | Does the MVP notification include action buttons? | No. | Confirmed |
| Q26 | Is HUD part of MVP? | No. HUD and channel customization are deferred to v0.2. | Confirmed |
| Q27 | When is notification permission requested? | Do not prompt at app launch. Present an “Enable notifications” control in the menu; request system permission only after the user activates it. | Proposed — critical review |
| Q28 | What if permission is denied? | Session behavior continues; the menu bar reflects the ended state. Do not repeatedly prompt. | Proposed |

### Menu bar and settings

| ID | Question | Decision | Status |
| --- | --- | --- | --- |
| Q29 | What appears while Waiting? | A quiet static icon with no timer text. | Confirmed |
| Q30 | What appears while Qualifying? | A subtle state change, without a visible countdown. | Confirmed |
| Q31 | What appears while Running? | Remaining Session time. | Confirmed |
| Q32 | What appears during Away Grace? | Remaining Session time plus a distinct away-state icon. | Confirmed |
| Q33 | What controls are in the menu? | Current state, Start or Stop, Settings, and Quit. No Pause. | Proposed |
| Q34 | Is auto-start enabled by default? | Yes, with a setting to disable it. | Confirmed |
| Q35 | Is launch at login enabled by default? | No. Offer an explicit setting using the system login-item API. | Proposed |
| Q36 | What happens if Activation Window changes during Qualifying? | Reset qualification and apply the new value. | Proposed |
| Q37 | What happens if Away Grace changes during a Session? | Apply it to the next Session; preserve the current Session snapshot. | Proposed |

Recommended MVP settings:

| Setting | Default | Suggested range |
| --- | --- | --- |
| Auto-start | On | On / Off |
| Activation Window | 1 minute | 10 seconds–30 minutes |
| Session duration | 40 minutes | 1–180 minutes |
| Away Grace Period | 1 minute | 10 seconds–30 minutes |
| Show remaining time | On | On / Off |
| End reminders | Requires user opt-in | On / Off |
| Launch at login | Off | On / Off |

### Persistence and recovery

| ID | Question | Decision | Status |
| --- | --- | --- | --- |
| Q38 | Where are settings stored? | `UserDefaults` / `@AppStorage`; no database. | Proposed |
| Q39 | Is the active Session persisted? | Persist only the minimum Session snapshot needed for crash or update recovery. | Proposed — critical review |
| Q40 | What happens after an unexpected relaunch? | Restore a still-valid Session; otherwise finalize the earliest elapsed outcome once. | Proposed |
| Q41 | What does explicit Quit do during a Session? | Treat it as manual cancellation and clear pending Session state. | Proposed |
| Q42 | Is history stored in MVP? | No. Keep only current state and settings. | Deferred |
| Q43 | Is analytics or network access used? | No. The app is local-only. | Confirmed |

### Native architecture and risk

| ID | Question | Decision | Status |
| --- | --- | --- | --- |
| Q44 | Which platform stack is used? | Swift, SwiftUI, AppKit, CoreGraphics, UserNotifications, ServiceManagement, and OSLog only. | Proposed |
| Q45 | Are third-party packages allowed in MVP? | No. | Confirmed direction |
| Q46 | Which menu bar API is preferred? | Begin with `MenuBarExtra`; fall back to `NSStatusItem` only if the prototype exposes lifecycle or update problems. | Experiment |
| Q47 | How is recent input detected? | Independently implement a low-frequency `CGEventSource` query; do not copy Aware source. | Proposed plus license constraint |
| Q48 | Is a global keyboard event monitor required? | Prefer not to use one in MVP, reducing Accessibility and privacy burden. | Experiment |
| Q49 | What polling rate is acceptable? | Start at 1 Hz with tolerance; measure idle energy impact in the prototype. | Experiment |
| Q50 | What macOS version is targeted? | Recommend macOS 14 or later for a small modern codebase. | Proposed — critical review |
| Q51 | Is the app sandboxed? | Yes, with no unnecessary entitlements. | Proposed |
| Q52 | How is logging handled? | Privacy-safe `OSLog` state transitions only; never log input details. | Proposed |
| Q53 | Can Aware code or assets be copied? | No. Aware is all-rights-reserved; reimplement behavior independently. | Confirmed constraint |
| Q54 | Can TomatoBar code be reused? | MIT code may be reused with notice, but MVP should remain dependency-free and avoid separately licensed sound assets. | Confirmed constraint |

## Proposed Code Boundaries

```text
App
├── ActivityDetector
│   └── Converts system input age and sleep events into Activity updates
├── SessionEngine
│   └── Pure deterministic state transitions and deadlines
├── SettingsStore
│   └── User-configurable defaults and validation
├── SessionStore
│   └── Minimal crash/relaunch recovery snapshot
├── NotificationClient
│   └── Permission state and end reminders
└── MenuBarUI
    └── Status label, menu controls, and Settings scene
```

`SessionEngine` should depend on injected clocks and input events so its behavior can be tested without AppKit.

## MVP Acceptance Scenarios

1. First qualifying input begins qualification.
2. Sustained Activity for the configured Activation Window starts a Session.
3. Activity breaking before qualification completes resets qualification.
4. Manual Start begins immediately.
5. A 30-second absence with a 60-second Away Grace returns to the same Session; the 30 seconds were consumed.
6. A 60-second absence ends the Session exactly once with outcome `away`.
7. If Session completion precedes the away deadline, outcome is `completed`.
8. Manual Stop produces `cancelled` and no completion reminder.
9. System sleep and lock follow the same away-deadline rule.
10. A running Session keeps its original timing settings after Settings change.
11. Completion does not auto-start a new Session while Activity remains continuous.
12. Notification permission denial does not break Session behavior.
13. App relaunch does not duplicate an outcome or notification.
14. Idle operation records no input content and performs no network requests.

## Deferred Roadmap

### v0.2 — Reminder channels

- HUD using a non-activating panel
- Notification Center and HUD as independent switches
- HUD placement, duration, animation, and multi-display behavior
- Sound and notification preview

### v0.3 — Session control

- Optional automatic next Session
- Optional breaks
- Keyboard shortcuts
- Notification actions

### v0.4 — Local insight

- Session history
- Completed versus away-ended summaries
- Export
- Localization and accessibility polish

## Critical Review Flags

These are the decisions most likely to change the implementation shape:

1. **Auto-start re-arming** — recommendation: completion/manual cancellation suppresses automatic restart until a real Activity break.
2. **Notification permission timing** — recommendation: request only after explicit user action in the menu.
3. **Session recovery** — recommendation: restore after crash/update, but explicit Quit cancels.
4. **Minimum macOS version** — recommendation: macOS 14+.
5. **Activity detector feasibility** — validate `CGEventSource`, sandbox behavior, permissions, and idle energy in a prototype before building the full MVP.
