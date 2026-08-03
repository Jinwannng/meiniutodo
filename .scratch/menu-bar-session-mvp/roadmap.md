# MeiniuTodo Roadmap

Status: ready-for-human

Last updated: 2026-08-03

Current gate: the 0.5.0 implementation is complete and awaiting the unified
human acceptance pass.

## Product direction

MeiniuTodo is not a Pomodoro timer that tells the user when to work or rest.
It is a native, lightweight menu bar companion that quietly recognizes a
continuous period of device use and leaves a factual, recognizable signal at
the session boundary.

Product principles:

- Automatic and mostly silent during normal use.
- Expressive at meaningful boundaries, without urgency or moral judgment.
- Local-only and privacy-first: no key values, pointer positions, app names,
  screen content, accounts, analytics, or network service.
- Native Apple frameworks and a small runtime footprint.
- User controls should be available, but the product should not require
  repeated user actions.

## Current baseline

Version 0.5.0 acceptance build includes:

- Native macOS menu bar shell.
- Activity detection based on elapsed time since qualifying input.
- One-minute default Activation Window.
- Forty-minute default Session.
- One-minute default Away Grace Period.
- Automatic start, manual Start/Stop, suppression, re-arm, and recovery.
- Configurable local settings and launch-at-login.
- Completed and away end reminders.
- English and Simplified Chinese localization.
- Weighted start/completed/away/cancelled HUD and factual local feedback.
- Explainable state, Activity streak, return receipt, recovery result, and
  bounded Session extension.
- Quick presets, URL commands, daily summary, and configurable HUD placement
  and duration.

## State and event semantics

Keep the Session outcome model small:

- `completed`
- `away`
- `cancelled`

Add event metadata as feedback becomes richer:

- actual elapsed duration;
- start mode: automatic or manual;
- continuity: uninterrupted, grace-recovered, or passive-supported;
- delivery context: live or recovered after relaunch;
- whether the user was present when feedback was delivered.

`completed` must not automatically mean “forty minutes without any absence”.
A Session that briefly entered Away Grace and recovered can still complete, but
should receive a lower-weight signal and should not use “连续使用” copy.

The intended architecture is:

```text
Activity signals
      |
      v
SessionEngine -> SessionEvent -> FeedbackPolicy
                                      |
                    +-----------------+------------------+
                    v                 v                  v
                  HUD              Sound             Notification
                                      |
                                      v
                               Menu-bar trace
```

HUD, sound, notification, and menu-bar trace should consume one normalized
event instead of independently inferring state transitions.

## Roadmap

### 0.2.1 — Boundary Correctness (implemented)

Implementation TODO: [10-boundary-correctness-0.2.1.md](issues/10-boundary-correctness-0.2.1.md)

This slice was implemented as the first post-0.2 correction and is included in
the current 0.5.0 acceptance build. Its historical issue remains the source of
the detailed acceptance checklist.

- [x] Show HUD for completed and away outcomes.
- [x] Fix notification sound authorization and delivery.
- [x] Fix the nested-circle HUD icon composition.
- [x] Use factual, declarative end copy.
- [x] Make all three timing values directly editable by keyboard while
      retaining Stepper controls.
- [x] Preserve exactly-once behavior, recovery behavior, and existing Session
      semantics.

The current build uses continuity metadata to avoid making a stronger
“uninterrupted” claim than the engine can prove.

### 0.3 — Meiniu Signal (implemented)

Build the product-level feedback system on top of `SessionEvent` and
`FeedbackPolicy`.

Signal weighting:

| Event | HUD | Sound | Notification | Menu trace |
| --- | --- | --- | --- | --- |
| Automatic start | Silent by default | None | None | Live countdown |
| Manual start | Short confirmation | None | None | Live countdown |
| Completed, uninterrupted | Strongest | Full Meiniu motif | Factual | Solid dot |
| Completed after grace recovery | Medium | Short motif | Factual | Hollow dot |
| Away-ended | Muted closure | Silent by default | Factual | Muted marker |
| Cancelled | Short neutral confirmation | None | None | None |

Product work included in the current build:

- [x] Add completion/away/restored HUD presentations and localized icon families.
- [x] Add continuity metadata so signal weight and copy remain truthful.
- [x] Introduce an original Meiniu signature sound, not a copied TomatoBar asset.
- [x] Keep one sound owner per event to prevent HUD and notification double-play.
- [x] Rotate a small deterministic pool of factual copy; keep titles stable.
- [x] Add a passive recent-outcome marker to the menu bar.
- [x] Add a non-blinking, passive countdown tint/weight change in the final two
  minutes.
- [x] Add simple feedback settings: HUD, sound mode, sound volume/preview,
  notifications, recent marker, and final-warning toggle.

The current 0.5.0 delivery model uses one primary end-feedback surface at a
time:

- HUD mode shows the in-app HUD and does not send an end notification.
- Notification Center mode sends the system notification and does not show the
  end HUD.
- Sound is an independent policy. System Default is used for completed
  Notification Center reminders; Meiniu Signature plays the local signature
  sound for completed events; Away and cancelled events are quiet by default.
- If Notification Center permission is denied, the app falls back to HUD mode.

Recommended marker behavior:

- A completed marker may remain until the next genuine Activity break.
- An away marker should remain until the menu is opened or the next Session
  begins, because clearing it on the first return input makes it nearly
  impossible to see.
- Store only the latest result, timestamp, duration, and continuity; do not
  create a full history database in this release.

### 0.3 Experimental — Passive Engagement (implemented, opt-in)

Explore aggregate macOS power assertions as weak supporting evidence.

- Read only system-wide status through `IOPMCopyAssertionsStatus`.
- Never enumerate the owning process or read app identity.
- Never use an assertion to trigger Activation Window or automatic start.
- Lock, display sleep, and system sleep always override the signal.
- Treat `PreventUserIdleDisplaySleep` as stronger passive-media evidence.
- Treat `PreventUserIdleSystemSleep` alone as insufficient evidence for
  continued human attention.
- Poll only during an existing Session at a low frequency.
- Keep this experiment separate from the 0.2.1/0.3 release gate.

The experiment must explicitly test PDF reading, web reading, full-screen video,
music, downloads, `caffeinate`, lock/sleep, Sandbox behavior, and energy use.
Power assertions are not a general reading detector; if they do not materially
reduce false away detection, they should remain opt-in or be removed.

### 0.4 — Explainable Autopilot (implemented)

- [x] Explain the current Session state and the last end reason in the menu.
- [x] Show a low-interaction return receipt after an away-ended Session.
- [x] Show current Activity streak without scores, rankings, or gamification.
- [x] Add optional `Extend 5 min` / `Extend 10 min` menu actions.
- [x] Improve recovered-session feedback so stale HUDs are not shown after
      relaunch.

### 0.5 — Calm Controls and Local Awareness (implemented)

- [x] Quick duration presets for 20, 40, and 60 minutes.
- [x] URL scheme for explicit start/stop/toggle/extend/show control.
- [x] Minimal local daily summary without an event-history database.
- [x] Top/bottom HUD placement and short/standard/long duration settings.
- [x] VoiceOver and Reduce Motion/Transparency implementation polish.
- [ ] Complete the unified human acceptance pass for appearance, keyboard
      focus, multi-display, lock/sleep, and energy impact.

## Settings information architecture

Keep the main settings surface small:

### Timing

- Auto-start.
- Activation Window.
- Session duration, default 40 minutes.
- Away Grace Period, default 1 minute.

### Feedback

- Show end HUD.
- Sound mode and preview.
- End reminders.
- Delivery mode: HUD or Notification Center.
- Sound mode: off, system default, or Meiniu Signature.
- Recent outcome marker.
- Final two-minute passive warning.

### Advanced

- Experimental passive-media assistance.
- Future HUD placement and duration.

Copy rotation and signal weight should remain product policy, not user-facing
micro-settings. Too many intensity controls would turn a quiet utility into a
configuration cockpit.

## Non-goals

- Default Pomodoro work/rest loops.
- Repeating ticking sounds.
- Forced break prompts or imperative coaching.
- Per-application tracking.
- Screen, camera, or content analysis.
- Cloud sync, accounts, analytics, or remote services.
- Full history and productivity scoring in the next release.

## Reference products

TomatoBar is a reference for configurable timer boundaries, optional sounds,
notifications, and quick controls. Aware is a reference for passive menu-bar
visibility and active-use duration. Their product ideas can inform MeiniuTodo,
but source code and assets should not be copied. Aware is all-rights-reserved,
and TomatoBar documents separately licensed timer sounds.
