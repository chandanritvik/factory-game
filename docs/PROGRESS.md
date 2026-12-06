# PROGRESS.md

Last updated: 5 Dec 2026.

## Current state

**V0.5 uses curated GLB assets (installed, not yet play-tested).** Conveyors,
assembler, storage, ore boulders/gravel and ore items now use low-poly models from
the Hantro pack, with palette icons. Gameplay and simulation are unchanged.

Git now has commits: baseline V0.3 plus V0.4 checkpoints. `.gitignore` exists.

## V0.1 - done

- Flat 20 x 20 tile world with visible grid lines and checkerboard tiles.
- Orthographic isometric camera; drag to pan, pinch to zoom.
- Procedural low-poly building placement by tapping an empty tile.
- Delete mode.
- Responsive landscape UI (V0.1 toolbar had Build/Delete).
- Grid data separated from 3D rendering.

## V0.2 - done

- Iron and copper deposits, generated deterministically (6 clusters x 4 tiles,
  seed 2026, 24 deposits total: 12 iron + 12 copper).
- Deposit visuals: low-poly rocks/crystals plus resource-colored glow discs.
- Miners: automatically mine the deposit resource every 1.5 s and emit items onto
  an adjacent belt.
- Directional belts: N/E/S/W, straight and corner transport, one item per tile,
  backpressure when blocked, speed 1.35 tiles/second.
- Visible resource items moving along belts.
- Storage buildings: accept items from incoming belts and count per-resource stock
  (capacity 1000 total).
- Building selection and rotation:
  - Toolbar: Miner, Belt, Storage, Select, Delete, Rotate.
  - Select a building; selected belt can be rotated.
  - Belt placement direction shown on the Rotate button (E/N/S/W).
- Production/inventory indicators:
  - Stored iron/copper.
  - Total mined iron/copper.
  - Miner/belt/storage counts.
  - Selected building details.
- Visually distinct procedural machines: yellow drill-rig miner, dark belt with
  orange chevrons, blue-grey storage silo, resource-colored moving items.
- Camera, construction, deletion and responsive mobile UI preserved.
- Two important fixes:
  - `input_devices/pointing/emulate_mouse_from_touch=false` so one phone tap does
    not place two buildings.
  - HUD `ui_touch_changed` guard so toolbar taps do not leak into camera pan/zoom.

## V0.3 - done (visual pass)

- Playable grid enlarged from 20 x 20 to 60 x 60 tiles (9x area). Deposits now
  generate as 16 connected patches x 6 tiles (96 total, 48 iron + 48 copper).
- Removed the checkerboard tile MultiMesh and the grid-line MultiMesh; the
  internal grid logic is untouched. Tiles are only visible via the tap highlight.
- Ground is one large continuous grass plane (340 x 340) extending far beyond the
  playable area, so there is no visible map boundary.
- Natural detail: 260 subtle color patches, 5000 small low-poly grass tufts, and
  90 low-poly trees placed only outside the playable area.
- Deposits render as cohesive ore fields: a full-tile ore bed per tile (uniform
  material, so adjacent tiles merge with no grass between) plus low-poly rocks and
  crystal spikes scattered per tile via MultiMesh. Grass is skipped on deposit tiles.
- Building base slabs enlarged to a full 1.0 x 1.0 footprint (miner, belt,
  storage, assembler), so no grass shows underneath. Grass tufts are height-capped
  below the base top for the same reason.
- Camera: default ortho size 28 (was 23), zoom range 8..70, far plane 450.

## V0.4 - done (production, power, UI, save/load)

- Resources: `iron_ore`, `copper_ore`, `iron_plate`, `copper_wire`, `circuit`.
- New machines: furnace (ore -> plate/wire), assembler (plate + wire -> circuit),
  generator and power pole (electricity). Storage keeps 5000 items.
- Power grid: generator supplies a 10-tile radius; poles link within 7 tiles and
  cover 4 tiles. Furnaces/assemblers pause when unpowered; HUD shows Power x/y.
- Unlocks: furnace + generator + pole after 10 ore mined; assembler after 10 plates
  and 5 wire produced. Locked palette buttons are dimmed with the requirement.
- Save/load: JSON at `user://factory_save.json`. Save button, auto-save on app
  pause/close, auto-load on launch. Grid deposits/buildings, items, mined and
  produced totals are serialized.
- HUD rebuilt: top resource bar (5 resources + power), status panel, left tool
  column (Select/Delete/Rotate), bottom build palette, Pause and Save buttons.
- World enlarged to 80 x 80 tiles; 25 connected ore patches x 6 tiles (150 tiles).
- Machine visuals: glowing furnace with animated smoke, gear-topped assembler with
  crane arm, yellow generator, power pole, cables drawn between linked poles.

## V0.5 - done (curated 3D assets)

- Source pack: "Cartoon 3D Factory: Raw Materials (Free) by Harning" in
  `assets_raw/` (unchanged, excluded from exports). Curated copies live in
  `assets/` with `assets/README.md` and the license file.
- Belt visual replaced by `belt_straight.glb` on a full-tile base slab.
- Assembler uses `vibrating_screen.glb` with its `run_loop` animation.
- Storage uses `brick_pallet.glb` on a base slab with a yellow trim.
- Ore patches: procedural resource-tinted bed + dense `boulder.glb` and
  `ore_gravel.glb` MultiMesh detail (2 draw calls per component type).
- Ore items use `stone_block.glb` (iron) and `clay_brick.glb` (copper).
- Belt/assembler/storage palette buttons use the pack's 64 px thumbnails.
- Trees changed from spheres to low-poly pine cones; yard rocks use `boulder.glb`.
- Export preset excludes `assets_raw/*`.
- App icon: custom low-poly gear + conveyor + ore motif (dark slate, grass, yellow/
  orange) as `app_icon.png`, legacy 192 px and adaptive 432 px foreground/background.
  Wired in `project.godot` and the Android export preset.

## Verification performed

### V0.5 verification

- Headless run: clean after import (two merged-line typos were fixed).
- APK installed and launched on the test device; screenshot confirmed GLB belts, dense
  ore boulders/gravel, palette icons, and that an existing V0.4 save auto-loaded.
- `unzip -l` check: 0 `assets_raw/` entries in the APK.
- Icon check: APK badging reports `mipmap-anydpi-v26/icon.xml`; the extracted
  `icon.webp` matches the custom gear/conveyor icon.

### V0.4 verification

- Headless run: `Godot --headless --quit-after 20` printed no script errors.
- APK exported, installed and launched on the test device; screenshot confirmed the new
  HUD, resource bar, locked palette buttons, 80 x 80 world and ore fields.
- Not manually played: production chain, power coverage, unlocks, save/load. The
  simulation logic is unchanged in spirit from V0.2 but the new machines are unproven.

### Headless simulation test

A temporary `/tmp/test_v02.gd` (not committed) ran the pure model/simulation with no
rendering:

- Straight miner -> 2 belts -> storage chain: storage received 9 iron after 15 s
  simulated; mined total 10.
- Corner miner -> belt -> perpendicular belt -> storage chain: storage received 9
  iron.
- Result: `PASS both chains`.

### Phone verification (Android device)

- APK built and installed with `adb install -r`.
- Launched successfully; package focus:
  `com.example.factorygame/com.godot.game.GodotAppLauncher`.
- Built a chain with adb taps: iron miner on deposit `(6,5)`, two east-facing belts,
  storage at `(9,5)`.
- HUD showed `Iron 7`, `Mined Fe 8`, `Miners 1  Belts 2  Storage 1`, then continued
  to rise (observed 22, 34, 38 stored iron).
- Visible items appeared on the belt.
- Selection test: selected a belt; HUD showed `Belt - East`; selected marker showed.
- Rotation test: rotated selected belt to South, then back to East; HUD and belt
  visuals updated correctly.
- After the UI-touch guard, three rapid Rotate toolbar taps changed the pending
  direction without changing camera zoom.
- Latest build was reinstalled/launched after the final visual/UI-only tweaks
  (deposit glow + touch guard). The simulation code was unchanged by that rebuild;
  the full chain itself was verified on the immediately preceding V0.2 build.

## Latest artifacts

- APK: `build/factorygame.apk` (~27 MB, rebuilt for V0.4).
- Package: `com.example.factorygame` (label "Factory Game").
- Version from export preset: code 2 / name 1.1 (not bumped for V0.2).
- Device: an Android phone; app running.
- Phone screen: landscape.

## Git / handoff

- `.gitignore` ignores `.godot/`, `build/` and `.DS_Store`.
- Checkpoints: `Baseline: V0.3 terrain, deposits, docs` and the V0.4 commits.
- Workflow: commit after each meaningful implementation step so another model can
  resume from a clean tree.
- Save files live on the device (`user://`), not in the repo.

## Not verified / open

- V0.4 chain not manually played on the phone yet: furnace power, assembler recipe,
  unlocks and save/load need a real play test.
- Pinch-to-zoom still not tested with two physical fingers.
- Save file has no version field; changing building/resource data later may need a
  migration or a save reset.
- Balance numbers (unlock thresholds, smelt times, power radii) are first-pass.
- iOS export has not been tested.

## Recommended immediate next steps

1. Play-test the V0.4 chain on the phone and report balance/UI issues.
2. Verify save -> force close -> relaunch restores the factory.
3. Add save-version migration and a "New Game" reset button.
4. Add per-minute throughput indicators and machine status icons.
5. Bump the export version for a release build.
