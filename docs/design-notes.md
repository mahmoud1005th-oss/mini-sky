# Mini Sky — Design Notes

Design decisions recorded from Mahmoud's own instructions. Newest on top.

## 2026-12-06 — External feel reference: GitHub JS "Mini Militia" demo (study only, copy nothing)

Mahmoud shared https://github.com/ashimregme/mini-militia as reference. It is a
small (~1.6k lines) plain JS+CSS+canvas single-player survival web demo (2017
code, last commit 2022), GPL v3 licensed. Study material only: we copy NO code,
NO assets, NO names. Its numbers are a hobbyist's rough approximation of the
original's feel (frame-based, ~60fps), NOT the original game's actual values:

- Move speed: 5 px/frame (~300 px/s), same on ground and in air.
- Jetpack: ascend 5 px/frame; fuel 600 max, drain 3/frame flying (~3.3s flight),
  regen 0.5/frame (~20s full refill); cuts out at 0, re-enables above 50.
- Gravity: +0.1 px/frame^2 fall acceleration (~360 px/s^2), uncapped.
- Health 600 max, regen 0.2/frame; enemy hit = 50 dmg (12 hits to kill); 3 lives.
- Bullets: 20 px/frame (~1200 px/s), one per click, no fire-rate limit.
- Enemy bots: speed 2 (rand 0.25-2.25), spawn every 3s up to 6, die in one hit.
- Off-screen enemy direction triangles beyond 600px (matches our indicator rule).

Copied from the original game (we must NEVER touch): the "Mini Militia" name,
the original's audio (mini-militia1.aac, splash.aac, gun_shot.mp3), and the
character/gun sprites traced or ripped from DA2 art.

## 2026-12-06 — CORRECTION: the "maze" IS our own Catacombs v6 map (image + pixel verification)

He re-sent the maze image in clean full resolution and said it is our own work
("you drew it yourself"). Verified pixel-wise: his clean image is our approved
Catacombs v6 map render (ms_catacombs_v6_map-1d9576fe.png) — identical 1672x941
dimensions, RMS diff ~4.5 per channel = JPEG recompression of the SAME image.
We delivered that exact file to him at 2:22 PM today. He was right.

Decision: the maze he wants the saw in = Catacombs v6, our approved map. NO new
maze map needed. The saw's home is Catacombs, exactly like the original game.

This CORRECTS the earlier same-day entries that treated his image as an external
game's map and launched an original maze redesign. Maze concept v1 and full-art
renders v2b/v3 are kept as unused variants only, not the direction.

Standing lesson (second time today): when he forwards art back claiming it is
ours, verify against OUR delivered files before assuming it is external.

## 2026-12-06 — PvP reframe: NO hero, NO enemy — style presets + player customization (text)

Design correction from Mahmoud: the game is PvP with friends, free-for-all.
Every player sees every other player as an enemy. There is NO designated hero
and NO designated enemy character.

Every player can change their own soldier's outfit/appearance themselves
(customization). The layered 256x256 parts system fits this: the parts are the
customization units.

The camo parts sheet and the balaclava parts sheet are NOT "hero" and "enemy".
They are the first two STYLE PRESETS every player can pick from and customize.

Naming rule: docs and UI must never say hero/enemy. Say style preset, outfit
preset, player customization.

## 2026-12-06 - HUD v4 APPROVED + EMP and infinite-ammo locked

1. HUD mockup v4 APPROVED by Mahmoud ("everything here is good"): night war-mood HUD, health/jetpack bars, weapon-swap, rifle ammo panel + grenade + menu, joystick, aim circles, fist; laser/aim lines stop at first solid geometry.
2. EMP duration: 8 seconds. LOCKED.
3. Infinite-ammo type: LITERALLY infinite - no reload ever. The player fires continuously, bullets never run out, no magazine refill at all. LOCKED. (This is one of the two infinite-ammo types; applies to the weapons he picked.)
4. New priority from him: improve character graphics - more detail and polish on the layered 256x256 parts, previews for his approval before any build.


## 2026-12-06 - Saw map correction + new maze map (mataha)

Correction: the saw is NOT a Catacombs-only weapon. It belongs to a new maze map (Arabic: mataha). His reference (a top-down maze layout screenshot from another game's video) is layout inspiration only - our maze map will be original art in the same spirit: desert/Egypt tones, walled maze corridors, a central room. Nothing copied. Map design to be drafted for his approval before any build.

Pending his answers (hold dependent work): EMP duration choice (8 vs 15 sec), the two infinite-ammo weapon types, and his verdict on HUD mockup v4.


## 2026-12-06 - Splash screen LOCKED (approved by Mahmoud)

Final splash asset approved and locked. Composition: his own golden-soldier splash art (golden armored soldier, dual pistols with muzzle beams, flame jetpack, skull+beret+crossed-rifles emblem with two golden stars, blue jungle) + arched golden bottom title "Mini Malita Power Blower Mod v5" (ends raised, dark red outline, composited by us to his spec) + his own hand-placed red "3" under the skull on the emblem ribbon tip. The final asset is his hand-edited 1376x768 JPEG. No further splash iterations. Note: the flame jetpack on this splash is his own approved art choice; the smoke-from-boots rule still stands for in-game/boot art. The earlier splash composition + transition spec below was superseded by his own art for the static splash; the transition choreography (soldier+text disappear, emblem drops to center, skull gets an eye, machine guns fire, menus cascade) still stands as the menu-entry plan unless he changes it.


## Game rename (Dec 6, 2026)

The game is now named "Mini Malita Power Blower Mod v5". "Mini Sky" is dropped everywhere. Splash bottom golden title carries the full name "Mini Malita Power Blower Mod v5"; watermarks and avatar labels on other screens carry "Mini Malita". This supersedes "MINI SKY" in the splash composition entry below. Mahmoud chose this name explicitly after being cautioned about copying the source mod branding; his decision stands and is recorded here. Art stays original regardless.


## 2026-12-06 — Splash screen + splash-to-menu transition (voice note, DA2 Power Blower mod splash as composition reference)

Splash composition (faithful to his reference, all art original): skull-with-
beret-and-crossed-rifles emblem top center (DA-style composition, drawn by us),
a bold golden "3" directly under the skull (his reference shows a 2); tough
dual-pistol soldier with muzzle flashes center; SMOKE trail from the boots
(smoke rule stands); golden MINI SKY title at the bottom, same golden style as
his reference's bottom line. Dark night-blue jungle frame.

Animated splash: the "3" slams in with a thud and the whole screen shakes.

Transition into the main menu:
1. The soldier disappears and the text under him disappears; the skull emblem
   drops to the golden center of the screen.
2. The skull transforms into a scary combat form: it suddenly gets an eye, and
   the machine guns fire two shots.
3. Then the five menu buttons cascade in one after another.

## 2026-12-06 — UI direction: dark war mood (feedback on the 7-screen UI mockup set)

All UI screens use a DARK WAR MOOD: night battlefield backgrounds — dark smoky
deep-blue sky, ember fires, watchtower silhouettes, dark jungle foliage framing.
No bright/daylight cheerful backgrounds. Splash direction: a tough, serious
soldier (never the cute smiling chibi) dual-wielding pistols with muzzle
flashes, smoke trail from the boots (smoke rule still applies).

## 2026-12-06 — Laser/aim lines stop at solid geometry (feedback on HUD mockup)

Laser sights and aim lines stop at the first solid geometry they hit; they
never pass through or pierce terrain. Same collision logic as the character
movement rule above.

## 2026-12-06 — Jet boots emit SMOKE, not fire (text + in-game screenshot)

The jet boots do NOT emit fire or flames. They emit a SMOKE TRAIL, exactly
like the original game (his in-game screenshot). His words: "the jet boot
doesn't shoot fire, it shoots smoke, meaning a smoke trail". Applies to ALL
future art: characters, mockups, gameplay views, effects.

FLAGGED FOR REVISION (not yet revised): the approved logo and splash mockups
currently show a flame under the boot — redo them with a smoke trail the
next time we touch them.

## 2026-12-06 — Jetpack thrust from the legs (voice note, gameplay-view mockup feedback)

The jetpack is in the LEGS: the character flies from rocket thrust at his
feet. There is NO jetpack on the back. Also: characters are small relative to
the map (real-gameplay proportions), and gameplay views are framed from inside
the map as the in-game camera sees them.

## 2026-12-06nd results screen (text, watching the Mini Militia nostalgia video)

Results at the end of a round show each loser's name in RED and the winner's
name in GREEN, like the original game.

## 2026-12-06 — Four gameplay rules (voice note, original Mini Militia mechanics to match)

1. Death animation: killed by a weapon -> body breaks apart with NO explosion;
   body parts fly/scatter then disappear in about 3 seconds.
   EXCEPTION: grenade kills explode.
2. Damage model: weapons are the ONLY thing that hurts. Helmets, armor, vests
   and all outfits are purely cosmetic, zero protection. (Consistent with the
   all-outfits-free rule.)
3. Ground weapon pickups: dropped weapons stay on the ground. When a player
   passes over one, a pickup button appears (recycle-style icon with the
   weapon inside); tap it to store the weapon. EXCEPTION: if the player
   already carries that same weapon, the ground weapon disappears on
   approach — no duplicates.
4. Off-screen enemy indicators: red triangle arrows at screen edges point to
   off-screen enemies; the arrow scales bigger as the enemy gets closer; no
   arrow for enemies visible on screen in front of you.

## 2026-12-06e completely free (voice note)

All outfits are completely free. Nothing is locked. The player can change and
swap any outfit from the start.

Consequence for the loadout/shop screen concept (see art/sheet_11_police_stealth.jpg,
bottom-right): keep the loadout/equip screen idea — tabs PRO OUTFITS / STEALTH
APPAREL / ACCESSORIES / LOADOUT — but WITHOUT coins, gems, or any purchase
gating. It is a pure open selection screen, not a shop.

## 2026-12-06 — Preview-animation rules (from v2 clip review)

1. Collision in previews: walls and platforms are barriers. In every preview
   animation, characters move only through openings and corridors, never
   through solid geometry. (Each preview shows one section of a map, not the
   full board.)
2. Death animation (reaffirmed): a weapon kill disassembles the body into
   separate parts, like the assembled-parts character in the logo; parts
   fly/scatter, then disappear in about 3 seconds. No explosion (grenade
   kills excepted, as before).

---

## Classic DA2 (v4-era) study — Dec 6, 2026

Sources: mini-militia-classic.fandom.com (fan wiki, Items & Weapons / Game Modes / Maps / How to Create a Game / Classic V4 pages), appsomniacs.com. Public pages only; no decompiles, no assets, no code. Mechanics and flow notes below are inspiration for feel, not content to copy.

### App arc (app-open to app-close)
- Main menu splits into: Quick Play, Play Online (Join/Create Ranked, Play Social custom), Play Local (LAN WiFi host/join, Survival Co-Op, Survival Solo vs bots, Training with a drill-sergeant guide), plus avatar customization.
- Host configures a room: room name, optional password, map, max players (2-12), game time (3:00-15:00), mode, spend limit, map drops on/off, team options.
- LAN play: one player hosts a room on shared WiFi/hotspot, friends join, host is admin (map, player count, time limit).
- Match end: scoreboard, then back to lobby/menu.

### Controls & core feel
- Dual-stick: left stick moves, right stick aims and fires.
- Rocket boots (jetpack thrust from the boots, not a backpack) with fuel for extended vertical flight; open maps built around vertical movement.
- Zoom control on some weapons; melee attack button; dual-wield for handguns.
- Original uses clips + reloads; our locked rule overrides this: truly infinite ammo, no reload ever, HUD shows the infinity mark.

### Weapon feel reference (v0.10.5 stats: dmg / rate-of-fire s / range)
- MP5: 7 dmg, 0.06s, 700 — rapid, inaccurate, close combat.
- AK47: 10 dmg, 0.1s, 800 — damage at the expense of accuracy.
- Uzi: 7 dmg, 0.1s, 500. Tec-9: 10 dmg, 0.15s, 600 (more accurate).
- Magnum: 30 dmg, 0.6s, 650. Desert Eagle: 8 dmg, 0.25s, 500.
- M4: 14 dmg, 0.5s 3-round bursts, 1000. M14: 36 dmg, 0.55s, 1200.
- Sniper M93BA: 75 dmg, 0.8s, 1500 — one-hit headshots at long range.
- SPAS-12 shotgun: 25 dmg x spread, 0.75s, 325 — close-range KO.
- Melee: 15-40 dmg by gun; machete 100 (one-hit kill).
- Classic V4 rule: damage stays 100% for the full weapon range, no distance dropoff.

### Thrown / special
- Spawn default: 2 frag grenades. Frag kills within a range.
- EMP grenade: area effect that disables rocket boots briefly (our locked EMP is stronger: 8s disable of movement + jetpack + fire, per Mahmoud).
- Gas grenade: lethal area effect. Proxy mine: sticks to terrain, arms, detonates on proximity.
- Saw Gun: only found in the Catacombs and Cliffhanger maps; charge-up, fires a bouncing saw blade that pierces players and explodes after a while. (Matches the locked rule: the saw's home is the Catacombs.)
- EMP gun: slow projectile, disables rocket boots on contact, disarms mines.

### Modes & maps
- Modes: deathmatch/TDM, Capture the Flag, VIP (protect/kill the designated player), Place the Bomb; Classic V4 as a settings overlay. Co-op survival and solo survival vs bots for offline.
- 20 maps (Outpost, High Tower, Subdivision, Catacombs, Cliffhanger, ...), all support the main modes.
- Powerups on maps: health pack, power boost, riot shield.

### Takeaways for Mini Malita
- Keep the loop tight: menu -> room -> match -> scoreboard -> rematch. No accounts, no currencies for this week's build.
- Dual-stick + jetpack fuel + melee + grenades are the feel core; weapon identity comes from dmg/ROF/range tradeoffs, not from art.
- A charge-up bouncing saw as a Catacombs-only pickup is faithful to the original's structure and to the locked saw rule; candidate for the feel pass.

---

## Menu flow target (from Mahmoud's reference screenshots, Dec 7, 2026)

Source: 5 screenshots of the ORIGINAL game he sent as layout/flow inspiration. We rebuild every screen in OUR golden/dark art, our fonts, our buttons. Nothing is traced or copied; this records structure and flow only. Every new screen gets a mockup render shown to him before implementation.

### The arc
1. SELECT MODE: title top-center; vertical stack of big mode buttons (his list: SURVIVAL CO-OP / DEATHMATCH / CUSTOM / FRIENDS / SCORES); player card top-right (avatar + saved name); BACK bottom-left.
2. Play-type: two big icon buttons, ONLINE / LAN WIFI. We are offline-only, so ours adapts to SOLO / LAN WIFI.
3. LOCAL GAME browser: center panel "FOUND N GAMES: [SEARCHING...]" with < > arrows to cycle discovered rooms; JOIN below it; QR SCAN bottom-center; HOST bottom-right; BACK bottom-left.
4. HOST MATCH LOBBY: title top; left panel = player list (rank icon + avatar + name + READY in green); right column = map picker with preview thumbnail and < > arrows, PLAYERS count stepper, TIME stepper (MM:SS), mode button (DM), DONE; footer "WAITING FOR PLAYERS TO JOIN...".
5. Match -> scoreboard -> back to lobby.

### Soldier pose reference (image 5)
Four poses to drive our layered-parts animation: idle (rifle held low-ready), run (rifle in one hand), jetpack-fly (body angled up, rifle aimed), dual-wield (two pistols, both firing). Poses only; character art stays ours (256x256 layered parts).
