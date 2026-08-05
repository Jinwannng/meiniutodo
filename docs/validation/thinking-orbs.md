# Thinking Orbs experiment

This branch embeds the published `thinking-orbs` React renderer inside the
native macOS HUD through a local `WKWebView`. The web assets are bundled into
the app, so the running app does not request the demo site or npm at runtime.

## Build

From the repository root:

```sh
cd Experiments/ThinkingOrbsWeb
npm install
npm run build
cd ../..
swift test
./scripts/build-app.sh
open .build/MeiniuTodo.app
```

## Manual acceptance

1. Open the MeiniuTodo menu bar popover.
2. Leave **Show Session HUD** enabled.
3. Start a Session manually.
4. Confirm the start HUD shows the dotted `working` orb inside the existing
   native HUD surface.
5. Stop the Session and confirm the cancel HUD shows the `solving` orb with
   the existing cancellation badge.
6. Repeat in both Light and Dark appearance.
7. Turn on **Reduce Motion** in macOS Accessibility settings and repeat. The
   orb should settle on a static representative frame.
8. Disconnect from the network and repeat steps 3–5. The HUD should still
   render because the Thinking Orbs files are local app resources.

The experiment intentionally keeps the existing HUD timing, placement,
localization, accessibility label, and interaction behavior unchanged. Only
the status icon renderer is replaced.
