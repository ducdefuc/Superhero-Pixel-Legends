# Hero kits: passives and ultimates, class by class

The plan for giving every hero a passive and reviewing every ultimate against the status effects and
stats, on the owner's final art. Read this first for any of that work: a passive, a kit batch, one
of the 35 new heroes, or wiring a redrawn hero's sheet.

**Every hero's kit is planned in `docs/KIT_PLAN.md`** (2026-12-12): the rules (fixed passives, the
power ladder by rarity, ascension, bosses, auras), the price list, base stats, and each hero's
passive, ultimate, ascended passive and ascended ultimate with a keep-or-rework verdict. This file
holds how they're built and tested.

## Why

- **The owner (2026-12-12):** "When we created ultimates, we didnt account for all our stuff like
  status effects and all our new stats. ... We also dont have passives, which we should have for each
  character. Not just ultimates." Their choice: **adjust, class by class** (not remake everything
  from scratch).
- What's there now:
  - 22 status effects (`Features/Battle/StatusEffects`) and 10 hero stats (attack, max HP, attack
    speed, crit chance, crit damage, energy gain, special = ultimate damage, lifesteal, damage
    reduction, dodge). The battle already uses all of them.
  - 34 of the 53 ultimates give an effect, but they were added onto moves designed before the
    effects: no kit builds on another (nothing hits a burning enemy harder, nothing triggers on a
    crit or a dodge).
  - No hero passives. They were planned ("Passives (new)" in `docs/PLAN.md`); pets have theirs.
- The art: the official characters are in `src/assets/Heroes/<class>/` (see "Heroes: the final
  roster's art, class changes and the vault" in `docs/PLAN.md`). Since 2026-12-12 all 88 are in the
  game ("Each class's batches" below): 26 redrawn heroes with their new poses, and 35 new heroes
  with stand-in ultimates waiting for their kits.

## Who decides what

- **The owner:** approves the rules and the kits (`docs/KIT_PLAN.md`), names, rarities.
- **Claude:** plans every kit (passive, ultimate, their ascended versions, the look), builds,
  uploads, tests in the TEST LAB and reports. The owner (2026-12-12): "I actually dont wanna
  delegate to codex anymore. I want you to replan EVERYTHING every ultimate and every passive."
  Codex no longer directs hero kits; don't brief it for them.
- **The owner's usage is limited:** keep batches to about 4 to 6 heroes, and do one step per
  session if needed. This file says where things stand (Status, at the end).

## Step 1: the kit rules (done: `docs/KIT_PLAN.md`, approved 2026-12-12)

The owner's answers to the kit questions (2026-12-12): passives don't get stronger with level;
stronger (rarer) heroes get stronger ultimates and passives; team auras yes, scaled by rarity and
how good the hero is; bosses can't be stunned; every Rare to Mythic hero ascends (not Secrets and
Divines). `docs/KIT_PLAN.md` turns these into the rules. The proposal below was the starting point:

1. **What each class does with the effects** (proposal, from "The standard" in
   `ULTIMATE_REWORK.md`):

   | Class | Its effects and stats |
   |---|---|
   | Tank | Taunt, Guard, Shield, Reflect, Undying, Stun; damage reduction, max HP |
   | Fighter | Bleed, crits, lifesteal, dodge; dashes to the enemies |
   | Range | Burn, Poison, Armor break, Slow, Blind; attack speed |
   | Support | Regen, Haste, Might, energy, heals, shields on the team |

2. **A power budget per rarity**, like the pets' (Rare simplest and weakest, Mythic strongest).
   Secrets and Divines too: their art is in (2026-12-12).
3. **Passive building blocks** (proposal), so a passive is mostly data in `HeroDefinitions`, not
   its own code:
   - always on: a stat (+15% crit chance), or a team aura by class or origin;
   - triggers: every Nth attack, on a crit, on a dodge, when hit, below half HP, after its
     ultimate, when an ally falls, at the start of a wave;
   - conditions: against an enemy with an effect (+30% damage to a burning enemy), against a boss;
   - what it does: a stat change, an effect on itself, the team or the target, energy, a heal.
4. **Synergies:** a few effects that other kits feed on (Burn, Bleed, Poison, Armor break, Freeze),
   so teams can be built around them. Codex proposes which, the owner approves.

## Step 2: the engine (Claude)

What to build is in `docs/KIT_PLAN.md` ("What the engine needs"). In this order, each piece tested
in Studio before the next:

1. **The boss rule and Despair** (done 2026-12-12): holds on a boss push its special back and show
   RESIST; Despair halves an enemy's special charge.
2. **The passive data** (built 2026-12-12: `Features/Heroes/Passives`): a `passive` field in
   `HeroDefinitions` (name, blocks, and the ascended blocks), each block a trigger, an optional condition and an effect with its numbers, all
   kinds from `KIT_PLAN.md`'s lists. The text the menus show comes from the numbers, as an
   ultimate's does (`HeroStats`), so text and rule can't drift apart.
3. **The passive runner** (built 2026-12-12: `Server/Battle/PassiveRunner`): its own server module
   next to `BattleSim` (which is 2,600 lines), called
   from the places things happen: an attack (`strike`), damage dealt and taken (`dealDamage`,
   `loseHp`), a fall, a crit, a dodge, a wave start (`startWave`), any ultimate (`useUltimate`),
   and a timer each step. It keeps each hero's counters (attacks, hits taken, stacks, once-a-wave
   flags) and gives effects through the shared status system.
4. **The stats:** a `kits.py stats` command that writes all 88 heroes' stats (ladder x build) into
   `HeroDefinitions`, in one change.
5. **The new ultimate parts** (debuffs ending, revives, random curses, energy back on a kill,
   second strikes, aiming at the most or least HP...), as the kits need them.
6. **The kit lab:** a headless run of `BattleSim` in a playtest's server that prices each hero's
   damage a round against the ladder.
7. Show the passive in the hero details, the INDEX and the TEST LAB bar; test every block there.
   (Built 2026-12-12: a PASSIVE/ULTIMATE switch on the ultimate card, `Heroes/AbilitySwitch`, and
   the passive's name on the TEST LAB bar. The card's text is as big as fits but never below a
   readable size; a longer text scrolls (owner: scrolling is fine).)

All 88 planned passives are already written as blocks in `Server/Battle/PassiveDrafts.luau` (base
passives only; nothing in the game reads it). A class batch moves each of its heroes' entries from
there into `HeroDefinitions` (deleting it from the drafts), checks the generated text against the
plan's, and adds the ascended blocks. The file goes once it's empty. Until then it also runs the
everything-on check: every draft given to its hero, 22 battles headless, no errors.

## Steps 3 to 6: the classes, in this order

Tanks, Fighters, Range, Supports (owner, 2026-12-12: class by class). For each class, in batches of
about 4 to 6:

1. **Take each hero's kit from `docs/KIT_PLAN.md`**: stats, passive (already drafted as blocks in
   `PassiveDrafts.luau`), ultimate and look. Look at its
   sheet's numbered parts image to pick the pieces the look names. A change to a kit goes in its
   `tools/kits/kits_*.py` file, checked with `python tools/kits/kits.py check` and written back with
   `python tools/kits/kits.py doc`.
2. **Ask the owner** only what the plan leaves open (2 to 4 options each, recommendation first).
3. **Build:**
   - A redrawn hero: point `heroes.json` at its new sheet and number its parts again (poses and
     effects). Its ultimate uses the new effect pieces; where a piece it needs is gone (Giant
     Buster's beam, Flame Hero's tornadoes, Mpaku's gorilla), the plan's new ultimate replaces it.
   - A new hero: its `HeroDefinitions` entry (stats from its class and rarity, matched to the heroes
     already in it), `heroes.json`, sprites, `HeroAudioMap`, `BondConfig` titles, its ultimate
     scene.
   - A hero whose ultimate still fits: keep its scene, change only the rule if the concept does.
   - A Secret or Divine hero: its ultimate is a battlefield-sized set piece (`KIT_PLAN.md`'s "Big
     ultimates", and its look line), even where its scene is kept: a kept scene that's small gets
     scaled up.
   - A class-changed hero (Claw Mutant to Fighter; Beasto, Mpaku, Trunk, Invisible Warrior to
     Tank): its new class's stats and an ultimate that fits it.
4. **Test** in the TEST LAB (every hero against 1, 3 and 5 dummies) and report, as
   `ULTIMATE_REWORK.md` says.

### Each class's batches

The owner's final roster (2026-12-12): 88 heroes, sorted into `src/assets/Heroes/<class>/<rarity>/`,
with the rarities and origins the owner listed. Each hero's rarity, class and origin in
`HeroDefinitions` follow it. All 88 are in the game: the 26 redrawn heroes have their new poses (their
old attack and ultimate effects kept, `effectsSheet` in `tools/sprites/heroes.json`), and the 35 new
ones have stand-in ultimates (ShieldWall, Unibeam or ArrowRain by class) and their class's average
stats until their kits are made.

**Tanks** (20: Rare 6, Epic 5, Legendary 6, Mythic 1, Secret 1, Divine 1):
- Redrawn: Invisible Warrior, Mpaku, Trunk, Giant Buster, Gauntlet Titan, Stone Giant (2026-12-12).
- Same art: Beasto, Insect Man, Shield Hero, Rock Hero, Steel Mutant, Symbiote Vigilante, Angry
  Hero.
- New:

  | Character | Id | Sheet | Rarity | Origin |
  |---|---|---|---|---|
  | Reptile | `Reptile` | `Tanks/Rare/reptile.png` | Rare | Science |
  | Rino | `RinoHero` | `Tanks/Rare/rino.png` | Rare | Science |
  | Bosspin | `BosspinHero` | `Tanks/Epic/bosspin.png` | Epic | Skill |
  | Cull Obsi | `CullObsi` | `Tanks/Epic/cull_obsi.png` | Epic | Cosmic |
  | Gravelman | `GravelmanHero` | `Tanks/Epic/gravelman.png` | Epic | Science |
  | Jugg Titan | `JuggTitan` | `Tanks/Legendary/jugg_titan.png` | Legendary | Mystic |
  | Crisis | `Crisis` | `Tanks/Secret/crisis.png` | Secret | Mutant |

**Fighters** (30: Rare 6, Epic 9, Legendary 7, Mythic 2, Secret 2, Divine 4):
- Redrawn: Akoya, Death Monger, Claw Mutant, Panther Hero, God Killer.
- Same art: Agent Hero, Dare Demon, Cold Soldier, Deathpool, Speedy Silver, Spider Hero, Star Hero,
  Ring Hero, Thunder Hero.
- New:

  | Character | Id | Sheet | Rarity | Origin |
  |---|---|---|---|---|
  | Condor | `CondorHero` | `Fighters/Rare/condor.png` | Rare | Tech |
  | Cross Skeleton | `CrossSkeletonHero` | `Fighters/Rare/cross_skeleton.png` | Rare | Skill |
  | Stinger | `StingerHero` | `Fighters/Rare/stinger.png` | Rare | Science |
  | America Maria | `AmericaMaria` | `Fighters/Epic/america_maria.png` | Epic | Mystic |
  | Corve Glavius | `CorveGlavius` | `Fighters/Epic/corve_glavius.png` | Epic | Cosmic |
  | Job Master | `JobMasterHero` | `Fighters/Epic/job_master.png` | Epic | Skill |
  | Mister Positive | `MisterPositiveHero` | `Fighters/Epic/mr_positive.png` | Epic | Science |
  | Proxima Night | `ProximaNight` | `Fighters/Epic/proxima_night.png` | Epic | Cosmic |
  | Dr Squid | `DrSquidHero` | `Fighters/Legendary/dr_squid.png` | Legendary | Tech |
  | Magika | `Magika` | `Fighters/Legendary/magika.png` | Legendary | Mystic |
  | Rowg | `Rowg` | `Fighters/Legendary/rowg.png` | Legendary | Mutant |
  | Saber | `Saber` | `Fighters/Secret/saber.png` | Secret | Skill |
  | Athena | `Athena` | `Fighters/Divine/Athena.png` | Divine | Skill |
  | Azure Marvel | `AzureMarvel` | `Fighters/Divine/azure_marvel.png` | Divine | Science |
  | Infinity Mad Robot | `InfinityMadRobot` | `Fighters/Divine/infinity_mad_robot.webp` | Divine | Tech |
  | Symbiote Father | `SymbioteFather` | `Fighters/Divine/symbiote_father.png` | Divine | Cosmic |

**Range** (27: Rare 6, Epic 3, Legendary 6, Mythic 8, Secret 2, Divine 2):
- Redrawn: Arrow Hero, Red Skeleton, Rocket Vermin, Battle Machine, Flame Hero, Green Imp, Hellene,
  Mad Robot, Storm Mutant, Professor Magnet, Red Witch, Dr Demice.
- Same art: Galaxy Lord, Winged Hero, Laser Eye, Metal Hero, Conqueror, Mind Professor.
- New:

  | Character | Id | Sheet | Rarity | Origin |
  |---|---|---|---|---|
  | Cowseye | `CowseyeHero` | `Range/Rare/cowseye.png` | Rare | Skill |
  | Zapper | `ZapperHero` | `Range/Rare/zapper.png` | Rare | Tech |
  | Gamble | `Gamble` | `Range/Epic/gamble.png` | Epic | Mutant |
  | Ebony Mao | `EbonyMao` | `Range/Legendary/ebony_mao.png` | Legendary | Mystic |
  | Electric | `ElectricHero` | `Range/Legendary/electric.png` | Legendary | Science |
  | Metal Surfer | `MetalSurfer` | `Range/Mythic/metal_surfer.png` | Mythic | Cosmic |
  | Senti Robot | `SentiRobot` | `Range/Mythic/senti_robot.png` | Mythic | Tech |
  | Skull Rider | `SkullRider` | `Range/Mythic/skull_rider.png` | Mythic | Mystic |
  | Onslay | `Onslay` | `Range/Divine/onslay.png` | Divine | Mutant |

**Supports** (11: Rare 2, Epic 3, Legendary 2, Mythic 2, Secret 2):
- Redrawn: Deceptive God, Stretchy Hero, Invisible Hero, Oracle.
- Same art: Nicholas Furios, Empathy Alien, Shukri, Sorcerer Hero.
- New:

  | Character | Id | Sheet | Rarity | Origin |
  |---|---|---|---|---|
  | Wung | `Wung` | `Support/Rare/wung.png` | Rare | Mystic |
  | Enigma | `EnigmaHero` | `Support/Epic/enigma.png` | Epic | Tech |
  | Jean Gravy | `JeanGravy` | `Support/Mythic/jean_gravy.png` | Mythic | Mutant |

## Step 7: balance and what's left

- A balance pass over all heroes, gear, pets and passives together (the TEST LAB and the stats).
- Vaulted heroes (`Features/Heroes/HeroVault.luau`: Trunk King) stay out unless the owner brings one
  back.

## Status

- 2026-12-12: plan written; nothing built. Next: step 1, the kit rules with Codex.
- 2026-12-12: step 1's Codex call done (GPT-6.2-Sol, high). Brief `build/codex-kits-rules-brief.md`,
  answer `build/codex-kits-rules.md`: class identities, budgets by rarity (passive points, ultimate
  budget in multiples of attack), passive blocks, synergies (Burn, Bleed, Armor break, Freeze) and
  four owner questions. Waiting for the owner's approval; once approved, copy the answer into
  `docs/` (as `PET_CONCEPTS.md` was) and write the approved rules into this file.
- 2026-12-12: the final roster is in the game (owner: "replace all character models and add all our
  new ones ... no filter when doing cutout. Ignore abilities for now"). 88 heroes: 27 kept their
  art, 26 got their redrawn poses (old effects kept), 35 are new with stand-in ultimates; nothing
  more to vault. Five rarities changed to the owner's list (Symbiote Vigilante Legendary, Invisible
  Hero Secret, Oracle Secret, Dr Demice Divine, Mind Professor Mythic). The kit rules still wait for
  the owner's approval; the roster tables above replace the proposal Codex was given (53 heroes).
- 2026-12-12: the owner answered the kit questions and took Codex off the kits: Claude plans them.
  `docs/KIT_PLAN.md` is the whole plan, nothing built: the rules (fixed passives; a power ladder in
  which each rarity has a stat step and an ultimate and passive budget, and ascension lifts a hero
  about one rarity; holds don't work on bosses), the price list (`tools/kits/price.py`), base stats
  by class, rarity and build, and all 88 kits (`tools/kits/kits_*.py`, all within 15% of their
  budgets). Verdicts on the 53 ultimates: Keep 7, Retune 41, Rework 2, Replace 3; 35 new. Next: the
  owner approves the plan and answers its six questions, then step 2 (the engine, in
  `KIT_PLAN.md`'s "What the engine needs") and the kit lab.
- 2026-12-12: the owner settled the plan's six questions: ascension x1.10 (an ascended Mythic about
  as strong as a Secret), awakening's level and cost, no ascended art until they send sheets, the
  boss RESIST rule, the stat ladder, Support passives x1.25. On their question about status effects,
  `KIT_PLAN.md` gained "Every status effect": all 22 are used. Two changes came out of it: Senti
  Robot's beam Seals, and Red Witch's curses include Seal. One new proposal: Despair on an enemy
  slows its special (today it's the same as Weaken), with the Despair kits at 20%. Waiting for the
  owner to approve the kits.
- 2026-12-12: the owner approved all 88 kits and Despair slowing enemy specials ("Approve both").
  Step 2, the engine, has started: first the boss rule and Despair.
- 2026-12-12: step 2's first piece built and tested in Studio. A Freeze, Stun or Time stop on a boss
  doesn't hold it: its special comes that much later (never past one full cooldown), the screen
  shows RESIST, and Time stop's extra damage taken still lands. Despair halves an enemy's special
  charge. Headless checks in a playtest's server (Demise: a stun moved its special from 3 s to
  4.5 s; capped at its 10 s cooldown; a Thug was still stunned; with Despair 0.5 s charged in 1 s
  against 1 s) and a live boss wave showing RESIST while Demise kept attacking. `BOSS_SHAKE_OFF`
  is gone. Next: the passive data and runner (step 2, pieces 2 and 3).
- 2026-12-12: step 2's passive pieces built (2, 3 and 7): `Passives` (the block format and the
  text made from its numbers), `PassiveRunner` (hooked into `BattleSim`), the PASSIVE/ULTIMATE
  switch on the ultimate card in the hero details and the Heroes menu, and the passive's name on the
  TEST LAB bar. No hero has its passive yet: all 88 are drafted in `PassiveDrafts.luau` for the
  class batches. Tested headless in a playtest's server: every trigger, condition and effect the 88
  use (every Nth attack, first attack, timers, hits taken, HP and ally thresholds, Undying, Restore,
  revives, kills, immunities, held effects lasting less, targeting, untargetable, ultimate crits,
  auras, stacks, empowered and charged attacks, curses, the stones); all 88 on at once ran 22 battles
  with no errors. Fixed on the way: timers count fighting time across waves (short early waves never
  reached them); the team's auras reach heroes without a passive; Corve's same-target stack counts
  only on that target. The owner's call: a hero waiting to revive holds off the wave's defeat.
  Next: piece 4 (`kits.py stats`), then the first Tank batch.
