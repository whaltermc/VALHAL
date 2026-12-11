# OVERHAUL

A 3D voxel drift-racing game for Android (and desktop), built in Godot 4.7
with typed GDScript. FR Legends-inspired arcade drifting, deep visual car
customization, and a mobile-first renderer — all assets procedural and
original. Formerly the narrative prototype VALHAL; the voxel engine, quality
presets and CI pipeline carried over, the game itself pivoted to racing.

## The game

- **Drift physics**: heading-based arcade model — forward/lateral grip split,
  handbrake kicks the tail out, speed-sensitive steering, cosmetic body slip
  and roll, drift scoring (lateral speed × velocity).
- **The circuit**: a voxel race track built by the chunked greedy mesher —
  asphalt annulus with red/white kerbs, tire barriers, checkered start line
  under a glowing gantry, floodlight pylons, golden-hour lighting.
- **Garage customization**: paint (8 colors), rims (4 finishes), spoiler
  toggle, camber presets (0° / −3° / −6°) — live 3D preview while you tweak;
  everything persists in the save.
- **Time attack**: 3-2-1-GO countdown, lap timing with best-lap tracking,
  drift score counter, speed-reactive chase camera (pulls back and widens FOV
  with speed, drops low while drifting).
- **Touch-first controls**: steer paddles, GAS / BRAKE / DRIFT buttons; WASD +
  arrows + Space/Shift on desktop.

## Running

Open the project in Godot 4.7 and run `scenes/main.tscn`. Quality presets
cycle with `F` (or were tuned: Low disables shadows/glow/fog, Medium/High
raise resolution and effects).

## Continuous integration

Every push and PR runs `.github/workflows/build.yml`:
1. **Validate** — headless `--import`, script parse, and a smoke test
   (`tests/smoke.tscn`) that builds the world, meshes every chunk and runs the
   main scene for 8 s.
2. **Export Android debug APK** — uploads the `OVERHAUL-debug-apk` artifact.

## Architecture

```
src/
  voxel/      chunked greedy mesher, baked AO, shared shader, track+world builders
  cars/       VoxelCar (drift physics + procedural body), CarConfig, RacingCamera
  track/      TrackBuilder (circuit), LapTimer (angular-progress lap logic)
  ui/         RaceHud, GarageUI, TouchRaceControls (+ dormant narrative UI)
  core/       main flow, Controls, SaveManager, QualityManager, EventBus
data/, docs/, tests/
```

Work history (narrative prototype milestones 1–6) is in `docs/milestones/`;
the racing pivot is documented in `docs/milestones/overhaul_racing.md`.
