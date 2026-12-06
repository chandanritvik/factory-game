# ROADMAP.md

Keep changes small. Read `ARCHITECTURE.md` before adding simulation features.

## 0. Handoff cleanup - done

- `.gitignore` added; baseline V0.3 and V0.4 commits exist.
- Pinch-to-zoom still needs a two-finger phone test.

## 1. Production depth - done in V0.4

- Furnace (ore -> plates/wire), assembler (plates + wire -> circuits), machine input
  buffers, power grid with generator/poles, unlocks, save/load, rebuilt HUD.
- Pending: machine status icons, storage-full feedback, throughput per minute.

## 2. Transport and building UX - partially done

- Rotation for belts/furnaces/assemblers, selection details, locked-button hints.
- Pending: placement ghost/preview, blocked-chain feedback, miner output direction.

## 3. Persistence and quality - partially done

- JSON save/load with auto-load and auto-save on pause/close.
- Pending: save versioning, New Game reset, pause polish, perf pass with big factories.

## 4. Platform

- Test an iOS export on a Mac with Xcode. Keep game code platform-neutral.
- Keep Android arm64-v8a build working.

## Deliberately out of scope

- Multiplayer, ads, analytics, monetization.
- Third-party libraries/plugins.
- Large menus or tutorial systems unless requested.
