# Mini Sky — Character & Outfit Art Source

Six original art sheets (chibi style, thick outlines, cel shading). These are the source of truth for all player character and outfit art in the build phase.

## Inventory

| File | Contents |
|---|---|
| sheet_01_parts_base.jpg | Modular parts sheet: 3 base bodies (slim / medium / muscular), ~8 eye pairs, brow rows, 5 mouths, 5 facial hair, 5 hairstyles, 5 facewear (shades, goggles, gas mask, balaclava, eyepatch) |
| sheet_02_characters_a.jpg | 8 armed full characters with jetpacks: construction, mad scientist, superhero, firefighter, camo soldier, snow trooper, black-ops, Santa |
| sheet_03_gear.jpg | Gear sheet (21 pieces): 6 helmets, 5 masks (skull, visor, balaclava, headband, goggles), 5 suits (hazmat, superman, ninja, mech, pirate captain), 5 jetpacks (barrel, twin-rocket, wing-pack, gold, flame) |
| sheet_04_soldiers_b.jpg | 8 soldier characters: green beret, desert bandana, arctic sniper, night-ops, ghillie (standing + prone in one cell), red beret shotgun, UN medic, juggernaut minigun |
| sheet_05_characters_c.jpg | 8 full characters: cyber armor, hazmat, ninja red headband, rocket pilot, punk mohawk, gold knight, pirate, skeleton soldier |
| sheet_06_unarmed_d.jpg | 8 unarmed full characters: general, cowboy, forest ranger, camo sheriff, police, tuxedo agent, astronaut, lumberjack |

## Totals

- 32 full characters (4 sheets x 8)
- 1 modular parts sheet
- 1 gear sheet (21 pieces)

## Slicing spec (build phase)

Full characters are sliced into separate 256x256 transparent layer PNGs (Gemini slicing spec):

- Canvas anchor: (128, 128)
- Feet: y = 230
- Head center: y = 85
- Gun grip: (128, 140)
- Layer order 0-10: 0_jetpack ... 10_headgear

## Catalog note

When the build phase starts, parts, full characters, and gear are counted and organized into the full art catalog in the repo docs.
