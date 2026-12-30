# Story Act 3: AGE OF EVOLUTION

The owner sent the cast, the art and the new heroes' rarities and origins on 2026-12-29, and said to build it all.
Its rules are act 2's (`PLAN.md`, "Story mode: Act 2"), except for the gear's rarities. This doc holds the decisions, the
batches and their status.

## Decided (owner, 2026-12-29)

1. **Power:** 750K to 950K on Normal, 950K to 1.2M on Hard, 1.2M to 1.45M on Nightmare (`StoryConfig.ACT_POWER`).
2. **Gear goes up a rarity:** each chapter drops 3 Epics, 2 Legendaries, 2 Mythics and 1 Secret, where acts 1 and 2 drop
   3 Rares, 2 Epics, 2 Legendaries and 1 Mythic.
3. **The cast** is the table below. It replaces the first stage table's Giganto and Tricephalous: Gaginto is in Mole Guy's
   sheet, and Tricephalous is out completely.
4. **Five bosses are heroes the game has already:** Senti Robot, Jugg Titan, Professor Magnet (his old drawing), Crisis and
   Conqueror. The other 16 elites and bosses are new, and become playable heroes too, with ascended forms.
5. **Seven team-ups** for them (`TEAM_UPS.md`, "Planned").

## The cast

| Chapter | Fighter | Tank | Support | Elite 1 | Elite 2 | Boss |
|---|---|---|---|---|---|---|
| 1 | Brotherhood Mutant | Mutant Brute | Psychic Mutant | | | Morphique |
| 2 | Hunter Robot | Heavy Hunter Robot | Surveillance Drone | | | Senti Robot |
| 3 | Enhanced Mercenary | Enhanced Brute | Genetic Technician | | | Jugg Titan |
| 4 | Magnetic Mutant | Metal Guardian | Psychic Channeler | Bladetooth | | Professor Magnet |
| 5 | Gamma Mutant | Gamma Brute | Gamma Scientist | Absorbing Guy | | Abom |
| 6 | Gamma Soldier | Gamma Heavy | Radiation Technician | B-Bomb | | Red Angry Hero |
| 7 | Skroll Infiltrator | Enhanced Skroll | Skroll Scientist | Wonder Skroll Lieutenant | Bokpai | Wonder Skroll |
| 8 | Ancient Mutant Warrior | Celestial Enhanced Guardian | Genetic Priest | Arkangel | Exudos | Crisis |
| 9 | Moloid Warrior | Moloid Brute | Moloid Shaman | Tyran | Aberrant Cro | Mole Guy & Gaginto |
| 10 | Chronal Soldier | Chronal Guardian | Chronal Technician | Rama Tit | Red Centuri | Conqueror |

Chapter 7's goons are spelled Skroll, like the heroes and the team-up (owner, 2026-12-29: "skroll empire").

## The new heroes

| Hero | Rarity | Origin | Hero | Rarity | Origin |
|---|---|---|---|---|---|
| Morphique | Epic | Mutant | Wonder Skroll Lieutenant | Legendary | Cosmic |
| Bokpai | Epic | Cosmic | Aberrant Cro | Legendary | Science |
| Arkangel | Epic | Mutant | Tyran | Legendary | Tech |
| Absorbing Guy | Epic | Mystic | Red Centuri | Legendary | Tech |
| Rama Tit | Epic | Tech | Wonder Skroll | Mythic | Cosmic |
| Bladetooth | Legendary | Mutant | Abom | Mythic | Science |
| B-Bomb | Legendary | Science | Red Angry Hero | Mythic | Science |
| Exudos | Mythic | Mutant | Mole Guy & Gaginto | Mythic | Skill |

## The gear

- An item sheet has seven pictures. In sheet order: a weapon, an armor and an accessory are the Epics, the next weapon and armor
  the Legendaries, the sixth a Mythic and the seventh the Secret.
- **The eighth piece is a Mythic armor.** The ten pictures were made on 2026-12-29 with the owner's image credits
  (`src/assets/Story_Mode/Act_3/Mythic_armor/`, two sheets).
- Names, stats, passives and abilities are Claude's proposals. They're in `GEAR_PLAN.md`, "Story Act 3" and "Every piece", with
  the drop chances. Only bosses drop the Secret: 0.03% on Normal, 0.06% on Hard, 0.1% on Nightmare.
- **Material pay** (owner, 2026-12-29): the same as in acts 1 and 2, 1x, 2x and 3x by difficulty (`PLAN.md`, "Pay in a straight line").
- **Materials** (Claude's proposals; `GearMaterials`), chapter 1 first: Morphic Gene, Hunter Alloy, Enhancer Vial, Magnetite
  Shard, Fallout Glass, Detonator Core, Skroll Scale, Celestial Tablet, Deep Emerald, Chronal Sand.

## Batches

| Batch | What | Status |
|---|---|---|
| S3-1 | The act to play: the 30 goons, 11 elites and 10 bosses cut and defined, 10 maps, 10 chapters with 48 stages, act select | done 2026-12-29 (`tools/battle/verify_act3.luau`: 598 checks; `story_act.luau`: every stage won at its recommended power; all maps and elite and boss specials watched in Studio) |
| S3-2 | The gear: 80 pieces with their passives and abilities, materials, crafting, drops from Epic to Secret | done 2026-12-29 (`tools/gear/verify_act3.luau`: 110 checks; `tools/gear/act3_fights.luau`: 48 stages with every piece worn) |
| S3-3 | The scenes of the 30 Mythic and Secret abilities | built 2026-12-29 (`GEAR_PLAN.md`, Act 3; each played against four enemies and against one on a stage in Studio's Edit mode). Seen in real fights 2026-12-29: the last stage of all ten chapters in a playtest, each with that chapter's own pieces worn; all 30 abilities played, no errors |
| S3-4 | Heroes: Morphique, Bokpai, Arkangel, Absorbing Guy, Rama Tit, with their ascended forms | done 2026-12-29 (`ACT3_HEROES.md`; `tools/kits/verify_act3_heroes.luau`: 35 checks; every mode; all scenes watched in Studio) |
| S3-5 | Heroes: Bladetooth, B-Bomb, Wonder Skroll Lieutenant, Aberrant Cro, Tyran, Red Centuri, with their ascended forms | built 2026-12-29 (`ACT3_HEROES.md`; `tools/kits/verify_act3_heroes_s5.luau`: 44 checks; every mode; all ultimates watched in the TEST LAB; the resized scenes, passives and ascension scenes looked at on a stage in Studio's Edit mode). Seen 2026-12-29 in the ten chapters' last stages and in three arena fights, on both sides: no errors |
| S3-6 | Heroes: Wonder Skroll, Abom, Red Angry Hero, Exudos, Mole Guy & Gaginto, with their ascended forms | built 2026-12-29 (`ACT3_HEROES.md`; `tools/kits/verify_act3_heroes_s5.luau`: 44 checks; every mode; all ultimates watched in the TEST LAB; the resized scenes, passives and ascension scenes looked at on a stage in Studio's Edit mode). Seen 2026-12-29 in the ten chapters' last stages and in three arena fights, on both sides: no errors |
| S3-7 | The seven team-ups | done 2026-12-29 (`TEAM_UPS.md`; `tools/team_ups/verify.luau`: all 52 pass; the posters looked at in Studio) |
