# ARCHITECTURE.md

Current version: **V0.4**. This file describes how the game is put together and
where to add future machines/resources/recipes.

## Files

| File | Responsibility |
| --- | --- |
| `main.tscn` / `main.gd` | Scene root, sky/sun, orthographic camera, creates the world + HUD, wires their signals. |
| `scripts/factory_defs.gd` | Static definitions: resources (ore, plates, wire, circuits), buildings (miner, belt, furnace, assembler, storage, generator, pole), smelting/assembly recipes, unlock requirements, direction helpers. |
| `scripts/grid_model.gd` | Pure 80 x 80 grid data: deposits and building dictionaries. No nodes, meshes, camera or HUD. Emits `building_added`, `building_removed`, `building_changed`. Also serializes to/from a dictionary. |
| `scripts/factory_sim.gd` | Pure simulation: seeded deposits, mining, belt transport, machine crafting, power grid, unlocks, stats, save/load dictionaries. No rendering. |
| `scripts/world_view.gd` | 3D view/input: procedural ground/grid, deposit visuals, building visuals, moving item visuals, camera pan/zoom, tile picking, tools, selection marker, UI touch isolation. |
| `scripts/building_visual.gd` | Procedural low-poly machines (miner, belt, storage) and a fallback assembler. Adds a physics pick body used for building selection. |
| `scripts/hud.gd` | Responsive landscape HUD: top resource/power bar, status panel, left tool column, bottom build palette, Pause/Save, UI-touch guard. |
| `assets/` | Curated runtime GLBs/icons and license info (see `assets/README.md`). |
| `assets_raw/` | Original downloaded pack, kept unchanged and excluded from exports. |
| `project.godot` | Landscape 1280 x 720 base, mobile renderer, MSAA 2x, touch settings. |
| `export_presets.cfg` | Android preset: `com.example.factorygame`, app label "Factory Game", output `build/factorygame.apk`. |
| `build/factorygame.apk` | Latest generated debug APK (about 27 MB, arm64-v8a). Not a source file. |

## Data flow

1. `world_view` creates the pure `FactoryGrid`, then `FactorySim.new(grid)`.
2. `FactorySim` generates seeded deposits at construction.
3. The player uses HUD tools. `main.gd` forwards tool/rotate signals to `world_view`.
4. `world_view` asks `FactorySim` to place/remove/rotate buildings.
5. `FactoryGrid` changes data and emits signals.
6. `world_view` reacts to those signals and creates/updates/removes 3D building nodes.
7. Every frame `world_view` calls `FactorySim.update(delta)`, then updates item positions.
8. Every 0.2 seconds `world_view.get_stats()` is emitted; `main.gd` updates the HUD.

The simulation never imports or creates Node3D/MeshInstance3D/Camera3D objects. Keep it
that way when adding features.

## Simulation rules (V0.4)

- **Deposits:** 25 connected patches on a 5 x 5 lattice, 6 tiles each, 150 total
  (alternating iron/copper ore; seed 2026). Each patch grows by random walk from a
  start tile near the lattice centre, so all tiles are orthogonally adjacent. Tile
  has a resource string. Buildings other than miners cannot occupy a deposit tile.
- **Placement:** `grid.can_place(tile, type)` returns false if occupied. A miner
  requires a deposit; belts/storage require an empty non-deposit tile.
- **Miner:** every 1.5 s it tries to emit one item onto the first adjacent belt that
  has space and does not point directly back into the miner. If no belt is available,
  progress stays capped and it retries later. `mined_totals` increments when an item
  is emitted.
- **Belt:** four directions, rotations 0=N, 1=E, 2=S, 3=W. Speed is 1.35 tiles/second.
  One item per belt tile. Items have `id`, `resource` and `progress` (0..1).
- **Transfer:** when an item reaches the end of a belt, it moves to the next tile if:
  that tile is a belt with space and is not facing back into the current belt, or that
  tile is storage with capacity. Otherwise the item waits at the end (backpressure).
  A belt whose direction is perpendicular to the previous one therefore works as a
  corner.
- **Storage:** generic per-resource inventory dictionary; capacity is 5000 total.
  It receives items only from belts pointing into it.
- **Items:** one item per belt tile. Removing a belt removes its item. Removing storage
  loses its inventory.
- **Furnace:** needs power. Accepts iron ore or copper ore from belts (10 item input
  buffer), smelts 1 ore -> 1 plate/wire every 2.0 s, outputs onto an adjacent belt,
  preferring its facing direction.
- **Assembler:** needs power. Accepts iron plates and copper wire (10 item buffer),
  consumes 1 of each -> 1 circuit every 3.0 s, outputs like the furnace.
- **Power:** generators cover a 10-tile radius. Poles link to a generator or another
  pole within 7 tiles and cover 4 tiles. Machines outside coverage pause. The grid is
  recomputed after placement/removal and every 0.4 s.
- **Unlocks:** furnace/generator/pole need 10 ore mined; assembler needs 10 plates and
  5 wire produced. `FactorySim.is_unlocked()` gates placement.
- **Stats:** storage inventory totals, mined/produced totals, building counts, power
  status and unlock flags. `to_dict`/`from_dict` serialize the whole factory.
- **Save:** JSON at `user://factory_save.json`, written by the Save button and on app
  pause/close, loaded at startup.

## Visuals

- Ground: one large grass `PlaneMesh` (340 x 340) centred on the map, so the
  terrain continues far past the playable area and no map edge is visible. No tile
  checkerboard and no grid lines; the grid exists only in data and in the tap
  highlight.
- Detail: MultiMesh of 260 subtle flat green patches, 6000 small low-poly grass
  tufts (3-blade ArrayMesh), and 130 low-poly trees (trunk + canopy) placed only
  outside the playable area. Grass is height-capped so building bases hide it.
- Deposit: connected ore field. Each deposit tile gets a full-tile 1.0 x 1.0 ore
  bed with a shared per-resource material (adjacent beds merge seamlessly), plus
  dense `boulder.glb` + `ore_gravel.glb` MultiMesh detail tinted with a resource
  overlay and a few resource-colored crystals. Grass is not generated on deposit
  tiles. Building a miner hides that tile's props.
- Miner: yellow drill rig with a derrick, drill cone and ore-colored accents.
- Belt: `belt_straight.glb` (rotated 180 degrees, output local -Z) on a full-tile
  dark base slab. The pack's belt morph animation is intentionally not played.
- Furnace: stone/steel body, glowing orange firebox facing the output, chimney with
  three animated smoke puffs.
- Assembler: `vibrating_screen.glb` with `run_loop` (shaking deck) on a base slab.
- Generator: yellow body with a cyan glowing core. Pole: concrete pad, mast, crossarm
  and insulators. Yellow cables are drawn between linked poles (ImmediateMesh).
- Storage: `brick_pallet.glb` on a base slab with a yellow trim.
- Item: iron ore = `stone_block.glb`, copper ore = `clay_brick.glb`, plate/circuit =
  flat box, wire = horizontal cylinder; all move along the belt.
- Selected building: cyan translucent tile marker. Hover/tap cursor changes color by
  tool (green build, cyan select, red delete).
- Procedural only: no textures or external model files.
- External art: curated GLBs/icons in `assets/` from the Harning pack (license in
  `assets/`). Models are 1 m grid, origin bottom-centre, front +Z. Keep the built-in
  outline (back-face culling). Belt/assembler/storage keep a full-tile base slab so
  footprints stay covered. `assets_raw/` is never exported.

## Camera and input

- Orthographic isometric camera, default `size = 28`, zoom range 8..70.
- One-finger drag pans using a ground-plane anchor; two-finger pinch changes ortho size.
- Tap is a short, small movement; drag/pinch cancels the tap.
- Mouse drag, wheel zoom and click work on desktop.
- Building visuals have a `StaticBody3D` pick box so tapping a roof maps to its tile.
- `world_view.gd` reads the map size from `FactoryGrid.SIZE` (80); do not hard-code
  the size in the view.
- Building base slabs are exactly 1.0 x 1.0 so they cover the whole tile; grass
  blades are shorter than the base top so no green pokes through.
- `input_devices/pointing/emulate_mouse_from_touch=false` prevents one phone tap from
  being handled twice (touch + emulated mouse).
- HUD buttons emit `ui_touch_changed`; `world_view` clears/ignores world touch state
  while a button is held. This prevents toolbar taps from panning or zooming the map.
  This guard is important; do not remove it.

## Tools and controls

UI: left column **Select, Delete, Rotate**; bottom palette **Miner, Belt, Furnace,
Assembler, Storage, Generator, Pole**; top bar shows resource totals, power, Pause
and Save.

- Miner: tap an ore deposit tile.
- Belt: tap empty ground; Rotate sets the pending direction (`Rotate E`).
- Furnace/Assembler: place on empty ground, connect belts, ensure power coverage.
- Generator/Pole: place to extend power. Cables show the linked network.
- Select: tap a building for details; selected belts/furnaces/assemblers can rotate.
- Delete: tap a building to remove it.
- Locked buildings are dimmed with their unlock requirement in the button.

## Extension points

- **New resource:** add it to `factory_defs.gd` (`RESOURCES`), add a source (deposit
  or recipe), and the HUD chip list in `hud.gd`. Items/storage use generic resource
  strings, so transport itself needs no changes.
- **New machine:** add a definition in `factory_defs.gd`, placement rules in
  `grid_model.gd`, update logic in `factory_sim.gd`, a visual builder in
  `building_visual.gd`, and a palette entry in `Defs.BUILD_ORDER`.
- **Recipes:** a future machine can consume from its internal inventory (or incoming
  belt) and emit a new item/resource using the same item/belt path. Keep recipe data
  in `factory_defs.gd` or a new data script, not in the view.
- **Save/load:** serialize `grid` deposits/buildings and `sim` item/inventory/mined
  state. Rendering nodes can always be rebuilt from data.

## Implementation notes / gotchas

- `Node3D` already has `rotation` and `rotate()`. The build direction variable is
  `build_rotation` and the world method is `rotate_build()` to avoid collisions.
- MultiMesh instance colors need `Color.srgb_to_linear()` to avoid washed-out colors.
- `InputEvent` positions used by the 3D camera are in viewport pixels (the phone's
  landscape resolution), while HUD coordinates are in the 1280 x 720 virtual canvas.
- `aapt dump badging` may print a harmless `android:required` attribute warning; the
  package/label lines are still valid.
- Godot 4.7.2 generates `*.uid` files for scripts; keep them with the scripts.
