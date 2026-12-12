# Milestone 2 — Player, camera, touch controls

Status: complete, awaiting on-device testing. Stacked on the CI PR (#2).

## What's in

- **Player** (`src/player/player.gd`): voxel student character (white polo,
  navy pants, satchel — original design) built procedurally from box meshes on
  a `CharacterBody3D`. Camera-relative movement with acceleration, gravity,
  jump, and a procedural walk swing (arms/legs pivot at shoulders/hips).
- **Voxel collision** (`src/voxel/chunk_manager.gd`): each chunk mesh now gets
  a `StaticBody3D` with a `ConcavePolygonShape3D` trimesh built from the same
  greedy-meshed surface arrays, rebuilt when a chunk remeshes. Plus a
  `WorldBoundaryShape3D` safety floor at y=0 in main.
- **Touch controls** (`src/ui/touch_controls.gd`,
  `addons/virtual_joystick/virtual_joystick.gd`): on-screen joystick
  (bottom-left, drag anywhere in its region) writing into the new `Controls`
  autoload, and a Jump button (bottom-right). Shown only when a touchscreen is
  available; desktop uses WASD/arrows + Space.
- **Controls autoload** (`src/core/controls.gd`): unified input state —
  movement vector from joystick or keyboard actions, edge-triggered jump
  requests — so input sources stay decoupled from gameplay.
- **Camera hand-off** (`src/core/main.gd`): the cinematic rig's follow target
  is now the player; the intro dolly shot still plays first, then the camera
  settles into smooth follow of the character.

## Files added/changed

```
project.godot                             (Controls autoload)
addons/virtual_joystick/virtual_joystick.gd
src/core/controls.gd                      (autoload: Controls)
src/player/player.gd
src/ui/touch_controls.gd
src/voxel/chunk_manager.gd                (trimesh collision per chunk)
src/core/main.gd                          (player spawn, camera target, touch UI, safety floor)
docs/milestones/milestone_2.md
```

## How to test

Desktop: F5 — intro shot, then walk with WASD/arrows, Space to jump; the
camera follows smoothly; you can walk up the curb and bump into buildings.

Android: grab the `VALHAL-debug-apk` artifact from the Build workflow run.
Drag the lower-left joystick to move, tap Jump. Verify 60 FPS while walking,
and that collision feels solid (no falling through streets).

## Known issues / deferred

- The joystick is a clean-room implementation (the official demo addon could
  not be vendored from the sandbox); it supports one stick — an interact
  button joins it in Milestone 3.
- Chunk trimesh collision is rebuilt on remesh; for the static M1/M2 world it
  is built once and cheap. Gameplay edits (digging/building) may want a
  finer-grained approach later.
- No camera collision/occlusion handling yet; the fixed street is open, but
  interiors (M3+) may need camera pull-in.
- Facing rotation uses velocity direction; strafing without moving keeps the
  last facing (intended).
- The player figure is placeholder-procedural; the `.vox` character models
  arrive with the import milestone.
