# San Vicente — the town map rebuild

Status: complete, awaiting on-device testing. Branch
`vibe/san-vicente-exploration-356ba4`.

The game returns to exploration — but now the map is a real place: **San
Vicente, Camarines Norte (4609)**, rebuilt whole as a 160×160 voxel world,
with a cinematic "imaginary real" presentation layer on top.

## What's in

- **TownBuilder** (`src/world/town_builder.gd`): the full map —
  - Terrain: rolling forested hills west, **Mt. Labo ridges** south,
    flat rice plain east (all 9 barangays signed along the roads: Asdum,
    Cabanbanan, Calabagas, Fabrica, Iraya Sur, Kanluran, Man-Ogob, San Jose,
    Silangan).
  - **Mananap Falls**: stone cliff, animated waterfall shader, mist
    particles, plunge pool with a raft, forest canopy.
  - **The river** from the falls winding through the valley — wadeable
    (water voxels are visual-only; collision skips them in the mesher) —
    with a wooden bridge on the road south.
  - **Poblacion**: plaza with fountain/flagpole/acacias, **St. Vincent
    Ferrer Parish** (bell tower + cross), munisipyo, covered court with
    hoops, public market with colored awnings and stalls.
  - **Daet–San Vicente road** with the welcome arch, asphalt with lane
    lines, barangay roads, waiting sheds, concrete houses, **bahay kubo**
    clusters, coconut palms, tricycle-era details, and the **Mananap
    Festival kite** floating over the plaza.
- **Cinematic layer** (`src/world/ambient_fx.gd`): drifting clouds, circling
  birds, dusk fireflies over the valley, falls mist, additive light shafts
  (`src/fx/light_shaft.gdshader`, `waterfall.gdshader`), ACES tonemap +
  adjustment grade, cool "sky bounce" fill light, letterbox bars.
- **Landmarks** (`src/world/landmark.gd`): 10 plaques with real-town text;
  golden ring marks undiscovered ones; discovery fires a **camera beat**
  (`CinematicCamera.focus_on`) and shows the letterboxed plaque
  (`src/ui/plaque_ui.gd`); flags persist via SaveManager.
- **Townsfolk** (`data/dialogue/*.json`): Mang Rogelio, Aling Bebeng, Kuya
  Jun — branching Taglish dialogue through the M3 engine.
- **Living world**: TimeManager clock + WeatherManager (rain, wet streets)
  from M5 run the valley; start is golden hour, night falls slowly.

## How to test

1. Spawn on the Daet road by the welcome arch — intro dolly flies over the
   rice lands into town (tap to skip).
2. Follow the road west into the poblacion; find the plaza, church,
   munisipyo, court, market — each golden ring is a landmark; tapping it
   swings the camera and shows the letterboxed plaque.
3. Take the west trail to Mananap Falls — stand in the plunge pool (you
   wade, water has no collision), watch the animated falls + mist + shafts.
4. Talk to the three townsfolk; choices set flags (persisted).
5. Wait for dusk — fireflies rise over the valley; press `G`-equivalent
   weather is cycled by director only — rain arrives on its own schedule in
   this mode via M5 keyframes; `F` cycles quality (Low drops
   particles/shadows for weaker GPUs).
6. Relaunch — discovered landmarks, flags and clock persist.

## Known issues

- The map is a stylized 160×160 compression of the municipality (~57 km² in
  reality); distances and building shapes are impressionistic.
- Rain has no wet-impact sound and puddle masking is uniform.
- The festival kite is static; a bobbing animation is a small follow-up.
- Racing pivot (PR #8) is dormant under this mode.
