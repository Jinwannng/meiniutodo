<div align="center">
  <img src="Resources/Icons/MeiniuTodo-Logo-Transparent.png" alt="MeiniuTodo logo" width="160">
  <h1>MeiniuTodo</h1>
  <p>A quiet, native macOS menu bar companion for long stretches at your Mac.</p>
</div>

MeiniuTodo notices sustained activity, starts a Session automatically, and
leaves a calm signal when the Session ends. It stays in the background and
does not tell you what to do next.

## How it works

- After one minute of continuous activity, a Session starts automatically.
- A Session lasts 40 minutes by default.
- Leaving the Mac for less than one minute does not end the Session.
- Staying away for one minute ends the Session as away.
- The remaining time is visible in the menu bar.
- The end signal can appear as a HUD or a macOS notification.

All timing values can be changed in Settings, including by typing directly.

## Privacy

MeiniuTodo only checks whether the Mac has been used recently. It does not
record what you type, where you click, which app is in front, or what is on
screen. Settings and recovery data stay on your Mac. There is no account,
analytics, sync, or network service.

## Current status

**0.5.0 (Build 5)** — merged to `main`.

The current build has 106 tests passing. It is available as source code and is
not yet notarized for public distribution.

## Build from source

Requirements: macOS 14 or later, Xcode, and the Apple Swift toolchain.

```sh
swift test
./scripts/build-app.sh
open .build/MeiniuTodo.app
```

## Learn more

- [Project status](docs/project-status.md)
- [Product roadmap](.scratch/menu-bar-session-mvp/roadmap.md)
- [Manual validation](docs/validation/session-hud.md)

MeiniuTodo is inspired by Aware and TomatoBar, but remains a separate native
app with its own code and visual identity.
