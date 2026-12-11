# Overhaul — the racing pivot

Status: complete, awaiting on-device testing. Branch `vibe/overhaul-racing-356ba4`.

The narrative adventure (milestones 1–6, still in `docs/milestones/`) is
paused: the game is now **OVERHAUL**, a 3D voxel drift racer in the spirit of
FR Legends. The voxel engine (threaded greedy meshing, baked AO, shared
shader), quality presets, CI and save system carried over; everything gameplay
is new.

## What's in

- **VoxelCar** (`src/cars/voxel_car.gd`): arcade drift physics — heading-based
  integration, forward/lateral grip split (GRIP 9 / DRIFT 2.6 / HANDBRAKE 1.4),
  speed-sensitive steering, drag, reverse. Procedural body: paintable panels,
  cabin glass, spoiler, four wheels with steering yaw, spin, and camber.
  Cosmetic body roll + slip-angle stance. Drift score accrues from lateral
  speed × velocity while sliding.
- **TrackBuilder** (`src/track/track_builder.gd`): 96×96 voxel circuit —
  asphalt annulus (r 24–34) with red/white kerbs, outer tire barrier + inner
  curb wall, grass infield/outfield, checkered start line, glowing teal gantry
  (emissive), four floodlight pylons.
- **LapTimer** (`src/track/lap_timer.gd`): lap counting by accumulated angular
  progress around the circuit center (immune to line-hovering cheese), best
  lap persisted through CarConfig/SaveManager.
- **RacingCamera** (`src/cars/racing_camera.gd`): chase cam with exponential
  follow, speed-scaled distance/FOV, low tuck while drifting, slow orbit mode
  for the garage.
- **GarageUI** (`src/ui/garage_ui.gd`): paint swatches (8), rim finishes (4),
  spoiler toggle, camber presets (0/−3/−6°) with live 3D preview; DRIVE starts
  the session. CarConfig autoload persists the setup in the save file.
- **RaceHud** (`src/ui/race_hud.gd`): km/h readout, lap + timer + best, drift
  score, countdown/toast center display, Garage button.
- **TouchRaceControls** (`src/ui/touch_race_controls.gd`): ◀ ▶ steer paddles,
  GAS / BRAKE / DRIFT buttons (touch devices); keyboard WASD/arrows, Space or
  Shift handbrake merges through `Controls.get_race_input()`.
- **Rename**: app name and Android package are now OVERHAUL
  (`com.whaltermc.overhaul`); APK artifact renamed `OVERHAUL-debug-apk`.

## How to test

1. Launch: garage opens over the car with an orbiting camera and OVERHAUL
   title. Change paint/rims/spoiler/camber — the car updates instantly.
2. Tap DRIVE: 3-2-1-GO countdown, chase camera snaps behind the car.
3. Drive: hold GAS, steer with paddles (or WASD); tap DRIFT mid-corner to
   break traction — drift score climbs while sliding.
4. Cross the start line and complete a lap — lap time shows, "NEW BEST!" if
   fastest; best lap survives app restart (saved).
5. Garage button returns to customization; settings resume.
6. `F` cycles quality presets; verify 60 FPS target on Medium, drop to Low
   (shadows/glow/fog off, 0.65 render scale) on weaker devices.

## Known issues

- Barrier collisions are voxel-trimesh — hard walls, no tire-wall deformation.
- No opponents/AI yet (next: ghost car or AI rivals), no engine audio.
- Old narrative scenes remain in the repo dormant for possible story mode.
- Rain/night systems from M5 are not wired into the racing scene yet.
