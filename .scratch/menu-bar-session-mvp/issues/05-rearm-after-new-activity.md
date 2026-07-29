# Re-arm auto-start only after a new Activity

Status: ready-for-agent

User stories: 24–26

## What to build

Prevent normal completion or manual cancellation from becoming an implicit automatic next Session while Activity remains continuous. Auto-start must remain suppressed until the current Activity genuinely ends and a later Activity begins.

Suppression is internal and should not add interaction or visual noise. Manual Start must always bypass suppression. An away-ended Session is already eligible to re-arm because the Activity has ended.

## Acceptance criteria

- [ ] Normal completion suppresses automatic qualification while Activity remains continuous.
- [ ] Manual cancellation suppresses automatic qualification while Activity remains continuous.
- [ ] A genuine Activity break followed by new Activity re-enables Qualifying.
- [ ] Manual Start works immediately while auto-start is suppressed.
- [ ] An away-ended Session can qualify again when new Activity begins.
- [ ] Suppression does not introduce a Pause control or a new user action.
- [ ] Behavior tests prove that continuous use cannot start a disguised automatic next Session.

## Blocked by

- [04 — Apply Away Grace across input, lock, and sleep](./04-apply-away-grace.md)
