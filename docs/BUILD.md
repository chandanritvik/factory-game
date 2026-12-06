# BUILD.md

Run these commands from the repository root.
Current target: **V0.2** Android debug build.

## Build a debug APK

```sh
# Refresh resources/scripts (safe after code or asset changes)
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --import

# Quick parse/runtime smoke test (no script errors expected)
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --quit-after 10

# Export signed debug APK (preset name is "Android")
mkdir -p build
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --export-debug "Android" build/factorygame.apk
```

Signing uses the editor-configured debug keystore automatically.
Output: `build/factorygame.apk` (~27 MB, arm64-v8a).

## Install and launch

```sh
# adb server may restart between commands; retry once if no devices
adb devices

adb install -r build/factorygame.apk
adb shell monkey -p com.example.factorygame -c android.intent.category.LAUNCHER 1
```

Do **not** use `adb shell am start -n com.example.factorygame/com.godot.game.GodotApp`;
the activity is not exported and Android denies it.

If the phone screen is off/locked:

```sh
adb shell input keyevent 224
adb shell wm dismiss-keyguard
```

Then run the `monkey` launch command again.

`monkey ... 1` may inject one random event after launch (tap/rotate). It is a test
quirk. Force-stop and relaunch for a clean state if needed.

## Verify

```sh
adb shell dumpsys window | grep -m1 mCurrentFocus
# expected: com.example.factorygame/com.godot.game.GodotAppLauncher

adb exec-out screencap -p > factorygame.png
```

Manual chain check on the phone:

1. Miner tool -> tap an iron/copper deposit.
2. Belt tool -> rotate as needed, then tap adjacent empty tiles.
3. Storage tool -> tap the end tile.
4. Confirm items move and the top-right inventory/mined counters increase.
5. Select a belt, press Rotate, confirm its direction and chevrons change.

## Inspect the APK without installing

```sh
AAPT=$(ls "$ANDROID_HOME"/build-tools/*/aapt | tail -1)
"$AAPT" dump badging build/factorygame.apk | grep -E "package:|application-label:|application-icon"
```

A harmless `android:required` attribute warning may appear before the valid lines.

## Desktop run (visual check)

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path .
```

Mouse drag pans, wheel zooms, click places/deletes/selects.

## Notes

- Package: `com.example.factorygame`; app label "Factory Game"; landscape.
- Asset imports: run `Godot --headless --path . --import` after adding/changing
  files in `assets/`. The export preset excludes `assets_raw/*`.
- Curated assets are listed in `assets/README.md`; the license is in `assets/`.
- Version: code `2` / name `1.1` (not bumped for V0.5).
- Only arm64-v8a is built. Add architectures in `export_presets.cfg` only if a
  device needs them.
- Simulation logic is pure GDScript; no separate test runner is committed. A
  temporary headless SceneTree script can load `grid_model.gd` + `factory_sim.gd`,
  build a chain and call `sim.update(0.05)` repeatedly. See `PROGRESS.md`.
