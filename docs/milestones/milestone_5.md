# Milestone 5 — Day/time, weather, quality presets

Status: complete, awaiting on-device testing. Stacked on PRs #2, #3, #4, #5.

## What's in

- **TimeManager autoload** (`src/core/time_manager.gd`): continuous game clock
  (18:00 start, 1 real second = 1/180 game hour, so one in-game hour ≈ 3 real
  minutes). `set_time()` lets chapters jump the clock; `time_changed` is
  emitted every frame. Phone status-bar clock now shows the live in-game time
  instead of the fixed "Sat 6:12 PM" string.
- **WeatherManager** (`src/world/weather_manager.gd`): drives sunset → night
  lighting from time keyframes (18:00 / 19:00 / 20:00 / 21:30) — sky colors,
  sun color/energy/angle, fog color and density are all interpolated from the
  TimeManager clock. Weather states **clear / cloudy / rain** blend over ~5 s
  and modulate sun strength, fog and the wet-street look. Rain is a
  `GPUParticles3D` box emitter that follows the camera.
- **Wet-street shader** (`src/voxel/voxel_surface.gdshader`): new `wetness`
  uniform — albedo darkens, specular rises, roughness falls from 0.95 to 0.18,
  so streets reflect the sun and neon when it rains.
- **Quality presets extended** (`data/quality/presets.json`): each preset now
  carries a `rain` flag (off on Low) that gates particle count; Low also drops
  shadows/fog/glow as before, so Mali-class devices can keep the night mood
  without the rain cost.
- **Test keys**: `G` cycles clear → cloudy → rain; `F` cycles quality presets
  (unchanged); `TAB` toggles the FPS/stats overlay.

## Files added/changed

```
src/core/time_manager.gd           (new)
src/world/weather_manager.gd       (new)
src/voxel/voxel_surface.gdshader   (wetness)
src/voxel/chunk_manager.gd         (set_wetness)
src/core/main.gd                   (weather wiring, cycle_weather key)
src/core/quality_manager.gd        (rain flag in fallback presets)
data/quality/presets.json          (rain flag)
src/phone/phone_ui.gd              (live clock from TimeManager)
project.godot                      (TimeManager autoload)
docs/milestones/milestone_5.md
```

## How to test

1. Launch the scene. The clock starts at ~6:06 PM and the sky is sunset;
   watch it slide toward night over a few minutes.
2. Press `G` once — clouds dim the sun and fog thickens (cloudy). Press again
   — rain starts, streets darken and get a sheen; the phone clock keeps
   ticking. Third press returns to clear.
3. Press `P` — the phone status bar shows the current in-game time.
4. Press `F` to Low — rain particles stop and shadows/fog/glow turn off;
   cycle back to Medium/High and they return.
5. On device: confirm 60 FPS on Medium in rain on a mid-range phone; if not,
   Low should hold it.

## Known issues

- Rain is GPU particles (Compatibility renderer falls back to CPU particles —
  watch for cost on old Adreno drivers; the Low preset disables it).
- Wet look affects all chunks uniformly; puddle masking (per-block) is a
  later polish item.
- The clock runs continuously; chapter scripts will pause/jump it once
  Chapter 1 scripting lands in Milestone 6.
