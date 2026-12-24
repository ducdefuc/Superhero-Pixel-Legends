# The blood stash (2026-12-24)

Roblox moderation flagged "Blood (Light): stylized blood on the combat setting" while the maturity
questionnaire said Blood was not present. The owner asked to take everything out that could read as
blood, keep it here, and appeal. Nothing in this folder is in the game: Rojo doesn't sync it.

| What | Was | Now |
| --- | --- | --- |
| The Bleed status (still `"Bleed"` in the code and the saves) | "Bleed", red, blood drops icon | "Wither", ochre 178, 120, 40, wilted flower icon |
| 87 pictures: slashes, sprays, splashes, blades with red on them | red | black with bright cores and a slate edge |
| Invisible Warrior's original look: the red marks on his grey skin (poses, card, icon) | red | dark slate |
| The loose flecks and wisps around Cold Soldier, Cowseye, Deathpool, Insect Man, Jugg Titan, Laser Eye and Mad Robot (ascended), Red Witch and Mister Wicked | red | black; their suits stay red |
| 12 more streaks, bursts and rings: Arish, Jugg Titan (both forms), Mad Robot (both forms), Insect Man's ascended uppercut | red | black |
| Mister Wicked's red wisps on the Origin Boss banner and hub portrait | red | black |
| Mister Wicked's cathedral (tanks of red liquid, red shine on the floor) | red | moonlit blue-gray |
| The hit flash on every fighter (`FighterView`) | red | dark |
| Screen washes and tints of 10 scenes | blood red | black, slate or white |
| Names and texts | Bloodletter, Butcher of Gods, Acid Blood, COLD-BLOODED, "bleeds" | Withering Edge, Bane of Gods, Acid Hide, COLD SCALES, "Withers" |

The four rows from Invisible Warrior to the Origin Boss banner (46 pictures) came in a second pass on 2026-12-24, after the
owner spotted Invisible Warrior.

Kept red on purpose: fire, lasers, targets, sonar rings, suits, health bars and the menus.

- `originals/`: the pictures as they were. `replacements/`: the ones in the game now.
- `ids.json`: both asset ids of every picture.
- `text.patch`: every code and text change (not the asset ids).

## Rebuilding art while this is on

`tools/sprites/build.py` cuts from the source sheets, which are still red. If it re-cuts one of these
fighters or the cathedral, run `swap.py make` and upload the picture in `replacements/` instead.
The same goes for `tools/ui/make_origin_boss_art.py` and `make_origin_boss_hub.py`: they draw Mister
Wicked from his red sheet, so take `banner_origin_boss.png` and `origin_hub_boss_tl.png` from
`replacements/`. To add a picture, put its fighter in `swap.py`'s lists, run `make`, upload what's
new and run `apply` with only those ids.

## Putting it back

From the repo root:

1. `python stash/blood/swap.py restore` puts the old asset ids, the old icon and the two menu pictures back.
2. `git apply -R stash/blood/text.patch` puts the texts, colors and the icon's drawing back.

If a file has changed too much since, `git apply -R --reject stash/blood/text.patch` does what it can
and leaves the rest in `.rej` files. Answer the maturity questionnaire with light unrealistic blood
before publishing it like that.
