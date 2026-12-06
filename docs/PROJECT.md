# PROJECT.md

## Purpose

A small mobile 3D factory automation game made with Godot 4.7.2 and GDScript.
It targets Android now and should remain exportable to iOS later.

Current version: **V0.5** (5 Dec 2026). The requirements below are kept as the original V0.2 specification.

## What the player does in V0.2

Build a working production chain on a 20 x 20 tile world:

1. Place a miner on an iron or copper deposit.
2. Place directional conveyor belts from the miner to a storage building.
3. Rotate belts (including corners) so items travel toward storage.
4. Watch resource items move along the belts.
5. Open storage/production indicators to see mined and stored amounts.

## V0.2 requirements

- Iron and copper resource deposits.
- Miners that automatically extract the deposit resource.
- Directional conveyor belts, including corner turns.
- Building selection and rotation controls.
- Automatic resource transport along connected belts.
- Visible resource items moving on belts.
- Storage buildings that receive and count resources.
- Visually distinct procedural low-poly machines.
- Simple production and inventory indicators.
- Fully functional mining -> belt -> storage chain.
- Preserve the V0.1 isometric camera, construction, deletion and responsive mobile UI.

## Constraints

- Godot 4.7.2 / GDScript, mobile renderer, Android package `com.example.factorygame`.
- Landscape orientation.
- No external art assets: all 3D graphics are procedural and low-poly.
- No third-party libraries, plugins, paid services or new dependencies.
- Simulation logic must stay separate from 3D rendering so future machines, resources and recipes can be added without rewriting the view.
- Android must keep working; iOS export should remain possible.

## Out of scope for V0.2

- Smelting, recipes, multiple machine inputs/outputs.
- Save/load, menus, audio, localization, monetization.
- A custom app icon (Godot's default launcher icon is still used).
- Automated test suites committed to the repo.

## Success criteria

- A miner on a deposit, two directional belts and a storage building form a chain that fills storage automatically.
- Items are visible moving on belts.
- Belt corners work without manual item handling.
- The player can select a building, rotate a belt and delete buildings.
- Pan, zoom, tap and responsive landscape UI work on a real Android phone.
