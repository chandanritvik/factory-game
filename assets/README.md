# assets/

Curated runtime assets. Source pack: **Cartoon 3D Factory: Raw Materials (Free
version) by Harning** (`assets_raw/`, kept unchanged and excluded from exports).
License: see `LICENSE_CartoonFactoryRawMaterials.txt` (commercial use allowed,
no redistribution as a standalone asset pack).

| File | Used for |
| --- | --- |
| `models/belt_straight.glb` | Conveyor belt visual |
| `models/assembler.glb` | Assembler (vibrating screen, `run_loop` played) |
| `models/storage.glb` | Storage pallet |
| `models/boulder.glb` | Ore patch boulders + scattered yard rocks |
| `models/ore_gravel.glb` | Dense ore gravel detail |
| `models/stone_block.glb` | Iron ore item |
| `models/clay_brick.glb` | Copper ore item |
| `icons/belt.png` | Belt palette button icon |
| `icons/assembler.png` | Assembler palette button icon |
| `icons/storage.png` | Storage palette button icon |
| `icons/app_icon.png` | Project/window icon (512 px) |
| `icons/app_icon_192.png` | Android legacy launcher icon |
| `icons/app_icon_fg_432.png` | Android adaptive icon foreground |
| `icons/app_icon_bg_432.png` | Android adaptive icon background |

Belt, assembler and storage keep a procedural full-tile base slab so their 1 x 1
footprints stay fully covered. Models are 1 m grid, origin bottom-centre, front +Z;
the belt scene is rotated 180 degrees so its output matches the game's local -Z.
The belt `run_loop` morph is not played (item motion already shows movement and it
avoids one AnimationPlayer per belt on mobile).
