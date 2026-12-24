# The blood stash (2026-12-24)

**The game is back on the red version since 2026-12-24 (owner).** The owner answered the content questionnaire with
light, unrealistic blood, and the game is still rated Minimal, so it stays open to all ages. The rest of this file
is about the black version, kept in case it's needed again. Blood in the game has to stay light and unrealistic:
anything heavier or more realistic needs new questionnaire answers before it's published.

Roblox moderation flagged "Blood (Light): stylized blood on the combat setting" while the maturity
questionnaire said Blood was not present. The owner asked to take everything out that could read as
blood, keep it here, and appeal. Rojo doesn't sync this folder. In the table, "Now" is the black version.

| What | Was | Now |
| --- | --- | --- |
| The Bleed status (still `"Bleed"` in the code and the saves) | "Bleed", red, blood drops icon | "Wither", ochre 178, 120, 40, wilted flower icon |
| 87 pictures: slashes, sprays, splashes, blades with red on them | red | black with bright cores and a slate edge |
| Invisible Warrior's original look: the red marks on his grey skin (poses, card, icon) | red | dark slate |
| The loose flecks and wisps around Cold Soldier, Cowseye, Deathpool, Insect Man, Jugg Titan, Laser Eye and Mad Robot (ascended), Red Witch and Mister Wicked | red | black; their suits stay red |
| 12 more streaks, bursts and rings: Arish, Jugg Titan (both forms), Mad Robot (both forms), Insect Man's ascended uppercut | red | black |
| Mister Wicked's red wisps on the Origin Boss banner and hub portrait | red | black |
| Mister Wicked's cathedral (tanks of red liquid, red shine on the floor) | red | moonlit blue-gray |
| Story act 2: 6 splashes and strikes of Pym Soldier, Enlarged Trooper, Armored Soldier and Heavy Assault Armor | red | black |
| The hit flash on every fighter (`FighterView`) | red | dark |
| Screen washes and tints of 10 scenes | blood red | black, slate or white |
| Names and texts | Bloodletter, Butcher of Gods, Acid Blood, COLD-BLOODED, "bleeds" | Withering Edge, Bane of Gods, Acid Hide, COLD SCALES, "Withers" |

The four rows from Invisible Warrior to the Origin Boss banner (46 pictures) came in a second pass on 2026-12-24, after the
owner spotted Invisible Warrior. Act 2's 6 came the same day, with the act (owner: "The red slash and splash you can
make black for now like the other things [...] and stash the red").

Kept red on purpose: fire, lasers, targets, sonar rings, suits, health bars and the menus.

- `originals/`: the pictures as they were. `replacements/`: the ones in the game now.
- `ids.json`: both asset ids of every picture.
- `text.patch`: every code and text change (not the asset ids).

## Rebuilding art while the black version is on

`tools/sprites/build.py` cuts from the source sheets, which are still red. If it re-cuts one of these
fighters or the cathedral, run `swap.py make` and upload the picture in `replacements/` instead.
The same goes for `tools/ui/make_origin_boss_art.py` and `make_origin_boss_hub.py`: they draw Mister
Wicked from his red sheet, so take `banner_origin_boss.png` and `origin_hub_boss_tl.png` from
`replacements/`. To add a picture, put its fighter in `swap.py`'s lists, run `make`, upload what's
new and run `apply` with only those ids.

`build.py cut <names>` cuts only the fighters and maps it's given and leaves every other file alone, so use that
for new art: a full `cut` draws all of these red again.

## Putting it back (done on 2026-12-24)

From the repo root:

1. `python stash/blood/swap.py restore` puts the old asset ids, the old icon and the two menu pictures back.
2. `git apply -R stash/blood/text.patch` puts the texts, colors and the icon's drawing back.
3. Act 2's 6 red pictures were uploaded on 2026-12-24, so `ids.json` has both ids of all 141 pictures.

If a file has changed too much since, `git apply -R --reject stash/blood/text.patch` does what it can
and leaves the rest in `.rej` files. Answer the maturity questionnaire with light unrealistic blood
before publishing it like that.

## Going black again

No command does this yet. In `src` and `tools/sprites/asset-ids.json`, change each picture's `original` id in
`ids.json` to its `replacement`, copy the two menu pictures and the wilted flower from `replacements/`, and run
`git apply stash/blood/text.patch`. That patch no longer fits `BondConfig.luau` (the bond titles are gone, so skip
it) or the palette part of `tools/ui/make_icons.py` (by hand).
