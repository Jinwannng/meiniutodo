# Session HUD and boundary manual validation

This protocol verifies Issues 09 and 10 on a real Mac. Run the freshly built
`.build/MeiniuTodo.app`, not an older installed copy.

## Passing appearance

- Started HUD: a primary timer symbol on a restrained regular Glass surface
  with a faint green tint and localized “Session Started” / “专注已开始” copy.
- Completed HUD: a primary checkmark on a restrained regular Glass surface with
  a faint blue tint and factual localized “Session Completed” / “专注已完成”
  copy.
- Away HUD: a primary `figure.walk` symbol on a restrained regular Glass
  surface with a faint orange tint and distinct localized “Session Ended While
  Away” / “本次专注因离开结束” copy.
- Cancelled HUD: the same timer foundation as Started, with an overlaid xmark,
  on a restrained regular Glass surface with a faint red tint and localized
  “Session Cancelled” / “专注已取消” copy. The xmark is a small integrated
  accent, not a hard square badge.
- The surface is compact, continuously rounded, and translucent in normal
  appearance. Each HUD shows one centered title line with no detail note.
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
   started HUD, uses the timer-derived cancel symbol and faint red tint, and
   disappears automatically.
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
4. Select HUD delivery. Select Meiniu Signature sound if testing in-app sound;
   otherwise select Sound Off. Complete one one-minute Session. Confirm exactly
   one completed HUD, no end notification, and one signature sound only when
   Meiniu Signature is selected. Confirm the actual duration appears in the HUD
   copy.
5. Start another Session and stop input until Away Grace expires. Confirm
   exactly one away HUD, no end notification, and no sound by default.
6. Select Notification Center delivery. Confirm macOS asks for notification
   alerts and sounds. If permission is denied, confirm the app falls back to
   HUD delivery and Session behavior still works.
7. With System Default sound selected, complete one Session. Confirm exactly
   one notification, one system sound, no end HUD, and the actual Session
   duration in the notification.
8. Start another Session and stop input until Away Grace expires. Confirm
   exactly one silent away notification and no end HUD.
9. Start another Session and cancel it manually. Confirm no end notification
   and no sound occur.
10. Repeat the end-boundary checks in English and Simplified Chinese. Confirm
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
- Reduce Transparency uses a stable opaque system surface with a visible
  boundary and readable primary foreground.
- Reduce Motion uses fade-only presentation without scale or movement.
- Started, completed, away, and cancelled remain distinguishable without
  relying on color alone.
- No transition flashes an opaque full-state color before the Glass surface
  appears.
- After launching in Dark appearance, the first HUD opens directly in the
  current appearance without a light-to-dark flash.
- On colorful backgrounds, the first HUD reveal settles before becoming
  visible and does not show a noticeable compositing hitch.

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
3. In both Light and Dark appearances, open each tab and confirm the content
   group has a quiet translucent boundary and the popover contracts to the tab
   content without a large empty region below it. The group must not read as a
   raised white card inside the popover.
4. Confirm Running shows only the countdown in both English and Chinese.
5. Disable “Show remaining time in menu bar”.
6. Confirm Running then shows only the timer icon, while the popover and
   right-click menu retain the full localized state label.

Passing visual hierarchy:

- The native popover is the only top-level material container.
- The primary Session action is the only accent-colored surface and uses the
  system Liquid Glass treatment on macOS 26 or later.
- The segmented tabs remain neutral, with only the selected tab emphasized.
- Tab content uses a low-contrast grouped boundary without a raised shadow.

HUD visual QA matrix:

- Inspect Started, Completed, Away-ended, and Cancelled against a mostly white
  window, a near-black window, and a colorful wallpaper or image.
- Compare all four states in Light, Dark, Reduce Transparency, Increase
  Contrast, and Reduce Motion.
- Confirm the HUD reads as a translucent system layer rather than a solid
  green/blue/orange/red notification card. State hues should be visible but
  comparable in visual weight.
