# KNOWN_ISSUES.md

## Current unresolved / unverified

### Pinch-to-zoom not manually verified
The two-finger pinch path is implemented and single-touch/pan/zoom logic is shared
with V0.1, but it has not been tested with two real fingers. adb only injected
single-touch input. Try it manually before claiming it fully verified.

### V0.5 asset notes
- The belt `run_loop` morph animation is not played (one AnimationPlayer per belt
  would cost mobile performance; moving items already show motion).
- The assembler model is ~1.16 m wide and slightly overhangs its 1 x 1 base; the
  base still fully covers the footprint.
- The storage pallet is small compared with the reference's containers.
- The pack has no vegetation; trees/grass remain procedural.
- `assets_raw/` is still scanned during `--import` (slower import) but is excluded
  from the APK by the export filter.

### V0.4 chain not manually played yet
Furnace smelting, assembler recipes, power coverage, unlocks and save/load are
implemented but only smoke-tested headless. A real phone play test is pending. Report
issues instead of assuming these paths are verified.

### Save format has no version field
`user://factory_save.json` stores raw dictionaries. Changing resource/building data
later can make old saves invalid. Add a `version` key and migration before shipping.

### Version not bumped for V0.2
`export_presets.cfg` still uses version code `2` / name `1.1` from V0.1. Installing
with `adb install -r` works, but a future release should bump the version.

### Default launcher icon (fixed in V0.5)
Custom icons are wired in `project.godot` and the Android export preset (legacy 192
plus adaptive 432 foreground/background). Regenerate via `assets/README.md` notes if
the art changes.

### No save-version migration / no New Game button
The factory auto-loads from `user://factory_save.json` at startup. There is no reset
button yet, so deleting app data (or adding one) is the way to start over.

### Power visuals update on building change
Cable meshes are rebuilt (deferred) when a building is placed or removed and after a
load. The power coverage itself is recomputed every 0.4 s. If cables ever look stale,
check `world_view._rebuild_power_cables`.

### Machine status is limited
Storage has a 5000-item capacity but there is no "full" warning. A miner or machine
with no valid output belt waits silently. The selected-building line shows power
state and buffers, but there are no status icons on the map.

### One item per belt tile
This is intentional for V0.2 and creates backpressure. A blocked chain stops items
at belt ends instead of overflowing/merging. Do not "fix" this without deciding on
the desired transport model.

## Test-environment quirks (not game bugs)

### adb server restarts
The adb server sometimes dies between commands and briefly reports no devices.
Run `adb devices` again after a few seconds. Do not assume the phone is unplugged.

### Screen may be off/locked
If `mCurrentFocus` is `NotificationShade` and the screenshot is black, wake/unlock:

```sh
adb shell input keyevent 224
adb shell wm dismiss-keyguard
```

Then launch with `monkey` again.

### monkey injects a random event
`adb shell monkey -p ... -c android.intent.category.LAUNCHER 1` launches the app but
can also inject one random event. It may place a building, switch a tool, or rotate
something. For a clean screenshot, force-stop and relaunch, or account for the random
event. This is a test-harness quirk, not normal player input.

### Earlier toolbar-tap camera zoom (fixed)
Before the HUD UI-touch guard, rapid adb taps on toolbar buttons could leave stale
world touch state and change camera zoom. Fixed by `ui_touch_changed` in `hud.gd`
and `set_ui_touch_active`/early return in `world_view.gd`. Verified with three rapid
Rotate taps: direction changed, camera did not zoom. Do not remove this guard.

### aapt warning
`aapt dump badging` can print:
`failed to read attribute 'android:required'`.
The package name, label and version lines after it are still valid.

### Image generation
The image-generation tool reports insufficient credits. Do not retry. All game art
is procedural (the launcher icon is now a custom gear/conveyor design).

### No `timeout` command on macOS
Use Godot's `--quit-after <frames>` for smoke tests.
