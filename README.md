# OVERHAUL

A cinematic voxel exploration game set in a lovingly rebuilt voxel **San
Vicente, Camarines Norte (4609, Philippines)** — Godot 4.7, typed GDScript,
mobile-first. Walk out of Daet road into an "imaginary real" Bicol town:
golden-hour light, a wadeable river from Mananap Falls, rice lands, coconut
groves, the plaza, the parish, and ten landmarks to discover.

## The game

- **Explore San Vicente**: the whole town map — the poblacion (Kanluran &
  Silangan) with the plaza, St. Vincent Ferrer Parish, munisipyo, covered
  court and public market; the Daet–San Vicente road with its welcome arch;
  barangay roads with waiting sheds and signposts for all nine barangays;
  bahay kubo clusters; coconut groves; rice lands of Iraya Sur; the river;
  and Mananap Falls in the western forest hills, with Mt. Labo ridges south.
- **Cinematic presentation**: ACES filmic tonemapping + color grade, baked
  vertex AO, fog with aerial perspective, glow, drifting clouds, circling
  birds, dusk fireflies, falls mist, additive light shafts, letterboxed
  camera beats — every landmark discovery swings the camera to frame it.
- **Wadeable water**: river and falls pool are visual voxels without
  collision — you walk *through* the water, knee-deep.
- **Ten landmark plaques** with real-town stories (fiesta every last Friday
  of April, the Mananap Festival kite tradition, copra days, harvest), each
  persisted to the save via story flags.
- **Townsfolk**: three original characters with branching Taglish dialogue —
  Mang Rogelio (Iraya Sur farmer), Aling Bebeng (market vendor), Kuya Jun
  (falls guide).
- **Living world**: day/night cycle with sunset→night lighting keyframes,
  rain weather with wet-street shader response, quality presets
  (Low disables shadows/fog/glow/particles for Mali-class GPUs).

## Controls

Touch: virtual joystick (left), Jump button, tap to interact. Desktop: WASD /
arrows to move, Space to jump, Tab toggles stats, F cycles quality presets.

## Running

Open in Godot 4.7 and run `scenes/main.tscn`. CI builds an Android debug APK
artifact (`OVERHAUL-debug-apk`) on every push and PR.

## Architecture

```
src/
  voxel/    chunked greedy mesher (wadeable-water collision), baked AO, shared shader
  world/    TownBuilder (San Vicente 160×160), Landmark, WeatherManager, AmbientFX
  player/   CharacterBody3D explorer with procedural figure
  camera/   CinematicCamera (smooth follow, intro dolly, discovery focus shots)
  dialogue/ JSON dialogue engine + UI (branching, story flags)
  ui/       ExplorationHud, PlaqueUI (letterbox plaques), TouchControls, stats
  core/     main flow, Controls, SaveManager, QualityManager, TimeManager, EventBus
  cars/, track/, minigames/, story/   dormant racing/narrative pivots (kept in repo)
data/dialogue/   townsfolk dialogue JSON
docs/milestones/ build history incl. the racing pivot and this map rebuild
```
