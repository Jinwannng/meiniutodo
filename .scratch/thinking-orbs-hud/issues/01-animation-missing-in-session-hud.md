# Fix the missing Thinking Orbs animation in the Session HUD

Status: needs-triage

## Problem

The experimental Thinking Orbs integration does not render visibly inside the
real Session HUD. The HUD reserves the expected 28 × 28 icon area, but the area
appears empty to the user instead of showing the animated dotted orb.

This remains unresolved after converting the web bundle from an ES module to a
classic IIFE bundle, adding a JavaScript state bridge, and preloading the hidden
HUD panel. Do not treat the standalone canvas probe as user acceptance: the
probe passes against the packaged resources, while the actual HUD still fails.

## Expected result

- Starting a Session immediately shows the animated 64 px `working` orb in the
  left side of the experimental HUD for 3 seconds.
- Stopping a Session keeps the same `working` orb and shows the cancellation
  badge.
- No empty icon area or clipped orb appears in either Light or Dark appearance.

## Actual result

- The native HUD surface and text appear.
- The icon area is present but visually empty.
- The user confirmed the problem remained after the latest rebuilt app was
  supplied for acceptance.

## Reproduction

1. Build and launch the experimental branch.
2. Enable **Show Session HUD**.
3. Start a Session manually.
4. Observe the icon area on the left side of the HUD.
5. Stop the Session and inspect the cancellation HUD as well.

Failing result: only the reserved icon space is visible; no dotted animation is
perceptible.

## Work already attempted

- `5f64f2b` — added the experimental Thinking Orbs HUD integration.
- `a5ac2f4` — corrected bundled resource lookup/loading.
- `0906c4d` — replaced the module build with an IIFE bundle, added persistent
  bridge updates, and preloaded the HUD panel.
- All 107 Swift tests passed after the latest change.
- A standalone 28 × 28 `WKWebView` pixel probe passed against both source
  resources and the final `.app` bundle: its canvas contained painted pixels,
  animated over time, and switched from `working` to `solving` without a page
  reload.
- 2026-08-07: Started a new experiment using the exact
  `<ThinkingOrb state="working" size={64} speed={0.95} />` configuration,
  enlarged the HUD to contain the 64 px canvas, and changed the experiment's
  default HUD duration to 3 seconds. The packaged App probe passes for the
  64 px canvas and bridge update; direct real-HUD visual acceptance is still
  pending.

## Next investigation

The next pass must inspect the animation inside the real HUD process and view
hierarchy instead of relying on the standalone resource probe. Capture, while
the HUD is visible:

- whether the hosted `WKWebView` has a non-zero frame and is attached to a
  visible window;
- whether its page-ready callback is received by the Swift coordinator;
- whether the canvas is considered intersecting/visible by the renderer;
- whether SwiftUI replaces or dismantles the preloaded web view when the HUD
  presentation changes;
- a HUD-window snapshot or pixel sample from the actual web view.

Only mark this issue resolved after direct visual acceptance in the real HUD.

## Comments

- 2026-08-05: User requested that investigation be paused and resumed later.
  The current experiment is not accepted as fixed.
