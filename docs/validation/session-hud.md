# Session HUD and boundary manual validation

This protocol verifies Issues 09 and 10 on a real Mac. Run the freshly built
`.build/MeiniuTodo.app`, not an older installed copy.

## Passing appearance

- Started HUD: a green hierarchical containerless timer symbol with localized
  “Session Started” / “专注已开始” copy.
- Completed HUD: a blue hierarchical checkmark with factual localized copy,
  such as “This Session lasted 40 minutes.” / “本次专注共 40 分钟。”
- Away HUD: an orange hierarchical `figure.walk` symbol with distinct factual
  localized copy, such as “Session Ended While Away” / “本次专注因离开结束”。
- Cancelled HUD: a neutral hierarchical xmark symbol with localized
  “Session Cancelled” / “专注已取消” copy.
- The surface is compact, translucent, state-tinted, and continuously rounded;
  the status color is integrated into the glass surface rather than isolated in
  a separate circular badge.
- The HUD is horizontally centered near the bottom of the active display,
  above the conventional bottom-Dock region.
- The HUD never takes focus, blocks pointer input, or moves/closes an open menu
  bar popover. It disappears automatically after about 1.8 seconds.
- While a Session runs, the menu bar shows only the icon and countdown, for
  example `39:59`; it never shows “Session”, “Focus”, or “专注”.

## Core interaction

1. Open the menu bar popover and select Settings.
2. Confirm “Show Session HUD” / “显示专注 HUD” is enabled.
3. Select Start Session / 开始专注.
4. Confirm exactly one started HUD appears, the popover remains open and stable,
   and the menu bar text contains only the countdown.
5. Move the pointer through the HUD while it is visible and interact with the
   app behind it. Confirm the HUD does not intercept input.
6. Select Stop Session / 停止专注.
7. Confirm exactly one visually distinct cancelled HUD replaces or follows the
   started HUD and disappears automatically.
8. Disable the HUD setting and repeat Start and Stop. Confirm neither action
   displays a HUD and Session behavior remains unchanged.
9. Re-enable the setting, quit and relaunch the app, and confirm it remains
   enabled.

## Automatic start

1. Enable automatic start and set Activation Window to 10 seconds.
2. End the current Activity, then resume keyboard or pointer input continuously.
3. Confirm qualification produces no HUD.
4. With “Show Session HUD” / “显示专注 HUD” disabled, confirm automatic
   Session start remains silent. Re-enable the setting and repeat to verify the
   existing started HUD presentation is restored.

## End boundaries, sound, and editable timing

1. Set Activation Window to `10 seconds`, Session duration to `1 minute`, and
   Away Grace Period to `10 seconds`.
2. Type `40` into Session duration and press Return. Close and reopen the
   panel; confirm it displays `40 minutes`.
3. Type `30s` into Activation Window and `3m` into Away Grace Period. Confirm
   both values display and persist after relaunch. Try empty, malformed, and
   out-of-range values; confirm the last valid value remains and an inline
   validation message is visible. Press Escape during an edit; confirm the
   previous value returns.
4. Enable end reminders. Confirm macOS asks for notification alerts and
   sounds. If permission is denied, confirm Session behavior still works.
5. Continue input until the one-minute Session completes. Confirm exactly one
   completed HUD, one notification, and one default notification sound; the
   duration in the HUD and notification is the actual Session duration.
6. Start another Session and stop input until Away Grace expires. Confirm
   exactly one away HUD, one notification, and one default notification sound.
7. Start another Session and cancel it manually. Confirm no end notification
   and no sound occur.
8. Repeat the end-boundary checks in English and Simplified Chinese. Confirm
   no copy tells the user to rest, take a break, or implies uninterrupted use.

## Appearance and accessibility

Repeat one Start and Stop under each configuration:

1. Light appearance.
2. Dark appearance.
3. System Settings → Accessibility → Display → Increase contrast.
4. Reduce transparency.
5. Reduce motion.

Passing behavior:

- Text and symbols remain readable and the HUD boundary remains visible.
- Reduce Transparency uses an opaque system background.
- Reduce Motion uses fade-only presentation without scale or movement.
- Started and cancelled remain distinguishable without relying on color alone.

## Dock and displays

1. Test with Dock at the bottom, left, and right.
2. Test once with Automatically hide and show the Dock enabled.
3. Start and stop a Session on each connected display.

Passing behavior:

- A bottom Dock is never overlapped.
- Side or hidden Dock configurations do not pull the HUD away from lower-center.
- The HUD follows the screen used for the menu bar interaction; without a
  recent menu bar interaction it follows the pointer screen.

## Popover and menu bar

1. Keep the popover open while starting and stopping.
2. Confirm the popover does not move, resize, close, or lose its selected tab.
3. Confirm Running shows only the countdown in both English and Chinese.
4. Disable “Show remaining time in menu bar”.
5. Confirm Running then shows only the timer icon, while the popover and
   right-click menu retain the full localized state label.
