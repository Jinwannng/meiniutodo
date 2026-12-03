# Native menu bar popover

The popover uses `NSPopover` for the background material, arrow, rounded
corners, dismissal, and exterior window shadow. Do not add another glass
background or a SwiftUI shadow around the root view: the shadow would render
inside the popover's clipping region rather than outside the window.

`NSHostingController.sizingOptions = [.preferredContentSize]` propagates
SwiftUI's ideal size to the popover. The root has a fixed 340pt width and an
intrinsic height. Both Timing and Activity fit their content compactly without
scroll containers; Settings uses a 300pt scrolling viewport organized into
grouped sections (Timing & Menu Bar, Feedback & Sound, and General, including
experimental passive-media assistance). Validation messages and Session controls
contribute to the measured height instead of a separate hand-maintained height
formula.

The tab selector is a native segmented `Picker`. The primary action uses
`.glassProminent` on macOS 26+, with `.borderedProminent` on macOS 14–15.
Duration inputs, steppers, presets (highlighting the active duration), and
extension actions use system controls. System appearance, accent color, and
accessibility settings determine their rendering.

## Manual acceptance

1. Build with `./scripts/build-app.sh`. Quit any previously running copy and
   open `.build/MeiniuTodo.app`. Left-click its menu bar item.
2. Select Timing. Enter Session duration **45 minutes**, Activation Window
   **1 minute**, and Away Grace **3 minutes**, pressing Return after each.
   All labels, input fields, and steppers must remain readable, and clicking a
   quick preset (`20m`, `40m`, `60m`) highlights the matching duration button.
   The popover should finish shortly after the final row, without any empty box.
3. Start a Session. The countdown and both extension buttons must fit. Click
   Extend 5 minutes and verify the countdown increases by approximately five
   minutes. Stop the Session and verify the extension row disappears and the
   popover shrinks without clipping the recent outcome. With sound enabled,
   verify that start, stop, and completion sound cues play as configured and
   that Preview works for any non-Off sound mode.
4. Switch Timing → Activity → Settings → Timing. Timing and Activity must both
   fit compactly without scroll containers or large empty space, and Activity
   should show the status header, inline streak, hover privacy help icon, state
   explanation, and concise today summary. Settings must scroll cleanly across
   its three grouped sections (including passive-media assistance under General).
   Timing must return to its compact height. The arrow must stay anchored to
   the menu bar item. Click outside and verify normal dismissal.
5. Repeat in English and Simplified Chinese. Enter **0** in Session duration
   and press Return: the validation message must be visible without clipping.
   Press Escape to restore the committed value.
6. Inspect over both a light window and a dark window, in light and dark system
   appearance. The popover should have one system-managed outer shadow and no
   rectangular inner shadow or nested card border. On macOS 26+, the primary
   button should show the native glass treatment. With Reduce Transparency
   enabled, a more opaque system surface is expected. Restore any system
   appearance/accessibility settings changed during this check.

Automated regression coverage measures the actual hosted SwiftUI content in
both languages, including running-state expansion and tab switching. Material
and shadow appearance still require the manual checks above.
