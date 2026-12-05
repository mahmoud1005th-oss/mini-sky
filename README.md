# Mini Sky (ميني سكاي)

Original 2D jetpack arena shooter prototype by Mahmoud Mohamed. All art is drawn
procedurally in code; no assets, names, code or media from any other game.

## Phase 1 (this build)
- Character movement (run left/right)
- Jetpack flight: fuel lasts ~5 seconds of thrust, tank refills by itself
- 360-degree aiming with a dashed aim line
- Pistol: fires a 2-shot burst per tap, infinite ammo
- Test map: platforms, walls, and out-of-bounds kill zones below the map
- One training dummy bot to shoot: hit flash, damage numbers, explosion, respawn
- Death + respawn countdown when falling out of bounds
- HUD: health bar, blue fuel bar, timer, kill counter, weapon + infinite ammo
- Targets smooth play on 30 fps phones

## Build
GitHub Actions (`.github/workflows/build.yml`) builds the debug APK in the cloud
and publishes it as a release asset `MiniSky.apk` (tag `build-N`) and as the
workflow artifact `mini-sky-apk`.

## Roadmap (from the spec)
- Phase 2: full weapon set (gas grenade, touch grenade, per-map special weapons),
  health/respawn rules
- Phase 3: LAN multiplayer (Wi-Fi hotspot rooms)
- Phase 4: UI, customization, sounds
