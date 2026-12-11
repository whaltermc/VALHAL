# Milestone 4 — In-game phone UI

Status: complete, awaiting on-device testing. Stacked on PRs #2, #3, #4.

## What's in

- **Phone shell** (`src/phone/phone_ui.gd`): slide-up phone panel with dimmed
  backdrop, status bar (fixed "Sat 6:12 PM" until the day/time system), app
  grid home screen (Chats / Feed / Photos), and back navigation. Open with
  `P` on desktop or the on-screen Phone button (touch); closes with the
  backdrop tap or `P`. Player input is disabled while the phone is open.
- **Chats app** (`src/phone/phone_chat_app.gd`, `data/phone/chats.json`):
  thread list, message bubbles, and **typed replies** — picking a suggested
  reply simulates typing it into the input bar (character by character), sends
  it, and the contact answers after delays with a "..." pacing. Replies can
  set story flags (e.g. `kiko_lights_told`, `nanay_letter_told`). Two original
  threads: **Kiko** (station lights) and **Nanay** (the letter at home).
- **Feed app** (`src/phone/phone_feed_app.gd`, `data/phone/feed.json`):
  "CityPulse" social feed with original posts — Kiko's blurry station video,
  an Ilaya City Bulletin advisory closing the station's southbound platform,
  classmate and local-business posts.
- **Photos app** (`src/phone/phone_photos_app.gd`): placeholder gallery
  (gradient tiles with captions) until photo capture exists.

## Files added/changed

```
data/phone/chats.json
data/phone/feed.json
src/phone/phone_ui.gd
src/phone/phone_chat_app.gd
src/phone/phone_feed_app.gd
src/phone/phone_photos_app.gd
src/ui/touch_controls.gd          (Phone button)
src/core/main.gd                  (phone instance, toggle_phone action)
docs/milestones/milestone_4.md
```

## How to test

Desktop: F5, press `P` — phone slides up. Open **Chats > Kiko**: read the
messages, tap a suggested reply, watch it type out and send, then his reply
lands after a beat. Check **Feed** (scroll the posts) and **Photos**. Press
`P` or tap the backdrop to close; walk away and confirm input returns.

Android: same via the on-screen **Phone** button (right side). Check the
panel is readable at handheld size and bubbles wrap correctly.

## Known issues / deferred

- The clock is static; real day/time progression arrives in Milestone 5/6 and
  the status bar + timestamps will follow it.
- Chat replies are suggested (no free-form keyboard input yet) — free typing
  can come later if desired; the typed-reply simulation matches the spec.
- Feed posts are static; story events will push posts at runtime later.
- Photos are gradient placeholders; real photos arrive with a photo capture
  feature (rooftop scene planned for Chapter 1).
- Notifications/sounds not yet wired (audio arrives with the art/audio pass).
