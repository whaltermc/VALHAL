# Milestone 3 — Interaction, dialogue, choices

Status: complete, awaiting on-device testing. Stacked on PR #2 (CI) and PR #3 (M2).

## What's in

- **Tap-to-interact** (`src/interaction/interaction_manager.gd`): short taps
  (touch or mouse click) raycast from the camera and trigger anything with an
  `interact()` method. Taps during dialogue or drag-joystick input are
  ignored. Proximity prompts ("Tap to talk") float above nearby NPCs
  (`Label3D`, billboarded).
- **Branching dialogue engine** (`src/dialogue/dialogue_engine.gd`) driven by
  JSON in `data/dialogue/` — nodes with speaker/text/next/choices, choices can
  set story flags and be conditional on flags (`if_flag`). No dialogue is
  hardcoded; adding characters = adding JSON files.
- **Dialogue UI** (`src/dialogue/dialogue_ui.gd`): bottom panel with portrait
  swatch + initial, name, typewriter text, and touch-friendly choice buttons.
  Tap/click/Space advances (tap again to skip the typewriter). Player input is
  disabled while a dialogue is open.
- **Story flags autoload** (`src/core/story_flags.gd`): dictionary of flags
  set by choices, with a change signal; serialized by saves in Milestone 6.
- **Shared voxel figure** (`src/characters/voxel_figure.gd`): the player and
  NPCs now share one procedural character builder (palette-driven, optional
  hair bun / satchel).
- **Story content** (original): **Aling Neda** at the sari-sari store
  (mysterious stamped-less letter, a helmeted rider headed to the station) and
  **Kiko** at the crossing (flickering lights and clicks in the old waiting
  shed). Choices set flags like `neda_letter_known`, `kiko_trust`,
  `kiko_worried`, `got_tupig` — the seeds Chapter 1 builds on.

## Files added/changed

```
project.godot                          (StoryFlags autoload)
data/dialogue/aling_neda.json
data/dialogue/kiko.json
src/core/story_flags.gd                (autoload)
src/core/event_bus.gd                  (dialogue_requested signal)
src/core/controls.gd                   (input_enabled gating)
src/core/main.gd                       (NPCs, interaction manager, dialogue UI)
src/characters/voxel_figure.gd
src/characters/npc.gd
src/interaction/interaction_manager.gd
src/dialogue/dialogue_engine.gd
src/dialogue/dialogue_ui.gd
src/player/player.gd                   (refactored onto VoxelFigure)
docs/milestones/milestone_3.md
```

## How to test

Desktop: F5 — walk to **Aling Neda** by the sari-sari store (west end, south
side) or **Kiko** near the zebra crossing; a "Tap to talk" prompt appears
within ~4m. Click them (or tap on Android) to open dialogue. Space/click
advances, choice buttons select branches; the player freezes while talking.
Choices set flags (checkable later via saves/debug).

Android: same, using touch taps. Verify the choice buttons are comfortable to
hit and the dialogue panel doesn't cover the joystick.

## Known issues / deferred

- Portraits are placeholder color swatches with initials; real original
  portrait art arrives with the art pass.
- "Mira" is the protagonist's canonical name in dialogue data but the player
  character is unnamed in-world until the intro cutscene (M6).
- Dialogue data is plain JSON; if trees grow large we may move to custom
  Resources — format is isolated in the engine.
- Interaction raycast max distance is 40m through walls; interiors will need
  occlusion-aware checks later.
- No dialogue history log yet (nice-to-have, phone app candidate).
