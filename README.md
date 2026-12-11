# VALHAL

![Build](https://github.com/whaltermc/VALHAL/actions/workflows/build.yml/badge.svg)

A 2.5D narrative adventure set in a voxel version of **Ilaya City**, a fictional
modern Filipino city, built for Android in **Godot 4.7**. Coming-of-age mystery
in the spirit of Until Then — with 100% original story, characters, art and audio.

## Development status

Work proceeds in testable milestones. Current milestone is listed first.

| Milestone | Scope | Status |
| --- | --- | --- |
| 1 | Project setup, threaded greedy voxel mesher, one street block, FPS overlay | Complete (PR #1) |
| 2 | Player, camera, touch controls | Complete (PR #3) |
| 3 | Interaction, dialogue, choices | Complete (PR #4) |
| 4 | Phone UI | Complete (PR #5) |
| 5 | Lighting, weather, quality presets | Complete (PR #6) |
| 6 | One minigame, save/load, 15-minute playable Chapter 1 | Complete (PR #7) |

See `docs/milestones/` for per-milestone test instructions and known issues.

## Continuous integration

`.github/workflows/build.yml` runs on every push and PR:

1. **Validate** — headless resource import, per-script parse check, and a
   120-frame smoke run of the main scene with the Godot 4.7 binary.
2. **Export Android debug APK** — installs export templates and the Android
   build template, sets up JDK 17 + the Android SDK, exports a signed debug
   APK (`builds/VALHAL-debug.apk`) and uploads it as a workflow artifact you
   can sideload directly.

## Requirements

- Godot 4.7 (Mobile renderer by default; Compatibility fallback supported)
- For Android: install the Android Build Platform plugin and build template from
  the editor's Export dialog when exporting an APK/AAB

## Running

1. Open the project folder with Godot 4.7.
2. Open `scenes/main.tscn` and press F5 (Play).
