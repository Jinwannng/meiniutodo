# MeiniuTodo

Native macOS menu bar tracer for the first implementation gate of the Menu Bar Session MVP.

The current slice observes only elapsed time since the last qualifying keyboard, mouse, or scroll event. It does not install an event tap, inspect event contents, inspect the foreground application, or make network requests.

## Development

Requires macOS 14+ and an Apple Swift/Xcode toolchain.

```sh
swift test
./scripts/build-app.sh
open .build/MeiniuTodo.app
```

The packaged app is an accessory application (`LSUIElement`) and is signed locally with App Sandbox enabled. The menu bar icon changes between Waiting and Activity. The dropdown exposes the current observation and Quit.

Issue 01's platform and energy validation protocol is documented in [`docs/validation/activity-detector.md`](docs/validation/activity-detector.md).

Current implementation status and the ordered MVP TODO list are recorded in [`docs/project-status.md`](docs/project-status.md).
