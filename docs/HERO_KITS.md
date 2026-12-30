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
- **Claude:** plans the kits (`docs/KIT_PLAN.md`). All 88 are built (`docs/BUILD_PLAN.md`).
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
     Buster's beam, Mpaku's gorilla), the plan's new ultimate replaces it.
   - A new hero: its `HeroDefinitions` entry (its stats are already the plan's, from `kits.py
     stats`), `heroes.json`, sprites, `HeroAudioMap`, its ultimate scene.
   - A hero whose ultimate still fits: keep its scene, change only the rule if the concept does.
   - A Secret or Divine hero: its ultimate is a battlefield-sized set piece (`KIT_PLAN.md`'s "Big
     ultimates", and its look line), even where its scene is kept: a kept scene that's small gets
     scaled up. Not Dr Demise or Professor Magnet: the owner found their scenes good as they are
     (2026-12-13).
   - A Range hero: its look line follows the owner's review (`KIT_PLAN.md`, "The owner's review of
     the Range heroes", 2026-12-13): a scene marked kept stays exactly as it is.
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
  Mad Robot, Storm Mutant, Professor Magnet, Red Witch, Dr Demise.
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

- The first combined pass ran on 2026-12-15. See [KIT_BALANCE.md](KIT_BALANCE.md) for all 162 forms,
  the six hero changes, the gear and pet tests, and the Rare story team. The same report covers Energy and Haste,
  the longer fights and the next six hero changes.
  Earlier ascended readings used the next full rarity target. Use the generated ladder for new comparisons.
- Vaulted heroes (`Features/Heroes/HeroVault.luau`: Trunk King) stay out unless the owner brings one
  back.

## Status

**Current progress** is tracked in [the build plan](BUILD_PLAN.md#where-it-stands).
The counts below reflect the branch used for each batch at the time of testing.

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
  Hero Secret, Oracle Secret, Dr Demise Divine, Mind Professor Mythic). The kit rules still wait for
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

- **2026-12-13, T4** completes the 20 Tanks. Codex tested this batch in the local T4 Studio
  file on Rojo port 34873, separate from Claude's pet session.
  - Angry Hero keeps Rage Smash. He now Taunts and takes 40% less damage for five seconds.
    The Madder He Gets raises his damage as HP falls and protects him below 30% HP. The
    ascended passive is in the data. The ascended ultimate waits for ascension.
  - Crisis uses Survival of the Fittest. The ground splits under the enemy line for 3x attack
    and a one-second stun. Golden rings follow the heroes as Guard starts. The Strong Survive
    raises max HP by 10%, reduces damage to allies below half HP by 15% and saves Crisis at
    half HP once per battle. His bond titles are The First Mutant and Last One Standing.
  - Gauntlet Titan's Snap replaces Gem Cataclysm, retaining its scene key. The server takes
    one snapshot and selects the highest current HP on screen, breaking ties front to back.
    Round the target count and loss up. Normal enemies lose 50%, Elites 25% and Bosses 10%.
    Shields absorb the loss before HP and the target keeps at least 1 HP. Only those selected
    break into strips as the wave reaches them. Infinity Stones rotates through all six effects.
    Both Crisis and Titan give the living team 30% Guard for five seconds.
  - **Verification** covered all three against 1, 3 and 5 TEST LAB dummies, video review,
    real fights on waves 39 and 40, and wave 40 replays on screen. Demise resisted Crisis's
    stun and lost 8,449 of 84,484 HP to Snap. Also checked shields, ties, offscreen exclusion,
    the HP floor, Angry Hero's thresholds, Crisis's aura and once-only rescue, and the stone
    cycle. All 22 battles with 20 kits, 68 drafts and pets ran without errors. Rojo built,
    Selene and StyLua passed. The sprite generator reproduced the checked module after
    formatting. Nine background PNG hashes differ from the upload registry. Their asset IDs
    and source files were left unchanged.
  - **Balance pass** (eight 90-second runs at level 1). Standard three-dummy ratios were
    Angry Hero 0.95, Crisis 0.88 and Gauntlet Titan 1.37. The wave cross-check from wave 10
    gave 0.81, 0.83 and 0.72 respectively. Snap scales with current HP, and the dummies
    refill on lethal hits. Keep the approved numbers pending the combined balance pass.

- **2026-12-13, F1** covers the six Rare Fighters. All six have their base ultimates,
  passives and ascended passive data. The local T4 Studio file used Rojo port 34873.
  - Agent Hero swings over the line and stuns only the rear target with her finisher.
    Akoya uses the redrawn spear for six armor-breaking thrusts. Dare Demon's six
    bounces Blind the enemies they hit, and Radar Sense protects him from Blind.
  - Condor earns 30 energy only on a dive kill. Cross Skeleton's charge fires after
    two seconds of fighting even if the original target falls. Cut-ins pause the timer
    and a wave change clears it. Stinger's three strikes stay on the highest-HP enemy
    chosen at the start until it falls. Neurotoxin uses the existing Poison cap.
  - **Verification** covered 1, 3 and 5 TEST LAB dummies, wave 40 boss replays on screen,
    real waves 39 and 40, all six passives, kill refunds, delayed damage and wave cleanup.
    All 22 battles with 26 kits, 62 drafts and pets passed. Rojo built and Selene and
    StyLua passed. The sprite registry includes 32 new pieces from the supplied sheets.
  - **Balance** over eight 90-second runs at level 1. The three-dummy ratios and the
    cross-check starting at wave 10 were Agent Hero 0.97 / 0.98, Akoya 1.13 / 1.06,
    Condor 1.04 / 1.21, Cross Skeleton 0.82 / 0.73, Dare Demon 0.96 / 0.96 and
    Stinger 1.19 / 1.07. Dummies never trigger Short Fuse or give Condor kill refunds.
    Poison contributed 9.1 attack multiples per round against dummies and 2.3 on waves.
    Keep the planned values pending the combined balance pass.

- **2026-12-13, F2** covers Cold Soldier, Death Monger, Deathpool, Speedy Silver and
  Mister Positive. All five have their base ultimates, passives and ascended passive data.
  - Cold Soldier freezes the front enemy and slows the rest. Death Monger uses nine
    updated effects from his redrawn sheet. Deathpool keeps Katana Cyclone and can
    revive twice per battle. Speedy Silver hits the line three times at 1.3x per pass.
  - Mister Positive uses six pieces from his sheet for Darkforce Slash. The crescent
    applies Despair as it passes each enemy. His titles are Silver Lining and Inner Demon.
    Enemy Despair now describes half-speed special charging in both hero menus.
  - All five scenes use Stinger's overhead tracking. The plate moves with the fighter
    and hides between blinks and speed runs. Tested in the isolated local Studio on
    port 34873 against 1, 3 and 5 dummies, on waves 39 and 40 and in wave 40 replays.
    Demise's special timer ran at half speed under Despair. Deathpool returned twice at
    20% HP in a solo wave 40 fight. All 15 uploaded images loaded. All 22 regression
    battles ran with 31 kits, 57 drafts and pets. Rojo, Selene and StyLua passed.
  - **Balance** over eight 90-second runs at level 1. Three-dummy ratios and wave
    ratios starting at wave 10 were Cold Soldier 0.98 / 0.96, Death Monger 1.06 / 1.06,
    Deathpool 0.88 / 0.96, Speedy Silver 0.78 / 1.04 and Mister Positive 0.98 / 0.86.
    First to Move resets with each wave. Flag Speedy Silver for the combined balance
    pass and keep the planned numbers.

- **2026-12-13, F3** covers four Epic Fighters. Each has a new scene, a base ultimate,
  passive and ascended passive data. The four scenes use 24 new pieces from the supplied
  sheets and track the moving fighter's HP bar.
  - Star Portal Barrage follows America Maria's four random punches with a burst on
    each survivor. Portal Opener applies only to the first hit on each enemy.
  - Glaive Crescent returns through survivors in reverse order. Bleed starts on
    the return. Corve Glavius builds damage on a repeated target and gets two seconds
    of Undying at 1 HP once per wave.
  - Copycat Combo follows Job Master's four shield bounces with a sword strike on the
    current front enemy. Only that strike applies Armor Break. Another hero's ultimate
    empowers his next two attacks.
  - Proxima Night's Starlight Spears make three passes. Hunter's Spear picks the lowest
    HP for basic attacks and increases damage below half HP.
  - **Verification** in the isolated local Studio on port 34873 covered 1, 3 and 5 dummies,
    wave 40 boss replays, headless waves 39 and 40, all four passives, hit order, targets
    falling mid-combo and status timing. All 22 regression battles with 35 kits, 53 drafts
    and pets passed. Rojo, Selene and StyLua passed.
  - **Balance** over eight 90-second runs at level 1. Three-dummy ratios and wave ratios
    starting at wave 10 were America Maria 0.89 / 1.21, Corve Glavius 1.24 / 1.06,
    Job Master 0.98 / 1.06 and Proxima Night 1.13 / 1.07. Waves give Portal Opener fresh
    targets, while static dummies let Black Order Zeal stay at its cap. Keep the planned
    numbers and review America Maria and Corve Glavius in the combined balance pass.

- **2026-12-13, F4** covers five Legendary Fighters. All five have their base
  ultimates, passives and ascended passive data. The updated effects use 22 pieces
  from the supplied Claw Mutant, Panther Hero and Rowg sheets.
  - Claw Mutant keeps Feral Lunge with the new claws. A streak bridges the gap when
    another enemy blocks the landing. Berserker regenerates HP and
    raises damage and attack speed below half HP. Spider Hero's Web Barrage holds
    for two seconds. After a dodge, Spider-Sense slows the next target. Both heroes'
    overheads follow their moving poses.
  - Star Hero's Binary Beam hits for 4.5x with Burn, then grants Haste for four seconds.
    Binary Afterglow adds splash damage to her attacks for five seconds.
  - Panther Hero sweeps his spear and releases a purple pulse from his shield.
    Kinetic Burst grants the other heroes 15 energy each and gives him 30% Reflect.
    Kinetic Release charges on hit twelve and releases on his next attack.
  - Rowg uses Power Drain on the highest-HP enemy. Leech Touch heals her separately
    from the 10% team heal. Her bond titles are Power Surge and Total Absorption.
  - **Verification** in the isolated local Studio on port 34873 covered all 15 casts
    with 1, 3 and 5 dummies, all five passives, ally energy, lifesteal, team healing,
    waves 39 and 40 and wave 40 replays. Demise resisted Web Barrage while both
    regular enemies were stunned. All 22 regression battles with 40 kits, 48 drafts
    and pets passed. All 22 uploaded images loaded. Rojo, Selene and StyLua passed.
  - **Balance** over eight 90-second runs at level 1. Three-dummy ratios and wave
    ratios from wave 10 were Claw Mutant 0.84 / 0.94, Spider Hero 0.83 / 0.73,
    Star Hero 1.00 / 0.96, Panther Hero 0.64 / 0.83 and Rowg 0.94 / 0.95. Dummies
    never attack, so they cannot trigger dodges, Kinetic Release or Reflect. Keep
    the planned numbers and review Claw Mutant, Spider Hero and Panther Hero at
    the combined balance pass.

- **2026-12-13, F5** covers Dr Squid, Magika, Ring Hero and Thunder Hero. Codex built
  and tested it in the T4 worktree and its Studio on port 34873, then ran out of usage
  before it reported. Claude wrote this entry from Codex's session log. All four have
  their base ultimates, passives and ascended passive data. The 16 new pieces from the
  Dr Squid and Magika sheets are uploaded and all load.
  - Dr Squid's Tentacle Rampage is a new scene from his sheet. Tentacles strike every
    enemy on the screen twice for 1.6x (the batch's second strike, as `hits` on a screen
    ultimate), hold the front enemy for 1.5 seconds and Armor break every enemy hit. The
    second strike skips enemies that fell to the first. Eight Limbs halves the first hit
    he takes every four seconds and lashes the attacker for 80%. His bond titles are
    Extra Hands and Eight Limbs.
  - Magika's Limbo Step is a new scene from her sheet, with a new ultimate field any
    ultimate can use, `limbo`: hold the picked enemy, then cut it later on fighting time
    and Seal it. The enemy with the most HP drops through a disc for two seconds, the
    Soulsword cuts it for 8x and Seals it for four seconds, and the others in place take
    2x. The cut stays on the first enemy even if another gains more HP, waits out
    cut-ins, clears with the wave and still lands on a boss that resists the hold. If
    the enemy falls in Limbo, the others still take their 2x. Stepping Discs cuts the
    back enemy for 160% every 5th attack. Her bond titles are Disc Walker and Soulsword.
  - Ring Hero keeps Ten Rings, which now Slows 40% for four seconds. The Ten Rings
    recalls the rings every 10th attack for 100% to every enemy in place, and he dodges
    4% of attacks.
  - Thunder Hero's Thunder Storm is retuned and keeps its scene: 5x to every enemy on
    the screen, a half-second stun, then Might (25%) for five seconds. The bolts fall
    closer together on a crowded screen, so the last lands inside the stun. Mjolnir
    throws the hammer every 5th attack for 60% to every enemy in place and 60% to his
    target again, and he can't be Stunned.
  - The menu text for a screen ultimate with several hits reads "2 hits of 1.6x attack
    to each enemy on the screen".
  - **Verification:** one cast each against 5 TEST LAB dummies on screen, with the
    expected hits (Dr Squid 10, Magika 5, Ring Hero 10, Thunder Hero 5) and the HP bars
    following the moving poses, recorded on video; the Limbo frames (disc entry, return,
    HP bars) reviewed. Headless: the edge cases above, and solo fights on waves 39 and
    40. On wave 40, Demise resisted Limbo's hold, took the 2,544 cut two seconds later
    and was Sealed, while the Drone and Brute took 706 and 687. All 22 regression battles
    with 44 kits, 44 drafts and pets ran without errors. Rojo, Selene and StyLua passed.
  - **The last pass** fixed Eight Limbs coming ready one tick late at 30 ticks a second
    (`PassiveRunner` now uses `BattleSim`'s `TIMER_DONE`), kept the Limbo cut off the
    screen once Magika has fallen, and added a pulsing glint on the occupied disc. After
    it, the passive tests, the 5-dummy run, the 22 battles, the images, Rojo, Selene and
    StyLua passed again.
  - **Follow-up after the merge.** Eight Limbs stayed on cooldown at tick 119 and
    triggered again at tick 120 (four seconds). Reviewed the pulsing disc and all five
    bolts in the five-dummy recording. In the seeded solo test on wave 39, Magika
    cast at tick 97 and fell at tick 141, before her cut was due at tick 157.
  - **Balance** from the kit lab at level 1. Three-dummy ratios and wave ratios from
    wave 10 were Dr Squid 0.86 / 0.71, Magika 1.06 / 1.13, Ring Hero 0.93 / 0.96 and
    Thunder Hero 0.89 / 0.84. Dr Squid's and Thunder Hero's wave ratios are below the
    15% band. They keep the planned numbers for the combined balance pass, as in F1 to
    F4.

- **2026-12-13, F6** covers two Secret Fighters (God Killer and Saber) and one Divine
  Fighter (Symbiote Father). This brings the total to 47 kits and 41 drafts. The three
  passives moved into HeroDefinitions. The scenes use 16 verified uploads from the
  supplied sheets, including God Killer's redrawn attack effect. Added audio and bond
  titles for the two new heroes.
  - **God Killer** keeps Necrosword Reaping. A violet rift opens over the battlefield.
    Four blades, each 3.5 times his height, strike the weakest remaining enemy for 4x
    each and apply Moonless for six seconds. Butcher of Gods adds five percentage
    points of crit chance and 40% damage against Elites and Bosses. When an enemy
    he damaged falls, a shadow strikes the weakest survivor for 1x.
  - **Saber** draws Daywalker Cross in two passes of 3.5x with four seconds of Bleed
    (15% of attack per second), then heals 15% of his max HP. Daywalker allows his
    ultimate to crit, increases crit damage by 25% and gives him 15% lifesteal.
  - **Symbiote Father** casts King in Black. Tendrils rise from the dark under every
    enemy on screen for 5x, Blind (35% for five seconds) and Bleed (8% per second
    for four seconds). Hive Mind adds 3% team damage per enemy defeated, up to 15%
    for the battle.
  - **Tests.** Ran the three scenes in Studio against one, three and five dummies
    and on wave 40 with Demise. Reviewed the five-dummy and wave 40 recordings.
    Brute and Drone still use their existing placeholder blocks. Verified the HP bars, cleanup and hit counts. Tested
    the menu text, forced crits, healing, retargeting on a kill, enemies entering the
    screen, Hive Mind's cap and its persistence between waves. Ran waves 39 and 40
    solo and all 22 regression battles with drafts and pets. Rojo, Selene and StyLua
    passed.
  - **Balance.** Level 1 ratios on three dummies and in waves starting at 10 were
    God Killer 0.85 / 1.00, Saber 0.92 / 0.78 and Symbiote Father 0.77 / 0.96.
    Saber's wave result and Symbiote Father's dummy result were below the 15% band.
    Dummies never fall, so Hive Mind cannot stack there. Kept the approved values
    for the combined balance pass.

- **2026-12-13, F7** completes all 30 Fighters. Before the merge with R1–R4, the
  hero branch had 50 kits and 38 drafts. Added three Divine scenes, their passives,
  audio, bond titles and 15 verified effects from the supplied sheets.
  - **Athena** casts Sword Sun. Three volleys of 2.5x hit every enemy on screen,
    including those walking in. Each survivor gets a sword per volley. The team
    gets 20% Might for five seconds. Aegis of Wisdom reduces damage taken by
    2.5% for every hero and strikes the rear enemy for 1.1x when an ally casts.
  - **Azure Marvel** casts Antimatter Burst. The star collapses and a pulse hits
    every enemy in place for 7x with 20% Armor break for five seconds. Photon
    Orbs strike a random enemy for 0.8x every two seconds. Annihilate finishes
    non-bosses below 12% HP. Timer passives now use the same rounding tolerance
    as cooldowns. Verified orb hits at ticks 60, 120 and 180 at 30 Hz.
  - **Infinity Mad Robot** casts Infinity Annihilation. Six 3x beams hit random
    targets before a 6x spear hits the front survivor, even when the beams missed
    it. Then he rolls one of Gauntlet Titan's six Infinity Stones and gets 20%
    Might for six seconds. The two heroes share stone definitions and activation
    logic. Each owner has one active aura until the next selection or wave end.
    Reality applies Blind using the usual status duration and refresh rules.
    Gem Wheel cycles Power, Space, Reality, Soul, Time and Mind on basic attacks.
  - **Tests.** Ran all three against one, three and five TEST LAB targets and
    Demise on wave 40. Reviewed the five-target and boss recordings. The five
    targets took 15, 5 and 7 hits respectively. Verified scene cleanup and HP
    bars, team effects, attack cycles, boss immunity, Titan's rotation and all
    six random stones. In 22 of 90 seeded casts the spear found a front enemy
    untouched by the beams. Ran solo waves 39 and 40 and all 22 battles with
    drafts and pets. Rojo, Selene and StyLua passed.
  - **Balance.** Level 1 ratios on three dummies and in waves starting at 10
    were Athena 0.94 / 0.84, Azure Marvel 1.01 / 1.02 and Infinity Mad Robot
    1.11 / 0.96. Only Athena's wave result fell outside the 15% band. Kept the
    planned values for the combined balance pass.

- **2026-12-13, R1** covers the six Rare Range heroes (Claude, on main): Arrow Hero, Cowseye,
  Galaxy Lord, Red Skeleton, Rocket Vermin and Zapper, each with its base ultimate, passive and
  ascended passive data, after the owner's review of the Range heroes (`KIT_PLAN.md`, "The owner's
  review of the Range heroes").
  - **Kept looks, new rules:** Arrow Hero's Explosive Arrow (6x to the front, 2x splash, Burn 10%
    for 5 s), Galaxy Lord's Twin Blasters (7 hits of 1.7x on the front enemy) and Cowseye's
    Bullseye, which keeps the stand-in's falling knives (`ArrowRain`) for its new rule: 5 hits of
    2.3x, each on the enemy with the least HP.
  - **A new ultimate field any ultimate can use,** `lowHp` (`{ below, times }`): a hit on an enemy
    below `below` of its max HP as it lands deals `times` the damage (Cowseye: double below 30%).
    `BattleSim`'s `hit`, `HeroStats` ("A hit on an enemy below 30% HP deals double") and
    `price.py` read it.
  - **Tweaked (the owner's notes):** Red Skeleton no longer throws his cube. `CubeSurge` is redrawn
    from his new sheet: the cube flashes in his hand, sparks run to his gun, and he fires three
    beams into the enemy with the most HP, then gives the order (a star over each hero, and Might
    20% for 4 s). His ultimate locks on (`lockTarget`), so all three beams go into the same enemy;
    without it each hit picked whoever had the most HP left and the beams spread over three. Rocket
    Vermin's grenades scatter from the start: four grenades leave the launcher one after another
    and arc over, one onto each enemy in the front group (Armor break 15% for 4 s); the
    one-blast-then-split cluster round is gone.
  - **New:** Zapper's Vibro Shockwave (`VibroShockwave`): he crouches, his gauntlets pulse and
    charge, he slams the floor and a ground wave of spikes runs through the line, each enemy taking
    its hit (2x, Slow 30% for 3 s) as the wave reaches it. His basic attack sound is
    `atk_sonic_pulse`; Cowseye's is `atk_throw_heavy`. Their bond titles are proposals: Cowseye
    DEAD AIM / NEVER MISSES TWICE, Zapper VIBRO GAUNTLETS / SHOCKWAVE.
  - **Art:** Red Skeleton's effects now all come from his redrawn sheet (his basic attack's shot and
    hit too). Blue Room (Tesseract Fragment) still borrows his old glint, cube, lattice, ring and
    burst: `heroes.json` keeps them as his `oldEffects` (a new `build.py` option, in
    `tools/sprites/README.md`), cut exactly as before, so their uploads still hold; the burst is
    `cubeBurst` now. 19 new pieces uploaded (Red Skeleton 6, Zapper 13); Rocket Vermin's casing and
    chips are gone.
  - **Verification:** the TEST LAB on screen for all six against 1, 3 and 5 dummies (each fired
    once, with its statuses, no errors), and one video each of the three new or changed scenes,
    reviewed frame by frame. Headless: each hero alone on waves 39 and 40 (no errors); Cowseye's
    hits on the same enemy type below 30% did 1.95 times those above; Red Skeleton's kills gave
    about 30 energy against Galaxy Lord's 8 (the passive's 20); Awesome Mix gave Haste on all 8 wave
    starts; Red Skeleton's beams stayed on one enemy in all 8 casts on real waves. The everything-on
    check (50 kits, 38 drafts, pets, 22 battles, no errors). The menu text for all six ultimates,
    passives and ascended passives read right. Selene and StyLua passed.
  - **Balance** from the kit lab at level 1, three dummies / waves from wave 10: Arrow Hero
    0.97 / 0.93, Cowseye 1.30 / 1.13, Galaxy Lord 0.80 / 1.20, Red Skeleton 0.85 / 1.22, Rocket
    Vermin 0.93 / 0.90, Zapper 0.96 / 0.87. Galaxy Lord's and Red Skeleton's swing the other way
    in waves: a 90-second dummy fight has one wave start and no kills, so Awesome Mix and Cube
    Hunger barely fire there. Cowseye reads high on dummies, which refill instead of falling, so
    the low-HP double never wastes damage on overkill. They keep the planned numbers for the
    combined balance pass, as in F1 to F5.

- **2026-12-13, R2** covers the Epic and Legendary Range heroes (Claude, on main): Battle Machine,
  Gamble, Winged Hero, Laser Eye and Metal Hero, each with its base ultimate, passive and ascended
  passive data, after the owner's review of the Range heroes.
  - **Kept looks, new rules:** Battle Machine's Full Arsenal (three passes of 1.1x over every
    enemy, Armor break 15% for 4 s) and Laser Eye's Optic Blast (5x through the line, and the
    front enemy stunned for 1 s, `holdTo = "FirstHit"`).
  - **A new ultimate field any ultimate can use,** `suits` (`{ heal, diamonds, clubs, spades }`):
    each hit draws a suit from the battle's random, each as likely. Hearts heal the living hero with
    the least HP (as a share of its max) by `heal` of its max HP; diamonds give Armor break, clubs
    Burn; spades deal `spades` times the damage. The suit rides on the hit's `Hit` event
    (`BattleTypes`), and `BattleView` hands it to the scene as `hit.suit`. `HeroStats` and
    `price.py` read it.
  - **Changed (the owner's notes):** Winged Hero's Wing Storm is redone. He spreads his wings,
    lifts off and flies out over the enemy line, front to back, with blue speed lines streaming off
    him. Over each enemy both pistols flash and two tracers go down into it (its hit, Slow 25% for
    3 s), then he climbs and swoops back home. Metal Hero's Pulse Barrage no longer lifts him on his
    jets: he braces on the ground and the pulsing beam goes into the enemy with the most HP, every
    pulse into that one (6 hits of 2.8x, `lockTarget`), each with a small recoil.
  - **New:** Gamble's Royal Flush (`RoyalFlush`): he deals a fan of glowing cards above his hand,
    one for each hit, then flicks them out one by one to the enemies the server drew. Each card
    blows up in a pink burst, and the suit it drew pops up on the blast and floats away (a red
    heart, a blue diamond, a green club, a black spade; spades blow up bigger). His sheet has no
    suits, so Claude drew the four icons (`src/assets/Heroes/Range/Epic/gamble_suits.png`), and a
    new `build.py` option, `extraEffects`, cuts ultimate pieces from a picture other than the
    hero's sheet (`tools/sprites/README.md`). His basic attack sound is `atk_throw_heavy` and the
    ultimate's are `ult_ricochet_bounce` / `ult_explosion_big`; his bond titles are proposals: ACE UP
    THE SLEEVE / ROYAL FLUSH.
  - **Art:** 14 new pieces uploaded (Gamble 10, Winged Hero 4); Metal Hero's jet thrust piece is
    gone. Winged Hero's wakes, cuts and feather fans stay on his sheet but are no longer used.
  - **Verification:** the TEST LAB on screen for all five against 1, 3 and 5 dummies (no errors),
    and one video each of the three new or changed scenes, reviewed frame by frame. The first Royal
    Flush video showed the suits too small and hidden under the damage numbers; they were made
    bigger and set on the blast, and the second showed them clearly. Headless, on real waves: all
    four suits came up about evenly (24 / 19 / 21 / 24 of 88), spades did 1.97 times the others'
    damage, hearts healed, and diamonds and clubs gave Armor break and Burn. Laser Eye's team got
    Might on every cast. Metal Hero's ultimate went into the enemy with the most HP in all 15
    casts and never switched targets, and 131 of his 137 attacks did too. Battle Machine's attacks
    gave Weaken. The everything-on check (all 88 heroes in random teams of four with pets and
    origins, 22 battles, 123 ultimates, no errors). The menu text for all five ultimates read
    right. Selene and StyLua passed.
  - **Balance** from the kit lab at level 1, three dummies / waves from wave 10: Battle Machine
    1.00 / 0.85, Gamble 1.15 / 0.94, Winged Hero 0.89 / 0.77, Laser Eye 1.03 / 1.00, Metal Hero
    0.87 / 1.13. Winged Hero is below the 15% band in waves: his Gaining Altitude grows only while
    he isn't hit, and in waves he is. Laser Eye's 5x beam nearly always kills the front enemy on
    the waves tried (20 of 21 casts on waves 25 and 35), so its 1 s stun, priced in his budget,
    rarely lands; when the front enemy lived, it was stunned every time. They keep the planned
    numbers for the combined balance pass, as in F1 to F5 and R1.

- **2026-12-13, R3** covers the Legendary Range heroes (Claude, on main): Ebony Mao, Electric,
  Flame Hero and Green Imp, each with its base ultimate, passive and ascended passive data, after
  the owner's review of the Range heroes. No new engine parts (Green Imp's gas cloud went with his
  big bomb).
  - **Kept looks, new rules:** Flame Hero's Fire Tornado (6 touches of 2.4x down the line, Burn 15%
    for 5 s) and Green Imp's Pumpkin Bombs (6 bombs of 2.1x at random enemies, Poison 2% of max HP
    for 6 s). Their passives: Flame On (attacks Burn 5% for 4 s, +15% damage to Burning enemies)
    and Goblin Formula (a Poisoned enemy's fall spreads Poison 1.5% to every enemy in place, +15%
    to Poisoned enemies).
  - **New:** Ebony Mao's Debris Storm (`DebrisStorm`): a flash of power leaves his raised hands, a
    mound of rubble heaves up out of the floor in front of him, and one piece of debris for each
    hit (shards, rocks, bent rebar, a slab last) tears loose and floats up into an arc over him,
    turning as his mind holds it. He hurls them one after another, speeding up and spinning, each
    into its random enemy with a shattering burst and a puff of dust (2x, Despair 20% for 3 s on
    each enemy hit). The plan's text said every enemy in place Despairs, but its priced data (and
    now the game) gives Despair to each enemy hit; the text is fixed to match.
  - **New:** Electric's Chain Lightning (`ChainLightning`): a ring of lightning crackles around him
    and sparks stream into his chest, then a bolt leaps from his hand into the front enemy (stunned
    0.5 s, a ring of lightning closing on it) and jumps from enemy to enemy along the line, each
    jump flickering between two bolt shapes and lighting its enemy up (8 hits of 2x). The last
    comes down as a bolt from the sky with a blast at its feet. The ultimate now has `bounce`, so
    on a short line the chain turns around at the back instead of leaping to the front again (no
    change to its numbers).
  - **Sounds and titles:** Ebony Mao's basic attack is `atk_mystic_cast`, Electric's
    `atk_electric_baton`; Debris Storm sounds `ult_psychic_wave` / `ult_seismic_slam` /
    `ult_explosion_big`, Chain Lightning `atk_electric_baton` / `ult_electric_chain` /
    `ult_thunder_bolt`. Their bond titles are proposals: Ebony Mao SILVER TONGUE / HERALD OF THE
    BLACK ORDER, Electric LIVE WIRE / MASTER OF THE GRID.
  - **Art:** 17 new pieces uploaded (Ebony Mao 9, Electric 8), all from their own sheets.
  - **Verification:** the TEST LAB on screen for all four against 1, 3 and 5 dummies (no errors),
    and videos of the two new scenes, reviewed frame by frame. The first Debris Storm video showed
    the debris sitting on his HP bar and small: it floats higher now and is a third bigger. The
    first Chain Lightning video showed no bolts: the new images were still loading (a held test
    bolt drew fine), and with them loaded the bolts show; the jumps between enemies are drawn
    thicker and held a little longer since. Headless, on real waves: Despair from the ultimate and
    from Silver Tongue, Electric's stun on the first enemy in 9 of 12 casts, Burn from the tornado
    and from Flame On, Poison from the bombs and from the spreading gas. The everything-on check
    (all 88 heroes in random teams of four with pets and origins, 22 battles, 121 ultimates, no
    errors). The menu text for all four ultimates read right. Selene and StyLua passed.
  - **Balance** from the kit lab at level 1, three dummies / waves from wave 10: Ebony Mao
    1.01 / 0.92, Electric 0.91 / 0.79, Flame Hero 0.88 / 0.95, Green Imp 1.08 / 0.90. Electric is
    below the 15% band in waves. They keep the planned numbers for the combined balance pass, as in
    F1 to F5, R1 and R2.

- **2026-12-13, R4** covers the first five Mythic Range heroes (Claude, on main): Conqueror,
  Hellene, Mad Robot, Storm Mutant and Metal Surfer, each with its base ultimate, passive and
  ascended passive data, after the owner's review of the Range heroes. No new engine parts.
  - **Kept looks, new rules:** Conqueror's Time Rift (3x to every enemy, Time stop for 1.5 s
    instead of 2, so 20% more damage taken while stopped; Temporal Acceleration: every other hero
    gets 3 energy when a hero uses its ultimate). Hellene's Blade Field (4.5x to every enemy, Bleed
    12% for 5 s and Moonless 20% for 4 s; Goddess of Death: when an enemy falls a blade strikes the
    enemy with the least HP for 150% and Moonless 8% for 2 s). Mad Robot's Annihilation Ray (18x at
    the enemy with the most HP instead of 8x, Armor break 25% for 5 s; Self-Upgrade: each ultimate
    gives 6% more damage and 2% faster energy for the battle, up to 5 times). Storm Mutant's
    Thunder Squall (9 bolts of 2.2x instead of 7 of 1.8x, Slow 25% for 3 s on each enemy hit;
    Lightning Storm: a strike on a random enemy for 120% every 3 s). The plan's text for Thunder
    Squall said every enemy in place is Slowed, but its priced data (and now the game) Slows each
    enemy hit; the text is fixed to match.
  - **New:** Metal Surfer's Power Cosmic (`PowerCosmic`, replacing the stand-in Barrage): crouched
    on his board he gathers the Power Cosmic, sparks streaming into his open hand where a cosmic
    orb swells, crackling with violet arcs. He kicks off in a flash and surfs low through the whole
    enemy line front to back, a comet tail growing off the back of his board and sparks dropping
    from it. As he reaches each enemy a blast leaps from his palm into it, with a starburst and a
    crescent of force rolling on past it (4x, Slow 30% for 4 s); the last gets a nova and the
    impact. Past the line he banks up and drops home. Herald: each enemy he finishes gives 5% more
    damage for the wave (up to 30%), and every enemy that falls gives him 6 energy.
  - **Sounds and titles:** Metal Surfer's basic attack is `atk_sonic_pulse`, Power Cosmic sounds
    `ult_mach_blitz` / `ult_energy_beam` / `ult_explosion_big`. His bond titles are proposals:
    HERALD / SENTINEL OF THE SPACEWAYS. The other four keep theirs.
  - **Art:** 7 new pieces for Metal Surfer from his own sheet (orb, spark, comet, blast, star,
    crescent, nova).
  - **Verification:** the TEST LAB on screen for all five against 1, 3 and 5 dummies (no errors),
    and videos of Power Cosmic, reviewed frame by frame. The first takes showed the orb on his chest
    (his pose's hand is further out than its box suggests: measured in Studio and moved) and a
    comet tail that trailed behind the board and only appeared a third of a second into the surf
    (its picture drew late): the tail now starts at the board's back and is made, hidden, during
    the charge, so it shows from the kick-off. Headless, on real waves and against enemies made 50
    times tougher: Time stop on every enemy, Temporal Acceleration's energy, Bleed and Moonless from
    Blade Field and Goddess of Death's strikes, the ray on the enemy with the most HP in 19 of 19
    casts with Armor break, and later rays about 6% stronger each (Self-Upgrade), Slow from Thunder
    Squall and Power Cosmic, Lightning Storm every 3 s, and Herald's 6 energy on a fall. The
    everything-on check (all 88 heroes in random teams of four with pets and origins, 25 battles,
    150 ultimates, no errors). The menu text for all five ultimates read right. Selene and StyLua
    passed.
  - **Balance** from the kit lab at level 1, three dummies / waves from wave 10: Conqueror
    0.86 / 0.81, Hellene 0.92 / 1.48, Mad Robot 1.14 / 1.01, Storm Mutant 0.95 / 1.02, Metal Surfer
    0.81 / 1.04. Conqueror is low in waves, Metal Surfer low on dummies, and Hellene high in waves:
    Goddess of Death chains (a blade that finishes an enemy sets off the next one), which the
    plan's price counted as one blade a fall. They keep the planned numbers for the combined
    balance pass, as in F1 to F5 and R1 to R3; Hellene's chain is the one to look at first there
    (a proposal: a short cooldown on the blade, or no blade from a fall the blade caused).

- **2026-12-13, R5** finishes the Mythic Range heroes. The three base kits and
  ascended passive blocks bring the total to 73 kits and 15 drafts. Senti Robot
  and Skull Rider have new audio mappings, bond titles and 14 verified effect
  pieces from the supplied sheets.
  - **Senti Robot** marks each enemy in place and sweeps Sentinel Beam from his
    chest through the line for 5x, Armor break (20% for four seconds) and Seal
    (three seconds). Every fourth attack, Target Lock hits the line for 50%
    of attack (60% ascended) and Seals the highest-HP enemy for two seconds.
  - **Skull Rider** opens Penance Stare on the highest-HP enemy for 14x with
    Burn (20% per second) and Despair (25%) for five seconds. The chain lashes
    each other enemy in place for 2x. The menu now identifies the main target.
    Hellfire burns on attack (8% per second for four seconds) and hits every
    enemy in place for 1x when a Burning enemy falls (1.2x ascended).
  - **Mind Professor** keeps Mind Lock and its scene. The wave deals 1.5x,
    holds for 1.5 seconds and applies 20% Despair for four seconds. Bosses
    resist the hold and their special moves back by up to 1.5 seconds.
    Cerebro gives every hero 6% faster energy gain (7% ascended).
  - **Hellfire regression.** In a four-enemy fight an explosion defeated the
    fourth enemy before the chain reached it. The next splash hit emitted a
    second death for that enemy. BattleSim now checks that each target is
    alive at the time of its hit. The same setup recorded four deaths, and
    100 seeds produced no hits or repeated deaths after a defeat.
  - **Verification.** Tested one, three and five dummies in Studio, reviewed
    the five-dummy and wave 40 recordings and checked HP bars, cleanup and
    targeting. Verified primary-only effects, every fourth shot, team energy,
    menu text, boss resistance and both passive tiers. Ran waves 39 and 40
    solo and 22 regression battles with all heroes, drafts and pets. Rojo,
    Selene and StyLua passed.
  - **Balance.** Level 1 ratios on three dummies and waves starting at 10 were
    Senti Robot 0.97 / 0.86, Skull Rider 0.93 / 1.27 and Mind Professor
    0.89 / 0.72. All three are in range on dummies. Skull Rider is high and
    Mind Professor low in waves. Kept the approved values for the combined
    balance pass.

- **2026-12-13, R6** finishes the Secret Range heroes. The hero worktree now
  has 75 kits and 13 drafts. R7 was built separately on main.
  - **Professor Magnet** keeps the approved Iron Sphere scene. The front group
    takes 3.5x damage, a 1.5-second hold and 20% Armor break for five seconds.
    Master of Magnetism reduces ranged enemy damage to all heroes by 15%.
    Every fourth attack sends shards for 30% of attack to each enemy in place.
    The shot, impact and shards use the new sheet.
  - **Red Witch** casts Chaos Hex. The red portal opens over the battlefield
    and magic erupts under each enemy on screen for 3.5x damage, a one-second
    hold and one four-second curse. Chaos Magic has a 25% chance on each attack
    to curse the target for three seconds. Enemies with at least two debuffs
    take 12% more damage from all heroes. The two rolls and menu descriptions
    share the same pool of Weaken, Slow, Armor break, Blind and Seal.
    `price.py` now includes the plan's 7.3 points for Chaos Hex's curses.
  - **Checks.** All 15 new images loaded. Reviewed one, three and five targets
    in Studio, with recordings of five targets and wave 40. Confirmed scene
    cleanup, HP bars, shard projectiles and one eruption per target. Verified
    both team effects, front reach, status strengths and durations, boss hold
    resistance and menu descriptions. In 100 seeded casts, all 400 on-screen
    targets got exactly one curse, including those entering. No off-screen
    target received one. The passive triggered on 259 of 1,000 attacks.
    Solo waves 39 and 40 and 22 regression battles with all 88 heroes,
    remaining drafts and pets ran successfully. Rojo, Selene and StyLua passed.
  - **Balance.** Level 1 damage ratios on three dummies and waves starting
    at 10 were 0.87 / 0.65 for Professor Magnet and 0.97 / 0.78 for Red Witch.
    Both pass the 15% tolerance on dummies and fall below it on waves. Kept
    the plan's values for the combined balance pass.

- **2026-12-13, R7** covers the two Divine Range heroes (Claude, on main): Dr Demise and Onslay.
  Codex was building R5 in its own worktree at the same time, so R7 went first; with it main has
  72 kits and 16 drafts. Divines don't ascend, so neither has ascended blocks.
  - **Dr Demise, kept look, new rule:** Emerald Hex becomes Doom's Judgement. Its scene is unchanged
    (the owner's review: good already, no Big rework). It now uses `shape = "Screen"`, so it also
    reaches enemies still walking in. Each enemy takes 5x, Weaken 30% for 5 s and Seal for 4 s (no
    specials). His passive is Sorcery and Science: debuffs can't touch him, +3% crit chance, and
    his attacks alternate between Weaken 15% for 2 s on the target and 50% more damage.
  - **Onslay, new (Big):** Psionic Cataclysm (`PsionicCataclysm`, comic word VWHUMMMM-KRSSSH!)
    replaces the stand-in Barrage. He holds his ultimate pose while the screen washes red and
    violet. A spiked ring closes on the gem in his chest, and psionic shards stream into it while
    it swells. A huge psionic eye opens in the sky over the battlefield. Three psionic waves, each
    nearly as tall as the screen with a faint echo behind, leave his chest one after another. They
    sweep to the right edge while the wash pulses darker. As a wave reaches an enemy, a crushing
    crescent and a burst break over it (that pass's hit). The third wave is the impact. Then a nova
    flares over each enemy, the eye narrows shut and the wash lifts (about 2.9 s). The rule is
    `shape = "Screen"`, `hits = 3`, 2.2x a pass and Despair 20% for 5 s on each enemy hit. Psionic
    Dread (`DespairStops`, built in the variety pass) means an enemy in Despair can't charge its
    special at all while he stands, and his ultimate deals 8% more.
  - **"More waves"** needed no new engine code. F7's `Screen` shape already repeats its pass
    `hits` times over the same screen snapshot. `price.py` didn't count the extra passes, so it
    read Onslay at 0.60 and Athena's Sword Sun at 0.53. It counts them now: Onslay 1.12, Athena
    1.12, Dr Demise 1.11. `kits.py doc` also refreshed the plan's stale "Now" lines for Dr Squid,
    Saber and the four Divine Fighters.
  - **Sounds and titles:** Onslay's basic attack is `atk_sonic_pulse`. Psionic Cataclysm uses
    `summon_charge_big` / `ult_psychic_wave` / `ult_explosion_big`. His bond titles are proposals:
    PSIONIC STORM / THE ONSLAUGHT.
  - **Art:** 8 pieces from his own sheet: wave (part 64), eye (69), core (92), ring (87), crush (50),
    burst (53), nova (88), shard (100). The first take had the waves at 4.6 heights, which cut
    their tops off at the screen's edge. It also had a large flash where the eye opens, which hid
    the eye. The wave is now 3.6 heights, with its bottom just below the feet, and the eye is 2.8.
    Both were uploaded again. The flashes are smaller.
  - **Verification:** the menu text for both ultimates and passives reads right. The TEST LAB ran
    both heroes against 1, 3 and 5 dummies with no errors (Dr Demise 1 hit per dummy, Onslay 3).
    There are two videos of Psionic Cataclysm, reviewed frame by frame. Headless fights ran from
    wave 39 with Demise on 40, each hero alone, unkillable, on 3 seeds. Every enemy still standing
    after a Doom's Judgement had Weaken and Seal, including the boss in all 4 of its casts. Enemies
    walking in were hit too. Every enemy hit by Psionic Cataclysm took 3 passes and had Despair. In
    Despair, with Onslay up, no special timer moved over 444 enemy steps. Over 4 seeds Dr Demise
    took no debuffs at all, while Onslay and Mind Professor took Blind, Bleed, Armor break, Seal and
    Despair from the same waves. The everything-on check ran 22 battles: random teams of four with
    the 16 remaining drafts, pets and origins, R7 in 15 of them, 600 ultimates and specials, no
    errors. Selene and StyLua passed. Not on screen: a boss fight (the TEST LAB has no boss, and the
    test save's team doesn't include R7).
  - **Balance** from the kit lab at level 1, three dummies / waves from wave 10: Dr Demise
    0.93 / 0.72, Onslay 0.99 / 0.62. From wave 25: Dr Demise 0.71, Onslay 0.50, with Athena 0.78
    and Symbiote Father 0.98 alongside. Both are below the 15% band in waves. The worth of their
    Weaken, Seal and Despair depends on the enemy living through them. Waves kill fast, so most of
    it goes unused. The lab doesn't price Psionic Dread's stopped specials at all. They keep the
    planned numbers for the combined balance pass, as in F1 to F5 and R1 to R4. Onslay is the one
    to look at first there. A proposal: move some of Despair's budget into damage, for example
    2.6x a pass.

- **2026-12-13, S1** adds the five Rare and Epic Supports, including their ascended
  passive blocks. Wung and Enigma have new scenes, audio mappings and bond titles.
  All 15 new effects from the three supplied sheets loaded in Studio.
  - **Nicholas Furios** keeps Field Orders. Every hero attacks 20% faster for
    four seconds and the other heroes get 10 energy. Marked Target grants 10
    starting energy to everyone and applies Armor break for three seconds
    (8%, or 10% ascended).
  - **Empathy Alien** keeps Empathic Bloom's 18% team heal and four seconds of
    3% Regen. Soothe gives three seconds of 3% Regen below 40% HP, with a
    separate ten-second cooldown for each hero. Every ten seconds (eight
    ascended), she holds the highest-HP enemy for one second or delays a
    boss's special.
  - **Shukri** keeps the Pulse Overdrive scan. Translucent hex domes follow
    each ally over the sprite and below the HP bar through the impact flash.
    Each hero gets 25% Might for five seconds and a Shield worth 10% of max HP
    for up to ten seconds. Kimoyo Tech gives the lowest-HP hero a 10%
    Shield every eight seconds and increases team ultimate damage by 5%
    (8% ascended).
  - **Wung** casts Shield of the Seraphim. The translucent golden dome covers
    the team from the foreground. Its ring stays on the ground. The ward grants
    20% Guard for four seconds. The cleanse removes every debuff on living heroes
    before the 10% heal so Moonless cannot block it. Ward of Kamar-Taj grants the
    lowest-HP hero 2% Regen for three seconds every five seconds. The ascended
    ward also clears one debuff. Both use the same status removal logic.
  - **Enigma** sends four Fishbowl Drones for 2x damage each. They can hit
    the same enemy repeatedly. Smoke Weakens every enemy on screen by 25%
    for four seconds, including enemies missed by the beams. Smoke and Mirrors
    Blinds on attack for two seconds (15%, or 20% ascended).
  - **Verification.** All 16 Studio cases passed. Checked menus, individual
    and team formations against one, three and five dummies, solo waves 39
    and 40, and a wave 40 boss cast by each hero with an injured team.
    Reviewed both recordings for effect placement, HP bars and cleanup.
    The 22 regression battles covered all 88 heroes including eight drafts.
    Selene, StyLua and Rojo passed.
  - **Balance.** The kit lab now preserves starting energy when it adds a
    random initial charge. Both pricing tools count the plan's two points for
    Wung's cleanse. Level 1 ratios on three dummies / waves from 10 were
    Nicholas Furios 0.89 / 0.87, Empathy Alien 0.95 / 0.90, Shukri 0.83 / 0.96,
    Wung 0.92 / 0.99 and Enigma 1.00 / 0.94. All five passed on waves.
    Only Shukri fell below the 15% tolerance on dummies.
    Kept the approved values for the combined balance pass.

- **2026-12-13, S2** adds four Legendary and Mythic Supports and both tiers
  of their passives. All 23 updated effects loaded in the local Studio test.
  - **Deceptive God** keeps Trickster's Mirage. His double uses the new
    green clone, and allies get copies of their own poses. All enemies on
    screen receive 50% Blind for five seconds. Mischief applies 30% Blind
    to one random enemy for three seconds every five seconds (four ascended).
  - **Stretchy Hero** uses the redrawn body wall for Elastic Wall. The team
    heals 5% and gets 35% Guard and 30% Reflect for five seconds. Rubber Body
    gives the team 15% Reflect (18% ascended). Only Stretchy Hero gets half
    duration on Stun, Freeze and Slow.
  - **Sorcerer Hero** restores each hero's HP from five fighting seconds ago
    if it was higher, revives recent falls and gives 10 energy to other heroes.
    Time Loop uses wave-opening HP during the first five seconds. Teams with
    a rewind keep HP changes for the current window and reset them each wave.
    The bars refill as green rings turn backwards. Eye of Agamotto saves one
    hero per wave at 1 HP with two seconds of Undying. It reduces incoming
    damage for the team by 3% (4% ascended).
  - **Jean Gravy** has a new Phoenix Force scene, bond titles and audio mapping.
    The phoenix heals living heroes by 15%, revives the earliest fallen hero
    at 40% HP, applies 25% Guard to the team and Burns enemies on screen for
    15% of attack per second. Both statuses last five seconds. Rebirth reduces
    damage on the weakest hero by 20% (25% ascended), Burns on attack and
    revives Jean once per battle after three seconds at half HP.
  - **Revival order.** The Phoenix pet still picks the most recent fall.
    Skills, passives, ultimates and wave clears share the revival path, which
    cancels pending self-revives without spending them. Wave clears preserve
    energy. Combat revivals start at zero before any additional energy grants.
  - **Verification.** All 19 Studio cases passed. Tested one, three and five
    dummies, solo waves 39–40 and 22 regression battles with all 88 heroes
    including four drafts. In wave 40 recordings with two staged falls,
    Time Loop restored both heroes and Phoenix Force restored the first.
    Both skills also revived allies in each of 12 seeded wave 80 tests with
    normal combat deaths. Checked effect placement, HP bars, cleanup and
    menu text. Selene, StyLua and Rojo passed.
  - **Balance.** The kit lab uses the plan's estimates for HP rewind and
    revivals. Level 1 ratios on three dummies / waves from 10 were Deceptive
    God 0.92 / 0.83, Stretchy Hero 0.75 / 0.85, Sorcerer Hero 0.85 / 0.81
    and Jean Gravy 0.85 / 0.87. Stretchy Hero is low on dummies, which
    never attack. Deceptive God and Sorcerer Hero are low on waves. Kept
    the plan's values for the combined balance pass.

- **2026-12-13, S3** adds the two Secret Supports, the last hero batch. Codex
  built the kits and the scenes; it hit its usage limit before the upload, and
  Claude did the upload and the checks.
  - **Invisible Hero** casts Force Fields: every hero gets a field of 30% of
    its max HP for six seconds, and every enemy on screen is Blinded 25% for
    four seconds. Unseen gives the team a Shield of 14% of max HP at each wave
    start, makes her Shields 10% stronger, and keeps enemies off her while
    another hero stands. The scene is redrawn on her new sheet: a lens of light
    between her palms, a dome over the team and a flare across the enemies.
  - **Oracle** keeps Radiant Aegis (30% Might and 30% Guard for the team for
    six seconds), redrawn on her new sheet: a spark from the gem, a column and
    a great halo behind the team. Foresight gives any hero 10% Might for four
    seconds when it uses its ultimate, and the team's ultimates deal 6% more.
  - **The art:** 26 pieces cut from the redrawn sheets and uploaded (map in
    `build/s3-uploads.json`). `SpriteSheets.luau` changed only these two
    heroes: the worktree's sprite cut of 07:36 had left Ebony Mao, Electric
    Hero, Gamble, Metal Surfer and Zapper Hero without their ultimate pieces,
    so the module wasn't regenerated whole there. After the merge into main
    every sheet was cut again and `build.py luau` wrote the same module.
  - **Verification.** In three seeded fights from wave 20 (a playtest's
    server, modules matching the files on disk): every Force Fields cast gave
    every hero a field of 33% (30% and the 10% from Unseen) and Blinded every
    enemy on screen (20 of 20 casts); each wave opened with a 15.4% Shield on
    every hero; no enemy targeted her while another hero stood. With Oracle,
    all 51 casters had Might after their ultimates (10% from Foresight, or 30%
    inside Radiant Aegis); with Shukri in her place, 25 of 51 did. In the TEST
    LAB (three dummies, the team behind), one video each: Force Fields (lens,
    dome over the team, ripple and flare across the enemies, a shell left on
    each hero) and Radiant Aegis (spark, column, halo, gold wash, a badge and
    ring on each hero) played with every new piece showing and no errors.
    Selene and StyLua passed.
  - **Balance.** `kits.py check`: 88 kits, none off by more than 15% (Invisible
    Hero 1.03, Oracle 0.96). Level 1 ratios on three dummies / waves from 10
    were Invisible Hero 0.89 / 0.94 and Oracle 0.84 / 0.76. Oracle reads low:
    the lab's stand-ins get little from Might and a 6% ultimate bonus. Kept the
    plan's values for the combined balance pass.

- **2026-12-13, merge.** Codex's worktree (R5, R6, S1 to S3) joined R7 and G3 on main: all 88
  kits, no drafts left in `PassiveDrafts.luau`. The conflicts kept both sides. Every sheet was cut
  again and `build.py luau` wrote the same `SpriteSheets.luau` as the merge. `kits.py doc`
  refreshed the "Now" lines for Codex's batches; 88 kits, none off by more than 15%.
  - **Regression in the main place** (all 237 scripts matched the files on disk): 22 headless
    battles, all 88 heroes in teams of four from waves 10, 25 and 39, with pets, origins and the
    ten gear abilities worn (auto, unkillable, 60 s each): no errors, every gear ability fired.
    84 heroes cast in those fights; the other four (Rock Hero, Cold Soldier, Stinger Hero, Red
    Witch) cast 6 or 7 times each when fought alone. The TEST LAB fired every hero's ultimate
    against three dummies with the team behind: 88 of 88, no errors or warnings on the client.
    StyLua, Selene and a Rojo build passed. The gear and pet scenes weren't played on screen again:
    Codex's batches didn't touch their code (only an optional field in `FighterScene`).
- **2026-12-13, Big set pieces** for Dr Demise (Doom's Judgement) and Professor Magnet (Iron
  Sphere), at the owner's request after their looks were first kept. Scenes only: kits, numbers and
  scene kinds unchanged. 34 new pieces; TEST LAB against 1, 3 and 5 dummies with no errors, one
  video each. Details: `PLAN.md`, "Heroes: Big set pieces for Dr Demise and Professor Magnet".
- **2026-12-24 and 25, new heroes N1 to N7:** 28 more heroes and their ascended forms (Sentri, a Divine, has none), merged into main 2026-12-25. The kits, the new engine
  parts and the tests are in [NEW_HEROES.md](NEW_HEROES.md).
- **2026-12-29, Story Act 3's heroes, batch S3-4:** Morphique, Bokpai, Arkangel, Absorbing Guy and Rama Tit with their
  ascended forms, built and tested in Studio. Kits, balance table and tests: [ACT3_HEROES.md](ACT3_HEROES.md).
- **2026-12-29, batches S3-5 and S3-6:** the other 11 (Bladetooth to Mole Guy & Gaginto), same page. New: `Ultimate.alone`, an
  InPlace ultimate that hits an enemy standing alone several times. After adding an ascended ultimate for a whole line, compare its
  boss time with the base form's at +5: it shouldn't be slower.
