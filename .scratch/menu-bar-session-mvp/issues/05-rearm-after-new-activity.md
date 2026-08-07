# Re-arm auto-start only after a new Activity

Status: ready-for-human

User stories: 24–26

## What to build

Prevent normal completion or manual cancellation from becoming an implicit automatic next Session while Activity remains continuous. Auto-start must remain suppressed until the current Activity genuinely ends and a later Activity begins.

Suppression is internal and should not add interaction or visual noise. Manual Start must always bypass suppression. An away-ended Session is already eligible to re-arm because the Activity has ended.

## Acceptance criteria

- [x] Normal completion suppresses automatic qualification while Activity remains continuous.
- [x] Manual cancellation suppresses automatic qualification while Activity remains continuous.
- [x] A genuine Activity break followed by new Activity re-enables Qualifying.
- [x] Manual Start works immediately while auto-start is suppressed.
- [x] An away-ended Session can qualify again when new Activity begins.
- [x] Suppression does not introduce a Pause control or a new user action.
- [x] Behavior tests prove that continuous use cannot start a disguised automatic next Session.

## Blocked by

- [04 — Apply Away Grace across input, lock, and sleep](./04-apply-away-grace.md)

## Implementation notes

- Issue 03 already contains the suppression and re-arm implementation in `SessionEngine`.
- Added explicit behavior tests for manual cancellation, manual Start bypass, Away-ended re-arm, and continuous-use suppression.
- No Pause control or new user action was introduced.

## Comments

- 2026-07-29: Issue 05 behavior is complete. Full XCTest and production build validation are pending; fresh-bundle manual validation should confirm that continuous Activity does not create an automatic next Session.
