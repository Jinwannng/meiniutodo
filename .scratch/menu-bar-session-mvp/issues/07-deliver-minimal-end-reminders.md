# Deliver minimal end reminders

Status: ready-for-human

User stories: 30–35

## What to build

Provide minimal local system reminders for completed and away-ended Sessions. Notification permission must only be requested after the user explicitly enables reminders. Start and cancellation remain silent, and no notification actions or HUD are included.

Reminder failure or denied permission must never affect Session state.

## Acceptance criteria

- [x] Settings provide an explicit control that initiates the system notification permission request.
- [x] The app does not request notification permission at launch or automatic Session start.
- [x] A completed outcome requests one minimal completion notification when authorized.
- [x] An away outcome requests one notification with distinct away-ended wording when authorized.
- [x] Start and cancelled outcomes never request notifications.
- [x] Notifications have no custom action buttons.
- [x] Denied or unavailable permission leaves Session behavior intact and does not trigger repeated prompts.
- [x] Notification behavior is tested through a replaceable interface without displaying real system prompts.
- [x] HUD, custom animation, channel selection, and custom sounds remain out of scope.

## Blocked by

- [04 — Apply Away Grace across input, lock, and sleep](./04-apply-away-grace.md)

## Implementation notes

- Added a replaceable reminder client and coordinator in `MeiniuTodoCore`.
- Permission is requested only by explicitly enabling reminders in Settings.
- Completed and away outcomes use distinct minimal notification copy; cancelled
  outcomes remain silent.
- Denied permission turns the setting back off, presents an inline explanation,
  and never changes Session state.
- Notifications define no category, actions, HUD, animation, or custom sound.

## Verification

- `swift test`: 35 tests passed, 0 failures.
- `./scripts/build-app.sh`: production app built and ad-hoc signed successfully.
- Manual verification remains for the real macOS permission prompt and delivered
  Notification Center presentation.
