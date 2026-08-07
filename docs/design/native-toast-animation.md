# Native Toast Animation

This is the reusable pattern used by the experimental session HUD.

## Structure

- Keep one `NSPanel` and one stable SwiftUI root view.
- Put changing copy and visibility in an `ObservableObject`.
- Animate the SwiftUI content, not the panel's AppKit layer.
- Keep the panel ordered while the content fades out; order it out after the
  short exit animation finishes.

## Animation recipe

```swift
surface
    .opacity(isPresented ? 1 : 0)
    .offset(y: isPresented ? 0 : 10)
    .scaleEffect(isPresented ? 1 : 0.97)
    .blur(radius: isPresented ? 0 : 4)
    .animation(
        reduceMotion ? nil : .easeOut(duration: 0.32),
        value: isPresented
    )
```

The combination is deliberately small: opacity establishes presence, the
upward offset gives the Toast direction, the scale keeps the reveal soft, and
the blur hides the first-frame edge. Reduce Motion disables the animated
movement and scale entirely.

## Dismissal

```swift
viewModel.isPresented = false

DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
    panel.orderOut(nil)
}
```

The sequence check used by the controller prevents an old dismissal callback
from hiding a newer Toast.

## Why this stays stable

Replacing `NSHostingController.rootView` for every event can recreate the
SwiftUI subtree and interrupt transitions. Updating the existing model keeps
the panel, view identity, and animation state continuous.
