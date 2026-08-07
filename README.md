# MeiniuTodo

MeiniuTodo is a quiet, native macOS menu bar companion for people who spend
long stretches using a computer.

It notices sustained activity, starts a Session automatically, and leaves a
calm factual signal when that Session ends. It does not tell you what you
should do next.

Current development release: **0.5.0 (build 5)**. The project currently
builds from source; a notarized public distribution is not available yet.

## What it does

- Starts a Session after a configurable period of continuous activity.
- Uses a 40-minute Session by default.
- Allows a short absence without immediately ending the Session.
- Ends a Session when the Away Grace Period expires or the Session completes.
- Shows the remaining time in the menu bar.
- Provides a brief HUD or a macOS Notification Center reminder at the end.
- Offers an optional Meiniu signature sound for completed Sessions.
- Lets you type timing values directly while keeping the stepper controls.
- Keeps a small recent-outcome marker and a lightweight daily summary.
- Includes English and Simplified Chinese localization.
- Supports keyboard navigation, VoiceOver, Reduce Motion, and Reduce
  Transparency.

## Default behavior

| Setting | Default |
| --- | --- |
| Session duration | 40 minutes |
| Activation Window | 1 minute |
| Away Grace Period | 1 minute |
| Automatic start | On |
| Menu bar countdown | On |
| Automatic-start HUD | Off |
| End delivery | HUD |
| Sound | Quiet in the default HUD mode |
| Launch at login | Off |

The app keeps the Session countdown running during Away Grace. Returning before
the grace period ends preserves the original Session deadline. Completed and
away outcomes remain distinct, and away feedback is quiet by default.

## Feedback choices

MeiniuTodo keeps the end of a Session noticeable without making it urgent.

- **HUD** shows a short, non-interactive visual signal and does not send an end
  notification.
- **Notification Center** sends a local notification and does not show the end
  HUD. Permission is requested only when this mode is enabled.
- **Meiniu Signature** plays a short original sound for completed Sessions.
- **System Default** uses the normal macOS notification sound when a completed
  Notification Center reminder is delivered.
- Away-ended and cancelled Sessions are silent by default.

## Privacy

MeiniuTodo only needs to know whether the Mac has been used recently. It does
not record:

- what you type;
- where you point or click;
- which app is in front;
- what is shown on screen;
- an account, history database, or online activity profile.

Settings and the minimum information needed to recover an interrupted Session
stay on the Mac. The app has no account, sync service, analytics, or network
dependency.

## Requirements

- macOS 14 or later
- Xcode and the Apple Swift toolchain

## Build from source

```sh
swift test
./scripts/build-app.sh
open .build/MeiniuTodo.app
```

The current build has 107 automated tests passing. Local builds are ad-hoc
signed for development and are not notarized for public distribution.

## Learn more

- [Project status](docs/project-status.md)
- [Product roadmap](.scratch/menu-bar-session-mvp/roadmap.md)
- [Manual HUD and boundary validation](docs/validation/session-hud.md)
- [Passive engagement experiment](docs/validation/passive-engagement.md)

## Design references

MeiniuTodo takes inspiration from the calm active-use visibility of Aware and
the clear boundary feedback of TomatoBar. It remains a separate native app and
does not reuse their source code or sound assets.
