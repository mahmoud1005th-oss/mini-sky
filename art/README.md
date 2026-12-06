# Mini Sky — Character & Outfit Art Source

Twelve original art sheets (chibi style, thick outlines, cel shading). These are the source of truth for all player character and outfit art in the build phase.

## Inventory

| File | Contents |
|---|---|
| sheet_01_parts_base.jpg | Modular parts sheet: 3 base bodies (slim / medium / muscular), ~8 eye pairs, brow rows, 5 mouths, 5 facial hair, 5 hairstyles, 5 facewear (shades, goggles, gas mask, balaclava, eyepatch) |
| sheet_02_characters_a.jpg | 8 armed full characters with jetpacks: construction, mad scientist, superhero, firefighter, camo soldier, snow trooper, black-ops, Santa |
| sheet_03_gear.jpg | Gear sheet (21 pieces): 6 helmets, 5 masks (skull, visor, balaclava, headband, goggles), 5 suits (hazmat, superman, ninja, mech, pirate captain), 5 jetpacks (barrel, twin-rocket, wing-pack, gold, flame) |
| sheet_04_soldiers_b.jpg | 8 soldier characters: green beret, desert bandana, arctic sniper, night-ops, ghillie (standing + prone in one cell), red beret shotgun, UN medic, juggernaut minigun |
| sheet_05_characters_c.jpg | 8 full characters: cyber armor, hazmat, ninja red headband, rocket pilot, punk mohawk, gold knight, pirate, skeleton soldier |
| sheet_06_unarmed_d.jpg | 8 unarmed full characters: general, cowboy, forest ranger, camo sheriff, police, tuxedo agent, astronaut, lumberjack |
| sheet_07_fantasy_costumes.jpg | Fantasy/costume pieces: skull masks, pirate hats, crowns, capes (red, Superman, star), skeleton suits, king robes, sailor coat + striped shirt + eyepatch, 3 gas masks, horn, bandana, elf hat/outfit, Santa hat/suit, snowman, alien suits, teddy bear suits, shark mask, eye mask |
| sheet_08_civilian_clothes.jpg | Civilian clothing: t-shirts (striped, skull-print, plain), hoodies (many colors), leather/denim/camo jackets, jeans/cargo/joggers/shorts, cowboy caps, baseball caps, beanies, sneakers/boots/shoes |
| sheet_09_military_set.jpg | Military set: full camo uniforms (green/desert/urban/SWAT), t-shirts, camo jackets, tactical vests (many), cargo pants, combat boots, helmets, boonie hats, berets, knee pads, belts/holsters, gloves |
| sheet_10_mech_scifi.jpg | Mech/sci-fi set: heavy mech armor suits (blue/green/orange/olive/tan/black), astronaut suits (white/blue/red), chest armor pieces, sci-fi helmets with visors, space helmets, jetpacks/rocket packs (several) |
| sheet_11_police_stealth.jpg | Military/police/stealth pieces: berets, caps, helmets, gas masks, full uniforms (desert vest, green army, police blue, camo), ninja/hooded/stealth suits, trench coat, bandanas, vests, boots, gloves. NOTE: bottom-right corner holds the user's SHOP UI concept bar: tabs "PRO OUTFITS / STEALTH APPAREL / ACCESSORIES / LOADOUT", COINS: 500, GEMS: 20, EQUIP buttons — this is his loadout/screen UI idea, not character art. RULE (2026-12-06, his voice note): all outfits are completely free, nothing locked, any outfit swappable from the start — keep the tabs + EQUIP screen but WITHOUT coins/gems or any purchase gating; pure open selection. See docs/design-notes.md |
| sheet_12_hair_beards.jpg | Parts sheet: ~90 hairstyles (spiky, braids, dreads, bald, buns, ponytails, many colors), ~50 beards/mustaches, ~60 sideburns |

## Totals

- 32 full characters (sheets 02, 04, 05, 06: 4 sheets x 8)
- 2 modular parts sheets (sheets 01, 12)
- 6 gear/outfit/clothing sheets (03, 07, 08, 09, 10, 11)
- 1 shop/loadout screen UI concept (embedded in sheet 11, bottom-right)

## Reference material (ideas only, never copied)

art/references/maps/ holds ORIGINAL-GAME MAP REFERENCES (Mini Militia nostalgia screenshots + video) for feel/structure inspiration only. Our maps stay original art (Catacombs v6 approved); these inform future map designs, never copied layouts.

- ref_snow_map.jpg — snow map, "MINI MILITIA" caption
- ref_outpost_map.jpg — classic Outpost map, "WHERE WE ALL STARTED" caption
- ref_jungle_map_a.jpg, ref_jungle_map_b.jpg — jungle map, 2 shots
- ref_nostalgia_edit_hud.mp4 — 20s CapCut nostalgia edit; ends with real gameplay showing the dual-stick HUD (left move stick, right aim stick, fire button, health bar, weapon icon top-right) — HUD/control-layout reference

### UI flow references — AUTHORITATIVE Phase 1 UI spec

art/references/ui/ holds Mahmoud's 10 original-game UI screenshots (sent 2026-12-06, "the design you will work on"). These are the AUTHORITATIVE UI FLOW SPEC for Phase 1 menus/lobby: mirror the STRUCTURE and FLOW in our approved art style; never copy the assets, text art, or backgrounds themselves.

- ref_01_splash.jpg — splash screen (mod title art)
- ref_02_main_menu.jpg — main menu: UPGRADE / QUICK PLAY / MULTIPLAYER / SOLO PLAY / SETTINGS center stack; LOGIN / NEWS / HELP side buttons; profile top-right
- ref_03_game_mode_menu.jpg — game-mode menu: SURVIVAL CO-OP / DEATHMATCH / CUSTOM / FRIENDS / SCORES + BACK
- ref_04_multiplayer_submenu.jpg — multiplayer submenu: ONLINE / LAN WIFI + BACK
- ref_05_local_game.jpg — local game browser: "FOUND 0 GAMES (SEARCHING...)" with JOIN center, BACK left, HOST right
- ref_06_host_lobby_outpost.jpg — host lobby, map picker on Outpost: PLAYERS 12 +/-, TIME 06:30 +/-, DM mode button, DONE; "WAITING FOR PLAYERS TO JOIN..." bottom; host profile top-left
- ref_07_host_lobby_icebox.jpg — host lobby, map picker on Icebox (players 12)
- ref_08_host_lobby_so_long.jpg — host lobby, map picker on So Long (players 12)
- ref_09_host_lobby_bottle_neck_a.jpg — host lobby, map picker on Bottle Neck (players 11)
- ref_10_host_lobby_bottle_neck_b.jpg — host lobby, map picker on Bottle Neck (players 6)
- ref_11_hud.jpg — in-game HUD (authoritative HUD spec): dual virtual sticks (move left, aim/fire right), health + jetpack bars top-left, weapon panel with ammo top-right, grenade button, melee button, reload/weapon-swap, menu button top-right, red laser-sight line

Lobby map picker shows 4 maps: Outpost, Icebox, So Long, Bottle Neck.

## Slicing spec (build phase)

Full characters are sliced into separate 256x256 transparent layer PNGs (Gemini slicing spec):

- Canvas anchor: (128, 128)
- Feet: y = 230
- Head center: y = 85
- Gun grip: (128, 140)
- Layer order 0-10: 0_jetpack ... 10_headgear

## Catalog note

When the build phase starts, parts, full characters, and gear are counted and organized into the full art catalog in the repo docs.
