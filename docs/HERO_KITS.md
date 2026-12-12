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
   `ULTIMATE_REWORK.md`; lifted 2026-12-12: the owner removed the class restrictions, so a class
   now sets only stats and staging, see `KIT_PLAN.md` "What a class decides"):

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
4. **The stats** (built 2026-12-12): `python tools/kits/kits.py stats` writes all 88 heroes' stats
   (their class's Rare stats x their rarity's step x their build) into `HeroDefinitions`: HP, attack,
   attack interval, crit chance and range (`moveSpeed` isn't planned and stays). Running it again
   changes nothing; `check` lists any hero whose stats in the game aren't the plan's. To change a
   hero's stats, change its build (or the templates) in `tools/kits` and run it.
5. **The new ultimate parts** (debuffs ending, revives, random curses, energy back on a kill,
   second strikes...), as the kits need them. Since 0b (`BUILD_PLAN.md`) an ultimate's `shape` says
   which enemies it reaches and its numbers what it does (`hold`, `damageDealt`, `heal`...), and its
   kind only picks the scene, so most ultimates are data in `HeroDefinitions`, not server code.
   Aiming at the enemy with the most or least HP is a `pick` (`MostHp`, `LeastHp`).
6. **The kit lab** (built 2026-12-12: `Server/Battle/KitLab.luau`, with `KitLabData.luau`, which
   `kits.py stats` and `doc` write from `tools/kits`): headless `BattleSim` fights that price each
   hero's damage a round against the ladder. Run it from a playtest's Server datamodel with
   `execute_luau` (modules load fresh there, and the stand-ins it adds to `HeroDefinitions` never
   reach the running game):

   ```lua
   local KitLab = require(game:GetService("ServerScriptService").Server.Battle.KitLab)
   print(KitLab.report(KitLab.run({ ids = { "Beasto", "Trunk" } })))
   ```

   - *The fight:* the standard team, one hero of each class front to back, with the hero in its
     class's place and the lab's stand-ins in the others (each class's Rare stats, no passive, a
     12 BP ultimate of plain damage). They fight three TEST LAB dummies, the price list's standard
     fight, on AUTO, 8 runs of 90 fighting seconds by default; `fight = "Waves"` fights the game's
     waves instead (from `wave`, 10 by default).
   - *What a hero is worth a round* (12 fighting seconds), in multiples of its class's Rare attack:
     its own damage (attacks, ultimates, passive hits, Burn, Bleed and Poison); what it adds to the
     stand-ins' damage, against a team of stand-ins on the same seeds (Might, Haste, Armor break,
     energy, auras); and the effects whose worth isn't damage, priced by the price list from the
     seconds the fights saw (holds, Weaken, Slow, Blind, Seal, Despair; Guard, Reflect, Regen,
     Taunt, Undying, Shields; its ultimate's heals and bubbles each time it fires).
   - *The index:* that against its class's stand-in plus a Rare's passive, so a Rare on budget is
     about 1.00. The target is its rarity's damage a round (1.00 to 2.79); within 15% passes.
   - *Options:* `ids`, or `rarity` and `role`; `drafts = true` gives each hero its drafted passive
     for its runs; `seeds`, `seconds`, `dummies`, `level`, `grade`.
   - *What it can't see:* anything that needs an enemy to attack or fall (hits taken, dodges, kills,
     revives, executes) and passive heals. A kit built on those reads low; check it in real fights.
   - `KitLab.calibrate()` checks the price list itself, with probe heroes whose 12 BP ultimates are
     each made of one part. Its first readings are in `KIT_PLAN.md`, "Build order and testing".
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

Tanks, Fighters, Range, Supports (owner, 2026-12-12: class by class). Which heroes go in which
batch, and which engine parts each batch builds, is in `docs/BUILD_PLAN.md` (Claude's proposal,
2026-12-12). For each class, in batches of about 4 to 6:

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
   - A new hero: its `HeroDefinitions` entry (its stats are already the plan's, from `kits.py
     stats`), `heroes.json`, sprites, `HeroAudioMap`, `BondConfig` titles, its ultimate scene.
   - A hero whose ultimate still fits: keep its scene, change only the rule if the concept does.
   - A Secret or Divine hero: its ultimate is a battlefield-sized set piece (`KIT_PLAN.md`'s "Big
     ultimates", and its look line), even where its scene is kept: a kept scene that's small gets
     scaled up.
   - A class-changed hero (Claw Mutant to Fighter; Beasto, Mpaku, Trunk, Invisible Warrior to
     Tank): its new class's stats and an ultimate that fits it.
4. **Test** in the kit lab (each hero within 15% of its rarity's damage a round, step 2, piece 6),
   in the TEST LAB (every hero against 1, 3 and 5 dummies) and report, as `ULTIMATE_REWORK.md` says.

### Each class's batches

The owner's final roster (2026-12-12): 88 heroes, sorted into `src/assets/Heroes/<class>/<rarity>/`,
with the rarities and origins the owner listed. Each hero's rarity, class and origin in
`HeroDefinitions` follow it. All 88 are in the game: the 26 redrawn heroes have their new poses (their
old attack and ultimate effects kept, `effectsSheet` in `tools/sprites/heroes.json`), and the 35 new
ones have stand-in ultimates (ShieldWall, Unibeam or ArrowRain by class) until their kits are made.
Since 2026-12-12 every hero's stats are the plan's (step 2, piece 4).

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
- 2026-12-12: step 2's pieces 4 and 6 built and tested in Studio (`BUILD_PLAN.md` 0a and 0c). **The
  stats:** `kits.py stats` wrote all 88 heroes' planned stats into `HeroDefinitions` (only the five
  planned fields changed; a second run changes nothing; `check` clean), and the hero comments that
  described the old stats were updated. **The kit lab:** `KitLab.luau`, run headless in a playtest's
  server: all 88 heroes in about 10 s at its defaults, as the game is (26 of 88 within 15% of their
  rarity's damage a round) and with the drafted passives (37 of 88), and a real-waves cross-check on
  eight heroes (within about 10% of the dummy fight). `KitLab.calibrate()` found energy given to the
  team worth about nothing and Haste about half its price, and the attack timer a tick slow
  (`KIT_PLAN.md`, "Build order and testing").
- 2026-12-12: the attack timer fixed (owner: "yes fix the attack timer"): `BattleSim` carries up to a
  tick past 0 into the next attack, so every attack interval lands exactly (it came a tick late
  before). Checked headless for all eight build intervals, with and without Haste; the kit lab and
  its calibration re-run after (25 of 88 within 15%, 35 with the drafts; energy and Haste still
  priced too high, for the balance pass). Next: 0b (ultimates by shape, proposal), then the first
  Tank batch.
- 2026-12-12: 0b built and tested in Studio (`BUILD_PLAN.md`): ultimates by shape.
  - **What changed:** `BattleSim.useUltimate` picks an ultimate's targets from its `shape` (`None`,
    `One`, `Front`, `InPlace`, `Screen`, `Focus`, `Weakest`, `Random`, `Sweep`, `Passes`) and, for
    `One` and `Focus`, its `pick` (`Front`, `Back`, `MostHp`, `LeastHp`). What it does comes from
    its numbers, some of them new fields: `hold` (a Stun, or Conqueror's Time stop), `decoys`
    (Mirage), `revive` (Time Loop), `selfHeal` (Deathpool), `bounce` (Ricochet). The kind only picks
    the scene. All 88 ultimates and Trunk King's (`HeroVault`) have their shape.
  - **Who reads them too:** the menu text (`HeroStats`), `KitLab` and `tools/kits/price.py` read
    the shape and the numbers instead of the kind.
  - **The owner's call:** screen ultimates hit by place in the line, except Thunder Storm and Blade
    Field, which hit by where enemies stand (`byPosition`), as before.
  - **Tests:** every hero's ultimate in 15 headless fights each (3 and 5 dummies, waves 7, 29 and
    39, each on 3 seeds), before and after. All 1,320 give the same events and end state. The kit lab
    reads the same (25 of 88, 35 with the drafts). `price.py` and `kits.py` print the same.
  - **What reads differently:**
    - an ultimate with no power now deals no damage, where it used to land 1-damage hits. No hero
      has one that hits, but the calibration's Armor break probe reads 11.8 (was 11.9);
    - the menu says Angry Hero's and Rocket Vermin's ultimates hit "the enemies at the front"
      (was "every enemy at the front").
  - **For the batches:** a `Focus` with `MostHp` picks again before each hit, so its hits can spread
    as HP drops (Venom Tail and Cube Surge read as staying on one enemy: settle it in their
    batches). A hold on only the first enemy (Rhino Charge) isn't a field yet.
  - **Next:** the first Tank batch (T1).
- 2026-12-12: T1 built and tested in Studio (`BUILD_PLAN.md`): the six Rare Tanks' kits.
  - **The engine:** two ultimate fields any ultimate can use. `holdTo` (`Hit`, the default;
    `FirstHit`; `OtherHits`) says which enemies the `hold` stuns, so Rhino Charge stuns only the
    front one. `selfBuffs` puts timed buffs on the hero (`dodge`, `critChance`, `damage`,
    `damageTaken`, `attackSpeed`) through `PassiveRunner.buff`, so they work on a hero with no
    passive too; Bounding Fury gives 20% dodge for 4 s. `HeroStats`, `price.py` and `KitLab` read both.
  - **The kits:** Beasto, Trunk, Mpaku, Invisible Warrior, Reptile and Rino have their passives (out
    of `PassiveDrafts.luau`, with their ascended blocks) and their ultimates as `KIT_PLAN.md` has
    them; the menu text matches the plan. `price.py` prices all six as planned; `kits.py check`
    clean.
  - **The looks:** Bounding Fury and Root Snare kept (Root Snare on Trunk's redrawn pieces, its
    stun cage from the sheet). Four new scenes from the sheets: Destroyer's Spin (replaces Unseen
    Frenzy), Great Ape Slam (replaces Ape Spirit), Tail Sweep and Rhino Charge, each with its sound
    in `HeroAudioMap` and its word on screen. Three redrawn heroes' parts renumbered in
    `heroes.json`, plus Reptile's and Rino's; 41 pieces cut and uploaded. Bond titles for Reptile
    and Rino are proposals (`BondConfig`).
  - **Tests:** the kit lab (dummies): Beasto 0.95, Invisible Warrior 0.91, Mpaku 0.88, Reptile
    0.91, Rino 0.86, Trunk 0.84. Five of six are within 15%. Trunk reads low because dummies never
    hit his allies, so Bark Shield never fires; with its planned worth (about 2.4 a round) he reads
    about 0.95. The TEST LAB on screen against 3 dummies for all six, and against 1 and 5 with no
    errors. Headless: real waves (Bounce Back, Grudge, Gorilla Grip, Bark Shield, Regrowth and
    Battering Ram all fire as planned); a boss wave, where Rino's charge, Trunk's snare and Mpaku's
    grab are resisted and the boss is never stunned; the everything-on check (88 heroes, 22 battles,
    no errors). StyLua and Selene clean.
  - **Next:** T2.
- 2026-12-12: T2 built and tested in Studio (`BUILD_PLAN.md`): the five Epic Tanks' kits.
  - **The engine:** a new ultimate field any ultimate can use, `giant` (seconds): for that long the
    hero's attacks also hit every other enemy in reach, at the same damage and crit, as passive hits
    (they can't miss). The timer runs in fighting time only, a refire restarts it, and it ends when
    the hero falls (`BattleSim`: `giantTimer`, `tickGiants`; a `Giant` event turns it on and off).
    Tested headless with a stand-in hero before Gravelman used it. Two new passive conditions,
    `selfHas` and `selfLacks` (a status the hero has or hasn't: Bosspin's ascended Heavyweight,
    "while it Taunts"). `scene.knockBack` takes a distance. `HeroStats` and `price.py` read `giant`.
  - **The kits:** Bosspin, Cull Obsi, Gravelman, Insect Man and Shield Hero have their passives (out
    of `PassiveDrafts.luau`, with their ascended blocks) and their ultimates as `KIT_PLAN.md` has
    them; the menu text matches the plan. `price.py` prices all five as planned (13.6 to 14.8);
    `kits.py check` clean.
  - **The looks:** Shield Charge and Quantum Quake kept. Three new scenes from the sheets: Kingpin's
    Crush (Bosspin grabs the front enemy and hurls it back through the line), Chain Hammer (the
    hammer spins out on its chain over the line, then crashes down on the front one) and Sand Giant
    (Gravelman crumbles into sand and rises as the giant; FighterView draws the giant form, a sand
    fist on each extra hit, and the giant crumbling when it ends). Sounds in `HeroAudioMap`, words on
    screen; 30 pieces cut and uploaded. Bond titles for Bosspin, Cull Obsi and Gravelman are
    proposals (`BondConfig`).
  - **Tests:** the kit lab (3 dummies): Cull Obsi 1.25, Shield Hero 1.09, Insect Man 1.04 (within
    15%); Bosspin 0.93 and Gravelman 0.98 read low. Dummies never hit, so Heavyweight, Sand Body and
    Shrink never fire: with their planned worth Bosspin reads about 1.10 and Gravelman about 1.16.
    The giant's extra hits read 5.6 a round where the plan says 7.7: the 1.5 s ultimate gap delays
    his first attack, so he lands 3 attacks in the 5 s instead of about 3.85. The TEST LAB on screen
    for all five against 1, 3 and 5 dummies with no errors (the three new scenes watched on video).
    Headless: real waves for each hero alone (waves 10 to 27, no errors, the giant on and off with
    each ultimate); a boss wave (40), where the stuns land on the enemies and the boss resists them;
    Shrink dodges 20% of attacks below half HP; Sand Body cuts ranged hits to 0.75 and leaves melee
    hits alone (same seed with and without it); the ascended Heavyweight fires more often while he
    Taunts. The everything-on check (11 kits and 77 drafts, with pets, 22 battles, no errors).
    StyLua and Selene clean.
  - **For later:** on screen the giant shows when the Sand Giant scene ends (about 2 s after the
    battle turns it on), so it looks shorter than its 5 s and its first extra hits show as plain hits.
  - **Next:** T3.
- 2026-12-12: T3 built and tested in Studio (`BUILD_PLAN.md`): the six Legendary Tanks' kits.
  - **The engine:** a new ultimate field any ultimate can use, `backHit` (a multiple of attack): after
    its hits, the enemy furthest back among those it hit (and still standing) takes that much more,
    with its own crit roll (`BattleSim.useUltimate`). Tested headless with a stand-in hero first: the
    back enemy took about twice the main hit at 4x on 2x, and when the back one fell to the main hit,
    the extra hit went to the next one back. `HeroStats` and `price.py` read it.
  - **The kits:** Giant Buster, Jugg Titan, Rock Hero, Steel Mutant, Stone Giant and Symbiote
    Vigilante have their passives (out of `PassiveDrafts.luau`, with their ascended blocks) and their
    ultimates as `KIT_PLAN.md` has them; the menu text matches the plan. `price.py` prices all six as
    planned (15.9 to 17.9); `kits.py check` clean.
  - **The looks:** Boulder Crash, Titanium Haymaker, Seismic Slam and Tendril Eruption kept; Seismic
    Slam now uses Stone Giant's redrawn sheet (his club's swoosh, rock spikes, boulder, cracks), and
    Giant Buster's pieces come from his redrawn sheet too (no more old effects sheet for either). Two
    new scenes: Buster Barrier (he punches the ground, fire erupts, a fire line runs to the front
    enemies, and a rock wall rises in front of every hero for as long as the team's shield lasts;
    `FighterView` draws the wall and jolts it back when a hit lands on it) and Unstoppable Charge
    (Jugg Titan hunches, charges through the whole line with a wedge of fire, explodes on the back
    one, skids and runs home). Sounds in `HeroAudioMap`, words on screen; 30 pieces cut and
    uploaded. Jugg Titan's bond titles are proposals (`BondConfig`).
  - **A fix:** a scene's 3 s safety timeout could show the hero again in the middle of a newer
    scene of the same hero (the TEST LAB can fire twice that fast; seen on Unstoppable Charge, and
    Rhino Charge had the same gap). `BattleView` now shows the hero again only for its newest scene.
  - **Tests:** the kit lab (3 dummies): Stone Giant 1.12, Giant Buster 0.91, Rock Hero 0.87 (on the
    ladder); Jugg Titan 0.77 and Steel Mutant 0.84 read low, as dummies never hold him or hit him:
    with their passives' planned worth they read about 0.91 and 0.97. Symbiote Vigilante reads 1.24,
    high: his Poison (1% of max HP a second) is worth more in the lab than the price list says,
    because the dummies' HP is 60 of the hero's hits. Left as planned, for the balance pass (it's the
    first Poison kit the lab has seen). The TEST LAB on screen for all six against 1, 3 and 5 dummies
    with no errors (the two new scenes watched on video). Headless, each hero alone on hard waves
    (39, the boss on 40): Modular Armor's Shield once in the wave, Jugg Titan can't be Stunned,
    Slowed, Frozen or Time stopped (Poison still lands), Rock Skin's hits on Flattened enemies 1.50x
    the others (the plan: about 1.56), Organic Steel's Guard and Might once a wave, Mountain's Weight
    Slows, We Are Venom Poisons and heals on kills, the boss resists Tendril Eruption's stun. The
    everything-on check (17 kits and 71 drafts, with pets, 22 battles, no errors). StyLua and Selene
    clean.
  - **For the balance pass:** Poison's price against the lab (above).
  - **Next:** T4.
