# Passive engagement experiment validation

This protocol validates the opt-in 0.3 experiment against its privacy and
Session lifecycle constraints. Run the freshly built `.build/MeiniuTodo.app`.

## Passing behavior

- The setting is off by default and persists after relaunch.
- Aggregate `PreventUserIdleDisplaySleep` evidence may support only an existing
  Session when recent input stops.
- `PreventUserIdleSystemSleep` alone is insufficient.
- Passive evidence never starts Activation Window or a Session.
- Lock, display sleep, and system sleep always enter Away Grace.
- The app reads no assertion owner, process identity, application name, or
  content.

## Exact checks

1. In Activity, enable **Experimental passive-media assistance**.
2. Set Session duration to `1m` and Away Grace Period to `10s`.
3. While no Session is running, run `caffeinate -d -t 30` and stop input for
   30 seconds. Confirm no Activation Window or automatic Session begins.
4. Start a Session, run `caffeinate -d -t 60`, and stop input for more than
   10 seconds. Confirm the Session keeps running and Activity shows
   **Passive media is supporting this Session**.
5. Repeat with `caffeinate -i -t 60` after confirming no other app is
   preventing display sleep. Confirm the Session ends as Away after 10 seconds.
6. With `caffeinate -d -t 60` active, lock the Mac. Confirm the Session enters
   Away Grace immediately and ends as Away after 10 seconds if not unlocked.
7. Disable the experiment, relaunch, and confirm it remains disabled.

## Product matrix

- PDF and static web reading: expected to receive no passive support unless
  another process independently prevents display sleep.
- Full-screen video: expected to remain running when the player exposes a
  display-sleep assertion.
- Audio-only playback, downloads, and `caffeinate -i`: expected not to support
  continuity.
- Screen lock, display sleep, and system sleep: always override support.

For an energy pass, leave a one-hour Session running with the experiment
enabled and normal keyboard/mouse activity. Activity Monitor should show no
continuous CPU increase; assertion status is sampled at most once every
15 seconds and only after input becomes inactive during a Session.
