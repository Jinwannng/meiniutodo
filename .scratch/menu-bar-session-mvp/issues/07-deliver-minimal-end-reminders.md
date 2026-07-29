# Deliver minimal end reminders

Status: ready-for-agent

User stories: 30–35

## What to build

Provide minimal local system reminders for completed and away-ended Sessions. Notification permission must only be requested after the user explicitly enables reminders. Start and cancellation remain silent, and no notification actions or HUD are included.

Reminder failure or denied permission must never affect Session state.

## Acceptance criteria

- [ ] Settings provide an explicit control that initiates the system notification permission request.
- [ ] The app does not request notification permission at launch or automatic Session start.
- [ ] A completed outcome requests one minimal completion notification when authorized.
- [ ] An away outcome requests one notification with distinct away-ended wording when authorized.
- [ ] Start and cancelled outcomes never request notifications.
- [ ] Notifications have no custom action buttons.
- [ ] Denied or unavailable permission leaves Session behavior intact and does not trigger repeated prompts.
- [ ] Notification behavior is tested through a replaceable interface without displaying real system prompts.
- [ ] HUD, custom animation, channel selection, and custom sounds remain out of scope.

## Blocked by

- [04 — Apply Away Grace across input, lock, and sleep](./04-apply-away-grace.md)
