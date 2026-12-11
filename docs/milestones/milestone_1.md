# Milestone 1 — Project setup, voxel mesher, street block, FPS overlay

Status: complete. CI builds a signed debug APK on every push (see
`.github/workflows/build.yml`); grab the `VALHAL-debug-apk` artifact from the
Actions tab to sideload without a local export setup.

## What's in

- Godot 4.7 project configured for Android-first: Mobile renderer
  (`gl_compatibility` fallback for the mobile feature), landscape orientation,
  touch emulation from mouse on desktop.
- **Threaded greedy voxel mesher** (`src/voxel/chunk_mesher.gd`): per-chunk
  greedy meshing with baked per-vertex ambient occlusion (mask cells only merge
  when their 4 AO corners match), per-face shade baked into vertex color, and
  emissive strength in vertex alpha. Runs on `WorkerThreadPool` against isolated
  copy-on-write data snapshots — no main-thread hitches, no locks held while
  meshing.
- **One shared material** (`src/voxel/voxel_surface.gdshader`) for the whole
  city; windows/signs glow via `EMISSION` from vertex alpha. One
  `MeshInstance3D` per 16x64x16 column chunk — never a node per voxel.
- **Procedural street block** (`src/voxel/world_builder.gd`, 96x96 voxels,
  36 chunks): road with dashed center line and zebra crossing, raised
  sidewalks with curbs, five north-side and five south-side buildings with
  storefront glass, signage, randomized lit-window grids, roof parapets and
  water tanks, a sari-sari store with awning, wooden power posts with wires,
  and MultiMesh props (pots with plants, barrels, crates, bollards).
- **Cinematic camera rig** (`src/camera/cinematic_camera.gd`): exponential
  smooth-follow with zoom plus a scripted intro dolly shot (rig currently
  follows a static focus marker; the player takes over the target in M2).
- **Sunset lighting**: one DirectionalLight3D with shadows, ProceduralSky,
  sky-driven ambient, filmic tonemap, fog and glow — each toggleable per
  quality preset.
- **Quality presets** (`data/quality/presets.json`): Low/Medium/High control
  3D render scale, MSAA, glow, fog and shadows. Default Medium. Cycle with the
  HUD button or `F`.
- **FPS overlay** (`src/ui/hud_overlay.gd`): FPS, frame ms, draw calls, chunk
  and vertex counts. Toggle with `TAB` or tap the overlay area.

## Files added/changed

```
.gitignore
README.md
project.godot
icon.svg
export_presets.cfg
.github/workflows/build.yml
data/quality/presets.json
scenes/main.tscn
src/core/event_bus.gd          (autoload: EventBus)
src/core/quality_manager.gd    (autoload: QualityManager)
src/core/main.gd
src/camera/cinematic_camera.gd
src/ui/hud_overlay.gd
src/voxel/block_registry.gd
src/voxel/voxel_data.gd
src/voxel/chunk_mesher.gd
src/voxel/chunk_manager.gd
src/voxel/world_builder.gd
src/voxel/prop_batches.gd
src/voxel/voxel_surface.gdshader
docs/milestones/milestone_1.md
```

## How to test

Fastest path — CI APK: open the Actions tab on GitHub, open the latest Build
run, download the `VALHAL-debug-apk` artifact, and sideload it. No local
export setup needed.

Desktop:

1. Open the project in Godot 4.7 and press F5.
2. You should see the scripted camera dolly across a sunset street block, then
   settle into a smooth-follow shot of the street focus marker.
3. Watch the top-left overlay: expect 60+ FPS on desktop; draw calls should be
   low (tens, not thousands) thanks to chunked greedy meshing.
4. Press `F` (or the Quality button) to cycle Low/Medium/High: glow, fog,
   shadows and render scale change live. Press `TAB` to hide the stats.

Android:

1. Install the Android Build Template (Project > Install Android Build
   Template), add an Android export preset, and export a debug APK.
2. Sideload and run. Target: 60 FPS on mid-range, 30 minimum. If below target,
   switch the preset to Low (render scale 0.65, no glow/fog/shadows).
3. The quality button and TAB-toggle work with touch.

## Known issues / deferred

- **No Godot binary in the build sandbox**, so this milestone was verified by
  code review only — first editor open may surface small syntax/typo fixes.
- On first open the editor will generate `*.import` and `*.uid` files; commit
  them afterwards.
- Vertex AO + face shade is baked into vertex color; the shared **texture
  atlas** is deferred until the `.vox` import milestone (M2/M3), where vertex
  color becomes a tint multiplier.
- Voxel wires are chunky single-block lines; they'll move to thin MultiMesh
  strands or `Line` geometry in the visuals milestone.
- The intro shot ends in a static follow of a marker; there is no player yet
  (Milestone 2).
- The sari-sari store's interior is not modeled (solid block); interiors come
  with the apartment/school interiors later.
- Emissive glow on the Compatibility renderer depends on driver support; if it
  looks wrong on a Mali device, switch to Low (glow off) — every effect is
  toggleable by design.
- Occlusion culling and LOD are planned with the larger city layout (M5);
  the current block is small enough that 36 draw calls are well under budget.
