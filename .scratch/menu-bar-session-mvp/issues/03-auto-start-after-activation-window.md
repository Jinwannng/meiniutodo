# Auto-start after a valid Activation Window

Status: ready-for-agent

User stories: 5–8, 39, 42

## What to build

Connect Activity observation to the Session lifecycle so sustained Activity enters Qualifying and silently starts a Session when the Activation Window completes. If Activity ends first, qualification resets. The user must be able to disable auto-start while preserving manual Start.

This slice should expose the Activation Window as a persisted setting because its value is needed to demonstrate and test automatic start without waiting for the production default every time.

## Acceptance criteria

- [ ] The first qualifying Activity enters Qualifying without announcing Session start.
- [ ] Sustained Activity for the configured Activation Window starts a Session exactly once.
- [ ] The default Activation Window is one minute.
- [ ] Activity ending before the deadline returns to Waiting and resets accumulated qualification.
- [ ] Changing the Activation Window during Qualifying restarts qualification using the new value.
- [ ] Auto-start is enabled by default and can be disabled in Settings.
- [ ] Disabling auto-start prevents Qualifying and automatic Session start but leaves manual Start available.
- [ ] Behavior tests cover success, reset, exact deadline, setting change, and disabled auto-start.

## Blocked by

- [02 — Complete a manual Session lifecycle end to end](./02-complete-manual-session-lifecycle.md)
