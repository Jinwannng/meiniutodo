# Session HUD: Quiet Liquid Glass Direction

## Decision

Keep the current HUD's compact geometry, centered single-line layout, localized
copy, state icons, placement, duration, and non-interactive behavior. Redesign
only its visual material and color treatment.

Replace the current fully saturated state-colored card with one restrained
Liquid Glass surface. State color becomes a subtle secondary signal instead of
the entire background. The recommended result is a quiet native macOS HUD, not
a notification banner.

This direction targets:

- native Liquid Glass on macOS 26 or later;
- a visually compatible standard-material fallback on macOS 14–25;
- automatic adaptation to Light/Dark appearance and accessibility settings;
- unchanged Session semantics and HUD behavior.

## Current problem

`Sources/MeiniuTodo/SessionHUDController.swift` currently builds the HUD from:

- an opaque `systemGreen`, `systemBlue`, `systemOrange`, or `systemRed` fill;
- a manual light-to-dark gradient;
- a white stroke;
- white text and symbols;
- a comparatively strong black shadow.

The states are understandable, but the full-fill system colors are too vivid.
The manual gradient and white edge simulate glossy plastic rather than using the
optical behavior of Liquid Glass. The surface reads as an alert/toast and draws
more attention than a quiet menu-bar companion should.

Increasing `.opacity()` on the outer HUD is not the fix. It would fade the text
and symbols together with the surface, weaken contrast, and still provide none
of Liquid Glass's adaptive blur, lensing, or accessibility behavior.

## Design principles

### 1. One glass body

The HUD is one transient functional layer, so apply Liquid Glass once to the
rounded HUD body. Do not glass the icon, text, cancellation badge, or nested
subregions separately.

### 2. Use `regular`, not `clear`

The HUD appears over arbitrary applications, wallpapers, and displays. Its
background is not controlled, and it contains text. Use the `regular` Glass
variant for reliable legibility.

Do not use `clear` merely to maximize transparency. Apple recommends `clear`
primarily over controlled, media-rich backgrounds with suitably bold foreground
content.

### 3. Color is a signal, not the container

Preserve the four semantic hues, but reduce them to faint Glass tints:

| State | Symbol | Starting tint |
| --- | --- | --- |
| Started | `timer` | `systemGreen` at approximately `0.14` opacity |
| Completed | `checkmark` | `systemBlue` at approximately `0.13` opacity |
| Away-ended | `figure.walk` | `systemOrange` at approximately `0.15` opacity |
| Cancelled | timer-derived icon plus xmark | `systemRed` at approximately `0.16` opacity |

These are calibration anchors, not immutable tokens. Tune them together in real
Light and Dark appearances. The four surfaces should share nearly the same
perceived luminance; hue should be noticeable only after the material and
content hierarchy are already clear.

If the system hues still feel too candy-like after low-opacity tinting, replace
them as a set with low-chroma semantic colors rather than adjusting one state in
isolation. Suggested starting hues are muted sage, slate blue, quiet ochre, and
dusty rose.

### 4. Foreground content uses adaptive system hierarchy

Change the main text and large state symbol from fixed white to adaptive
`.primary`. Keep the title semibold and the existing icon shapes. The icon
already makes each state distinguishable without relying only on color.

The cancellation xmark may use a compact high-contrast badge, but it must remain
visually derived from the Started timer icon. Do not introduce a new unrelated
cancellation symbol.

### 5. Let the system draw glass

On macOS 26+, remove the manual gradient and white glass-simulation stroke.
Native `glassEffect` owns refraction, edge treatment, tint adaptation, and
system accessibility changes.

A restrained external shadow is acceptable because the HUD occupies its own
borderless floating `NSPanel`; start around black at `0.12–0.15`, radius `8–10`,
y offset `3–4`. It must establish elevation without recreating a heavy
notification-card shadow.

On macOS 14–25, use standard Material plus the same subtle semantic tint and a
low-contrast fallback border. Do not attempt to fake Liquid Glass with several
gradients.

### 6. Keep passive HUD behavior passive

Do not add `.interactive()` to the Glass configuration. `SessionHUDPanel`
intentionally uses `ignoresMouseEvents = true`; the material should not imply
hover, click, or pointer response.

`GlassEffectContainer` is unnecessary for a single stable surface. It would add
complexity without any shapes that need to merge or morph.

## SwiftUI implementation sketch

The following is an implementation direction for the existing `SessionHUDView`,
not a mandate to copy without compiling and visually validating it. It
intentionally preserves the outer `280 × 72` panel and leaves an 8-point
transparent margin around a `264 × 56` surface.

```swift
private var chrome: some View {
    content
        .frame(width: 264, height: 56)
}

@ViewBuilder
private var surface: some View {
    if #available(macOS 26.0, *) {
        chrome
            .glassEffect(
                .regular.tint(semanticTint),
                in: shape
            )
    } else if reduceTransparency {
        chrome
            .background {
                ZStack {
                    shape.fill(Color(nsColor: .windowBackgroundColor))
                    shape.fill(semanticTint)
                }
            }
            .overlay {
                shape.strokeBorder(
                    Color.primary.opacity(0.14),
                    lineWidth: 0.75
                )
            }
    } else {
        chrome
            .background {
                ZStack {
                    shape.fill(.regularMaterial)
                    shape.fill(semanticTint)
                }
            }
            .overlay {
                shape.strokeBorder(
                    Color.primary.opacity(0.10),
                    lineWidth: 0.75
                )
            }
    }
}

var body: some View {
    surface
        .shadow(
            color: Color.black.opacity(0.14),
            radius: 9,
            x: 0,
            y: 4
        )
        .padding(8)
        .frame(width: 280, height: 72)
        .accessibilityElement(children: .combine)
}

private var semanticTint: Color {
    switch presentation.kind {
    case .started:
        return Color(nsColor: .systemGreen).opacity(0.14)
    case .completed:
        return Color(nsColor: .systemBlue).opacity(0.13)
    case .away:
        return Color(nsColor: .systemOrange).opacity(0.15)
    case .cancelled:
        return Color(nsColor: .systemRed).opacity(0.16)
    }
}
```

In `content` and `baseIcon`, use adaptive foregrounds:

```swift
Text(localized.title)
    .font(.system(size: 15.5, weight: .semibold))
    .foregroundStyle(.primary)

Image(systemName: symbolName)
    .font(.system(size: 23, weight: .semibold))
    .symbolRenderingMode(.monochrome)
    .foregroundStyle(.primary)
```

For macOS 26, allow the native Glass implementation to respond to Reduce
Transparency and Increase Contrast. Retain the explicit opaque branch only for
the legacy Material fallback unless real-device validation proves a
native-platform defect.

## Things not to change in this pass

- HUD dimensions (`280 × 72`).
- Lower-center screen placement or multi-display selection.
- 1.8-second dismissal timing.
- Current entrance geometry and Reduce Motion behavior.
- Localized factual copy.
- State-event semantics or notification delivery.
- Non-activating, pointer-transparent `NSPanel` behavior.
- The menu-bar popover.

Avoid adding Liquid Glass morphing, new controls, extra labels, decorative
gradients, multiple glass layers, or brand-heavy color during this pass.

## Visual acceptance criteria

The implementation passes only when all of the following are true:

1. At first glance the HUD reads as a translucent macOS system layer, not a
   solid green/blue/orange/red notification card.
2. Underlying content subtly influences the surface in normal transparency
   mode, but title and symbol remain immediately readable.
3. Started, Completed, Away-ended, and Cancelled remain distinguishable by
   symbol and copy even in grayscale.
4. State hue is visible but does not dominate the HUD. All four states have
   comparable visual weight.
5. Light and Dark appearances both avoid a milky white card, muddy gray slab, or
   neon-colored surface.
6. Reduce Transparency produces a stable opaque surface with a visible
   boundary.
7. Increase Contrast keeps the boundary and foreground legible.
8. The HUD never takes focus, intercepts pointer input, changes position, or
   alters its timing.
9. No transition flashes an opaque full-state color before the Glass surface
   appears.

## Visual QA matrix

Inspect every state against at least:

- a mostly white application window;
- a near-black application window;
- a colorful wallpaper or image;
- Light appearance;
- Dark appearance;
- Reduce Transparency;
- Increase Contrast;
- Reduce Motion.

Compare all four states side by side from screenshots. Tuning one state in
isolation is likely to produce inconsistent perceived saturation.

## Implementation handoff

When this direction is implemented:

1. Replace `fullColorSurface` and `tint` in `SessionHUDView` with a single
   availability-aware material surface and semantic tint.
2. Move text and symbols to adaptive foreground styles.
3. Keep the cancellation badge related to the timer foundation.
4. Update `docs/validation/session-hud.md`; it currently requires fully
   green/blue/orange/red surfaces and will become stale after this design is
   accepted.
5. Run:

```sh
swift test
./scripts/build-app.sh
codesign --verify --deep --strict --verbose=2 .build/MeiniuTodo.app
```

6. Complete the real-device visual QA matrix above before accepting the change.

## Apple references

- [Applying Liquid Glass to custom views](https://developer.apple.com/documentation/swiftui/applying-liquid-glass-to-custom-views)
- [Human Interface Guidelines: Materials](https://developer.apple.com/design/human-interface-guidelines/materials)
- [Meet Liquid Glass](https://developer.apple.com/videos/play/wwdc2025/219/)

## Success statement

MeiniuTodo's HUD should feel like a brief, calm layer of system glass carrying a
factual state change. The material establishes presence; the icon and copy
communicate meaning; color quietly confirms the state.
