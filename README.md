# Factory Game

A small 3D low-poly factory-automation game for Android, written in Godot 4.7.2
and GDScript. Place miners on ore deposits, route conveyor belts, and build
furnaces, assemblers and a power grid to turn raw ore into plates, wire and
circuits.

![Gameplay on Android](docs/screenshot.png)

**Status:** V0.5 prototype. Playable on Android; desktop runs for development.

## What you can do

- **Mine** iron and copper from procedural ore fields on an 80 × 80 tile world.
- **Transport** ore with directional conveyor belts, including corners and
  back-pressure when a line backs up.
- **Produce**: furnaces turn ore into iron plates and copper wire; assemblers
  combine plates and wire into circuits.
- **Power** machines with generators and power poles; unpowered machines pause.
- **Unlock** machines as production goals are met.
- **Save and load**: JSON save with auto-save when the app is paused or closed,
  and auto-load on launch.

## Controls

| Action | Input |
| --- | --- |
| Pan | Drag |
| Zoom | Pinch |
| Use the selected tool | Tap a tile |
| Select / Delete / Rotate | Buttons on the left |
| Build machines | Bottom palette |
| Pause / Save | Top-right buttons |

The bottom palette contains Miner, Belt, Furnace, Assembler, Storage, Generator
and Power Pole. Locked machines are dimmed until their unlock requirement is met.

## Build and run

### Desktop

```sh
godot --path .
```

Or open `project.godot` in the Godot editor and press Play. Mouse drag pans,
the wheel zooms, and clicks place, select or delete.

### Android

Requires Godot 4.7.2 with Android export templates, the Android SDK and JDK 17.

```sh
# Import changed assets
godot --headless --path . --import

# Optional: parse/runtime smoke test
godot --headless --path . --quit-after 10

# Export a debug APK
mkdir -p build
godot --headless --path . --export-debug "Android" build/factorygame.apk

# Install and launch
adb install -r build/factorygame.apk
adb shell monkey -p com.example.factorygame -c android.intent.category.LAUNCHER 1
```

The package id is `com.example.factorygame` and the app runs in landscape.
The build targets `arm64-v8a`; add other architectures in `export_presets.cfg`
if needed.

## Project layout

```
main.gd / main.tscn        entry scene: camera, environment, save/load
scripts/grid_model.gd      grid, deposits and world state
scripts/factory_sim.gd     simulation logic (kept separate from rendering)
scripts/world_view.gd      3D view and touch/mouse input
scripts/building_visual.gd building meshes and effects
scripts/hud.gd             HUD, toolbar and unlock display
scripts/factory_defs.gd    resource, machine and recipe definitions
assets/                    curated 3D models and icons
docs/                      architecture, build, progress and roadmap notes
export_presets.cfg         Android export configuration
```

## Assets and credits

The game code is original. The low-poly 3D models and palette icons come from
**"Cartoon 3D Factory: Raw Materials (Free)" by Harning**, used under the terms
of that asset pack. The unmodified asset pack is *not* distributed with this
repository. See [CREDITS.md](CREDITS.md) for details.

## License

Source code is released under the [MIT License](LICENSE). The third-party art
assets are covered by their own license and are not included in the MIT grant.
