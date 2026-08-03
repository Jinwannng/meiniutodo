# 0.2.1 Boundary Correctness

Status: ready-for-human

## Parent

[MeiniuTodo Roadmap](../roadmap.md)

## What to build

Complete the first post-0.2 feedback correction as one end-to-end vertical
slice. Session lifecycle behavior must remain unchanged while completed and
away outcomes become visible through the selected delivery mode, with the
configured sound policy and keyboard-friendly settings.

The slice covers:

- completed and away HUD events with exactly-once delivery;
- corrected HUD icon composition and localized copy;
- notification sound authorization and default sound delivery;
- declarative end reminders using actual Session duration;
- direct keyboard editing for Session duration, Activation Window, and Away
  Grace Period while retaining native Stepper controls;
- behavior and UI tests for boundaries, persistence, invalid input, and
  existing Session setting snapshot semantics.

Do not add custom Meiniu sound assets, passive power assertions, history,
notification actions, automatic next Sessions, or break cycles in this slice.

## Acceptance criteria

### Completed and away HUD

- [ ] A live Session that reaches its Session deadline presents exactly one
      completed HUD.
- [ ] A live Session whose Away Grace deadline wins presents exactly one away
      HUD.
- [ ] Repeated updates after an outcome do not present duplicate HUDs.
- [ ] Recovered or already-finalized state does not show a stale HUD after
      relaunch.
- [ ] Completed and away HUDs have distinct localized title, detail, symbol,
      and tint.
- [ ] Automatic start remains silent by default unless the existing HUD setting
      explicitly enables start presentation.

### HUD icons and copy

- [ ] The HUD uses one consistent outer badge treatment and containerless SF
      Symbols; `timer.circle.fill` is not nested inside another circle.
- [ ] Completed copy is factual, such as `本次专注已完成，共 40 分钟。`.
- [ ] Away copy is factual, such as `本次专注因离开结束，共 27 分钟。`.
- [ ] Copy does not use imperative language or imply that the user must take a
      break.
- [ ] Copy does not claim uninterrupted use unless the current event metadata
      proves it.
- [ ] English and Simplified Chinese remain synchronized.

### Notification sound

- [x] Explicitly enabling Notification Center delivery requests both `.alert`
      and `.sound`.
- [x] In Notification Center mode, completed reminders can use the system
      default sound when System Default sound mode is selected.
- [x] Away reminders are quiet by default.
- [x] In HUD mode, Meiniu Signature can provide the completed-event sound;
      this does not create a second system notification.
- [x] Cancellation still produces neither an end notification nor a sound.
- [x] Permission denial does not affect Session lifecycle behavior and falls
      back to HUD delivery.
- [x] HUD and Notification Center are mutually exclusive end-feedback modes,
      so one Session event cannot produce duplicate surface feedback.

### Keyboard-editable timing settings

- [ ] The displayed value for each timing setting can be focused and edited by
      keyboard; the Stepper increment/decrement controls remain available.
- [ ] Return, Tab, or focus loss commits a valid value.
- [ ] Escape restores the value that existed before the edit.
- [ ] Arrow keys and the Stepper change the value using the existing step sizes:
      one minute for Session duration and ten seconds for the two grace/arming
      settings.
- [ ] The field accepts a bare number using its displayed unit and explicit
      duration forms such as `45m`, `30s`, and `1m30s`.
- [ ] Session duration remains constrained to 1–180 minutes.
- [ ] Activation Window and Away Grace remain constrained to 10 seconds–30
      minutes.
- [ ] Empty, malformed, or out-of-range input does not overwrite the last valid
      setting and gives a visible inline validation result.
- [ ] Typing a multi-digit value does not apply partial intermediate values to
      the Session model.
- [ ] Editing during a running Session leaves the current Session deadline
      unchanged; the new value applies to the next Session.
- [ ] Editing Activation Window during qualification restarts qualification once
      after commit, not once per typed character.
- [ ] Values persist through app relaunch and remain localized.

### Automated verification

- [x] Tests cover completed and away HUD mapping, exactly-once behavior,
      disabled behavior, localization, and recovery behavior.
- [x] Tests cover notification sound authorization and delivery through the
      replaceable notification client.
- [x] Tests cover duration parsing, validation, commit/revert behavior, and
      settings persistence.
- [x] `swift test` passes with no failures (107/107).
- [x] `./scripts/build-app.sh` builds and signs the app successfully.

### Manual acceptance

- [ ] Set Activation Window to `10 seconds`, Session duration to `1 minute`,
      and Away Grace to `10 seconds`.
- [ ] Type `40` into Session duration, press Return, and verify `40 minutes`
      persists after reopening the panel.
- [ ] Type `30s` into Activation Window and `3m` into Away Grace; verify both
      values display and persist correctly.
- [ ] In HUD mode, complete one Session while continuing input: exactly one
      completed HUD appears; no end notification is sent.
- [ ] In HUD mode, start another Session and stop input until Away Grace
      expires: exactly one away HUD appears and no sound plays by default.
- [ ] In Notification Center mode, complete one Session while continuing input:
      exactly one notification appears and the selected system sound plays.
- [ ] In Notification Center mode, start another Session and stop input until
      Away Grace expires: exactly one silent away notification appears.
- [ ] In HUD mode with Meiniu Signature selected, a completed Session plays one
      signature sound and does not send a system notification.
- [ ] Cancel a Session manually: no end notification and no sound occur.
- [ ] Verify the HUD in light mode, dark mode, Reduce Transparency, and Reduce
      Motion; the icon does not appear as nested circles or a power button.
- [ ] Verify that opening or dismissing the HUD does not steal focus or disrupt
      the menu bar popover.

## Blocked by

None - the current 0.2 Session engine, settings persistence, notification
coordinator, and Session HUD infrastructure are available.

## Comments

- 2026-07-30: Created from the accepted post-0.2 roadmap. This slice is the
  first implementation target on `codex/0.2.1-boundary-correctness`.
- 2026-07-31: Automated implementation and verification are complete in the
  0.5.0 acceptance build. Manual criteria remain open for unified acceptance.
- 2026-08-03: Documentation aligned with the current mutually exclusive HUD /
  Notification Center delivery model and quiet away-sound policy.
