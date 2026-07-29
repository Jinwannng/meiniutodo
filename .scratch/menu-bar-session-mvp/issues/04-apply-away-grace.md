# Apply Away Grace across input, lock, and sleep

Status: ready-for-agent

User stories: 14–20, 27–29, 38, 43

## What to build

Extend a Running Session with Away Grace behavior. When qualifying input stops, the Session remains valid until the away deadline while its original countdown continues. Input returning before the deadline restores Running; reaching the away deadline first ends with an away outcome.

Use the same elapsed-away rule for lock, display sleep, and system sleep. Resolve competing Session and away deadlines deterministically.

## Acceptance criteria

- [ ] A Running Session enters a visibly distinct Away Grace state when input stops.
- [ ] Remaining Session time continues to decrease during Away Grace.
- [ ] Input returning strictly before the away deadline restores the same Session and original end time.
- [ ] Reaching or passing the away deadline ends the Session exactly once with an away outcome.
- [ ] If the Session deadline occurs first, the outcome is completed.
- [ ] An exact tie between Session and away deadlines resolves as completed.
- [ ] Lock, display sleep, and system sleep use the same away rule after wake.
- [ ] The default Away Grace Period is one minute and is configurable.
- [ ] Changing Away Grace while a Session is active applies only to the next Session.
- [ ] Clock-driven tests cover return, expiration, completion-first, tie, short sleep, and long sleep.

## Blocked by

- [03 — Auto-start after a valid Activation Window](./03-auto-start-after-activation-window.md)
