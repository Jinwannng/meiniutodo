# Show a Liquid Glass HUD when Sessions start or are cancelled

Status: ready-for-human

## What to build

Show a brief, non-interactive HUD on the active display when a Session starts or
the user manually cancels it. Both automatic and manual starts use the same
started presentation. The HUD is enabled by default, can be disabled in
Settings, and persists that preference locally.

The presentation should follow the macOS Liquid Glass visual language: a
floating translucent surface, system vibrancy, continuous rounded corners,
subtle edge highlights and shadow, an expressive SF Symbol, and restrained
accent color. Use native Liquid Glass APIs where available on macOS 26 and a
visually consistent system-material fallback on supported earlier macOS
versions. It must remain legible in light mode, dark mode, increased contrast,
and reduced transparency.

The HUD appears horizontally centered in the lower area of the active display,
slightly above the position normally occupied by a bottom Dock. Use the display
containing the menu bar interaction when one exists; otherwise use the display
containing the pointer, falling back to the main display. Position its bottom
edge above both a fixed lower-screen comfort inset and the display's visible
frame so it never overlaps a visible bottom Dock. A left/right Dock or an
automatically hidden Dock must not pull the HUD away from this lower-center
anchor.

The HUD does not activate the app or take keyboard focus, and does not move or
dismiss the menu bar popover. It fades and scales in, remains visible briefly,
then dismisses itself. Reduced Motion replaces spatial motion with a simple
fade. Rapid successive events replace the visible HUD instead of stacking
windows.

Once a Session is Running, keep the visible menu bar label compact: show only
the remaining countdown, without a “Session”, “Focus”, or “专注” prefix. The
running icon and accessibility description still communicate the Session
state. If menu bar countdown visibility is disabled, show the running icon
without text. Popover and right-click menu state labels remain unchanged.

Keep this slice intentionally narrow. Session completion, Away-ended outcomes,
custom placement, duration controls, custom sounds, notification actions, and
interactive HUD controls remain out of scope.

## Acceptance criteria

- [x] A persisted “Show Session HUD” setting exists, is enabled by default, and
      can disable all HUD presentation without changing Session behavior.
- [x] Manual Start and automatic start each show exactly one localized started
      HUD on the active display.
- [x] Manual Stop shows exactly one localized cancelled HUD before the Session
      returns to Waiting.
- [x] Explicit app Quit does not delay termination solely to present a cancelled
      HUD.
- [x] While Running with countdown visibility enabled, the visible menu bar text
      contains only the localized remaining time (for example `39:59`) and never
      includes “Session”, “Focus”, or “专注”.
- [x] While Running with countdown visibility disabled, the menu bar shows only
      the running-state icon; its localized accessibility description still
      identifies the Session state.
- [x] Removing the visible state prefix does not change the state labels inside
      the popover or right-click menu.
- [x] Started and cancelled HUDs are immediately distinguishable through their
      SF Symbol, accent treatment, and localized English/Simplified Chinese copy.
- [x] The HUD is horizontally centered near the bottom of the active display,
      with its bottom edge at least 96 pt above the physical screen bottom and
      at least 24 pt above the visible frame's bottom edge.
- [x] A visible bottom Dock is never overlapped; left/right and automatically
      hidden Dock configurations retain the intended lower-center placement.
- [x] Multi-display placement follows the interaction screen, then the pointer
      screen, then the main display as deterministic fallbacks.
- [x] The HUD is a borderless, non-activating, non-key floating surface that
      never steals focus or blocks keyboard and pointer input.
- [x] Opening, updating, or dismissing the HUD does not move, close, or resize an
      open menu bar popover.
- [x] The visual treatment uses native Liquid Glass APIs on macOS 26 when
      available and a system-material fallback without raising the current
      macOS 14 minimum deployment target.
- [x] Light mode, dark mode, Increased Contrast, and Reduce Transparency retain
      readable text, visible boundaries, and clear status distinction.
- [x] The entrance and exit use restrained fade/scale motion; Reduce Motion uses
      a fade-only alternative.
- [x] The HUD dismisses automatically after a short fixed interval, and a new
      event replaces rather than stacks over an existing HUD.
- [x] Behavior tests cover default/persisted enablement, event-to-presentation
      mapping, disabled behavior, exactly-once presentation, replacement, and
      automatic dismissal using injected time.
- [x] Manual verification documents the passing appearance and exact validation
      steps for both languages, both appearance modes, accessibility variants,
      focus behavior, and popover stability.

## Blocked by

None - Issues 02 and 06 already provide the required Session outcomes and
persisted Settings infrastructure.

## Comments

- 2026-07-30: Created after acceptance of the 0.2 Demo MVP. This issue adds
  default-on start/cancel HUD feedback without expanding Session lifecycle
  semantics.
- 2026-07-30: Placement clarified as lower-center on the active display, above
  the conventional bottom-Dock region with safe behavior for alternate Dock
  positions, auto-hide, and multiple displays.
- 2026-07-30: Running menu bar presentation clarified: show only the countdown,
  without “Session”, “Focus”, or “专注”; keep semantic state text in
  accessibility, popover, and context-menu surfaces.
- 2026-07-30: Implemented a default-on persisted HUD preference, a
  timestamp-driven exactly-once/replacement coordinator, localized start/cancel
  presentations, a non-activating lower-center AppKit panel, native macOS 26
  Liquid Glass with a system-material fallback, accessibility-aware animation,
  and the compact menu bar countdown.

## Verification

- `SessionHUDCoordinatorTests`: 7 tests passed.
- `swift test`: 55 tests passed, 0 failures.
- `./scripts/build-app.sh`: production app built and ad-hoc signed successfully.
- Real-device visual, Dock, multi-display, focus, and accessibility acceptance
  follows `docs/validation/session-hud.md`.
- User acceptance: passed for HUD appearance, Dock positioning, popover
  stability, menu bar countdown, and 0.2 Demo interaction behavior.
