# Milestone 6 — Minigame, save/load, playable Chapter 1

Status: complete, awaiting on-device testing. Stacked on PRs #2–#6.

## What's in

- **Signal minigame** (`src/minigames/minigame_host.gd`,
  `data/minigames/signal.json`): at the old waiting shed, the dead bulbs flash
  a growing pattern of clicks (3 → 4 → 5) with synthesized tones
  (runtime-generated `AudioStreamWAV`, no audio assets needed); the player
  echoes it on four pads. Mistakes replay the same pattern. Success sets
  `signal_decoded` and autosaves. Touch-first, no keyboard needed.
- **Save/load** (`src/core/save_manager.gd`, new autoload): one JSON slot at
  `user://save_slot1.json` — story flags, game clock, weather, player
  position. Autosaves every 30 s when something changed and on chapter beats.
  On launch, `main.gd` applies the save; the chapter director fast-forwards
  through flag-completed steps so you resume at the right beat.
- **Chapter 1 "Tutok"** (`src/story/chapter_director.gd`,
  `data/story/chapter1.json`): data-driven step list with an objectives HUD.
  Beats: talk to Aling Neda → check your phone → meet Kiko → the waiting shed
  (rain rolls in, clock jumps to 8 PM, signal minigame) → go home (letter
  discovery dialogue, `data/dialogue/letter.json`) → end card + save.
- **Hotspots** (`src/world/hotspot.gd`): tap targets for the shed ("Tap to
  listen") and Mira's door ("Tap to go home"). The director activates them per
  step; on layer 2 so they never block the player, only the interaction ray.
- **World**: the waiting shed is now voxelized (posts, roof, bench) east of
  the crossing, with a flickering bulb light overhead.
- **Engine bits**: dialogue nodes can set flags directly (`set_flags` on a
  node, used by the letter monologue); EventBus gained
  `dialogue_finished` / `phone_opened` / `minigame_requested` /
  `minigame_completed` / `objective_changed`.

## Files added/changed

```
src/core/save_manager.gd           (new autoload)
src/story/chapter_director.gd      (new)
src/minigames/minigame_host.gd     (new)
src/world/hotspot.gd               (new)
data/story/chapter1.json           (new)
data/minigames/signal.json         (new)
data/dialogue/letter.json          (new)
src/voxel/world_builder.gd         (waiting shed)
src/core/main.gd                   (hotspots, director, host, save apply)
src/core/event_bus.gd              (new signals)
src/dialogue/dialogue_engine.gd    (node-level set_flags)
src/dialogue/dialogue_ui.gd        (dialogue_finished)
src/phone/phone_ui.gd              (phone_opened)
src/world/weather_manager.gd       ("weather" group)
project.godot                      (SaveManager autoload)
docs/milestones/milestone_6.md
```

## How to test (full ~15-minute run)

1. Delete any old save (`user://save_slot1.json`) for a fresh start.
2. Intro shot plays; objective shows **Aling Neda's sari-sari store**. Walk
   west, tap her, pick choices until you get the tupig (`got_tupig`).
3. Objective changes to **Check your phone** — press P / Phone button once.
4. **Kiko near the crossing** — tap him, choose to go together or alone.
5. **The waiting shed, east end** — time jumps to 8 PM and it starts raining.
   Tap the shed ("Tap to listen") and echo the bulb pattern three times.
6. **Go home** — weather clears to overcast, clock jumps to ~9 PM. Tap the
   door at the red-brick walk-up; the letter scene plays; end card + autosave.
7. Relaunch mid-run to confirm the save resumes (flags, clock, weather,
   position, correct objective).
8. On device: autosave writes to app data; confirm no frame hitch when rain
   starts on Medium preset.

## Known issues

- Single save slot; no save/delete UI yet (settings screen later).
- The phone-open objective can't be reconstructed from the save — if you load
  a save that was mid-chapter before opening the phone, it asks again.
- Minigame has no difficulty options; patterns are randomized per attempt.
- Kiko dialogue is repeatable, so replaying it after his step is harmless but
  re-sets his choice flags.
