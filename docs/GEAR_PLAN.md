# Gear plan: stats, passives and abilities

Claude's plan for the gear pieces: 81 (2026-12-12), 82 since the owner added Reptile's Scaly Plate to chapter 9, 122 with Boss Rush's 40 (2026-12-13, "Boss Rush" below), 152 with the Origin Boss's 30 (2026-12-14, built in
batch O5; "Origin Boss" below), 170 with the World Boss's 18 (2026-12-14, designed in batch W2, built in W6;
"World Boss" below), 190 with the Raids' 20 (2026-12-15, designed in batch RD2, built in RD5; "Raids"
below), 253 with story Act 2's 63 (2026-12-24; "Story Act 2" below), and 268 with the 15 from when chapter 9 was split
in both acts (the same day; "Chapters 9 and 10" below). Ten Rares were then taken out of Act 1 and ten added to
Act 2, so it's 268 again (the same day; "Three Rares a chapter" below). Story Act 3 adds 80, of which 70 are in the game
(2026-12-29; "Story Act 3" below). It covers each piece's stats, its passive, and the Mythic (and rarer) pieces' abilities. The owner took the gear design off Codex and gave it to Claude. This plan
replaces Codex's design in `docs/GEAR_CONCEPTS.md`, which is kept for the record.

**Built so far** (2026-12-13): the stats, the passives and the abilities in battle, build steps 1 to
3 (see "Build order"), and step 4: the ten abilities' scenes (batches G2 and G3).

The numbers are in `tools/gear/gear_plan.py`:
- `python tools/gear/gear_plan.py` checks every piece against its budget.
- `python tools/gear/gear_plan.py doc` also rewrites this file's generated parts: every piece, the
  abilities, the stat counts, the stats by rarity and the full-set table.

## Decided

1. **Claude designs the gear's passives and abilities**, as it does the hero kits (owner,
   2026-12-12: "Claude").
2. **A piece's passive is worth half the piece's points** (owner: "Half its stats"). Codex's were
   worth all of them, so a Mythic piece's passive (30 points) was stronger than a Mythic hero's own
   (24), and a hero wears three pieces.
3. **One ability square per Mythic, Secret or Divine piece** (owner: "One per Mythic+ item"). A hero
   wearing three such pieces has three squares.
4. **Mythic and rarer pieces have unique abilities,** not just passives (owner).
5. **Every stat in the game is used** (owner: "the passives are not applied to every stat we have").
   The stats panel has ten: HP, ATK, SPEED, CRIT, CRIT DMG, ENERGY, SPECIAL, LIFESTEAL, DEFENSE and
   DODGE.
6. **The plan is approved** (owner, 2026-12-12: "Approve it").
7. **More variety** (owner, 2026-12-12: "I just want more variety overall", after seeing that 23 of
   the 30 weapons fired on "every Nth attack"). Claude redid 44 passives on new triggers, each on its
   old budget:
   - dodges (5 pieces);
   - other heroes' ultimates (3);
   - any enemy falling, or one it hit (4);
   - a chance on each attack (3);
   - a crit (6);
   - the first hit on each enemy (5);
   - Elites and Bosses, Poisoned or Burning enemies;
   - a stack on the same target;
   - the first seconds of a wave, the seconds after its ultimate;
   - another hero dropping low;
   - once-a-wave saves from falling;
   - hits halved, debuffs ended and random curses.

   Every Nth attack is now 7 of 30 weapons (it was 23). In all, the 81 passives use 19 kinds of
   trigger, and no slot leans on one kind.
8. **A hero's own gear complements the hero, it doesn't copy it** (owner, 2026-12-12, the variety
   pass in `docs/VARIETY_AUDIT.md`, reviewed with Codex's Astra). Worn on that hero, a copy only
   doubled one trick up. 17 passives changed (Radio Check, Last Plate, Parry, Bullet Catch, Field
   Directive, Stacked Deck, Pin Down, Resonance, Thick Hide, Arc Relay, Panel Reset, Carapace Snap,
   Mirror Trick, Nerve Drain, Wrong Silhouettes, Extra Hands, Negative Edge), so did six abilities
   (Protection Racket, Dead-Stop Piston, Spiked Plates, Circuit Breaker, Four-Point Lock and Buzzsaw
   Flyby), and three names used elsewhere were changed (Dig In, Armor Plated, Tremor).
9. **Origin Boss gear** (owner, 2026-12-14, `docs/ORIGIN_BOSS.md`): anyone can wear it, and on a hero
   of the piece's origin its passive is 25% stronger.
10. **Settled before** (owner, 2026-12-10 and 11, in `GearConfig`):
   - every piece has stats and rolls a grade;
   - a piece's act doesn't make it stronger;
   - POWER UP, LIMIT BREAK, REFORGE and CRAFT work as they are now (REFORGE until item 11).
11. **Stats by rarity, and a reforge that rolls them** (owner, 2026-12-22): Rare 1 stat, Epic 2,
    Legendary 3, Mythic 4, Secret 5 and Divine 6. "Right now reforge doesn't really do anything except
    up a %; I want it to have a bit of randomization in it as well for different numbers." Asked, the
    owner chose:
    - **"Numbers and extra stats":** the main stat stays, and a reforge changes every number and which
      extra stats the piece has;
    - **"Same total as today":** a piece is worth what it was, split over more stats. (Legendary and rarer
      pieces then came out up to 6% lower in POWER, so they got a few more points the same day, on the
      owner's "fix whatever u need": "Stats and rolls".)
    - **"No lock for now":** nothing keeps one stat through a reforge.

    How it works is in "Stats and rolls" below.
12. **Locking gear** (owner, 2026-12-28): "lock and unlock their gears to prevent accidentally auto
    selling multi selling, or using them as Limit Break materials [...] excluded from all selling and
    material selection options until manually unlocked." (Item 11's "no lock" is about one stat; this
    locks the piece.)
    - **LOCK / UNLOCK** is in a piece's details in the BAG and in a hero's gear picker. A locked piece has
      a padlock in both, and in the GEAR screen (`MenuKit.lockBadge`).
    - **A locked piece can't be** sold, ticked by MULTI SELL (a rarity's button skips it and doesn't count
      it) or used up by a limit break. **It can still be** worn, powered up, limit broken and reforged, and
      stays locked through all of it.
    - **Trades and the Auction House are blocked too** (asked, the owner chose "Keep it blocked",
      2026-12-28). A locked piece can't be offered or listed until it's unlocked, and one locked during a
      trade stops that trade ("ITEMS CHANGED. PLEASE TRADE AGAIN.").
    - **The server decides:** `GearSave.locked` (true or nothing, so older saves load unlocked), set by
      `Armory.setLocked` (Gear remote, "Lock"). `GearUpgrade.canSell`, `GearUpgrade.spareCopy` and
      `Tradeable.list` are the three rules, and the menus read the same ones. Any new way for a piece to
      leave a save must check one of them.
    - AUTO SELL only ever sells new drops, which are never locked.
    - **Tested in Studio:** `tools/tests/GearLock_Test.luau` (8 tests), and on screen on PC and on the
      smallest phone, with requests the server must refuse.

## What changes

- **Stats.** The pieces only gave six stats; CRIT DMG, SPECIAL, LIFESTEAL and DODGE weren't on any
  piece. Now each stat goes where it fits the piece, as "Stat counts" below shows (since 2026-12-22
  as the piece's main stat or its favored extra, "Stats and rolls"):
  - CRIT DMG: on hammers, blades and fists;
  - SPECIAL: on energy weapons and rings;
  - LIFESTEAL: on the symbiote, the demon mask and the dark blade;
  - DODGE: on light armor, boots, wings and illusions.

  Every piece is still worth 1.3 times its points (a little more from Legendary up since 2026-12-22). A weapon is still mostly attack and an armor mostly
  HP.
- **Passives.** Codex's 81 passives came before the game had its shared status effects and the
  passive engine (`Passives`, `PassiveRunner`), so they made up their own "weakened", "vulnerable"
  and "three ticks of burn". They're redone at half strength, with the game's effects:
  - buffs: Might, Guard and Haste;
  - debuffs: Weaken, Armor break, Blind, Slow, Seal and Despair;
  - damage over time: Burn, Bleed and Poison;
  - holds: Stun;
  - also shields, heals, energy, lifesteal and dodge.

  Every passive can be built on the passive engine (see "What the engine needs"). Some keep Codex's
  name and idea with new numbers; 44 were redone later for variety ("Decided", item 7).
- **Abilities.** Each of the ten Mythic pieces has its own ability, with a look.

## Stats and rolls

Built 2026-12-22 (`GearConfig`, `GearRolls`, `GearStats`; "Decided", item 11). The numbers and the
points marked * are Claude's proposals.

<!-- STATS START -->

| Rarity | Stats | Main stat | Each extra stat | In all |
|---|---|---|---|---|
| Rare | 1 | 13.0 points | none | 13.0 points |
| Epic | 2 | 14.6 points | 4.9 points | 19.5 points |
| Legendary | 3 | 17.8 points | 5.9 points | 29.7 points |
| Mythic | 4 | 20.6 points | 6.9 points | 41.1 points |
| Secret | 5 | 24.6 points | 7.5 points | 54.7 points |
| Divine | 6 | 25.6 points | 7.7 points | 63.9 points |

<!-- STATS END -->

- **In all** is the best roll at +0: `GearConfig.STAT_TOTAL` times the rarity's points. A point is 1%
  attack or HP, and other stats as `GearConfig.POINT` says.
  - Rare and Epic stay at 1.3 times, as before. Legendary is 1.35, Mythic 1.37, Secret 1.44 and Divine
    1.39*, so an average full set gives the POWER it did before. Rarer pieces have more of their points in
    stats that POWER counts for little or nothing, such as special and energy gain.
- **The main stat** is fixed: ATK on every weapon, HP on armor, and the piece's own on an accessory.
  - *Street Fighter Jacket has DODGE instead of HP. It's Rare, so it's its only stat, and its passive starts with a
    dodge, which no hero has without gear.
  - *It's worth less of the total the rarer the piece is, but always more points than the rarity
    below's.
- **The extra stats** are random, each a different one, from what the slot can have*: weapons no
  DEFENSE or DODGE, armor no CRIT DMG or SPECIAL, accessories any of the ten.
  - *Each piece has a **favored** extra, its old second stat, 3 times as likely as each other one. The
    item tables below show it.
  - *Four pieces **always** have DODGE among their extras, for passives that need a dodge: Jobmaster's
    Shield, Condor's Mechanical Wings, Immortal Warlord's Battle Armor and Eternal Galaxy Armor.
- **Every stat has its own roll**, from half its value to all of it. The piece's quality (and so its
  grade) is the average of its rolls, each counting by its points. So two pieces of the same quality
  are worth the same, with different numbers: a grade A piece can have one stat near its best and
  another near its worst. A quality near 0% or 100% leaves little room, so those rolls are close
  together.
- **REFORGE** picks a grade by its odds, a quality in it, then new extras and new rolls. The odds, the
  ore and the S pity are unchanged. The player keeps the old piece or takes the new one, stats and all.
  A Rare piece only has its main stat, so its reforge changes that one number.
- **AUTO REFORGE** still aims for a grade: it keeps a roll with a better quality, with that roll's
  stats.
- **Older pieces** keep their grade and level. The first time a save loads, each gets the extras and
  rolls its piece and quality give (`GearRolls.roll` always gives the same ones for the same piece and
  quality). Trades and auction listings carry a piece's rolls; older listings get theirs the same way.

## The rules

- **Numbers are at the best roll** (quality 1, the top of S; "best S" in the tables). Grades go D
  to S, as pets' do (owner, 2026-12-12: the X grade is gone). A piece's grade scales its passive and
  ability as it scales its stats: from half at quality 0 to all of them at quality 1 (`GearStats.strength`).
  - The grade scales **strengths**: damage, heals, shields, energy, an effect's size and a hold's
    length (Stun, Seal).
  - It doesn't scale **counts** ("every 4th attack", how many hits), HP thresholds, how long an
    effect lasts, once-a-wave limits or cooldowns.
- **Power up (Claude's proposal):** a piece's level (+1 to +10) raises its stats only, not its
  passive or ability, which stay at its grade. Levels are the stat grind, and this keeps the
  full-set table below true.
- **Budgets:**
  - A passive is worth half its piece's points: Rare 5, Epic 7.5, Legendary 11, Mythic 15 (Secret 19
    and Divine 23, when those pieces exist).
  - An ability is worth 4.5 BP every 12 s round for a Mythic piece (Secret 5.5, Divine 6.5), Claude's
    proposal. That's about a fifth of a Mythic hero's ultimate (21 BP), so three Mythic pieces add
    about two thirds of an ultimate a round. One use is worth that times its cooldown over 12 s.
  - Each may be up to 15% off its budget either way. All 82 passives and all ten abilities are within
    it.
- **Priced with the kit plan's price list** (`docs/KIT_PLAN.md`, "How a kit is priced"): BP is
  damage in multiples of the wearer's attack, and 4.5 points are 1 BP a round.
  - **At its best wearer:** a defensive piece is priced as if a Tank wears it, an attacking one as if
    a damage dealer does, so no wearer makes it too strong.
  - **The typical round** is 12 s, with:
    - 10 attacks, 1.5 of them crits;
    - 8 hits taken by the front hero;
    - 0.8 enemies finished;
    - one ultimate and one wave;
    - the front hero below 50% HP for 30% of the round.
- **Stacking:**
  - A hero's three pieces all work, alongside its own passive, its ultimate and the pet.
  - Two heroes can wear copies of one piece, and each gets its effects. A team effect from the same
    piece counts once.
  - Stacks and once-a-wave limits start over each wave. Counters ("every 4th attack") run across the
    battle and count all the hero's attacks or hits, as its own passive's do (built that way,
    2026-12-12: the plan first had them start over each wave).
- **Every passive works for any wearer.** One that triggers on hits taken works best on a Tank or a
  Fighter in front, since enemies attack the nearest hero.
- **Abilities in battle** (Codex's rules, kept):
  - Each Mythic or rarer piece a hero wears has its own small slot on the top edge of the hero's
    card, from its left corner (the owner's sketch, 2026-12-13; a hero without one shows none).
  - **MANUAL:** the ability waits there until tapped. **AUTO:** it fires by itself when it's ready
    and has something to do.
  - It doesn't pause the fight: the wearer plays a 1 to 2 s scene while the battle goes on.
  - **Its cooldown:**
    - it charges from the start of each battle;
    - it runs only while enemies are on screen and no ultimate cut-in is playing;
    - it carries over from wave to wave;
    - it waits while the wearer is down.
  - In AUTO, a hero with more than one ready ability fires them in order: weapon, armor, then
    accessory.
  - **How it was built** (2026-12-13, Claude's proposals where the rules above didn't say):
    - A ready ability fires once its wearer is free: standing in its place (not mid-dash), able to
      act, not Sealed, with an enemy in reach, no ultimate still playing out, and 1.5 s after its
      own last ability (`ABILITY_SCENE`, the room for G2's scenes).
    - The server applies its effects at once and the wearer keeps fighting. The screen holds back
      each hit and status until the scene reaches that fighter, as it does for a pet's skill (G2); an
      ability with no scene yet shows them at once.
    - A tap counts only on a ready square, then fires as soon as the wearer is free.
    - The TEST LAB doesn't run abilities (it's for ultimates and pets).

## Gear and hero stats

The owner wants the planned hero stats (`docs/KIT_PLAN.md`) to account for gear. The proposal, by
Claude:

- **The power ladder holds in the same gear.** Gear raises a hero by shares (+20.6% attack), and its
  passives and abilities scale with the wearer's attack. So a Divine hero in a given set is still
  about 2.79 times a Rare hero in the same set. Heroes' base stats don't change for gear: the stats
  step (`kits.py stats`) writes the ladder as it is.
- **What a full set adds,** for a Rare hero against the same hero with no gear, in damage a round
  (the kit plan's measure):

<!-- SETS START -->

| Full set (3 pieces at best S) | At +0 | At +10 | Of that, passives and abilities |
|---|---|---|---|
| Rare | 1.35x | 1.59x | +12% of a round |
| Epic | 1.57x | 1.95x | +18% of a round |
| Legendary | 1.91x | 2.56x | +27% of a round |
| Mythic | 3.18x | 4.51x | +85% of a round |

<!-- SETS END -->

- **What that means:**
  - A Rare hero in a full Mythic +10 set deals more than a Divine hero with no gear (2.79x).
  - Rarity sets the ceiling; gear is the grind. The Mythic step is big because each Mythic piece
    adds its ability as well.
  - **If gear should weigh less,** these are the dials:
    - `LEVEL_GAIN` (a +10 piece has double its stats);
    - the ability budget;
    - `PASSIVE_SHARE`.
- **The story re-check** (the kit plan's build order, step 6) tunes each chapter's enemies to the
  gear the chapters before it drop.

## What the engine needs

1. **More than one passive per hero** (built): `PassiveRunner.setup` puts the hero's own blocks and
   its pieces' in one list, each block with its own state. A gear passive that fires says its own
   name over the hero.
2. **Grade scaling** (built): `Passives.scaled`, used in battle and in the gear picker.
3. **Small additions** (built):
   - a Crit block once a wave (Center the Sight, Peak Charge);
   - crit chance from a passive (Bared Teeth, Cold Start, Dive Sight);
   - energy charge from a passive's stack (Charge Ramp);
   - a stack of less damage taken (Load-Bearing Frame);
   - effects on the front enemy, every enemy behind the target, the enemy with the most HP and every
     enemy in place (Collect on Contact, Bore Charge, Overexposed, Diamond Due);
   - repeated hits said once ("..., 4 times");
   - a random curse on the attacker after a dodge (Mirror Trick), and each curse's size in the text;
   - curses and "left at 10% HP" saves scale with the grade.
   The rest worked already (the hero passives use them): dodges, other heroes' ultimates, any enemy
   falling, chances, hits halved, debuffs ended, saves from falling, a charge on the next attack,
   stacks on the same target, the first seconds of a wave and the seconds after an ultimate.
4. **Abilities** (built 2026-12-13, with five of the ten scenes):
   - a cooldown for each worn Mythic piece, and its square above the hero's card;
   - tapping a square (a new request to the server);
   - AUTO firing;
   - the ten abilities' rules, written with the passives' effects (`GearDefinitions`, `ability`),
     with one new target, every enemy on the screen (Blue Room);
   - their scenes (build step 4; built 2026-12-13, batches G2 and G3).
5. **The gear picker:** the PASSIVE line at the piece's grade is built. Its text comes from the
   numbers (`Passives.describe`), as the heroes' passives do, so its wording differs a little from
   this plan's. The ABILITY line (built 2026-12-13) gives the ability's name and cooldown; its full
   text at the piece's grade comes from `GearStats.describeAbility`, but there's no room for it in
   the picker yet.
6. **The stats** (built): the new weights in `GearDefinitions`.
7. **The Origin Boss pieces** (built 2026-12-14, batch O5):
   - `origin` on a `GearDefinition`, and the bonus: `GearStats.passiveStrength` is the grade's
     strength times `OriginBossConfig.ORIGIN_BONUS` (1.25) when the wearer's origin is the piece's;
     `PassiveRunner.setup` scales the passive by it (`Passives.scaled`), and the picker shows the
     passive at that strength with ORIGIN BONUS +25% after its name (on a hero of another origin,
     "+25% ON MYSTIC" in grey);
   - lifesteal in an aura (Prime Strain): `PassiveRunner.lifesteal` adds the standing heroes'
     lifesteal auras to each hero's own;
   - a curse on each enemy struck (Helix Curse): a `Curse` with `to = "Struck"` rolls one for every
     enemy the Strike before it hit.

   The rest was there: Timer stacks that last the battle, team stacks, auras of damage and damage
   taken, saves, Seals and shields. **Tested in Studio** (`docs/ORIGIN_BOSS.md`, "Done in O5").

## Build order

1. **Stats** (built 2026-12-12): the new weights in `GearDefinitions`.
2. **Passives** (built 2026-12-12): several passives per hero and grade scaling in `PassiveRunner`,
   the 81 passives as blocks, and the gear picker's PASSIVE line. `gear_plan.py` checks that the
   game's stats and passive names match this plan. **Tested in Studio** with headless fights:
   - every piece worn into a fight, with no errors;
   - each kind of trigger fires: attacks, hits, crits, kills, low HP, wave starts, timers and
     ultimates;
   - the stacks stop at their caps;
   - crit chance rises below 50% HP;
   - Grounded blocks Stun only;
   - Lock On crits the first attack on each enemy only;
   - first-crit passives fire once a wave;
   - grade D runs at half strength;
   - the save hands each hero's worn pieces to the battle.

   The picker's PASSIVE line was checked on screen.

   **The variety pass** (44 passives, 2026-12-12): every new passive's text was checked at the best
   roll and at grade D in Studio. The headless fights for the new triggers didn't run then: Studio's
   main place closed during the test.

   **The hero-gear pass** (17 passives and three names, 2026-12-12, "Decided" item 8), **tested in
   Studio** with headless fights: every piece worn in 27 battles (each hero in all three slots, the
   88 hero passive drafts on), no errors; and each changed passive does its effect against the same
   fight without it (Parry Weakens, Bullet Catch throws shots back, Tremor hits every enemy in place,
   Arc Relay zaps, Extra Hands Taunts and Regens). The menu text of the changed pieces was read back too.
3. **Abilities on the server and the HUD** (built 2026-12-13, batch G1): cooldowns, squares,
   tapping, AUTO and the ten rules. `gear_plan.py` checks the abilities' names and cooldowns against
   this plan. **Tested in Studio** with headless fights:
   - in AUTO all ten fire, and again about one cooldown later;
   - each one's hits, statuses, heals, shields and energy match its effects;
   - in MANUAL nothing fires by itself, a tap on a square that isn't ready is refused, and a tap on
     a ready one fires it;
   - grade D halves the strengths and Seal's length but not the cooldowns;
   - a fallen wearer's timer waits, and the TEST LAB runs none.

   On screen: six Mythic pieces on three heroes; the squares count down and glow when ready, a click
   fires that ability only, and AUTO fires the rest in order, with no errors.
4. **Ability scenes,** five at a time. The item sheets only have the pieces themselves, so effect art
   comes from heroes' and pets' sheets, or Claude draws simple stand-ins.

   **The first five** (built 2026-12-13, batch G2, in this plan's order). Each scene shows the piece
   itself (its gear icon) and borrows the rest from heroes' sheets, so nothing new was uploaded. The
   comic words are Codex's, from `GEAR_CONCEPTS.md`:
   - **Snap Decision** (SHIK-SHIK-SHANK!): the sai shows at the hand, then three spinning throws,
     each landing with Deathpool's slash, slash2 or x on its enemy (the hit and its Bleed).
   - **Protection Racket** (TAP-THOOM!): the cane drops and stands planted, with Bosspin Hero's star
     at its tip; Oracle's dome closes over each hero (the Shield); at THOOM, Bosspin Hero's ground
     blast and Oracle's glyph as a ring, then Sorcerer Hero's sigil on each enemy in place (the Seal).
   - **Bunker Buster** (KRAK-KOOM!): the gauntlets shake at the fists, then punch the ground: Insect
     Man's crack and wave run out, and Jugg Titan's crack and burst2 land on each enemy in place, the
     nearest first (the hit and the Stun); then the gauntlets fly at the enemy with the most HP and
     land with Jugg Titan's boom.
   - **Dead-Stop Piston** (CHNK-BAM!): the arm shows, Cold Soldier's rear and middle bands close on it
     and its latch locks (the Shield); then Cold Soldier's punch shape flies at the front enemy and
     lands with his punch flash and Insect Man's rings (the hit and the Armor break).
   - **Blue Room** (VZZZ-KLAK!): the fragment rises over the wearer with Red Skeleton's glint and
     flies over the enemies; Red Skeleton's cube grows to hold them all, a lattice flickers on each
     enemy, and it shuts with a burst on each and a ring (the hits and the Slow).

   **How it plays:** the server sends an `AbilityStep` event before each of the ability's effects
   and an `AbilityEnd` after the last, so the screen knows which hits and statuses belong to which
   effect. `BattleView` holds them back the way it holds a pet's skill (the shared code is
   `holdInStep` and `heldSteps`; the pets play as before), and the scene (`Client/Battle/Gear/`, one
   module per ability, listed in `AbilityScenes.luau`) lands each one when its animation reaches that
   fighter. Whatever it hasn't landed after 3 s lands then. The ability's name still shows over the
   hero too, with the comic word on the enemies (a proposal: the name says which ability fired).

   **Tested in Studio:** each of the five fired in a real fight (AUTO, and taps in MANUAL), and each
   played again paused with seven enemies, with each landing timed: every hit and status landed when
   its animation reached that fighter, the word showed once, no borrowed piece was missing, and there
   were no errors. Blue Room fired in a real fight with the Tesseract worn.

   **The other five** (built 2026-12-13, batch G3). The same way: the piece's own icon and pieces
   borrowed from heroes' and pets' sheets, nothing new uploaded. The words for the last three are
   Codex's from `GEAR_CONCEPTS.md`; for the first two, his words for Rino's and Electric's earlier
   abilities:
   - **Spiked Plates** (GRR-CLANK!): the exoskeleton shows over the wearer and two of Behemoth's
     plates slam shut on it from both sides, with Rino Hero's burst, Behemoth's hex over it (the
     Guard) and three of his chevrons rising over its head (the Taunt); then Behemoth's spikes
     bristle up off every hero's shoulders, nearest first, each with his glint (the Reflect).
   - **Circuit Breaker** (ZIKKA-ZAK!): the core crackles at the chest in Electric Hero's ring and
     arcs, then his bolt, stretched thick, joins it to the enemy with the most HP; his strike and
     burst land on it (the hit) and Sorcerer Hero's sigil stamps over it (the Seal). His sparks jump
     back from it to every other hero and flash on each (the energy).
   - **Four-Point Lock** (CLACK-CLACK!): the arms show on the wearer's back and lash out four times,
     front and back in turn: Dr Squid Hero's clamp shoots out low at the front enemy, his slam comes
     down on the back one, each with his burst (the hits); the last blow at each drags with his dust
     (the Slow). The word goes on the third.
   - **Buzzsaw Flyby** (VRRREEE!): the glider shows under the wearer's feet, then screams off low
     across the enemies with Toofs' wheel spinning on its nose as the saw and Green Imp's jet behind;
     Corve Glavius's crescent cuts each enemy as it passes (the hit). Past the last one it climbs and
     swings back, and Empathy Alien's sparkle shows on the wearer (the Haste).
   - **Black Graft** (SHLORP!): the armor shows at the chest with Symbiote Vigilante's splatter, a
     blob of it flies to each enemy in place, nearest first, and his tendrils whip up in front of it
     with his burst (the hit); then two of his tall tendrils rise on either side of the wearer (the
     Shield) with Empathy Alien's sparkle (the heal).

   **Tested in Studio:** all five fired in a real fight from taps in MANUAL, on two heroes wearing
   them, with no errors. One video per scene was checked frame by frame, with each piece's place
   and size fixed where it was hidden or too small.

## Notes for the balance pass

- **Lifesteal's rate** in `GearConfig.POINT` (1 point is 0.3% lifesteal) is about half what the kit
  plan's model pays: by the model, 1 point is about 0.55%. So lifesteal on gear is weaker than its
  price.
- **Grounded** (Insulated Armor: can't be Stunned) is priced by a guess (about 0.8 s of stun a round
  avoided); the kit lab can measure it.
- **Guesses from the variety pass** (`gear_plan.py`, under "Guesses"), for the kit lab to measure:
  - how often a once-a-wave save from falling saves the hero (Feed and Cling), and how often Last
    Plate's "below 30% HP" comes each round;
  - what ending a debuff is worth (Reactive Lining, Wrong Silhouettes);
  - how many Slows Armor Plated avoids.

## Boss Rush

Boss Rush (Celestial Rush, owner 2026-12-13) has ten bosses, and each drops four pieces of its own,
the last four drawn on `src/assets/Boss_Rush/<boss>_items.png`: three Secret and one Divine, 40 in
all (the owner's second pass cut the three Legendary pieces drawn first on each sheet). The owner
named them and asked for at least three Divine weapons, armors and accessories; which piece is each
boss's Divine is Claude's pick (4 weapons, 3 armors, 3 accessories). Their stats, passives and
abilities are Claude's proposals, priced like every other piece (`G(0, ..., boss=...)` in
`tools/gear/gear_plan.py`):

- `act = 0` in `GearDefinitions`: no story chapter drops them and no chapter material crafts them
  (`GearMaterials.gearChapter` gives nil), but POWER UP and REFORGE work as for any piece.
- Celestial Rush allows unlimited attempts until a cash-out or full clear. The daily lock
  resets at 00:00 UTC. Each defeated boss rolls once. Its three Secret pieces split 0.1%
  equally, and the Divine has a 0.01% chance. Only a full clear grants or sells that attempt's
  gear. Cashing out between bosses pays gems, ore and emblem tokens only. Leaving or losing
  pays nothing. Retrying starts from boss one with an empty pile and fresh rolls.
- Every run that beats all ten gives a CELESTIAL SEED (owner), and 5 seeds (proposal,
  `BossRushConfig.CRAFT_SEEDS`) craft the Divine of the boss the player picks. That's done in
  CELESTIAL CRAFTING (owner, 2026-12-23), a window of its own behind a button in the BOSS RUSH menu:
  the steps, the ten Divines, the seeds as five slots, and a CRAFT that asks before it spends them.
- Origin bosses also drop Secret gear. Celestial gear passives use the Secret (19) and Divine (23)
  budgets and their abilities 5.5 and 6.5 BP a round. The pieces that moved up a rarity in the
  second pass got a flat stat on their passive (weapons attack, armors max HP, accessories their
  first stat) and shorter ability cooldowns; the five Divine weapons that became Secret got longer
  cooldowns, and three of their passives were trimmed (Event Horizon 0.35x, Infinite Probe every
  4th attack, First Word 4 energy and Haste for 4 s).
- Their tables are under "Every piece" (Boss Rush 1 to 10) and their abilities at the end of "The
  Mythic abilities".

## Origin Boss

The Origin Boss mode (owner, 2026-12-14; `docs/ORIGIN_BOSS.md`) has six bosses, one for each origin,
and each drops five pieces of its own, drawn on `src/assets/Origin_Mode/<boss>s_gear.png`: three
Legendary, one Mythic and one Secret, 30 in all, named by the owner. Their stats, passives and
abilities are Claude's (batch O2, 2026-12-14), priced like every other piece (`G(0, ..., boss=...,
origin=...)` in `tools/gear/gear_plan.py`). They're in `GearDefinitions` since batch O5 (2026-12-14), each
with its `origin`.

- **Anyone can wear them** (owner). On a hero of the piece's origin its passive is 1.25x: what the
  grade scales (damage, heals, shields, energy, an effect's size, a hold's length), not counts,
  thresholds, lengths or cooldowns. The ability isn't changed. Each piece is priced at its budget
  without the bonus, so on its own origin it's 25% over: the reward for building that origin.
- `act = 0`, as Boss Rush's: no story chapter drops them, and POWER UP and REFORGE work as for any
  piece. Each boss drops only its own (`docs/ORIGIN_BOSS.md`, "Rewards").
- **Each set plays like its boss and suits its origin's squads:**
  - **Dormama (Mystic):** Burn, Seal and dark flame. Mystic squads are mostly Range heroes and
    Supports, so most of the set works from the back (first-hit Burns, embers, Burns on an ultimate).
  - **Xu Wenxu (Skill):** the opening blow, dodges and counters, the ten rings. Skill squads are
    mostly Fighters in front.
  - **The Creator (Tech):** reach to the enemy at the back, self-repairing shields, the grid's Seal.
    Tech squads are mostly Range heroes.
  - **Odin (Cosmic):** the spear that returns, and team auras and Might. Cosmic has no Supports, so
    its set gives the squad what a Support would.
  - **Mister Wicked (Mutant):** random curses and stolen life (lifesteal, heals on hits and kills).
  - **Elevated Evolusionary (Science):** gravity Slows and stacks that grow over the battle. Science
    has the most Tanks, who live long enough to grow them.
- **The rarer pieces carry the boss's moves:** the Heart of the Dark Dimension opens Dormama's gate,
  the Ten Rings storm the field, the Reality Rewrite Engine collapses its grids, the Odinforce Heart
  rains spears, the Prime Genome curses every enemy and the Singularity shares its perfect form.
- **Variety:** across the 30 passives, 15 kinds of trigger; 3 of the 9 weapons fire on every Nth
  attack.
- Their tables are under "Every piece" (Origin Boss), and their 12 abilities at the end of "The
  Mythic abilities". Their scenes are batch G4 (optional), from the boss sheets' effects.

## World Boss

The World Boss mode (owner, 2026-12-14; `docs/WORLD_BOSS.md`) has three rotating bosses, and each
one's loot bag holds six pieces of its own, drawn on `src/assets/World_Boss/<boss>_gear.png`: two
Legendary weapons, two Mythic armors (helmets and chestplates both go in the Armor slot) and two
Secret accessories. That makes 18 pieces in all, named by the owner. Their stats, passives and
abilities are Claude's (batch W2, 2026-12-14), priced like every other piece, and approved by the
owner the same day.

- **Built in W6.** All 18 pieces use their original bag IDs in `GearDefinitions`. The checker in
  `tools/gear/gear_plan.py` compares them to the W2 plan. `tools/world_boss/verify_w6.luau` tests
  the gear in Studio, including manual and automatic casts.
- **Anyone can wear them,** with no origin bonus: the bosses have no origin. `act = 0`, so POWER UP
  and REFORGE work.
- **A World Boss fight is one long wave against one big enemy,** so most passives work in it:
  stacks that grow over the battle, hits taken, ultimates, the same target, enemies bigger than the
  wearer, and a revive. A few are better in the other modes (a wave's start, splash to other
  enemies), so each set also suits Story and Infinite.
- **Each set plays like its boss:**
  - **Galaxus:** hunger for energy and the titan who grows. A bite that feeds energy, extra damage to
    bigger enemies, energy from hits taken, a titan stand below half HP, a world feast, the Power
    Cosmic overflowing on an ultimate.
  - **Infinity:** stars and galaxies. Infinity Edge sets stars on its target and bursts them at 4,
    as Infinity's own Constellation. Also comets after an ultimate, a falling star on a dodge or a
    crit, a black hole, a starfall, a supernova, and Eternity's slow turn of the battle.
  - **The Above All:** light and creation. A blade that grows on one enemy, a prism ray that splits,
    a revive (Undying Light), Might at each wave's start, Judgement on the biggest enemy, team regen,
    and a ring that grows while its wearer is untouched.
- **Variety:** 16 kinds of trigger across the 18 passives. One of the 6 weapons fires on every Nth
  attack (Devouring Bite). Infinity Edge counts hits on its own target instead.
- **Two new engine parts,** each shared with a part the bosses need anyway (`WORLD_BOSS.md`, "The
  kits' new parts"):
  - Infinity Edge's per-enemy star count (Infinity's Constellation, on enemies).
  - Titan's Stand's timed "attacks also hit every other enemy in place" buff (Galaxus's Titan Form,
    on a hero).
  - The rest runs on today's blocks and effects.
- Their tables are under "Every piece" (World Boss), and their 12 abilities at the end of "The
  Mythic abilities". Their scenes are batch G5 (optional), from the boss sheets' effects.

## Raids

The Raids mode (owner, 2026-12-15; `docs/RAIDS.md`) has four raid bosses on a ladder, and each drops
five pieces of its own. They're drawn on `src/assets/Raids_Mode/<boss>_gear` (one row of five each)
and named by the owner, who also set their rarities: 3 Legendary, 9 Mythic, 7 Secret and 1 Divine,
20 in all. Every set has two weapons, two armors and one accessory (RAIDS.md, "The gear"). Their
stats, passives and abilities are Claude's (batch RD2, 2026-12-15), priced like every other piece, and
approved by the owner the same day.
RD5 registered them in `GearDefinitions`. The gear checker now requires all 190 pieces.

- **Anyone can wear them,** with no origin bonus, as the World Boss pieces. `act = 0`, so POWER UP
  and REFORGE work. Each boss drops only its own (RAIDS.md, "Rewards").
- **A raid is one long wave against one boss** whose ultimate hits every hero every 10 or 11 s. So
  several passives answer a boss: enemy specials, ranged hits, and the debuffs a whole team piles on
  one target. Each set also works in Story and Infinite. A piece that strikes "the enemy nearest its
  target" strikes its target again when the boss is alone (Emerald Lightning).
- **Each set plays like its raid boss** (RAIDS.md, "The four bosses"):
  - **Deceptive God:** lies and illusions.
    - Confuse: the enemy's attacks strike its own side, or miss when it's alone. A gem that seizes the
      strongest enemy's mind (Kneel), a helmet that talks its attackers into confusion.
    - Copies of the wearer: a decoy pair that draws the blows, and his Rift of Lies.
    - A hidden blade, an escape below 40% HP, and a save for any hero who would fall.
  - **Mad Robot:** the machine.
    - A shooter that heats up, vents and fires a blast, as his Overload does.
    - His Extinction Beam, which burns Shields away first.
    - His Threat Assessment's reticle and Armor break on the enemy with the most HP.
    - Plating against ranged attacks, a reactor that powers the team's energy, and a reboot that
      clears the team's debuffs.
  - **Gauntlet Titan:** the stones and balance.
    - The six stones fired in turn from the gauntlet, as his trait does.
    - His Stones of Ruin, which burst 2 s after the ring forms.
    - Perfect balance between damage and defense, and a plate that gets harder to finish the more
      it's hurt.
    - A helmet that blunts every enemy special, and the Power Stone's crit bursts and empowerment.
  - **Dr Demise:** sorcery, at a price.
    - Lightning that arcs, rune circles and pillars (Doom's Dominion, a Rune Pillar).
    - A staff that hits harder but burns its wearer's HP, as Doom Unleashed costs him his.
    - His Doom's Retort turned on the enemies: every enemy special is answered with a pillar.
    - A Doombot that takes the fall, an emerald force field, and an amulet that feeds on every
      debuff its target carries.
- **The rarer pieces carry the boss's moves,** and their scenes are built on the raid sheets'
  effects, which RD3 cuts for the bosses anyway:
  - Rift of Lies, Which One Is Real? and Kneel (Deceptive God);
  - Extinction Beam and Overload (Mad Robot);
  - Stones of Ruin (Gauntlet Titan);
  - Doom's Dominion, the Rune Pillar and Doom Unleashed (Dr Demise).
- **Complementing the heroes with the same sheets** (decided 8):
  - Deceptive God Blinds, and his Scepter deals more to Blinded enemies.
  - Mad Robot upgrades on his ultimate, and none of his set does.
  - Dr Demise Weakens and Seals, and his set Armor breaks and Slows instead.
  - Gauntlet Titan's own passive lights one stone a wave for the team; his gauntlet fires a stone
    on every 4th attack, for the wearer and its target. The same stones, a different rule. That's
    the one closeness, kept because the gauntlet is the stones.
- **Variety:** 17 kinds of trigger across the 20 passives. 2 of the 8 weapons fire on every Nth attack
  (Red Edge, The Six Stones). New are an enemy using its special (Doom's Retort), the debuffs on the
  target (Emerald Malice), heat that builds and vents (Overheat), HP spent on each attack (Forbidden
  Arts) and enemy specials only (Unbowed).
- **Guesses for RD11 to measure** (at the top of the Raids part of `gear_plan.py`):
  - how much damage lands on Blinded or Confused enemies (Glorious Purpose);
  - the specials' share of the damage heroes take (Unbowed), and how many specials enemies use a
    round (Doom's Retort);
  - a front hero's missing HP (Inevitable);
  - the debuffs on a target (Emerald Malice);
  - how often a save for any hero saves one (Grand Deception).
- **New engine parts (RD5).** Several are shared with the bosses' kits, built in RD4:
  - a delayed strike: Stones of Ruin and the Rune Pillar, from the boss's Stones of Ruin and Doom's
    Retort;
  - the six stones fired on attacks, from his Six Stones;
  - ending enemy Shields, from Mad Robot's Extinction Beam;
  - an enemy's special as a trigger (Doom's Retort).

  New to the gear:
  - **Overheat:** heat stacks, the vent and the blast.
  - **Forbidden Arts:** HP spent per attack, never below 10%.
  - **Emerald Malice:** damage for each debuff on the target.
  - **Unbowed:** a team aura against specials only.
  - **Perfect Balance:** "above half HP".
  - **Power Stone:** every 2nd crit.
  - **Hidden Blade:** a Charge that makes its attack a sure crit.
  - **Trickster's Exit:** a few seconds of "enemies can't attack it".
  - **Emerald Lightning:** an arc that falls back on its target when the target is alone.

  The rest runs on today's blocks and effects, Confuse included (Mysterio's ascended Illusion Dome
  added it).
- Their tables are under "Every piece" (Raid), and their 17 abilities at the end of "The Mythic
  abilities". Their scenes are batch G6 (optional), from the raid sheets' effects.

## Story Act 2

Act 2's ten chapters drop eight pieces each, 80 in all (2026-12-24; `PLAN.md`, "Story mode: Act 2"). The first 63 are
the owner's; 7 came with the chapter split ("Chapters 9 and 10" below) and 10 with the third Rare ("Three Rares a
chapter" below). For the 63, the
owner named them, gave their slots and drew them (`src/assets/Story_Mode/Act_2`). Their rarities, stats,
passives, abilities, scenes and materials are Claude's proposals.

- **Rarities** (the owner's tables give none): a chapter's first two pieces are Rare, the next two Epic,
  then two Legendary and one Mythic.
- **No stronger than act 1's:** a piece's act doesn't raise its stats (owner, 2026-12-10), so the budgets are
  the same. What act 2 gives is new passives and abilities, and somewhere else to farm.
- **In the code** a piece keeps its chapter as `act` and has `storyAct = 2`. Each chapter has its own crafting
  material (`GearMaterials`), at act 1's prices. Mythics only drop.
- **Two Pulse Carbines:** the owner's chapters 7 and 8 both have one. Chapter 8's is `HammerPulseCarbine`,
  "Hammer Pulse Carbine".
- **Variety:** 14 kinds of trigger across the first 63 passives. Everything runs on blocks and effects the engine
  already had.
- **Guesses** for a later balance pass are at the top of the Act 2 part of `gear_plan.py`, such as how many
  specials the enemies of a story stage use a round.
- **The scenes** (all built; the tenth is under "Chapters 9 and 10"). They follow the rules above: the piece's own picture, borrowed pieces, one
  comic word, no zoom and no shake. New is that they also borrow from the enemies' sheets, and that
  `tools/gear/draw_pieces.py` draws the nine pieces no sheet has:
  - **White Noise** (KSSSHHHH!): the cannon bursts twice, two walls of white sound rings roll over the line (the
    hits), and static crackles over every enemy (the Seal).
  - **Godpeak Falls** (KRAAAG!): snow blows across the screen, and a crystal peak drops on the line and shatters
    (the hits). Ice closes over the enemies (the Freeze).
  - **Daybreak** (FWAAASH!): a sun rises behind the heroes, and the spear crosses the line as its first ray (the
    hits). A halo closes on each hero (the heal).
  - **Whiplash** (KRA-KZZT!): two whips wrap round the front and the back enemy (the hits and the Stuns), and a
    jolt runs down both.
  - **Cut the World** (SLIIICE!): a white line crosses the screen, the map slips apart along it, and it snaps shut
    on every enemy (the hits and the Armor break).
  - **Shrink and Sting** (BZZZ-TING!): the wearer shrinks out of sight (the Hide), and the stinger loops through
    the enemies and stings five times. It's the one scene that changes its wearer's body.
  - **Crimson Curtain** (KLAK-A-KLANG!): a curtain of armor plates unrolls in front of the team, with a gold star
    for each hero (the Guard and the Shield), and stays until the Guard ends.
  - **Everything Must Go** (SOLD OUT!): six rockets drop on the enemies (the hits), then the chest cannon fires
    through the one with the most HP (the big hit).
  - **Ten as One** (VRINNNG!): the rings whirl round the enemies (the hits), then close round each hero (the
    Shield).
- **Tested in Studio:** `tools/gear/verify_act2.luau` sets off every passive, casts every ability and looks up
  each chapter's pieces, icons and material: 96 checks with every later piece, none failed. The first
  nine scenes were watched in a fight at 2x, the tenth at normal speed.
- Their tables are under "Every piece" (Act 2), and their nine abilities at the end of "The Mythic abilities".

### Three Rares a chapter

Every chapter has one Rare for each slot: a weapon, an armor and an accessory. With two Epics, two Legendaries and a
Mythic that makes 8 pieces (owner, 2026-12-24). Act 1 had four Rares a chapter, so the spare one of each was taken out.
Act 2 had two, so each of its chapters got one more, the slot it was missing. The owner approved those ten pictures and
names; their stats and passives are Claude's:

| Chapter | Added | Slot | Stat | Passive |
|---|---|---|---|---|
| 2-1 | Smuggler's Headset | Accessory | SPEED | On Your Cue: when another hero uses its ultimate, its next attack deals 37% more |
| 2-2 | Mountain War Horn | Accessory | SPECIAL | Call to Arms: at the start of each wave, every hero gets 2 energy |
| 2-3 | Kinetic Beads | Accessory | CRIT DMG | Let It Out: after its ultimate, its next attack deals 110% more |
| 2-4 | Forge Welding Mask | Accessory | DEFENSE | Arc Flash: its first attack each wave Blinds its target 25% for 2 s |
| 2-5 | Phase Striders | Armor | HP | Head Start: 12% faster attacks in the first 4 s of each wave |
| 2-6 | Size-Shift Helmet | Armor | HP | Shrink Down: 7% dodge while below 50% HP |
| 2-7 | Frostbitten Ushanka | Accessory | SPEED | Cold Stare: its first attack on each enemy Slows it 10% for 2 s |
| 2-8 | Arms Dealer's Case | Accessory | ATK | Mint Condition: 7% more damage while above 75% HP |
| 2-9 | Singed Field Jacket | Armor | HP | Nothing Left to Burn: it can't be Burned or Poisoned |
| 2-10 | Initiate's Gi | Armor | HP | Block Drill: every 5th hit it takes deals half damage |

Players' copies of the ten that were taken out of act 1 become the Rare of the same slot in the same chapter:

| Chapter | Taken out | Becomes |
|---|---|---|
| 1-1 | Brass Knuckles | Baseball Bat |
| 1-2 | Bodyguard Vest | Mafia Suit |
| 1-3 | Riot Shield | Combat Medic Pouch |
| 1-4 | Hydra Combat Helmet | Hydra Battle Vest |
| 1-5 | Energy Cell | Scientist's Goggles |
| 1-6 | Industrial Helmet | Reinforced Steel Vest |
| 1-7 | Electrical Resistance Boots | Insulated Armor |
| 1-8 | Repair Module | Targeting Visor |
| 1-9 | Demon Lantern Charm | Inner Demon Mask |
| 1-10 | Oscorp Hazard Suit | Oscorp Experimental Armor |

- **A copy keeps** its grade, its power-up level and its wearer. Its main stat and passive become the new piece's.
- **It runs every time a save loads** (`Server/Gear/ReplacedGear.luau`, read by `Progress.normalize`), not once: an older
  server can still drop a deleted piece, and a trade cut short gives its pieces back just before that. The lines stay
  for good, and the ids are never used again. It can't be undone: a swapped copy doesn't remember what it was.
- **Drops:** a Rare drops as often as before (the rarity is rolled first), so each of the three takes a third of them.
- **Pictures** of the ten that were taken out stay on their sheets and atlases (`deleted` in `heroes.json`), so nothing
  was uploaded again. The ten new ones are on two sheets of their own (`Act2RareAccessories`, `Act2RareArmor`).
- **CRAFT** shows a chapter's eight pieces as two rows of four, all in view without scrolling (owner, 2026-12-24;
  `CRAFT_COLUMNS` in `GearPage`). POWER UP and REFORGE keep five across, for a whole bag.
- **Tested in Studio:** `tools/tests/GearSwap_Test.luau` (8 tests) and `tools/gear/verify_act2.luau` (96 checks, now with
  every chapter of both acts); 92 fights over act 2's Normal stages with all ten worn, without an error; the story map
  and CRAFT at computer and phone size. Crafting a piece that was taken out is refused.

### Chapters 9 and 10

Both acts' chapter 9 became chapters 9 and 10 on 2026-12-24 (`PLAN.md`, "Ten chapters an act"). The old chapter's pieces
went to the chapter whose villain carries them, and 15 new ones fill the gaps. The owner approved the art and picked the
Mythic; names, rarities, stats, passives and the ability are Claude's proposals. Two of the 15 (Demon Lantern Charm,
Oscorp Hazard Suit) were taken out later that day ("Three Rares a chapter" above).

- **1-9 CHINATOWN DEMONS** (9 pieces, 5 new): Inner Demon's Dao, Inner Demon Suit, Demon Lantern Charm (Rare), Demon Mask
  Staff (Epic), Mister Positive's Suit (Legendary). Material: Mask Shard.
- **1-10 OSCORP NIGHTMARES** (9 pieces, 3 new): Oscorp Hazard Suit, Oscorp Keycard (Rare), Green Imp's Serum (Legendary).
  Material: Oscorp Isotope, as chapter 9 had.
- **2-9 EXTREMIS OUTBREAK** (7 pieces then, 4 new): Extremis Injector, Scorched Dog Tags (Rare), Containment Vest (Epic) and the
  Mythic **Dragonfire Fists**. Material: Extremis Ember.
- **2-10 MASTER OF THE RINGS** (7 pieces then, 3 new): Temple Guard Halberd (Epic), Jade Dragon Staff and Canto's Royal Robe
  (Legendary). Material: Ring Fragment, as chapter 9 had.
- **Twin Dragon Dance** (GRRROOOAR!), the fists' scene: the first dragon sweeps the line, the second climbs off the top of
  the screen and dives back through it (the two hits), and columns of fire shoot up under every enemy (the Burn). It's in
  a file of its own, `Client/Battle/Gear/TwinDragonDance.luau`, which draws each dragon as 30 strips so its body waves.
- **Pieces are cut** from their own item sheets (`tools/sprites/README.md`, "Gear").

## Story Act 3

Act 3's ten chapters have eight pieces each (2026-12-29; `STORY_ACT3.md`), all eighty in the game. Seven of a chapter's
pieces are on the owner's item sheet; the eighth, a Mythic armor, is on two sheets of its own (`Mythic_armor` in the act's
folder), whose pictures Claude made with the owner's yes (2026-12-29). The owner set the rarities; names, slots, stats,
passives, abilities and materials are Claude's proposals.

- **Rarities** (owner, 2026-12-29: "so items scale up now"): 3 Epics, one for each slot, 2 Legendaries, 2 Mythics and
  1 Secret. In sheet order: an Epic weapon, armor and accessory, a Legendary weapon and armor, a Mythic, the Secret. The other
  Mythic is the armor.
- **No stronger than the same rarity elsewhere:** the budgets are the usual ones. Act 3 is worth more because nothing in it
  is Rare and its bosses can drop a Secret.
- **Drops** are act 3's own (`StoryConfig.ACT_DROPS`, read through `StoryRules.drops`); acts 1 and 2 keep the owner's table.
  The numbers are Claude's proposal. A Nightmare boss: 15% Epic, 30% Legendary, 1.5% Mythic, 0.1% Secret (a Celestial Rush
  boss's Secret is 0.5%). On Normal it's 10%, 8%, 0.5% and 0.03%. Only bosses drop the Secret.
- **Crafting:** each chapter's material makes its Epics (60) and Legendaries (150), at the usual prices. Mythics and
  Secrets only drop.
- **In the code** a piece keeps its chapter as `act` and has `storyAct = 3`.
- **Two engine changes:** a passive's options (Crown of Evolution, Crown of Polarity, Fourfold Sigil: "every 4 s, in turn")
  scale with the piece's grade, and a stack built on one enemy counts for attack speed (Hunter Rifle).
- **Guesses** for the balance pass are at the top of the Act 3 part of `gear_plan.py`, such as how often an enemy is busy
  with another hero and how many crits a team lands a round.
- **The Mythic armors** brought three small things into the engine: a passive's `Grow` scales with the grade like any other
  strength (Celestial Colossus Armor); a scene that changes the wearer's size goes back to the size the hero has grown to
  (`FighterView.setScale` next to `setGrow`); and a scene can turn the wearer see-through or color it for a moment
  (`scene.fade`, which lasts battle seconds, and `scene.tint`).
- **The scenes** of the 30 abilities are built (batch S3-3, 2026-12-29), one module each in `Client/Battle/Gear/`, registered
  in `AbilityScenes.luau`. Each was played against four enemies and against one on a stage in Studio's Edit mode: every hit
  lands, no errors, and all were looked at frame by frame. Not seen yet in a real fight.
- **Tested in Studio:** `tools/gear/verify_act3.luau` sets off every passive, casts every ability and checks the catalog and
  the drops (110 checks). `tools/gear/act3_fights.luau` plays all 48 stages with every piece worn.
- Their tables are under "Every piece" (Act 3).

## Guilds

The guilds' loot bag, Silent King's Bag, holds seven pieces of its own (owner, 2026-12-30; `docs/GUILDS.md`, "The bag"): a
weapon, an armor and an accessory as Legendary and as Mythic, and a Secret weapon. The owner set the rarities, the slots and the
odds, and the theme: Dark Bolt, who said one word since the war. Names, stats, passives and abilities are Claude's, and
ElevenLabs drew them.

- **The set is about silence and sound.** The Legendaries ring out, muffle and listen in; the Mythics cut an enemy off,
  hold their breath and save up a word; the Secret has the last word.
- **It's strong against specials:** Soundproof Plate takes less from them, Vow of Silence shields the team when one is
  used, Shoutbreaker makes them come later, and two of the abilities Seal.
- **One fix in the engine:** "damage taken" passives now know whether the hit is a special (`PassiveRunner.damageScale`).
- `act = 0`, no origin bonus, and nothing drops them: only the bag.
- **The scenes** of the four abilities are in `Client/Battle/Gear/`: `WallOfSound`, `SilenceFalls`, `BreakTheSilence` and
  `AndThatsFinal`, with the effects of Dark Bolt's own sheet.
- **Tested in Studio:** `tools/gear/verify_silent_king.luau` sets off every passive and casts every ability (11 checks).
  `tools/gear/ability_stage.luau` plays the scenes of any Mythic or Secret pieces on the real battle screen, to film them.
- Their table is under "Every piece" (Guilds).

## Stat counts

How many pieces have each stat as their main stat or their favored extra, and which slots can roll it
as an extra.

<!-- COVERAGE START -->

| Stat | Main on weapons | Main on armor | Main on accessories | Favored extra on | Can roll on |
|---|---|---|---|---|---|
| HP | 0 | 122 | 17 | 8 | weapon, accessory |
| ATK | 139 | 0 | 19 | 22 | armor, accessory |
| SPEED | 0 | 0 | 8 | 29 | weapon, armor, accessory |
| CRIT | 0 | 0 | 17 | 38 | weapon, armor, accessory |
| CRIT DMG | 0 | 0 | 4 | 34 | weapon, accessory |
| ENERGY | 0 | 0 | 15 | 41 | weapon, armor, accessory |
| SPECIAL | 0 | 0 | 15 | 52 | weapon, accessory |
| LIFESTEAL | 0 | 0 | 2 | 21 | weapon, armor, accessory |
| DEFENSE | 0 | 0 | 5 | 45 | armor, accessory |
| DODGE | 0 | 1 | 4 | 18 | armor, accessory |

<!-- COVERAGE END -->

## Every piece

A ★ marks a piece with an ability (below). "x attack" is the wearer's attack. The price is in points
against the passive's budget.

<!-- ITEMS START -->

### Act 1, chapter 1 · Cowseye

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Baseball Bat | Weapon | Rare | +13% ATK | **Sweet Spot.** Each attack has a 20% chance to deal 55% more damage. | 5.0 of 5 |
| Street Fighter Jacket | Armor | Rare | +5.2% DODGE | **Duck and Weave.** After it dodges, its next attack deals 110% more damage. | 5.0 of 5 |
| Gang Bandana | Accessory | Rare | +6.5% CRIT | **Street Cred.** Each enemy it finishes gives it 10 energy. | 5.4 of 5 |
| Reinforced Crowbar | Weapon | Epic | +14.6% ATK, 1 random (often CRIT) | **Pry Open.** Its first attack on each enemy breaks its armor 10% for 2 s. | 7.3 of 7.5 |
| Vigilante Vest | Armor | Epic | +14.6% HP, 1 random (often DEFENSE) | **Step In.** When another hero drops below 50% HP (once per hero each wave), it Taunts for 3 s and gets Guard 30% for 3 s. | 6.9 of 7.5 |
| Cowseye's Throwing Cards | Weapon | Legendary | +17.8% ATK, 2 random (often CRIT) | **Stacked Deck.** When an enemy it hit falls, it gets 11% more crit chance for 4 s. | 11.0 of 11 |
| Cowseye's Mask | Armor | Legendary | +17.8% HP, 2 random (often CRIT) | **Center the Sight.** Its first crit each wave: Might 25% for 6 s. | 11.8 of 11 |
| Cowseye's Adamantium Sai ★ | Weapon | Mythic | +20.6% ATK, 3 random (often CRIT DMG) | **Pin Down.** Its crits pin their target: Slowed 30% and Armor broken 10% for 2 s. | 13.2 of 15 |

### Act 1, chapter 2 · Bosspin

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Tommy Gun | Weapon | Rare | +13% ATK | **Long Burst.** Every 5th attack sprays every enemy in place for 0.2x attack each. | 5.4 of 5 |
| Mafia Suit | Armor | Rare | +13% HP | **Keep It Buttoned.** When it's hit (at most once every 6 s), that hit is halved. | 5.6 of 5 |
| Golden Watch | Accessory | Rare | +10.4% SPEED | **On the Minute.** Every 12 s in a fight, it gains 8 energy. | 5.4 of 5 |
| Enforcer's Knuckles | Weapon | Epic | +14.6% ATK, 1 random (often CRIT DMG) | **Shakedown.** It deals 30% more damage to Elites and Bosses. | 7.5 of 7.5 |
| Syndicate Signet Ring | Accessory | Epic | +14.6% ATK, 1 random (often SPECIAL) | **Pay Up.** Each enemy it finishes gives every hero 3.5 energy. | 7.6 of 7.5 |
| Bosspin's White Suit | Armor | Legendary | +17.8% HP, 2 random (often DEFENSE) | **Untouchable Entrance.** At the start of each wave: a Shield of 8% of its max HP, and Guard 10% for 3 s. | 10.4 of 11 |
| Bosspin's Diamond Ring | Accessory | Legendary | +8.9% CRIT, 2 random (often CRIT DMG) | **Diamond Due.** Its ultimate breaks the armor of every enemy in place 10% for 4 s. | 11.6 of 11 |
| Bosspin's Energy Cane ★ | Weapon | Mythic | +20.6% ATK, 3 random (often SPECIAL) | **Collect on Contact.** When an enemy it hit falls, it gains 8 energy and the enemy with the most HP takes 1.2x attack. | 16.2 of 15 |

### Act 1, chapter 3 · Cross Skeleton

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Combat Knife | Weapon | Rare | +13% ATK | **Find the Seam.** Its crits make the target Bleed (18% of attack a second, 4 s). | 4.9 of 5 |
| Tactical Helmet | Armor | Rare | +13% HP | **Radio Check.** Every 8 s it calls a target: the enemy with the most HP is Armor broken 12% for 3 s. | 5.2 of 5 |
| Combat Medic Pouch | Accessory | Rare | +13% HP | **Field Dressing.** While below 50% HP, it regenerates 1.2% of its max HP a second. | 4.9 of 5 |
| Mercenary Assault Rifle | Weapon | Epic | +14.6% ATK, 1 random (often SPEED) | **Three-Round Burst.** Each attack has an 18% chance to fire three 0.35x attack shots at random enemies. | 7.7 of 7.5 |
| Reinforced Tactical Armor | Armor | Epic | +14.6% HP, 1 random (often DEFENSE) | **Last Plate.** The first time each wave it drops below 30% HP, a plate breaks off and strikes the front enemy for 0.35x attack, and it gets Guard 15% for 3 s. | 7.5 of 7.5 (a guess: about once a round) |
| Cross Skeleton's Skull Mask | Accessory | Legendary | +17.8% ATK, 2 random (often CRIT DMG) | **Last Rites.** It deals 40% more damage to enemies below 40% HP. | 11.2 of 11 |
| Cross Skeleton's Exoskeleton | Armor | Legendary | +17.8% HP, 2 random (often ATK) | **Load-Bearing Frame.** Each hit it takes: 2% less damage taken until the wave ends (up to 10%). | 11.7 of 11 |
| Cross Skeleton's Power Gauntlets ★ | Weapon | Mythic | +20.6% ATK, 3 random (often CRIT DMG) | **Redline.** At the start of each wave, its next 3 attacks deal 110% more damage. | 14.9 of 15 |

### Act 1, chapter 4 · Jobmaster, Cold Soldier

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| HYDRA Rifle | Weapon | Rare | +13% ATK | **Tracer Paint.** Its first attack each wave breaks its target's armor 10% for 3.5 s. | 5.1 of 5 |
| HYDRA Battle Vest | Armor | Rare | +13% HP | **Rally Plate.** When it uses its ultimate, it gets a Shield of 6% of its max HP. | 4.9 of 5 |
| Officer's Insignia | Accessory | Rare | +13% ENERGY | **Chain of Command.** When another hero uses its ultimate, it gains 2.5 energy. | 5.1 of 5 |
| HYDRA Heavy Cannon | Weapon | Epic | +14.6% ATK, 1 random (often SPECIAL) | **Bore Charge.** Its ultimate also fires a shell: 0.4x attack to every enemy in place and 0.5x to the enemy with the most HP. | 7.7 of 7.5 |
| Jobmaster's Sword | Weapon | Epic | +14.6% ATK, 1 random (often SPEED) | **Parry.** When it's hit (at most once every 4 s), its next attack that lands Weakens its target 13% for 2 s. | 7.6 of 7.5 |
| Jobmaster's Shield | Accessory | Legendary | +10.7% DEFENSE, 2 random (always DODGE) | **Counter Read.** After it dodges, it strikes the attacker for 1.3x attack and gets a Shield of 6% of its max HP. | 10.7 of 11 |
| Cold Soldier's Mask | Accessory | Legendary | +8.9% CRIT, 2 random (often DODGE) | **Cold Start.** In the first 5 s of each wave: +10% crit chance and 6% faster attacks. | 11.5 of 11 |
| Cold Soldier's Bionic Arm ★ | Weapon | Mythic | +20.6% ATK, 3 random (often SPEED) | **Bullet Catch.** When a ranged enemy's shot lands, half the time the arm catches it: half damage, and it throws it back for 1.5x attack. | 15.3 of 15 |

### Act 1, chapter 5 · Red Skeleton

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| HYDRA Energy Pistol | Weapon | Rare | +13% ATK | **Return Current.** Every 3rd attack gives it 2.5 energy. | 5.6 of 5 |
| Scientist's Goggles | Accessory | Rare | +6.5% CRIT | **Weak Point.** Its attacks deal 20% more damage to enemies with a debuff. | 5.5 of 5 |
| Experimental Combat Suit | Armor | Rare | +13% HP | **Stress Test.** The first time each wave it drops below 60% HP, it gains 8 energy. | 5.4 of 5 |
| Tesseract-Powered Rifle | Weapon | Epic | +14.6% ATK, 1 random (often SPECIAL) | **Overexposed.** Every 5 s, the enemy with the most HP Burns (18% of attack a second, 4 s). | 7.8 of 7.5 |
| Super Soldier Armor | Armor | Epic | +14.6% HP, 1 random (often SPEED) | **Powered Joints.** Each hit it takes: +3% attack speed until the wave ends (up to 9%). | 8.1 of 7.5 |
| Super Soldier Serum | Accessory | Legendary | +17.8% HP, 2 random (often ATK) | **Second Wind Dose.** The first time each wave it drops below 50% HP: it heals 6% of its max HP and gets Haste 10% for 4 s. | 11.3 of 11 |
| Red Skeleton's Command Coat | Armor | Legendary | +17.8% HP, 2 random (often ENERGY) | **Field Directive.** When it uses its ultimate, every other hero gets 6 energy. | 12.1 of 11 |
| Tesseract Fragment ★ | Weapon | Mythic | +20.6% ATK, 3 random (often ENERGY) | **Three Bright Faces.** Each attack: +5% damage until the wave ends (up to 20%). | 17.0 of 15 |

### Act 1, chapter 6 · Zapper, Rino

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Steel Sledgehammer | Weapon | Rare | +13% ATK | **Ringing Blow.** Its crits Stun their target for 0.4 s. | 5.4 of 5 |
| Reinforced Steel Vest | Armor | Rare | +13% HP | **Angled Ribs.** Every hit it takes deals 0.14x its attack back to the attacker. | 5.0 of 5 |
| Hydraulic Bracers | Accessory | Rare | +13% ATK | **Pressure Release.** Each enemy it finishes: Haste 20% for 3 s. | 5.4 of 5 |
| Seismic Hammer | Weapon | Epic | +14.6% ATK, 1 random (often CRIT) | **Tremor.** When an enemy it hit falls, a quake hits every enemy in place for 0.37x attack. | 7.5 of 7.5 |
| Zapper's Insulated Suit | Armor | Epic | +14.6% HP, 1 random (often ENERGY) | **Ground Fault.** Every 5th hit it takes puts a random curse on the attacker for 3 s: Weaken 15%, Slow 20% or Blind 15%. | 7.8 of 7.5 |
| Zapper's Vibro-Gauntlets | Weapon | Legendary | +17.8% ATK, 2 random (often SPEED) | **Resonance.** For 5 s after it uses its ultimate, it attacks 21% faster. | 10.9 of 11 |
| Rino's Horn | Armor | Legendary | +17.8% HP, 2 random (often ATK) | **Thick Hide.** The first hit it takes each wave deals half damage and gives it 12 energy. | 10.9 of 11 |
| Rino's Armored Exoskeleton ★ | Armor | Mythic | +20.6% HP, 3 random (often DEFENSE) | **Armor Plated.** It can't be Stunned or Slowed, and every 4th hit it takes gives it a Shield of 5% of its max HP. | 15.8 of 15 (a guess: the stuns and Slows it avoids) |

### Act 1, chapter 7 · Condor, Gravelman, Electric

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Shock Baton | Weapon | Rare | +13% ATK | **Static Build.** When any enemy falls, its next attack Seals its target for 1.2 s (no specials). | 4.9 of 5 |
| Insulated Armor | Armor | Rare | +13% HP | **Grounded.** It can't be Stunned. | 5.0 of 5 (a guess: about 0.8 s of stun a round avoided) |
| High-Voltage Capacitor | Accessory | Rare | +13% ENERGY | **Peak Charge.** Its first crit each wave gives it 7 energy. | 4.7 of 5 |
| Condor's Flight Helmet | Armor | Epic | +14.6% HP, 1 random (often CRIT) | **Dive Sight.** For 4 s after its ultimate: +12% crit chance. | 8.0 of 7.5 |
| Gravelman's Sandstone Fist | Weapon | Epic | +14.6% ATK, 1 random (often CRIT) | **Grit in the Eyes.** Each attack has a 20% chance to Blind its target 20% for 2 s. | 7.8 of 7.5 |
| Condor's Mechanical Wings | Armor | Legendary | +17.8% HP, 2 random (always DODGE) | **Slipstream.** After it dodges, every hero gets Haste 9% for 3 s. | 11.3 of 11 |
| Gravelman's Living Sand Core | Accessory | Legendary | +17.8% HP, 2 random (often DEFENSE) | **Shifting Sands.** It regenerates 0.8% of its max HP a second. | 10.8 of 11 |
| Electric's Lightning Core ★ | Accessory | Mythic | +16.4% SPEED, 3 random (often SPECIAL) | **Arc Relay.** When any hero uses its ultimate, lightning jumps to three random enemies (one can be hit twice): 0.3x attack each. | 14.6 of 15 |

### Act 1, chapter 8 · Stinger, Enigma, Dr. Squid

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Robotic Claw | Weapon | Rare | +13% ATK | **Grip Check.** Its first attack each wave Slows its target 20% for 2.5 s. | 4.9 of 5 |
| Titanium Plating | Armor | Rare | +13% HP | **Panel Reset.** At the start of each wave and every 10 s, its panels reset: a Shield of 3% of its max HP. | 5.3 of 5 |
| Targeting Visor | Accessory | Rare | +6.5% CRIT | **Lock On.** Its first attack on each enemy is a crit. | 4.8 of 5 |
| Stinger's Armored Suit | Armor | Epic | +14.6% HP, 1 random (often DEFENSE) | **Carapace Snap.** Every 4th hit it takes deals 0.4x its attack back to the attacker and Slows it 10% for 2 s. | 7.5 of 7.5 |
| Enigma's Holographic Projector | Accessory | Epic | +5.9% DODGE, 1 random (often ENERGY) | **Mirror Trick.** After it dodges, the attacker gets a random curse for 3.5 s: Armor break 20%, Slow 25% or Moonless 20%. | 7.5 of 7.5 |
| Stinger's Mechanical Tail | Weapon | Legendary | +17.8% ATK, 2 random (often LIFESTEAL) | **Nerve Drain.** Its crits Seal their target for 3 s (no specials) and heal it 3% of its max HP. | 11.1 of 11 |
| Enigma's Illusion Helmet | Armor | Legendary | +17.8% HP, 2 random (often DODGE) | **Wrong Silhouettes.** When it uses its ultimate, it ends one debuff on itself and dodges 10% more for 5 s. | 11.5 of 11 |
| Dr. Squid's Mechanical Arms ★ | Weapon | Mythic | +20.6% ATK, 3 random (often SPEED) | **Extra Hands.** The first time it's hit each wave, it Taunts for 3 s and regenerates 2.5% of its max HP a second for 4 s. | 14.4 of 15 |

### Act 1, chapter 9 · Mister Positive, the Symbiote

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Inner Demon Mask | Accessory | Rare | +26% CRIT DMG | **Bared Teeth.** Below 50% HP: +8% crit chance. | 4.8 of 5 |
| Corrupted Energy Crystal | Accessory | Epic | +14.6% ENERGY, 1 random (often SPECIAL) | **Fault Line.** When another hero uses its ultimate, the enemy with the most HP takes 0.55x attack. | 7.4 of 7.5 |
| Mister Positive's Dark Energy Blade | Weapon | Legendary | +17.8% ATK, 2 random (often LIFESTEAL) | **Negative Edge.** Its first attack on each enemy Weakens it 15% for 3 s. | 10.9 of 11 |
| Symbiote's Living Armor ★ | Armor | Mythic | +20.6% HP, 3 random (often LIFESTEAL) | **Feed and Cling.** It heals 4.5% of the damage it deals (lifesteal), and once a wave, when it would fall, it's left at 10% HP instead. | 15.5 of 15 (a guess: how often it saves the hero) |
| Inner Demon's Dao | Weapon | Rare | +13% ATK | **Masked Rush.** Its first attack each wave also cuts every other enemy in place: 0.55x attack each. | 5.0 of 5 |
| Inner Demon Suit | Armor | Rare | +13% HP | **No Witnesses.** Each enemy it finishes gives it Guard 16% for 3 s. | 5.1 of 5 |
| Demon Mask Staff | Weapon | Epic | +14.6% ATK, 1 random (often CRIT) | **Hollow Eyes.** Its crits leave their target in Despair for 1.6 s (25% less damage, and its special charges at half speed). | 7.5 of 7.5 |
| Mister Positive's Suit | Armor | Legendary | +17.8% HP, 2 random (often ATK) | **Light and Dark.** Above 50% HP, it deals 10% more damage. Below 50% HP, it takes 8% less damage. | 11.0 of 11 |

### Act 1, chapter 10 · Reptile, Hob, Green Imp

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Oscorp Plasma Rifle | Weapon | Rare | +13% ATK | **Heat Sink.** Each enemy it finishes: +1% damage until the battle ends (up to 5%). | 4.5 of 5 (about +4.5% on average over a battle) |
| Oscorp Experimental Armor | Armor | Rare | +13% HP | **Reactive Lining.** Every 4th hit it takes ends a debuff on it and heals it 1.2% of its max HP. | 5.0 of 5 (a guess: what ending a debuff is worth) |
| Hob's Flaming Sword | Weapon | Epic | +14.6% ATK, 1 random (often CRIT) | **Wildfire.** Every 5th attack Burns its target (10% of attack a second, 4 s), and when a Burning enemy falls, every enemy in place Burns (10%, 3 s). | 7.7 of 7.5 |
| Green Imp's Pumpkin Bombs | Weapon | Legendary | +17.8% ATK, 2 random (often SPECIAL) | **Three Mean Grins.** Its ultimate also throws three pumpkin bombs at random enemies, 0.9x attack each. | 10.9 of 11 |
| Green Imp's Glider ★ | Accessory | Mythic | +16.4% SPEED, 3 random (often DODGE) | **Pedal Down.** At the start of each wave: Haste 20% for 4 s and 8 energy. | 14.4 of 15 |
| Reptile's Scaly Plate | Armor | Epic | +14.6% HP, 1 random (often DEFENSE) | **Shed Skin.** The first time each wave it drops below 50% HP, it sheds its outer scales: it ends one debuff on itself and gets a Shield of 3% of its max HP and Guard 10% for 3 s. | 7.5 of 7.5 |
| Oscorp Keycard | Accessory | Rare | +5.2% DODGE | **Slip Past Security.** Each attack it dodges gives it 7 energy. | 4.7 of 5 |
| Green Imp's Serum | Accessory | Legendary | +17.8% ATK, 2 random (often CRIT DMG) | **Mad Genius.** It deals 13% more damage, but takes 8% more damage. | 10.3 of 11 (priced on a damage dealer, who takes a fifth of what a front hero does) |

### Act 2, chapter 1 · Klav

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Vibranium Pulse Rifle | Weapon | Rare | +13% ATK | **Echo Round.** Every 4th attack echoes: 1 s later its target takes 0.5x attack. | 5.1 of 5 |
| Vibranium Aegis Armor | Armor | Rare | +13% HP | **Sound Dampening.** Stun, Freeze and Slow last half as long on it. | 4.3 of 5 (a guess: the holds it shakes off) |
| Smuggler's Headset | Accessory | Rare | +5.2% DODGE | **On Your Cue.** When another hero uses its ultimate, its next attack deals 37% more damage. | 5.0 of 5 |
| Sonic Amplifier | Accessory | Epic | +14.6% SPECIAL, 1 random (often ATK) | **Turn It Up.** When another hero uses its ultimate, it deals 10% more damage for 4 s. | 7.5 of 7.5 (a guess: some of them overlap) |
| Resonance Warplate | Armor | Epic | +14.6% HP, 1 random (often ENERGY) | **Live Conduits.** Every 3rd hit it takes gives it 4 energy. | 7.2 of 7.5 |
| Sonic Rupture Gauntlet | Weapon | Legendary | +17.8% ATK, 2 random (often CRIT) | **Shattering Note.** Its crits ring through the two enemies nearest the target: 0.5x attack each, and Armor broken 10% for 2 s. | 11.3 of 11 |
| Singularity Resonator | Accessory | Legendary | +17.8% ATK, 2 random (often ENERGY) | **Standing Wave.** Every 6 s, a standing wave holds the enemy with the most HP: 0.45x attack, and it's Stunned for 0.4 s. | 11.2 of 11 |
| Omega Resonance Cannon ★ | Weapon | Mythic | +20.6% ATK, 3 random (often SPECIAL) | **Encore.** Its ultimate echoes: 2 s later every enemy in place takes 1.1x attack. | 14.9 of 15 |

### Act 2, chapter 2 · Mpaku

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Ironwood War Spear | Weapon | Rare | +13% ATK | **Through the Ranks.** Every 4th attack also runs through the enemy behind the target: 0.45x attack. | 5.1 of 5 |
| Frostguard Cuirass | Armor | Rare | +13% HP | **Cold to the Touch.** The first enemy to hit it each wave is Slowed 25% for 2 s. | 4.9 of 5 |
| Mountain War Horn | Accessory | Rare | +13% SPECIAL | **Call to Arms.** At the start of each wave, every hero gets 2 energy. | 5.4 of 5 |
| Avalanche Fang Pendant | Accessory | Epic | +14.6% ATK, 1 random (often CRIT DMG) | **Rolling Downhill.** When any enemy falls: +5% damage until the wave ends (up to 15%). | 7.5 of 7.5 (a guess: half of its best on average) |
| Mountainbreaker Maul | Weapon | Epic | +14.6% ATK, 1 random (often CRIT DMG) | **Bring Down the Mountain.** Each enemy it finishes brings rocks down on the next: the enemy at the front takes 1.2x attack and is Stunned for 0.4 s. | 7.2 of 7.5 |
| Apex War Mask | Armor | Legendary | +17.8% HP, 2 random (often DEFENSE) | **Stare Down.** When it's hit (at most once every 3 s), the attacker is Weakened 15% for 2 s. | 11.7 of 11 |
| Heart of the Mountain | Accessory | Legendary | +17.8% HP, 2 random (often DEFENSE) | **Mountain's Shelter.** Every hero below 40% HP regenerates 1.3% of its max HP a second. | 10.5 of 11 (a guess: how many heroes are that low) |
| Godpeak Cleaver ★ | Weapon | Mythic | +20.6% ATK, 3 random (often SPECIAL) | **Opening Rite.** The first time it hits each enemy, it strikes again for 0.8x attack and Slows it 15% for 1.5 s. | 14.5 of 15 (an ultimate that hits the whole line opens on all of it) |

### Act 2, chapter 3 · Death Monger

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Kinetic Fang | Weapon | Rare | +13% ATK | **Stored Bite.** When it's hit (at most once every 4 s), its next attack deals 37% more damage. | 5.0 of 5 |
| Vibranium Aegis | Armor | Rare | +13% HP | **Perfect Weave.** While above 75% HP, it takes 10% less damage. | 5.0 of 5 |
| Kinetic Beads | Accessory | Rare | +26% CRIT DMG | **Let It Out.** After its ultimate, its next attack deals 110% more damage. | 5.0 of 5 |
| Pulse Conduit | Accessory | Epic | +14.6% ENERGY, 1 random (often HP) | **Shared Pulse.** Every 10 s, every other hero gets 3 energy. | 7.3 of 7.5 |
| Thunderclaw | Weapon | Epic | +14.6% ATK, 1 random (often SPEED) | **Pounce.** Its first attack each wave also leaps at the enemy at the back: 1.65x attack. | 7.4 of 7.5 |
| Tyrant's Carapace | Armor | Legendary | +17.8% HP, 2 random (often ENERGY) | **Tyrant's Due.** When an enemy uses its special, it gains 4 energy and a Shield of 3.5% of its max HP. | 11.1 of 11 (a guess: two enemy specials a round) |
| Heart of the Eclipse | Accessory | Legendary | +10.7% DEFENSE, 2 random (often HP) | **Totality.** Every 12 s the light goes out: every enemy in place misses 13% of its attacks (Blind) for 3 s. | 11.4 of 11 |
| Spear of the Eternal Dawn ★ | Weapon | Mythic | +20.6% ATK, 3 random (often ENERGY) | **First Light.** Its first attack each wave deals 150% more damage, and its light heals every hero 3.5% of its max HP. | 14.6 of 15 |

### Act 2, chapter 4 · Whirlgust, Whip Hero

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Forge Guard Vest | Armor | Rare | +13% HP | **Heat Shield.** For 5 s after its ultimate, it takes 7% less damage. | 4.9 of 5 |
| Rivetbreaker | Weapon | Rare | +13% ATK | **Impact Driver.** Every 4th attack deals 45% more damage. | 5.1 of 5 |
| Forge Welding Mask | Accessory | Rare | +7.8% DEFENSE | **Arc Flash.** Its first attack each wave Blinds its target 25% for 2 s. | 4.9 of 5 |
| Arc Capacitor | Accessory | Epic | +7.3% CRIT, 1 random (often CRIT DMG) | **Arc Jump.** Its crits arc to a second enemy for 1.1x attack. | 7.4 of 7.5 |
| Titanframe Armor | Armor | Epic | +14.6% HP, 1 random (often ATK) | **Counterweight.** It deals 0.4% more damage for every 2% of HP it's missing (up to 20%). | 7.0 of 7.5 |
| Cyclone Blades | Weapon | Legendary | +17.8% ATK, 2 random (often CRIT) | **Spin Up.** Each attack: +2% attack speed until the wave ends (up to 12%). | 10.7 of 11 |
| Overdrive Reactor | Accessory | Legendary | +14.3% SPEED, 2 random (often LIFESTEAL) | **Overdrive.** While below 50% HP, it attacks 28% faster. | 10.5 of 11 |
| Thunderlash Gauntlets ★ | Weapon | Mythic | +20.6% ATK, 3 random (often SPEED) | **Second Lash.** Each attack has a 30% chance that the other whip follows: 1.1x attack. | 14.9 of 15 |

### Act 2, chapter 5 · Beatle Hero, Phantom

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Phase Visor | Accessory | Rare | +6.5% CRIT | **See-Through.** It has 10% more crit chance against Elites and Bosses. | 5.0 of 5 |
| Quantum Dagger | Weapon | Rare | +13% ATK | **In Two Places.** Every 5th attack also lands on another random enemy: 0.55x attack. | 5.0 of 5 |
| Phase Striders | Armor | Rare | +13% HP | **Head Start.** In the first 4 s of each wave, it attacks 12% faster. | 5.0 of 5 |
| Phaseweave Suit | Armor | Epic | +14.6% HP, 1 random (often DODGE) | **Phase Out.** Every 6th hit passes through it and deals no damage. | 7.5 of 7.5 |
| Gravimetric Gauntlet | Weapon | Epic | +14.6% ATK, 1 random (often SPECIAL) | **Collapse.** When any enemy falls, the space it leaves collapses onto the enemy at the front: 0.55x attack. | 7.4 of 7.5 |
| Dimensional Anchor | Accessory | Legendary | +10.7% DEFENSE, 2 random (often ENERGY) | **Drop Anchor.** It can't be Stunned, Frozen or Slowed, and each time one is stopped it gains 6 energy. | 11.4 of 11 (a guess: the holds it avoids) |
| Phantom Exosuit | Armor | Legendary | +17.8% HP, 2 random (often DODGE) | **Phantom Double.** Every 6 s it leaves an afterimage that takes the next attack in its place. | 11.2 of 11 |
| Reality Severer ★ | Weapon | Mythic | +20.6% ATK, 3 random (often CRIT DMG) | **One Clean Cut.** Every 8th attack deals 270% more damage. | 15.2 of 15 |

### Act 2, chapter 6 · Barber, Yellowcoat

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Pym Particle Capsule | Accessory | Rare | +13% HP | **Crack the Capsule.** The first time each wave it drops below 40% HP, it gets a Shield of 6% of its max HP. | 4.9 of 5 |
| Quantum Pulse Pistol | Weapon | Rare | +13% ATK | **Quick Draw.** Its first attack each wave deals 110% more damage. | 5.0 of 5 |
| Size-Shift Helmet | Armor | Rare | +13% HP | **Shrink Down.** While below 50% HP, it has 7% more dodge chance. | 5.2 of 5 |
| Molecular Weave Suit | Armor | Epic | +14.6% HP, 1 random (often LIFESTEAL) | **Reweave.** Every 8 s it mends: it ends a debuff on itself and heals 3.5% of its max HP. | 7.6 of 7.5 |
| Pym Particle Regulator | Accessory | Epic | +14.6% ATK, 1 random (often SPECIAL) | **Growth Dial.** At the start of each wave: +4% damage until the battle ends (up to 8%). | 7.4 of 7.5 (about +7.4% on average over a battle) |
| Stinger Gauntlet | Weapon | Legendary | +17.8% ATK, 2 random (often SPEED) | **Double Sting.** Each attack has a 25% chance to fire both emitters: 0.5x attack to its target and 0.5x to a second enemy. | 11.2 of 11 |
| Colossus Exosuit | Armor | Legendary | +17.8% HP, 2 random (often ATK) | **Grow Big.** Its ultimate makes it grow for 4 s: each attack also strikes every other enemy in place for 0.37x attack. | 11.1 of 11 |
| Quantum Hornet Stinger ★ | Weapon | Mythic | +20.6% ATK, 3 random (often CRIT) | **Pressure Points.** Every 6th attack stings its target five more times for 0.4x attack. | 15.0 of 15 |

### Act 2, chapter 7 · Snow Tempest, Titanium Guy, Red Dynamo

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Steel Combat Vest | Armor | Rare | +13% HP | **Fresh Plates.** At the start of each wave, it gets a Shield of 6% of its max HP. | 4.9 of 5 |
| Pulse Carbine | Weapon | Rare | +13% ATK | **Heads Down.** Every 4th attack Weakens its target 10% for 2 s. | 4.9 of 5 |
| Frostbitten Ushanka | Accessory | Rare | +10.4% SPEED | **Cold Stare.** Its first attack on each enemy Slows it 10% for 2 s. | 4.9 of 5 |
| Cryogenic Capacitor | Accessory | Epic | +14.6% ENERGY, 1 random (often SPECIAL) | **Cold Discharge.** Its ultimate also Freezes the enemy with the most HP for 0.8 s. | 7.2 of 7.5 |
| Titanium Warplate | Armor | Epic | +14.6% HP, 1 random (often DEFENSE) | **Titanium Frame.** It can't be Frozen or Slowed, and it has 4% more max HP. | 7.6 of 7.5 (a guess: the holds it avoids) |
| Absolute Zero Cannon | Weapon | Legendary | +17.8% ATK, 2 random (often SPEED) | **Brittle Cold.** Every 6th attack Slows its target 20% for 2 s, and it deals 16% more damage to Slowed or Frozen enemies. | 11.0 of 11 (counting only its own Slows) |
| Dynamo Reactor | Accessory | Legendary | +17.8% ENERGY, 2 random (often SPEED) | **Keep It Turning.** Each time it uses its ultimate, it keeps 16 energy for the next. | 10.8 of 11 |
| Crimson Overlord Armor ★ | Armor | Mythic | +20.6% HP, 3 random (often DEFENSE) | **Return Volley.** Every 4th hit it takes fires its chest cannons: 0.55x attack to every enemy in place. | 14.9 of 15 |

### Act 2, chapter 8 · Living Beam, Fire Force, Metal Monger

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Hammer Tactical Vest | Armor | Rare | +13% HP | **Field Plate.** The first hit it takes each wave deals no damage. | 5.6 of 5 |
| Hammer Pulse Carbine | Weapon | Rare | +13% ATK | **Hot Reload.** Each enemy it finishes: its next 2 attacks deal 70% more damage. | 5.0 of 5 |
| Arms Dealer's Case | Accessory | Rare | +13% ATK | **Mint Condition.** While above 75% HP, it deals 7% more damage. | 4.9 of 5 (a guess: how long a damage dealer stays that healthy) |
| Drone Command Module | Accessory | Epic | +14.6% ATK, 1 random (often CRIT) | **Drone Support.** Every 4 s, a drone shoots a random enemy for 0.55x attack. | 7.4 of 7.5 |
| Titan Assault Plating | Armor | Epic | +14.6% HP, 1 random (often ATK) | **Brace for It.** When an enemy special hits it, that hit deals only 40% of its damage. | 6.8 of 7.5 |
| Firepower Siege Cannon | Weapon | Legendary | +17.8% ATK, 2 random (often SPECIAL) | **Siege Fire.** Every 5th attack lobs a shell at the enemy at the back: 0.6x attack, and it Burns (15% of attack a second, 4 s). | 10.8 of 11 |
| Living Laser Core | Accessory | Legendary | +17.8% ATK, 2 random (often SPECIAL) | **Light Sweep.** Every 5 s, a beam sweeps the line: 0.34x attack to every enemy in place. | 11.0 of 11 |
| Iron Monger Warplate ★ | Armor | Mythic | +20.6% HP, 3 random (often ENERGY) | **Market Share.** When any enemy falls, it takes its cut: 4 energy, and it heals 2% of its max HP. | 14.9 of 15 |

### Act 2, chapter 9 · Radioactive Guy, Ezzkil Sten, Aldich Kian

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Extremis Reactor Core | Accessory | Epic | +29.2% CRIT DMG, 1 random (often ATK) | **Runaway Heat.** It deals 1.7% more damage for each second it isn't hit (up to 17%). | 7.7 of 7.5 |
| Inferno Gauntlet | Weapon | Legendary | +17.8% ATK, 2 random (often CRIT) | **Set Alight.** Its crits Burn their target (40% of attack a second, 4 s). | 10.8 of 11 |
| Extremis Overlord Armor | Armor | Legendary | +17.8% HP, 2 random (often LIFESTEAL) | **Too Hot to Touch.** When it's hit (at most once every 3 s), its attacker Burns (12% of attack a second, 3 s). While below 50% HP, it regenerates 1.2% of its max HP a second. | 11.3 of 11 |
| Extremis Injector | Weapon | Rare | +13% ATK | **Hot Dose.** Every 5th attack heals it 2.2% of its max HP. | 4.9 of 5 |
| Scorched Dog Tags | Accessory | Rare | +13% HP | **Got Your Back.** When another hero drops below 50% HP (once per hero each wave), that hero regenerates 2.8% of its max HP a second for 4 s. | 5.0 of 5 |
| Singed Field Jacket | Armor | Rare | +13% HP | **Nothing Left to Burn.** It can't be Burned or Poisoned. | 5.1 of 5 (a guess: what Burns and Poisons cost a front hero a round) |
| Containment Vest | Armor | Epic | +14.6% HP, 1 random (often LIFESTEAL) | **Vent the Heat.** Every 6th hit it takes vents its heat: every enemy in place Burns (14% of attack a second, 3 s). | 7.6 of 7.5 |
| Dragonfire Fists ★ | Weapon | Mythic | +20.6% ATK, 3 random (often SPEED) | **Second Bite.** Every 3rd attack, the other fist bites too: 0.55x attack to the target, and it Burns (15% of attack a second, 3 s). | 15.0 of 15 |

### Act 2, chapter 10 · Canto

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Initiate's Signet | Accessory | Rare | +13% ENERGY | **First Lesson.** It starts each battle with 20 energy. | 4.5 of 5 (a guess: a battle of three rounds) |
| Jade Execution Blade | Weapon | Rare | +13% ATK | **Final Cut.** It deals 25% more damage to enemies below 30% HP. | 5.0 of 5 |
| Initiate's Gi | Armor | Rare | +13% HP | **Block Drill.** Every 5th hit it takes deals half damage. | 4.5 of 5 |
| Ten Rings Sentinel Armor | Armor | Epic | +14.6% HP, 1 random (often DEFENSE) | **Sentinel's Oath.** While it stands, the hero with the least HP takes 8% less damage. | 7.3 of 7.5 |
| Sovereign's Ten Rings ★ | Accessory | Mythic | +20.6% SPECIAL, 3 random (often ENERGY) | **All Ten.** Its ultimate also sends out all ten rings: each strikes a random enemy for 0.35x attack. | 15.0 of 15 |
| Temple Guard Halberd | Weapon | Epic | +14.6% ATK, 1 random (often CRIT DMG) | **Hold the Gate.** When an enemy uses its special, it answers with a 0.85x attack strike. | 7.6 of 7.5 |
| Jade Dragon Staff | Weapon | Legendary | +17.8% ATK, 2 random (often ENERGY) | **Jade Spirit.** Every 7 s, the jade dragon strikes the enemy with the most HP for 0.9x attack and heals the hero with the least HP 2% of its max HP. | 10.8 of 11 |
| Canto's Royal Robe | Armor | Legendary | +17.8% HP, 2 random (often ENERGY) | **Ring Ward.** At the start of each wave and each time it uses its ultimate, it gets a Shield of 5% of its max HP. While it has a Shield, it takes 8% less damage. | 11.4 of 11 (a guess: how long the Shields last) |

### Act 3, chapter 1 · Morphique

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Brotherhood Knife | Weapon | Epic | +14.6% ATK, 1 random (often CRIT DMG) | **Knife in the Dark.** It deals 11% more damage to enemies that are attacking another hero. | 7.7 of 7.5 (a guess: how often its target is busy with someone else) |
| Brotherhood Vest | Armor | Epic | +14.6% HP, 1 random (often LIFESTEAL) | **Rally the Cause.** Every 4th hit it takes, every hero gets 1.5 energy. | 8.1 of 7.5 |
| Psionic Circlet | Accessory | Epic | +14.6% ENERGY, 1 random (often SPECIAL) | **Mind Static.** When an enemy uses its special, it's Weakened 20% for 2 s. | 7.8 of 7.5 |
| Crescent Reaper | Weapon | Legendary | +17.8% ATK, 2 random (often SPEED) | **Follow Through.** Each enemy it finishes: the swing carries on through every other enemy in place for 1.5x attack. | 10.8 of 11 |
| Hornguard Carapace | Armor | Legendary | +17.8% HP, 2 random (often ATK) | **Horns Out.** Every 3rd hit it takes, its horns answer: 0.9x attack to the attacker. | 10.8 of 11 |
| Metamorph Blades ★ | Weapon | Mythic | +20.6% ATK, 3 random (often CRIT) | **Two Faces.** Its attacks change shape in turn: one deals 45% more damage, the next heals it 0.9% of its max HP. | 15.2 of 15 |
| Crown of Evolution ★ | Accessory | Secret | +24.6% SPECIAL, 4 random (often ENERGY) | **Rapid Mutation.** Every 5 s it mutates, in turn: it deals 25% more damage for 5 s, takes 12% less damage for 5 s, or gets 7 energy. | 18.8 of 19 |
| Shapeshifter's Hide ★ | Armor | Mythic | +20.6% HP, 3 random (often DODGE) | **Borrowed Face.** Every 6th hit it takes lands on a double: it deals no damage, and the attacker is Confused 15% for 3 s. | 15.1 of 15 |

### Act 3, chapter 2 · Senti Robot

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Hunter Rifle | Weapon | Epic | +14.6% ATK, 1 random (often CRIT) | **Target Lock.** Each attack on the same enemy: 2% faster attacks, up to 10% (it starts over on a new enemy). | 7.5 of 7.5 (a guess: about +6% on average) |
| Hunter Plating | Armor | Epic | +14.6% HP, 1 random (often DEFENSE) | **Learning Curve.** Each hit it takes: 1% less damage taken until the wave ends, up to 6%. | 7.5 of 7.5 |
| Hunter Visor | Accessory | Epic | +7.3% CRIT, 1 random (often CRIT DMG) | **Weak Point Scan.** Every 6 s, the enemy with the most HP is Armor broken 13% for 2 s. | 7.5 of 7.5 |
| Hunter Beam Cannon | Weapon | Legendary | +17.8% ATK, 2 random (often SPECIAL) | **Clean Sweep.** Every 3rd attack is a beam that runs on through every enemy behind the target: 0.37x attack. | 11.1 of 11 |
| Prime Hunter Armor | Armor | Legendary | +17.8% HP, 2 random (often ENERGY) | **Countermeasures.** When an enemy uses its special, it takes 14% less damage (Guard) for 3 s. | 11.1 of 11 |
| Adaptive Core ★ | Accessory | Mythic | +20.6% ATK, 3 random (often SPECIAL) | **Learned Behavior.** When an enemy uses its special, it learns: +5% damage until the battle ends, up to 20%. | 13.3 of 15 (a guess: about +13% on average over a battle) |
| Final Directive ★ | Weapon | Secret | +24.6% ATK, 4 random (often CRIT) | **Termination Order.** It deals 40% more damage to enemies below 40% HP, and each enemy it finishes gives it Haste 20% for 4 s. | 18.4 of 19 |
| Overseer Warplate ★ | Armor | Mythic | +20.6% HP, 3 random (often DEFENSE) | **Return Fire.** Every 3rd hit it takes deals half damage, and the armor fires back: 0.6x attack to the attacker. | 14.7 of 15 |

### Act 3, chapter 3 · Jugg Titan

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Piston Hammer | Weapon | Epic | +14.6% ATK, 1 random (often SPEED) | **Full Stroke.** Every 6th attack deals 40% more damage and Stuns its target for 0.3 s. | 7.5 of 7.5 |
| Enhanced Combat Vest | Armor | Epic | +14.6% HP, 1 random (often SPEED) | **Emergency Dose.** The first time each wave it drops below 50% HP, it regenerates 1.7% of its max HP a second for 4 s. | 7.7 of 7.5 |
| Enhancer Serum | Accessory | Epic | +14.6% ATK, 1 random (often SPEED) | **Peak Hours.** In the first 5 s of each wave, it deals 18% more damage. | 7.5 of 7.5 |
| Magma Mace | Weapon | Legendary | +17.8% ATK, 2 random (often SPECIAL) | **Cracked Ground.** Every 4th attack cracks the ground: 0.35x attack to every other enemy in place, and its target Burns (10% of attack a second, 3 s). | 11.2 of 11 |
| Unstoppable Armor | Armor | Legendary | +17.8% HP, 2 random (often DEFENSE) | **Gather Momentum.** Each attack: +1.5% damage until the wave ends, up to 15%. | 11.2 of 11 |
| Titan's Ruby Heart ★ | Accessory | Mythic | +20.6% HP, 3 random (often DEFENSE) | **Heavy Heartbeat.** Every 8 s its heart beats: it gets a Shield of 8% of its max HP, and its next attack deals 80% more damage. | 15.1 of 15 |
| Cataclysm Axe ★ | Weapon | Secret | +24.6% ATK, 4 random (often CRIT DMG) | **Molten Edge.** Every 3rd attack sets its target on fire (Burn, 15% of attack a second, 4 s), and it deals 12% more damage to Burning enemies. | 18.6 of 19 (a guess: its target Burns most of the time) |
| Living Magma Armor ★ | Armor | Mythic | +20.6% HP, 3 random (often LIFESTEAL) | **Lava Skin.** When it's hit (at most once every 3 s), its attacker Burns (20% of attack a second, 3 s). While below 50% HP, it takes 10% less damage. | 15.8 of 15 |

### Act 3, chapter 4 · Bladetooth, Professor Magnet

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Magnetic Lance | Weapon | Epic | +14.6% ATK, 1 random (often SPECIAL) | **Pulled In.** Every 5th attack is drawn on to the enemy at the back: 0.8x attack. | 7.2 of 7.5 |
| Scrap Iron Plate | Armor | Epic | +14.6% HP, 1 random (often DEFENSE) | **Scrap Collector.** When any enemy falls, its metal flies onto the plate: a Shield of 3% of its max HP. | 7.3 of 7.5 |
| Lodestone Pendant | Accessory | Epic | +8.8% DEFENSE, 1 random (often HP) | **Return to Sender.** When a ranged enemy hits it, the shot flies back: 0.5x attack to that enemy. | 7.2 of 7.5 |
| Bladetooth's Claws | Weapon | Legendary | +17.8% ATK, 2 random (often LIFESTEAL) | **Feral.** Its crits leave claw marks: its target Bleeds (30% of attack a second, 4 s), and it heals 2% of its max HP. | 11.5 of 11 |
| Magnet's Regalia | Armor | Legendary | +17.8% HP, 2 random (often ENERGY) | **Iron Filings.** Every 5th hit it takes, filings burst out of it: every enemy in place has its armor broken 8% for 3 s. | 11.1 of 11 |
| Crown of Polarity ★ | Accessory | Mythic | +20.6% SPECIAL, 3 random (often ENERGY) | **North and South.** Every 6 s its poles switch, in turn: every enemy in place has its armor broken 10% for 3 s, or every hero gets a Shield of 2.5% of its max HP. | 15.5 of 15 |
| Poleshift Blade ★ | Weapon | Secret | +24.6% ATK, 4 random (often SPEED) | **Long Arm.** Each attack also throws a shard at the enemy at the back: 0.42x attack. | 18.9 of 19 |
| Magnetic Sovereign Armor ★ | Armor | Mythic | +20.6% HP, 3 random (often DODGE) | **Repulsion.** Each hit it takes has a 25% chance to throw the attacker back: 0.6x attack, and it's Stunned for 0.5 s. | 14.4 of 15 |

### Act 3, chapter 5 · Absorbing Guy, Abom

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Gamma Knuckles | Weapon | Epic | +14.6% ATK, 1 random (often CRIT DMG) | **Bad Temper.** While below 50% HP, it deals 25% more damage. | 7.5 of 7.5 |
| Gamma Hazard Plate | Armor | Epic | +14.6% HP, 1 random (often LIFESTEAL) | **Soak It Up.** Every 4th hit it takes heals it 3.3% of its max HP. | 7.4 of 7.5 |
| Gamma Shard Necklace | Accessory | Epic | +7.3% CRIT, 1 random (often ATK) | **Fallout.** When an enemy it hit falls, every enemy left in place is Poisoned (1% of its max HP a second, 4 s). | 8.1 of 7.5 |
| Irradiated Gauntlet | Weapon | Legendary | +17.8% ATK, 2 random (often HP) | **Half-Life.** Every 5th attack hits for 0.35x attack more, and its target is Poisoned (1% of its max HP a second, 6 s). | 11.2 of 11 |
| Gamma Reactor Plate | Armor | Legendary | +17.8% HP, 2 random (often ATK) | **Meltdown.** The first time each wave it drops below 50% HP, it melts down: 0.8x attack to every enemy in place. | 10.8 of 11 |
| Abominable Heart ★ | Accessory | Mythic | +20.6% HP, 3 random (often ATK) | **Bigger Every Time.** When any enemy falls: +2% damage until the battle ends, up to 16%, and it heals 1.5% of its max HP. | 15.1 of 15 (a guess: about +10% on average over a battle) |
| Gamma King's Gauntlet ★ | Weapon | Secret | +24.6% ATK, 4 random (often CRIT DMG) | **Twice the Fist.** Every 4th attack deals 110% more damage, and its target is Poisoned (1% of its max HP a second, 4 s). | 19.1 of 19 |
| Absorbing Hide ★ | Armor | Mythic | +20.6% HP, 3 random (often DEFENSE) | **Hard as What Hits It.** Each hit it takes: 1.2% less damage taken until the wave ends, up to 12%. | 15.0 of 15 |

### Act 3, chapter 6 · B-Bomb, Red Angry Hero

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Breaching Hammer | Weapon | Epic | +14.6% ATK, 1 random (often SPECIAL) | **Breach and Clear.** Its first attack each wave also hits every enemy in place for 0.55x attack. | 7.4 of 7.5 |
| Gamma Trooper Armor | Armor | Epic | +14.6% HP, 1 random (often DODGE) | **Dig In.** In the first 6 s of each wave, it takes 9% less damage. | 7.5 of 7.5 |
| Commander's Amulet | Accessory | Epic | +14.6% SPECIAL, 1 random (often CRIT) | **Open Fire.** Each time it uses its ultimate, every other hero deals 8% more damage (Might) for 4 s. | 7.0 of 7.5 |
| Red-Hot Axe | Weapon | Legendary | +17.8% ATK, 2 random (often SPEED) | **Running Hot.** For 5 s after its ultimate, it attacks 21% faster. | 10.9 of 11 |
| Pressure Plate Armor | Armor | Legendary | +17.8% HP, 2 random (often ATK) | **Under Pressure.** Each hit it takes: +1.5% damage until the wave ends, up to 15%. | 11.2 of 11 |
| Redline Core ★ | Accessory | Mythic | +20.6% ATK, 3 random (often CRIT DMG) | **Chain Detonation.** Every 5th crit the team lands goes off: 0.9x attack to every enemy in place. | 14.6 of 15 (a guess: six team crits a round) |
| Axe of the Red General ★ | Weapon | Secret | +24.6% ATK, 4 random (often CRIT) | **Rules of Engagement.** Its crits set their target on fire (Burn, 45% of attack a second, 4 s), and it deals 20% more damage to Elites and Bosses. | 17.1 of 19 |
| Supergamma Armor ★ | Armor | Mythic | +20.6% HP, 3 random (often LIFESTEAL) | **Never Cools Down.** While below 50% HP, it deals 30% more damage and regenerates 1.3% of its max HP a second. | 14.3 of 15 |

### Act 3, chapter 7 · Wonder Skroll Lieutenant, Bokpai, Wonder Skroll

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Infiltrator's Kris | Weapon | Epic | +14.6% ATK, 1 random (often CRIT) | **Double Agent.** Its first attack each wave Confuses its target 20% for 3 s. | 7.6 of 7.5 |
| Skroll Skinsuit | Armor | Epic | +14.6% HP, 1 random (often DODGE) | **Stretch With It.** Every 3rd hit it takes deals half damage. | 7.5 of 7.5 |
| Skroll Genome Medallion | Accessory | Epic | +14.6% ENERGY, 1 random (often SPECIAL) | **Copycat.** When another hero uses its ultimate, it gets 4 energy. | 8.1 of 7.5 |
| Frostclaw Gauntlet | Weapon | Legendary | +17.8% ATK, 2 random (often CRIT) | **Cold Grip.** Each attack chills its target. The 5th chill Freezes it for 0.6 s (a Boss takes 1.2x attack instead). | 10.8 of 11 |
| Crystalback Armor | Armor | Legendary | +17.8% HP, 2 random (often DEFENSE) | **Ice Thorns.** Every 4th hit it takes, ice bites back: 0.5x attack to the attacker, and it's Slowed 17% for 2 s. | 11.2 of 11 |
| Fourfold Sigil ★ | Accessory | Mythic | +20.6% SPECIAL, 3 random (often ATK) | **Stolen Powers.** Every 4 s it borrows a power, in turn: Stone (a Shield of 6% of its max HP), Flame (1.1x attack to a random enemy), Ice (Freezes the enemy with the most HP for 0.55 s) and Force (7 energy). | 14.6 of 15 |
| Wonder Fist ★ | Weapon | Secret | +24.6% ATK, 4 random (often SPECIAL) | **Rock, Fire, Ice.** Every 2nd attack borrows the next power, in turn: Rock (90% more damage), Fire (Burn, 28% of attack a second, 3 s) and Ice (Slow 25%, 1.5 s). | 19.2 of 19 |
| Unseen Mantle ★ | Armor | Mythic | +20.6% HP, 3 random (often ENERGY) | **Force Bubble.** Every 10 s, the hero with the least HP gets a Shield of 18% of its max HP. | 14.6 of 15 |

### Act 3, chapter 8 · Arkangel, Exudos, Crisis

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Celestial Khopesh | Weapon | Epic | +14.6% ATK, 1 random (often LIFESTEAL) | **Cull the Weak.** Every 4th attack also cuts the enemy with the least HP: 0.65x attack. | 7.3 of 7.5 |
| Temple Guardian Cuirass | Armor | Epic | +14.6% HP, 1 random (often ENERGY) | **Still Standing.** At the start of each wave, it heals 6.5% of its max HP. | 7.3 of 7.5 |
| Gene-Seal Pendant | Accessory | Epic | +14.6% HP, 1 random (often LIFESTEAL) | **Natural Selection.** When an enemy it hit falls, it heals 4.4% of its max HP. | 7.4 of 7.5 |
| Arkangel's Wingblade | Weapon | Legendary | +17.8% ATK, 2 random (often SPEED) | **Loose Feathers.** Each attack has a 35% chance to shed a steel feather at a random enemy: 0.7x attack. | 11.0 of 11 |
| Horseman's Plate | Armor | Legendary | +17.8% HP, 2 random (often ATK) | **Ride Out.** Each time it uses its ultimate, it takes 28% less damage (Guard) for 3 s. | 11.1 of 11 |
| Crown of the First One ★ | Accessory | Mythic | +20.6% ATK, 3 random (often HP) | **Favor the Fittest.** Every 8 s, the hero with the most attack deals 25% more damage (Might) for 4 s. | 15.4 of 15 (a guess: the strongest hero deals about a third of the team's damage) |
| Scepter of Evolution ★ | Weapon | Secret | +24.6% ATK, 4 random (often ENERGY) | **Rewritten.** Every 4th attack rewrites its target: 0.4x attack more, and it's Weakened 15% for 4 s. | 19.1 of 19 |
| Celestial Colossus Armor ★ | Armor | Mythic | +20.6% HP, 3 random (often DEFENSE) | **Outgrow Them.** When any enemy falls: 2% more max HP until the battle ends, up to 20%. It also takes 3% less damage. | 15.0 of 15 (a guess: about +10% on average over a battle) |

### Act 3, chapter 9 · Tyran, Aberrant Cro, Mole Guy & Gaginto

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Moloid Cleaver | Weapon | Epic | +14.6% ATK, 1 random (often CRIT DMG) | **From Below.** Every 6 s, something digs up under a random enemy: 0.85x attack. | 7.6 of 7.5 |
| Stonehide Armor | Armor | Epic | +14.6% HP, 1 random (often DEFENSE) | **Bedrock.** While below 50% HP, it takes 15% less damage. | 7.5 of 7.5 |
| Emerald Claw Amulet | Accessory | Epic | +4.4% LIFESTEAL, 1 random (often CRIT) | **Feeding Time.** Each crit heals it 4.5% of its max HP. | 7.6 of 7.5 |
| Volcanic Maul | Weapon | Legendary | +17.8% ATK, 2 random (often SPECIAL) | **Aftershock.** Every 4th attack: 1 s later the ground shakes, 0.33x attack to every enemy in place. | 11.1 of 11 |
| Three-Headed Dragon Mail | Armor | Legendary | +17.8% HP, 2 random (often ATK) | **Three Mouths to Feed.** Every 4th hit it takes, all three heads bite: 0.4x attack each at random enemies. | 10.8 of 11 |
| Scepter of the Underground ★ | Weapon | Mythic | +20.6% ATK, 3 random (often ENERGY) | **Monster Call.** Every 7 s a giant hand comes up through the floor: 0.65x attack to every enemy in place. | 15.0 of 15 |
| Heart of the Deep ★ | Accessory | Secret | +24.6% SPECIAL, 4 random (often ATK) | **King of Monsters.** While it stands, every hero deals 4.5% more damage. | 18.0 of 19 |
| Crystal Golem Armor ★ | Armor | Mythic | +20.6% HP, 3 random (often LIFESTEAL) | **Crystal Growth.** Every 4 s a crystal grows on it: a Shield of 6% of its max HP. | 14.6 of 15 |

### Act 3, chapter 10 · Rama Tit, Red Centuri, Conqueror

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Chronal Blade | Weapon | Epic | +14.6% ATK, 1 random (often SPEED) | **Lost Time.** Every 4th attack steals a second: its target is Slowed 10% for 2 s, and it attacks 5% faster for 2 s. | 7.5 of 7.5 |
| Timekeeper's Suit | Armor | Epic | +14.6% HP, 1 random (often DODGE) | **Turn Back the Clock.** The first time each wave it drops below 50% HP, it heals 6.7% of its max HP. | 7.5 of 7.5 |
| Wings of Time Amulet | Accessory | Epic | +11.7% SPEED, 1 random (often ENERGY) | **Time Flies.** At the start of each wave, every hero attacks 6% faster (Haste) for 3 s. | 7.5 of 7.5 |
| Centuri's War Axe | Weapon | Legendary | +17.8% ATK, 2 random (often CRIT DMG) | **Press the Advantage.** After each crit, its next attack deals 160% more damage. | 10.8 of 11 |
| Centuri's War Plate | Armor | Legendary | +17.8% HP, 2 random (often DEFENSE) | **Royal Guard.** When any hero uses its ultimate, it gets a Shield of 3.4% of its max HP. | 11.0 of 11 |
| Chronosphere ★ | Accessory | Mythic | +20.6% ENERGY, 3 random (often SPEED) | **Borrowed Time.** Every 6 s, every hero gets 3 energy. | 16.2 of 15 |
| Eternity's Edge ★ | Weapon | Secret | +24.6% ATK, 4 random (often SPECIAL) | **It Already Happened.** Every attack lands again 2 s later: 0.45x attack. | 18.8 of 19 (a guess: its target is still there 93% of the time) |
| Conqueror's Chronal Armor ★ | Armor | Mythic | +20.6% HP, 3 random (often ENERGY) | **Future Self.** Once a wave, when it would fall, its future self steps in: it's left at 15% HP instead. Each time it uses its ultimate, it heals 7% of its max HP. | 15.1 of 15 |

### Boss Rush 1 · Teflan

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Meridian Rift Lance ★ | Weapon | Secret | +24.6% ATK, 4 random (often SPECIAL) | **Rift Line.** Every 4th attack pierces the line: 0.9x attack to every enemy behind its target. It also gives +4% attack. | 19.2 of 19 |
| Continental Atlas Carapace ★ | Armor | Secret | +24.6% HP, 4 random (often DEFENSE) | **Plate Tectonics.** Each hit it takes: 2% less damage taken until the wave ends (up to 12%), and every 8th hit gives it a Shield of 3% of its max HP. It also gives +2% max HP. | 18.6 of 19 |
| Worldline Severance Cannon ★ | Weapon | Secret | +24.6% ATK, 4 random (often CRIT DMG) | **Severed Worldline.** Its crits fire a severance beam: 0.9x attack to every enemy in place. | 18.2 of 19 |
| Absolute Cosmos Astrolabe ★ | Accessory | Divine | +12.8% CRIT, 5 random (often SPECIAL) | **Star Chart.** At the start of each wave it charts the stars: every hero gets Might 8% for 6 s, and the enemy with the most HP is Armor broken 12% for 5 s. | 22.7 of 23 |

### Boss Rush 2 · Hargender

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Astral Axis Halberd ★ | Weapon | Secret | +24.6% ATK, 4 random (often CRIT DMG) | **Axis Sweep.** Each attack has a 15% chance to sweep every enemy in place for 0.7x attack. It also gives +5% attack. | 19.2 of 19 |
| World Metric Aegis ★ | Armor | Secret | +24.6% HP, 4 random (often DEFENSE) | **Measured Guard.** When it's hit (at most once every 5 s), that hit is halved and it gets Guard 15% for 2 s. It also gives +3% max HP. | 19.2 of 19 |
| Infinite Coordinate Engine ★ | Accessory | Secret | +19.7% SPEED, 4 random (often SPECIAL) | **Coordinate Lock.** Every 6 s it locks coordinates: the enemy with the most HP takes 1.2x attack and is Armor broken 12% for 3 s. | 21.2 of 19 |
| Absolute Measure of Creation ★ | Weapon | Divine | +25.6% ATK, 5 random (often SPEED) | **Measure of All.** Each attack: +3% damage until the wave ends (up to 24%), and every 5th attack also strikes the enemy behind its target for 0.5x attack. | 24.5 of 23 (about +20% on average over a wave) |

### Boss Rush 3 · Gameon

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| World Harvester Glaive ★ | Weapon | Secret | +24.6% ATK, 4 random (often LIFESTEAL) | **Reaping Arc.** Its attacks on enemies below 40% HP deal 35% more damage and heal it 2% of its max HP. It also gives +3% attack. | 19.1 of 19 |
| Singularity Crucible ★ | Accessory | Secret | +24.6% SPECIAL, 4 random (often ENERGY) | **Crucible Melt.** When any enemy falls, the crucible flares: the enemy with the most HP Burns (35% of attack a second, 4 s). | 18.9 of 19 |
| Genesis of the Collected Cosmos ★ | Weapon | Secret | +24.6% ATK, 4 random (often SPECIAL) | **Collected Light.** When an enemy it hit falls, it collects its light: every hero gets 3 energy, and it gets +3% damage until the battle ends (up to 15%). | 20.1 of 19 (about +8% on average over a battle) |
| Galactic Assimilation Aegis ★ | Armor | Divine | +25.6% HP, 5 random (often ENERGY) | **Assimilate.** Every 4th hit it takes is absorbed: it deals half damage and gives it 6 energy. It also gives +9% max HP. | 22.7 of 23 |

### Boss Rush 4 · Ezzon

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Planetary Inquiry Halberd ★ | Weapon | Secret | +24.6% ATK, 4 random (often CRIT) | **Inquiry.** Its attacks deal 30% more damage to enemies with a debuff, and its first attack each wave Weakens its target 20% for 4 s. It also gives +3% attack. | 19.0 of 19 |
| Omniscanner Aegis ★ | Armor | Secret | +24.6% HP, 4 random (often DEFENSE) | **Omniscan.** It takes 8% less damage from ranged enemies, and every 5th hit it takes Blinds the attacker 20% for 3 s. It also gives +4% max HP. | 18.7 of 19 |
| Genesis Horizon Scepter ★ | Weapon | Secret | +24.6% ATK, 4 random (often SPECIAL) | **Event Horizon.** When any hero uses its ultimate, the horizon flares: every enemy in place takes 0.35x attack. | 18.9 of 19 |
| Eye of Infinite Worlds ★ | Accessory | Divine | +12.8% CRIT, 5 random (often DODGE) | **All-Seeing.** +6% crit chance, and its first attack on each enemy is a crit. It also gives +3% crit chance. | 22.8 of 23 |

### Boss Rush 5 · Nezzran

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Dimensional Equation Scepter ★ | Weapon | Secret | +24.6% ATK, 4 random (often SPECIAL) | **Solve for X.** Every 5th attack solves its target: it takes 0.8x attack more and is Armor broken 10% for 3 s. It also gives +3% attack. | 18.9 of 19 |
| Infinite Matrix Aegis ★ | Armor | Secret | +24.6% HP, 4 random (often DEFENSE) | **Matrix Lattice.** Every 5th hit it takes is halved, and the attacker is Slowed 20% for 3 s. It also gives +5% max HP. | 18.9 of 19 |
| Paradox Engine ★ | Accessory | Secret | +19.7% SPEED, 4 random (often ENERGY) | **Paradox Loop.** Every 7 s, the enemy with the most HP is caught in a loop: Slowed 25% and Weakened 12% for 3 s. | 18.6 of 19 |
| The Final Equation ★ | Weapon | Divine | +25.6% ATK, 5 random (often CRIT) | **Q.E.D..** Its crits also strike every enemy in place for 0.9x attack and give it 4 energy. | 22.3 of 23 |

### Boss Rush 6 · Onege

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Genome Fracture Lance ★ | Weapon | Secret | +24.6% ATK, 4 random (often CRIT) | **Fracture.** Its attacks deal 25% more damage to Poisoned enemies, and its crits Poison their target (1.5% of its max HP a second, 4 s). It also gives +3% attack. | 19.1 of 19 |
| Planetary Examination Aegis ★ | Armor | Secret | +24.6% HP, 4 random (often DODGE) | **Examined.** When it's hit, 30% of the time it Weakens the attacker 15% for 3 s and heals 2% of its max HP. It also gives +3% max HP. | 18.9 of 19 |
| Genesis Probe of Infinite Worlds ★ | Weapon | Secret | +24.6% ATK, 4 random (often SPECIAL) | **Infinite Probe.** Every 4th attack probes its target: a random curse for 4 s, Weaken 20%, Armor break 15%, Slow 25% or Moonless 15%. | 18.4 of 19 |
| Singularity Specimen Vault ★ | Accessory | Divine | +25.6% HP, 5 random (often SPECIAL) | **Specimen Jar.** When an enemy it hit falls, it bottles a sample: the enemy with the most HP is Poisoned (2% of its max HP a second, 4 s) and every hero heals 3% of its max HP. It also gives +5% max HP. | 23.2 of 23 |

### Boss Rush 7 · Zyraan

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Staff of Cosmic Trials ★ | Weapon | Secret | +24.6% ATK, 4 random (often SPECIAL) | **Cosmic Trial.** Its first attack each wave Stuns its target for 1.5 s, and its attacks on Stunned enemies deal 30% more damage. It also gives +2% attack. | 18.5 of 19 (a guess: about a tenth of its damage goes to Stunned enemies) |
| Singularity Aegis ★ | Armor | Secret | +24.6% HP, 4 random (often DEFENSE) | **Event Shell.** Once a wave, when it would fall, it's left at 15% HP instead, and the first time each wave it drops below 30% HP it gets Guard 20% for 3 s. It also gives +4% max HP. | 19.1 of 19 (a guess: how often it saves the hero) |
| Ziran's Null Halo ★ | Accessory | Secret | +9.8% DODGE, 4 random (often DEFENSE) | **Null Field.** It can't be Stunned or Sealed, and after it dodges every hero gets Guard 12% for 3 s. It also gives +0.5% dodge. | 18.5 of 19 (a guess: the stuns and Seals it avoids) |
| Spear of Cosmic Perfection ★ | Weapon | Divine | +25.6% ATK, 5 random (often CRIT) | **Perfect Form.** Every 5th attack is perfect: a crit that deals 100% more damage and Stuns its target for 0.5 s. | 26.3 of 23 |

### Boss Rush 8 · Tiamout

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Herald of the Infinite ★ | Weapon | Secret | +24.6% ATK, 4 random (often SPECIAL) | **Herald's Call.** When it uses its ultimate, every other hero gets 5 energy and Might 8% for 4 s. It also gives +2% attack. | 19.1 of 19 |
| Nexus of All Voices ★ | Accessory | Secret | +24.6% ENERGY, 4 random (often HP) | **Chorus.** Every 8 s, every hero gets 3 energy and heals 1.5% of its max HP. It also gives +2% max HP. | 19.2 of 19 |
| The First Voice of Creation ★ | Weapon | Secret | +24.6% ATK, 4 random (often SPEED) | **First Word.** At the start of each wave, every hero gets 4 energy and Haste 5% for 4 s. | 19.2 of 19 |
| Armor of the Silent Cosmos ★ | Armor | Divine | +25.6% HP, 5 random (often DEFENSE) | **Silence.** Every 5th hit it takes Seals the attacker for 3 s (no specials) and gives it Guard 15% for 3 s. It also gives +7% max HP. | 23.0 of 23 |

### Boss Rush 9 · Scataan

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Scepter of Celestial Consensus ★ | Weapon | Secret | +24.6% ATK, 4 random (often SPECIAL) | **Consensus.** When any hero uses its ultimate, every hero heals 1.5% of its max HP. It also gives +6% attack. | 19.5 of 19 |
| Omniversal Approval Engine ★ | Accessory | Secret | +24.6% HP, 4 random (often SPECIAL) | **Approval Engine.** Every 10 s, the hero with the least HP heals 8% of its max HP and gets a Shield of 6%. It also gives +2% max HP. | 18.6 of 19 |
| Absolute Verdict: Scepter of the One Above All ★ | Weapon | Secret | +24.6% ATK, 4 random (often SPECIAL) | **One Above All.** When any hero uses its ultimate, every hero gets a Shield of 2% of its max HP. | 21.6 of 19 |
| Armor of Absolute Consensus ★ | Armor | Divine | +25.6% HP, 5 random (often DEFENSE) | **Shared Load.** When another hero drops below 50% HP (once per hero each wave), it shares the load: that hero gets a Shield of 15% of its max HP and Guard 15% for 3 s. It also gives +8% max HP. | 22.5 of 23 |

### Boss Rush 10 · Arish

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Planetbreaker Scepter ★ | Weapon | Secret | +24.6% ATK, 4 random (often CRIT DMG) | **Crust Cracker.** It deals 35% more damage to Elites and Bosses, and every 5th attack quakes every enemy in place for 0.3x attack. It also gives +2% attack. | 18.9 of 19 |
| Armor of the Final Verdict ★ | Armor | Secret | +24.6% HP, 4 random (often ATK) | **Final Appeal.** Once a wave, when it would fall, it's left at 15% HP instead, and the first time each wave it drops below 30% HP it strikes every enemy in place for 0.5x attack. It also gives +5% max HP. | 19.0 of 19 (a guess: how often it saves the hero) |
| World Sentence Core ★ | Accessory | Secret | +24.6% ATK, 4 random (often CRIT) | **Sentenced.** Every 6 s, the enemy with the least HP takes 2x attack. It also gives +1% attack. | 19.0 of 19 |
| Final Judgment ★ | Weapon | Divine | +25.6% ATK, 5 random (often CRIT) | **Judgment Day.** It deals 50% more damage to enemies below 40% HP, and when an enemy it hit falls every hero gets 2 energy. | 22.1 of 23 |

### Origin Boss · Dormama (Mystic: passives 1.25x on a Mystic hero)

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Dark Dimension Scepter | Weapon | Legendary | +17.8% ATK, 2 random (often SPECIAL) | **Dark Kindling.** Its first attack on each enemy sets it Burning (25% of attack a second, 4 s). | 11.2 of 11 |
| Dread Lord's Cuirass | Armor | Legendary | +17.8% HP, 2 random (often DEFENSE) | **Dread Silence.** The first time each wave it drops below 50% HP, every enemy in place is Sealed for 3 s (no specials). | 12.1 of 11 |
| Ember of the Dark Dimension | Accessory | Legendary | +8.9% CRIT, 2 random (often CRIT DMG) | **Ember Leap.** When a Burning enemy falls, its ember leaps to the enemy with the most HP (Burn, 35% of attack a second, 4 s), and it gets 6 energy. | 10.3 of 11 |
| Infernal Sovereign's Crown ★ | Armor | Mythic | +20.6% HP, 3 random (often ENERGY) | **Sovereign's Pyre.** When it uses its ultimate, every enemy in place Burns (20% of attack a second, 4 s), and every other hero gets 2 energy. | 14.9 of 15 |
| Heart of the Dark Dimension ★ | Accessory | Secret | +24.6% ATK, 4 random (often SPECIAL) | **Burning Realm.** Every 10 s, the realm burns every enemy in place (Burn, 20% of attack a second, 4 s), and it deals 15% more damage to Burning enemies. | 19.0 of 19 |

### Origin Boss · Xu Wenxu (Skill: passives 1.25x on a Skill hero)

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Ten Rings Warlord Blade | Weapon | Legendary | +17.8% ATK, 2 random (often CRIT DMG) | **Warlord's Opening.** At the start of each wave, its first 3 attacks deal 80% more damage. | 10.8 of 11 |
| Immortal Warlord's Battle Armor | Armor | Legendary | +17.8% HP, 2 random (always DODGE) | **Flowing Counter.** After it dodges, it gets Guard 20% for 3 s and counters the attacker for 0.6x attack. | 10.6 of 11 |
| Immortal Dynasty Jade Pendant | Accessory | Legendary | +17.8% HP, 2 random (often ENERGY) | **Undying Dynasty.** Once a wave, when it would fall, it's left at 25% HP instead and gets 6 energy. | 11.2 of 11 (a guess: how often it saves the hero) |
| Crimson Conqueror's Gauntlet ★ | Armor | Mythic | +20.6% HP, 3 random (often CRIT) | **Conqueror's Wrath.** Each hit it takes gives it 3.5% more damage until the wave ends, up to 21%. | 14.9 of 15 (about +15% on average over a wave) |
| The Ten Rings of Immortality ★ | Weapon | Secret | +24.6% ATK, 4 random (often SPEED) | **Tenth Ring.** Every 10th attack, the ten rings fly out: 1x attack to every enemy in place, and its next 3 attacks deal 40% more. | 18.9 of 19 |

### Origin Boss · The Creator (Tech: passives 1.25x on a Tech hero)

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Elastic Disruptor | Weapon | Legendary | +17.8% ATK, 2 random (often CRIT) | **Full Extension.** Every 3rd attack stretches to the enemy at the back for 0.75x attack as well. | 11.2 of 11 |
| Maker's Black Carapace | Armor | Legendary | +17.8% HP, 2 random (often DEFENSE) | **Self-Repair.** When it's hit while it has no Shield (at most once every 6 s), it gets a Shield of 7% of its max HP. | 11.3 of 11 |
| Dimensional Calculator | Accessory | Legendary | +8.9% CRIT, 2 random (often SPECIAL) | **Calculated Follow-Up.** When another hero uses its ultimate, it follows up: 0.8x attack to the enemy with the most HP. | 10.8 of 11 |
| Maker's Cerebral Helmet ★ | Armor | Mythic | +20.6% HP, 3 random (often ENERGY) | **Precomputed Defense.** At the start of each wave, every hero gets a Shield of 5.5% of its max HP. | 14.8 of 15 |
| Reality Rewrite Engine ★ | Accessory | Secret | +24.6% SPECIAL, 4 random (often ENERGY) | **Rewrite Cycle.** Every 8 s, it rewrites the squad: every hero ends one debuff and gets 3 energy. | 18.9 of 19 |

### Origin Boss · Odin (Cosmic: passives 1.25x on a Cosmic hero)

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Gungnir | Weapon | Legendary | +17.8% ATK, 2 random (often CRIT DMG) | **Return to Hand.** When an enemy it hit falls, Gungnir flies on to the enemy with the most HP: 1.6x attack. | 10.8 of 11 |
| All-Father's Battleplate | Armor | Legendary | +17.8% HP, 2 random (often DEFENSE) | **All-Father's Shelter.** While it stands, every hero takes 3% less damage. | 10.5 of 11 |
| Odin's Golden Eyepatch | Accessory | Legendary | +8.9% CRIT, 2 random (often CRIT DMG) | **Wisdom of the Eye.** Its crits give every hero 2.5 energy. | 10.1 of 11 (more with its CRIT) |
| Draupnir ★ | Accessory | Mythic | +20.6% ATK, 3 random (often ENERGY) | **Ninth Night.** Whenever any hero uses its ultimate, every hero gets 2% more damage until the wave ends, up to 8%. | 15.8 of 15 (about +4.5% on average over a wave) |
| Odinforce Heart ★ | Accessory | Secret | +24.6% HP, 4 random (often ATK) | **Odinforce.** While it stands, every hero deals 5% more damage. It also gives +2% max HP. | 19.6 of 19 |

### Origin Boss · Mister Wicked (Mutant: passives 1.25x on a Mutant hero)

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Essex Genetic Scepter | Weapon | Legendary | +17.8% ATK, 2 random (often LIFESTEAL) | **Gene Splice.** Each attack has a 20% chance to curse its target for 3 s: Weakened 20%, Slowed 20%, Armor broken 15% or Blinded 20%. | 10.9 of 11 |
| Sinister's Ceremonial Cuirass | Armor | Legendary | +17.8% HP, 2 random (often LIFESTEAL) | **Harvested Vigor.** When an enemy it hit falls, it heals 7% of its max HP. | 11.8 of 11 |
| Essex DNA Signet | Accessory | Legendary | +8.9% CRIT, 2 random (often LIFESTEAL) | **DNA Sample.** Its first attack on each enemy takes a sample: it heals 2.5% of its max HP and gets 2 energy. | 10.4 of 11 |
| Crimson Genome Gauntlet ★ | Weapon | Mythic | +20.6% ATK, 3 random (often CRIT DMG) | **Genome Rend.** Its crits rend the target's genes: it's Weakened 20% for 4 s, and the wearer heals 2% of its max HP. | 15.0 of 15 |
| The Prime Genome ★ | Accessory | Secret | +7.4% LIFESTEAL, 4 random (often HP) | **Prime Strain.** While it stands, every hero has 2.5% more lifesteal. | 18.4 of 19 |

### Origin Boss · Elevated Evolusionary (Science: passives 1.25x on a Science hero)

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Graviton Gauntlet | Weapon | Legendary | +17.8% ATK, 2 random (often SPEED) | **Heavy Hand.** Its first attack on each enemy Slows it 15% for 3 s. | 11.0 of 11 |
| Evolutionary Carapace | Armor | Legendary | +17.8% HP, 2 random (often DEFENSE) | **Adaptive Plating.** Every 10 s in a fight, it adapts: 2.5% less damage taken until the battle ends, up to 12.5%. | 10.4 of 11 (about 6% on average over a battle) |
| Genetic Reconstructor | Accessory | Legendary | +17.8% HP, 2 random (often ENERGY) | **Reconstruct.** The first time each wave it drops below 50% HP, it heals 8% of its max HP and ends 2 debuffs. | 11.2 of 11 |
| Crimson Graviton Scepter ★ | Weapon | Mythic | +20.6% ATK, 3 random (often SPECIAL) | **Graviton Crescent.** Every 4th attack throws a crescent through the line: 0.45x attack to every enemy in place. | 15.2 of 15 |
| Singularity of Perfect Evolution ★ | Accessory | Secret | +24.6% SPECIAL, 4 random (often ATK) | **Perfect Evolution.** When it uses its ultimate, it evolves: 6% more damage until the battle ends (up to 30%), and every other hero gets 3 energy. | 18.1 of 19 (about +12% on average over a battle) |

### World Boss · Galaxus (planned in W2, built in W6)

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| World Devourer's Scepter | Weapon | Legendary | +17.8% ATK, 2 random (often ENERGY) | **Devouring Bite.** Every 4th attack bites: 0.5x attack more to its target, and it gets 3 energy. | 10.7 of 11 |
| Planetbreaker Gauntlet | Weapon | Legendary | +17.8% ATK, 2 random (often CRIT DMG) | **Planetbreaker.** It deals 15% more damage to enemies with more max HP than it. | 11.2 of 11 (W11: about 75% of its damage goes to bigger enemies) |
| Devourer's Helmet ★ | Armor | Mythic | +20.6% HP, 3 random (often ENERGY) | **Endless Hunger.** Each hit it takes gives it 1.5 energy, and every 6th hit it takes devours the attacker's strength: Weakened 15% for 4 s. | 15.9 of 15 |
| Cosmic Titan Chestplate ★ | Armor | Mythic | +20.6% HP, 3 random (often DEFENSE) | **Titan's Growth.** While it's below 50% HP, it takes 15% less damage and its attacks also strike every other enemy in place for 0.3x attack. | 15.6 of 15 |
| World-Heart Pendant ★ | Accessory | Secret | +24.6% HP, 4 random (often ENERGY) | **Heartbeat.** Whenever any hero uses its ultimate, the world's heart beats: every hero heals 2% of its max HP. | 18.0 of 19 |
| Power Cosmic Ring ★ | Accessory | Secret | +24.6% SPECIAL, 4 random (often ATK) | **Overflow.** When it uses its ultimate, the Power Cosmic overflows: every other hero gets 6 energy, and its next 3 attacks deal 60% more damage. | 20.2 of 19 |

### World Boss · Infinity (planned in W2, built in W6)

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Infinity Edge | Weapon | Legendary | +17.8% ATK, 2 random (often CRIT) | **Constellation.** Each attack sets a star on its target. At the 4th star the constellation bursts: 1x attack to that enemy, and its stars clear. | 11.2 of 11 |
| Celestial Scepter | Weapon | Legendary | +17.8% ATK, 2 random (often SPECIAL) | **Comet Trail.** For 6 s after its ultimate, each of its attacks also throws a comet at a random enemy for 0.55x attack. | 11.1 of 11 |
| Eternal Galaxy Armor ★ | Armor | Mythic | +20.6% HP, 3 random (always DODGE) | **Starlight Body.** It dodges 1.5% more, and after it dodges, a star falls on the attacker for 0.8x attack and every hero gets 3 energy. | 15.4 of 15 |
| Crown of the Cosmos ★ | Armor | Mythic | +20.6% HP, 3 random (often CRIT) | **Cosmic Order.** While it stands, every hero's ultimate deals 4% more damage. | 16.0 of 15 |
| Orb of Eternity ★ | Accessory | Secret | +24.6% ENERGY, 4 random (often SPECIAL) | **Eternal Turn.** Every 10 s in a fight: 3% more damage and 3% faster energy until the battle ends, up to 6 times. | 18.0 of 19 (about +9% of each on average over a battle) |
| Pendant of the Infinite ★ | Accessory | Secret | +12.3% CRIT, 4 random (often CRIT DMG) | **Falling Star.** +5% crit chance, and each crit throws a falling star at a random enemy for 1.4x attack. | 18.5 of 19 (more with its CRIT) |

### World Boss · The Above All (planned in W2, built in W6)

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Genesis Blade | Weapon | Legendary | +17.8% ATK, 2 random (often CRIT DMG) | **Act of Creation.** Each attack on the same enemy: 4% more damage, up to 20% (it starts over on a new enemy). | 10.8 of 11 |
| Staff of Creation | Weapon | Legendary | +17.8% ATK, 2 random (often SPECIAL) | **Prism Ray.** Each attack has a 25% chance to split into three rays: two enemies near its target take 0.5x attack each. | 11.2 of 11 |
| Armor of Omnipotence ★ | Armor | Mythic | +20.6% HP, 3 random (often DEFENSE) | **Undying Light.** Once a battle, when it falls, it rises again 3 s later with 30% of its max HP. It also gives +6% max HP. | 15.0 of 15 (a guess: what a revive is worth) |
| Crown of Eternity ★ | Armor | Mythic | +20.6% HP, 3 random (often ENERGY) | **Eternal Reign.** At the start of each wave, every hero gets Might 10% for 5 s. | 14.6 of 15 |
| Heart of Creation ★ | Accessory | Secret | +24.6% HP, 4 random (often SPECIAL) | **Living Light.** While it stands, every hero regenerates 0.5% of its max HP a second. It also gives +5% max HP. | 18.5 of 19 |
| Ring of Absolute Infinity ★ | Accessory | Secret | +24.6% ATK, 4 random (often CRIT) | **Untouched.** For each second it isn't hit, it deals 3.5% more damage, up to 35%. It also gives +8% crit damage. | 19.8 of 19 (W11: a hero keeps about 45% of it) |

### Raid · Deceptive God (planned in RD2, built in RD5)

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Deceptive Scepter ★ | Weapon | Mythic | +20.6% ATK, 3 random (often SPECIAL) | **Glorious Purpose.** It deals 30% more damage to Blinded or Confused enemies. | 15.0 of 15 (a guess: half its damage lands on them) |
| Deceptive Dagger | Weapon | Legendary | +17.8% ATK, 2 random (often CRIT DMG) | **Hidden Blade.** Every 4 s, its next attack is a hidden stab: a sure crit, and the target Bleeds (8% of attack a second, 4 s). | 10.1 of 11 |
| Deceptive Helmet ★ | Armor | Mythic | +20.6% HP, 3 random (often DODGE) | **Silver Tongue.** Each hit it takes has a 20% chance to Confuse the attacker for 3 s: 25% of its attacks strike its own side (or miss when it's alone). | 15.2 of 15 |
| Deceptive Cape | Armor | Legendary | +17.8% HP, 2 random (often ENERGY) | **Trickster's Exit.** The first time each wave it drops below 40% HP, it slips away in an illusion: enemies can't attack it for 2 s, and it heals 4% of its max HP. | 12.0 of 11 (once a wave, priced as once a round) |
| Deceptive Cube ★ | Accessory | Secret | +24.6% ENERGY, 4 random (often SPECIAL) | **Grand Deception.** Once a wave, when any hero would fall, it was only an illusion: that hero is left at 30% of its max HP, and the enemy that struck it is Confused 30% for 3 s. | 20.4 of 19 (a guess: how often it saves a hero) |

### Raid · Mad Robot (planned in RD2, built in RD5)

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Mad Robot's Shooter ★ | Weapon | Secret | +24.6% ATK, 4 random (often CRIT) | **Overheat.** Each attack heats the shooter: 5% faster attacks, up to 50%. At 50% it overheats: it vents for 1.5 s (no attacks), then fires a 4.5x attack blast at its target and cools down. | 19.0 of 19 |
| Mad Robot's Sword | Weapon | Legendary | +17.8% ATK, 2 random (often SPEED) | **Red Edge.** Every 4th attack cuts through its target's armor: it's Armor broken 8% for 4 s. | 11.6 of 11 |
| Mad Robot's Plate ★ | Armor | Mythic | +20.6% HP, 3 random (often DEFENSE) | **Deflector Plating.** Ranged attacks deal 22% less damage to it. | 14.7 of 15 (40% of its hits; more against three of the four raid bosses) |
| Mad Robot's Heart ★ | Accessory | Secret | +24.6% ATK, 4 random (often ENERGY) | **Power Grid.** While it stands, every hero's energy charges 5% faster. | 20.0 of 19 |
| Mad Robot's Crown ★ | Armor | Mythic | +20.6% HP, 3 random (often ENERGY) | **Threat Assessment.** Every 8 s it scans the field and locks onto the enemy with the most HP: a red reticle marks it, and it's Armor broken 18% for 4 s. | 15.7 of 15 |

### Raid · Gauntlet Titan (planned in RD2, built in RD5)

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Titan's Dualsword ★ | Weapon | Secret | +24.6% ATK, 4 random (often SPEED) | **Perfect Balance.** Above half HP it deals 15% more damage; below half, it takes 15% less. | 18.0 of 19 |
| Titan's Gauntlet ★ | Weapon | Secret | +24.6% ATK, 4 random (often SPECIAL) | **The Six Stones.** Every 4th attack fires the next stone, in turn: Power (2x attack more), Space (also strikes the enemy at the back for 1.5x), Reality (Blinds the target 30% for 3 s), Soul (heals it 5% of its max HP), Time (Haste 30% for 4 s) and Mind (Seals the target for 3 s). | 18.7 of 19 |
| Titan's Plate ★ | Armor | Mythic | +20.6% HP, 3 random (often DEFENSE) | **Inevitable.** It takes 1% less damage for each 4% of its HP it's missing, up to 20%. | 14.6 of 15 (a guess: a front hero misses about 35% of its HP) |
| Titan's Helmet ★ | Armor | Mythic | +20.6% HP, 3 random (often ENERGY) | **Unbowed.** While it stands, enemy specials deal 17% less damage to every hero. | 14.9 of 15 (a guess: a quarter of the damage heroes take is specials) |
| Titan's Gem ★ | Accessory | Mythic | +10.3% CRIT, 3 random (often CRIT DMG) | **Power Stone.** Every 2nd crit charges the stone to bursting: 2.5x attack more to the target, and it's Armor broken 15% for 4 s. | 15.0 of 15 (more with its CRIT) |

### Raid · Dr Demise (planned in RD2, built in RD5)

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Demise's Glove ★ | Weapon | Mythic | +20.6% ATK, 3 random (often CRIT) | **Emerald Lightning.** Each attack arcs to the enemy nearest its target for 0.35x attack (or strikes its target again when it's alone). | 15.8 of 15 |
| Demise's Staff ★ | Weapon | Mythic | +20.6% ATK, 3 random (often SPECIAL) | **Forbidden Arts.** It deals 20% more damage, but each of its attacks burns 1% of its max HP (never below 10%). | 14.6 of 15 |
| Demise's Mask ★ | Armor | Divine | +25.6% HP, 5 random (often LIFESTEAL) | **Doom's Retort.** Whenever an enemy uses its special, Doom answers: a lightning pillar strikes it for 2.2x attack and Armor breaks it 20% for 3 s, and every hero gets 2 energy. | 24.0 of 23 (a guess: one enemy special a round) |
| Demise's Plate ★ | Armor | Secret | +24.6% HP, 4 random (often DEFENSE) | **Doombot.** Once a battle, when it falls, it was a Doombot all along: the real one steps in 2 s later with 50% of its max HP. It also gives +4% max HP. | 19.0 of 19 (a guess: what a revive is worth) |
| Demise's Amulet ★ | Accessory | Secret | +24.6% SPECIAL, 4 random (often CRIT) | **Emerald Malice.** It deals 9% more damage for each debuff on its target, up to 4. | 18.0 of 19 (a guess: 2 debuffs on its target on average) |

### Limited event · Emperor God (built in EG4)

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Emperor's Hand ★ | Weapon | Mythic | +20.6% ATK, 3 random (often CRIT) | **Golden Lightning.** Each attack arcs to the enemy nearest its target for 0.35x attack (or strikes its target again when it's alone). | 15.8 of 15 |
| Emperor's Scepter ★ | Weapon | Mythic | +20.6% ATK, 3 random (often SPECIAL) | **Divine Arts.** It deals 20% more damage, but each of its attacks burns 1% of its max HP (never below 10%). | 14.6 of 15 |
| Mask of the Emperor God ★ | Armor | Divine | +25.6% HP, 5 random (often LIFESTEAL) | **Emperor's Retort.** Whenever an enemy uses its special, the Emperor answers: a lightning pillar strikes it for 2.2x attack and Armor breaks it 20% for 3 s, and every hero gets 2 energy. | 24.0 of 23 (a guess: one enemy special a round) |
| Emperor's Regalia ★ | Armor | Secret | +24.6% HP, 4 random (often DEFENSE) | **Immortal Emperor.** Once a battle, when it falls, it was only a decoy: the real one steps in 2 s later with 50% of its max HP. It also gives +4% max HP. | 19.0 of 19 (a guess: what a revive is worth) |
| Golden Crescent ★ | Accessory | Secret | +24.6% SPECIAL, 4 random (often CRIT) | **Imperial Malice.** It deals 9% more damage for each debuff on its target, up to 4. | 18.0 of 19 (a guess: 2 debuffs on its target on average) |

### Guilds · Silent King's Bag

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| King's Tuning Fork | Weapon | Legendary | +17.8% ATK, 2 random (often CRIT) | **Perfect Pitch.** Each crit rings out: two enemies near its target take 0.8x attack each. | 10.8 of 11 |
| Soundproof Plate | Armor | Legendary | +17.8% HP, 2 random (often DEFENSE) | **Dead Air.** Enemy specials deal 26% less damage to it. | 10.8 of 11 (a guess: a quarter of the damage it takes is specials) |
| Royal Earpiece | Accessory | Legendary | +17.8% ENERGY, 2 random (often SPECIAL) | **Listening In.** Whenever another hero uses its ultimate, it gets 5.5 energy. | 11.1 of 11 |
| Shoutbreaker ★ | Weapon | Mythic | +20.6% ATK, 3 random (often SPEED) | **Cut Off.** Each attack has a 25% chance to cut its target off: 1x attack more, and its special comes 1.2 s later. | 15.3 of 15 |
| Vow of Silence ★ | Armor | Mythic | +20.6% HP, 3 random (often DEFENSE) | **Hold Your Breath.** Whenever an enemy uses its special, every hero gets a Shield of 5.5% of its max HP. | 14.8 of 15 (a guess: one enemy special a round) |
| The Unspoken ★ | Accessory | Mythic | +41.1% CRIT DMG, 3 random (often SPECIAL) | **Tip of the Tongue.** Every 6 s in a fight, its next attack deals 170% more damage. | 15.3 of 15 |
| The Last Word ★ | Weapon | Secret | +24.6% ATK, 4 random (often CRIT DMG) | **End of Discussion.** An enemy it hits below 8% HP falls (not a Boss), and each enemy it finishes gives every hero 2 energy. | 18.2 of 19 (a guess: it finishes about 1.5 enemies a round) |

### Secret boss · Dunphy the Duck

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Quackshot | Weapon | Legendary | +17.8% ATK, 2 random (often SPEED) | **Empty the Drum.** Every 6th attack empties the drum: six more shots at random enemies, 0.25x attack each. | 11.2 of 11 |
| Down Vest | Armor | Legendary | +17.8% HP, 2 random (often DEFENSE) | **Off Its Back.** Water off a duck: it can't be Slowed, Weakened, Blinded or Armor broken, and it takes 3% less damage. | 11.3 of 11 (a guess: the debuffs it avoids) |
| Power Tie | Accessory | Legendary | +17.8% SPECIAL, 2 random (often ENERGY) | **Strictly Business.** After its ultimate, its next 3 attacks deal 80% more damage. | 10.8 of 11 |
| Webbed War Boots ★ | Armor | Mythic | +20.6% HP, 3 random (always DODGE) | **Calm on Top.** +2% dodge. Under the surface it's paddling like mad: each dodge makes it attack 20% faster for 4 s. | 14.0 of 15 |
| Decoy Duck ★ | Accessory | Mythic | +20.6% HP, 3 random (often DEFENSE) | **Sitting Duck.** At the start of each wave and every 8 s, it puts out a decoy that takes the next attack in its place. | 14.1 of 15 |
| Mallard Plate ★ | Armor | Secret | +24.6% HP, 4 random (often DEFENSE) | **Get Down!.** Whenever an enemy uses its special, it ducks: it takes 15% less damage for 4 s, and the next hit on it does nothing. | 19.1 of 19 (a guess: a quarter of the damage it takes is specials) |
| Nest Egg ★ | Accessory | Secret | +24.6% ENERGY, 4 random (often HP) | **Interest.** Every 10 s it pays out: every hero heals 4% of its max HP and gets 2.5 energy. | 18.9 of 19 |
| Quackmageddon ★ | Weapon | Divine | +25.6% ATK, 5 random (often CRIT DMG) | **What Goes Up.** Every 4th attack sends a rocket up. 3 s later it comes down on the enemy with the most HP for 2x attack. | 22.5 of 23 |

<!-- ITEMS END -->

## The Mythic abilities

<!-- ABILITIES START -->

#### Cowseye's Adamantium Sai: Snap Decision

- **What it does at best S:** Three sai throws: 1.8x attack at the front enemy, 2.2x at the one with the least HP and 2.6x at the back one; each one hit Bleeds (8% of attack a second, 4 s). Cooldown 20 s.
- **Price:** 7.6 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** Three spinning sai streak out one after another, each leaving a red slash on its enemy.

#### Bosspin's Energy Cane: Protection Racket

- **What it does at best S:** He slams the cane down: every hero gets a Shield of 8% of its max HP, and every enemy in place is Sealed for 4 s (no specials). Cooldown 22 s.
- **Price:** 8.4 BP of 8.2 (4.5 BP a round over its cooldown).
- **Look:** The cane strikes the ground in a gold ring; diamond-bright shields close over the heroes.

#### Cross Skeleton's Power Gauntlets: Bunker Buster

- **What it does at best S:** He punches the ground: every enemy in place takes 0.8x attack and is Stunned for 0.75 s, then the enemy with the most HP takes a 3x attack blow. Cooldown 25 s.
- **Price:** 9.9 BP of 9.4 (4.5 BP a round over its cooldown).
- **Look:** The gauntlets flare red; the punch cracks the ground in a blast, and a second blow lands with a flash.

#### Cold Soldier's Bionic Arm: Dead-Stop Piston

- **What it does at best S:** He braces (a Shield of 10% of his max HP), then punches the front enemy for 3x attack and breaks its armor: Armor break 20% for 3 s. Cooldown 18 s.
- **Price:** 6.7 BP of 6.8 (4.5 BP a round over its cooldown).
- **Look:** The arm's plates shift and whir and its red star glows; the piston punch sends rings out.

#### Tesseract Fragment: Blue Room

- **What it does at best S:** A cube of blue light opens over the battlefield: every enemy on the screen takes 2.5x attack and is Slowed 15% for 3 s. Cooldown 30 s.
- **Price:** 11.5 BP of 11.2 (4.5 BP a round over its cooldown).
- **Look:** A blue cube unfolds over the enemies, they flicker inside it, and it folds shut with a flash.

#### Rino's Armored Exoskeleton: Spiked Plates

- **What it does at best S:** For 5 s he Taunts and takes 30% less damage (Guard), and every hero sends 40% of the damage it takes back at its attacker (Reflect). Cooldown 25 s.
- **Price:** 10.4 BP of 9.4 (4.5 BP a round over its cooldown).
- **Look:** His plates slam shut and bristle with spikes; grey spikes flick up on every hero's outline.

#### Electric's Lightning Core: Circuit Breaker

- **What it does at best S:** The core discharges into the enemy with the most HP: 3.5x attack, and it's Sealed for 4 s (no specials); every other hero gets 8 energy. Cooldown 20 s.
- **Price:** 8.3 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** The core crackles; one thick yellow bolt slams the strongest enemy, and sparks jump back to the heroes.

#### Dr. Squid's Mechanical Arms: Four-Point Lock

- **What it does at best S:** The four arms lash out: four 1.6x attack strikes, front and back in turn, and both enemies are Slowed 15% for 4 s. Cooldown 24 s.
- **Price:** 9.0 BP of 9.0 (4.5 BP a round over its cooldown).
- **Look:** Four steel arms shoot out, two slam each enemy, and the claws drag at them as they pull back.

#### Symbiote's Living Armor: Black Graft

- **What it does at best S:** Tendrils lash every enemy in place for 1.5x attack, then wrap the wearer: it heals 10% of its max HP and gets a Shield of 7%. Cooldown 20 s.
- **Price:** 8.3 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** Black tendrils burst out of the armor, whip across the enemies and pull back around the wearer.

#### Green Imp's Glider: Buzzsaw Flyby

- **What it does at best S:** The glider sweeps the line: 2x attack to every enemy in place, and the wearer rides the slipstream: Haste 20% for 3 s. Cooldown 20 s.
- **Price:** 7.5 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** The glider screams across the line trailing buzzsaw blades, then swings back under the wearer in a green streak.

#### Meridian Rift Lance: Meridian Cut

- **What it does at best S:** The lance tears a rift through the line: 1.4x attack to every enemy in place, and they're Armor broken 15% for 4 s. Cooldown 18 s.
- **Price:** 8.1 BP of 8.2 (5.5 BP a round over its cooldown).
- **Look:** A pink meridian line splits the ground under the enemies and bursts up along its length.

#### Continental Atlas Carapace: Continental Shelf

- **What it does at best S:** The carapace spreads its map over the team: every hero gets a Shield of 8% of its max HP and Guard 15% for 4 s. Cooldown 19 s.
- **Price:** 8.7 BP of 8.7 (5.5 BP a round over its cooldown).
- **Look:** Glowing continents slide off the carapace and settle over each hero as plates.

#### Worldline Severance Cannon: Worldline Severance

- **What it does at best S:** The cannon charges and fires across the screen: every enemy on it takes 1.9x attack and is Weakened 20% for 4 s. Cooldown 26 s.
- **Price:** 12.0 BP of 11.9 (5.5 BP a round over its cooldown).
- **Look:** The barrel glows white-pink and a beam cuts the whole screen in two.

#### Absolute Cosmos Astrolabe: Absolute Cosmos

- **What it does at best S:** The astrolabe turns the cosmos: every enemy on the screen takes 2.2x attack, and every hero gets 5 energy and Haste 15% for 5 s. Cooldown 32 s.
- **Price:** 17.2 BP of 17.3 (6.5 BP a round over its cooldown).
- **Look:** The rings of the astrolabe spin out over the field; stars rain on the enemies and orbit the heroes.

#### Astral Axis Halberd: Polar Alignment

- **What it does at best S:** The halberd aligns the poles: 2.4x attack to the front enemy and 2.4x to the back one, both Slowed 20% for 3 s. Cooldown 16 s.
- **Price:** 7.4 BP of 7.3 (5.5 BP a round over its cooldown).
- **Look:** The halberd spins on its axis; a gold pole of light slams down on the front enemy, then the back one.

#### World Metric Aegis: World Metric

- **What it does at best S:** It measures the whole battlefield: every hero gets a Shield of 10% of its max HP, and every enemy in place is Weakened 15% for 4 s. Cooldown 22 s.
- **Price:** 9.9 BP of 10.1 (5.5 BP a round over its cooldown).
- **Look:** A grid of gold lines unrolls over the field; it hardens around the heroes and weighs on the enemies.

#### Infinite Coordinate Engine: Infinite Grid

- **What it does at best S:** A grid of light drops over the screen: every enemy on it takes 1.8x attack and is Slowed 15% for 3 s. Cooldown 20 s.
- **Price:** 9.2 BP of 9.2 (5.5 BP a round over its cooldown).
- **Look:** Crosshairs blink over every enemy, then a gold grid falls and locks them in its squares.

#### Absolute Measure of Creation: Measure of Creation

- **What it does at best S:** It measures out creation: every enemy on the screen takes 2.5x attack, the one with the most HP 2.5x more, and the wearer gets Might 30% for 6 s. Cooldown 26 s.
- **Price:** 13.9 BP of 14.1 (6.5 BP a round over its cooldown).
- **Look:** A ruler of light the width of the screen comes down on the enemies, then marks the biggest twice.

#### World Harvester Glaive: Planet Harvest

- **What it does at best S:** The glaive reaps the line: 1.5x attack to every enemy in place, then it heals 12% of its max HP. Cooldown 16 s.
- **Price:** 7.5 BP of 7.3 (5.5 BP a round over its cooldown).
- **Look:** The glaive swings a burning crescent across the line, and golden motes drift back into the wearer.

#### Singularity Crucible: Singularity Forge

- **What it does at best S:** The crucible collapses on the enemy with the most HP: 5x attack, then it bursts over every enemy in place: they Burn (40% of attack a second, 4 s). Cooldown 21 s.
- **Price:** 9.8 BP of 9.6 (5.5 BP a round over its cooldown).
- **Look:** A tiny sun drops onto the strongest enemy, then bursts into fire across the line.

#### Genesis of the Collected Cosmos: Genesis

- **What it does at best S:** A new cosmos bursts from the weapon: every enemy on the screen takes 3x attack and Burns (25% of attack a second, 4 s), and every hero heals 10% of its max HP. Cooldown 40 s.
- **Price:** 18.2 BP of 18.3 (5.5 BP a round over its cooldown).
- **Look:** The orb at the tip blooms into a galaxy that sweeps the screen in fire and gold.

#### Galactic Assimilation Aegis: Galactic Assimilation

- **What it does at best S:** It drinks in the enemies' strength: every enemy in place is Weakened 15% for 4 s, and the wearer gets a Shield of 12% of its max HP and Guard 20% for 5 s. Cooldown 17 s.
- **Price:** 9.0 BP of 9.2 (6.5 BP a round over its cooldown).
- **Look:** Red streams pull out of the enemies into the aegis, which swells and glows behind the wearer.

#### Planetary Inquiry Halberd: Planetary Inquiry

- **What it does at best S:** It interrogates the enemy with the most HP: 3x attack, and it's Armor broken 20% and Blinded 20% for 4 s. Cooldown 16 s.
- **Price:** 7.3 BP of 7.3 (5.5 BP a round over its cooldown).
- **Look:** A green octagon of light locks around the strongest enemy and the halberd drives through it.

#### Omniscanner Aegis: Omniscan Pulse

- **What it does at best S:** A scanning pulse: every enemy on the screen is Blinded 15% for 4 s, and the wearer Taunts and gets Guard 20% for 4 s. Cooldown 18 s.
- **Price:** 8.2 BP of 8.2 (5.5 BP a round over its cooldown).
- **Look:** A green ring sweeps out from the aegis across the screen, and the enemies turn toward the wearer.

#### Genesis Horizon Scepter: Genesis Horizon

- **What it does at best S:** It opens a horizon behind the enemies: every enemy on the screen takes 2.6x attack and is Slowed 15% for 3 s, and every hero gets 6 energy. Cooldown 34 s.
- **Price:** 15.4 BP of 15.6 (5.5 BP a round over its cooldown).
- **Look:** A green dawn line opens behind the enemies and drags at them as it flares.

#### Eye of Infinite Worlds: Infinite Worlds

- **What it does at best S:** The eye opens on every world: every enemy on the screen takes 1.8x attack and is Armor broken 15% for 4 s, and the wearer's next 3 attacks deal 60% more damage. Cooldown 22 s.
- **Price:** 12.0 BP of 11.9 (6.5 BP a round over its cooldown).
- **Look:** The eye opens wide; a green gaze sweeps every enemy and leaves a glowing mark on each.

#### Dimensional Equation Scepter: Dimensional Equation

- **What it does at best S:** It writes the equation across the line: 1.2x attack to every enemy in place, twice. Cooldown 16 s.
- **Price:** 7.2 BP of 7.3 (5.5 BP a round over its cooldown).
- **Look:** Blue symbols scroll over the enemies and explode in two waves of light.

#### Infinite Matrix Aegis: Infinite Matrix

- **What it does at best S:** A lattice of light locks the line: every enemy in place is Slowed 20% for 4 s, and every hero gets Guard 15% for 4 s. Cooldown 20 s.
- **Price:** 9.1 BP of 9.2 (5.5 BP a round over its cooldown).
- **Look:** A blue cube lattice snaps shut over the enemies while blue panels light up on the heroes.

#### Paradox Engine: Folded Second

- **What it does at best S:** Time folds back: every hero heals 6% of its max HP and gets 8 energy, and the enemy with the most HP is Stunned for 1.2 s. Cooldown 22 s.
- **Price:** 10.2 BP of 10.1 (5.5 BP a round over its cooldown).
- **Look:** The engine's cube turns inside out; a blue ripple rewinds over the heroes and freezes the strongest enemy.

#### The Final Equation: Proof Complete

- **What it does at best S:** It solves the battle: every enemy on the screen is Armor broken 20% for 4 s and takes 2x attack, then the enemy with the least HP takes 5x attack. Cooldown 32 s.
- **Price:** 17.3 BP of 17.3 (6.5 BP a round over its cooldown).
- **Look:** An equation writes itself across the sky, lines strike every enemy, and the answer lands on the weakest.

#### Genome Fracture Lance: Genome Fracture

- **What it does at best S:** The lance splits the enemy with the most HP: 3.5x attack, and it's Poisoned (2% of its max HP a second, 5 s) and Weakened 20% for 4 s. Cooldown 15 s.
- **Price:** 6.7 BP of 6.9 (5.5 BP a round over its cooldown).
- **Look:** The lance strikes in a double helix of purple light that cracks open on the strongest enemy.

#### Planetary Examination Aegis: Planetary Examination

- **What it does at best S:** It examines every enemy in place: each is Poisoned (1.5% of its max HP a second, 4 s) and Armor broken 15% for 4 s, and the wearer heals 8% of its max HP. Cooldown 19 s.
- **Price:** 8.6 BP of 8.7 (5.5 BP a round over its cooldown).
- **Look:** Probe lights sweep over the enemies, leaving purple samples glowing on each.

#### Genesis Probe of Infinite Worlds: Probe of Infinite Worlds

- **What it does at best S:** Probes rain over the screen: every enemy on it takes 2x attack and is Moonless 15% and Weakened 15% for 4 s. Cooldown 33 s.
- **Price:** 15.3 BP of 15.1 (5.5 BP a round over its cooldown).
- **Look:** Dozens of tiny purple probes streak down onto the enemies and pin glowing tags on each.

#### Singularity Specimen Vault: Singularity Vault

- **What it does at best S:** The vault opens: every enemy on the screen is Poisoned (1.5% of its max HP a second, 5 s) and Weakened 20% for 5 s. Cooldown 20 s.
- **Price:** 10.8 BP of 10.8 (6.5 BP a round over its cooldown).
- **Look:** The vault's lid spirals open and purple vapor pours over every enemy.

#### Staff of Cosmic Trials: Trial by Cosmos

- **What it does at best S:** It puts every enemy in place on trial: 1.5x attack each, and they're Stunned for 0.8 s. Cooldown 20 s.
- **Price:** 9.3 BP of 9.2 (5.5 BP a round over its cooldown).
- **Look:** Magenta rings drop around each enemy and clamp shut with a crack.

#### Singularity Aegis: Singularity Bulwark

- **What it does at best S:** It becomes the center of gravity: it Taunts for 5 s and gets a Shield of 15% of its max HP, and every enemy in place is Slowed 20% for 3 s. Cooldown 19 s.
- **Price:** 8.6 BP of 8.7 (5.5 BP a round over its cooldown).
- **Look:** The aegis folds into a dark magenta point that pulls the enemies in and wraps the wearer in a shell.

#### Ziran's Null Halo: Null Halo

- **What it does at best S:** The halo nulls the field: every hero ends 2 debuffs and gets a Shield of 10% of its max HP, and every enemy in place is Sealed for 4 s. Cooldown 25 s.
- **Price:** 11.6 BP of 11.5 (5.5 BP a round over its cooldown).
- **Look:** The halo spreads into a ring over the field, wiping the heroes clean and silencing the enemies.

#### Spear of Cosmic Perfection: Cosmic Perfection

- **What it does at best S:** A perfect thrust: 4x attack to the front enemy, then 2.5x to every enemy in place, and they're Stunned for 1 s. Cooldown 32 s.
- **Price:** 17.5 BP of 17.3 (6.5 BP a round over its cooldown).
- **Look:** The spear flashes white and drives through the whole line in one magenta streak.

#### Herald of the Infinite: Herald's Fanfare

- **What it does at best S:** It heralds the charge: every hero gets 6 energy and Haste 15% for 3 s. Cooldown 17 s.
- **Price:** 7.8 BP of 7.8 (5.5 BP a round over its cooldown).
- **Look:** A crescent of teal light rings out from the blade and passes through every hero.

#### Nexus of All Voices: All Voices Answer

- **What it does at best S:** Every voice answers: every hero gets 10 energy, heals 8% of its max HP and ends a debuff. Cooldown 24 s.
- **Price:** 11.0 BP of 11.0 (5.5 BP a round over its cooldown).
- **Look:** Rings of gold and teal pulse out of the nexus and chime on every hero.

#### The First Voice of Creation: Voice of Creation

- **What it does at best S:** The first voice speaks: every enemy on the screen takes 2.5x attack and is Stunned for 0.8 s, and every hero gets Might 15% for 5 s. Cooldown 40 s.
- **Price:** 18.4 BP of 18.3 (5.5 BP a round over its cooldown).
- **Look:** A golden word rings out from the scepter; the enemies reel and the heroes glow.

#### Armor of the Silent Cosmos: Silent Cosmos

- **What it does at best S:** Silence falls: every enemy on the screen is Sealed for 4 s and Weakened 15% for 4 s. Cooldown 15 s.
- **Price:** 8.2 BP of 8.1 (6.5 BP a round over its cooldown).
- **Look:** The armor's gem dims, and a teal hush rolls over the screen, muting every enemy.

#### Scepter of Celestial Consensus: Celestial Consensus

- **What it does at best S:** The council agrees: every hero heals 10% of its max HP and gets Regen 1.5% a second for 4 s. Cooldown 17 s.
- **Price:** 8.0 BP of 7.8 (5.5 BP a round over its cooldown).
- **Look:** A green-gold check mark lights over each hero and rains soft light.

#### Omniversal Approval Engine: Omniversal Approval

- **What it does at best S:** It approves every hero: each heals 12% of its max HP and gets Might 12% for 5 s. Cooldown 22 s.
- **Price:** 9.9 BP of 10.1 (5.5 BP a round over its cooldown).
- **Look:** The engine's check mark spins and stamps a glowing seal over every hero.

#### Absolute Verdict: Scepter of the One Above All: Verdict of the One

- **What it does at best S:** The verdict is absolute: every enemy on the screen takes 3x attack, and every hero heals 10% of its max HP and gets a Shield of 6%. Cooldown 40 s.
- **Price:** 18.5 BP of 18.3 (5.5 BP a round over its cooldown).
- **Look:** A towering green-gold scepter of light comes down on the enemies and its glow settles on the heroes.

#### Armor of Absolute Consensus: Unanimous Ward

- **What it does at best S:** Every hero gets a Shield of 10% of its max HP and Guard 15% for 4 s. Cooldown 18 s.
- **Price:** 9.9 BP of 9.8 (6.5 BP a round over its cooldown).
- **Look:** Green plates fold out of the armor and fly to each hero, locking on with a stamp.

#### Planetbreaker Scepter: Planetbreak

- **What it does at best S:** It brings the scepter down on the enemy with the most HP: 5.5x attack, and every enemy in place is Armor broken 10% for 3 s. Cooldown 16 s.
- **Price:** 7.4 BP of 7.3 (5.5 BP a round over its cooldown).
- **Look:** The scepter's red orb swells and slams down; the ground cracks open under the line.

#### Armor of the Final Verdict: Final Verdict

- **What it does at best S:** The armor passes the final verdict: every enemy in place takes 2x attack and is in Despair 15% for 3 s (weaker, and its special charges slower). Cooldown 22 s.
- **Price:** 10.3 BP of 10.1 (5.5 BP a round over its cooldown).
- **Look:** Red bars of light fall over the enemies like a cage, and the armor's crest flares.

#### World Sentence Core: World Sentence

- **What it does at best S:** The core sentences the world: every enemy on the screen takes 2.2x attack, and the enemy with the least HP takes 4x more. Cooldown 25 s.
- **Price:** 11.3 BP of 11.5 (5.5 BP a round over its cooldown).
- **Look:** The core splits into four red points that strike every enemy, then converge on the weakest.

#### Final Judgment: Judgment Falls

- **What it does at best S:** Judgment falls on the screen: every enemy on it takes 3x attack and is in Despair 15% for 4 s. Cooldown 30 s.
- **Price:** 16.2 BP of 16.2 (6.5 BP a round over its cooldown).
- **Look:** The trident's prongs blaze red and a column of judgment slams down on every enemy.

#### Infernal Sovereign's Crown: Sovereign's Decree

- **What it does at best S:** The crown decrees silence: every enemy in place is Sealed for 4 s (no specials), and every hero gets a Shield of 6% of its max HP. Cooldown 20 s.
- **Price:** 7.2 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** The crown's red gem flares; a ring of dark flame closes around the enemies and mutes them while violet plates rise around the heroes.

#### Heart of the Dark Dimension: Open the Gate

- **What it does at best S:** A gate to the Dark Dimension tears open over the enemies and pours dark flame: every enemy on the screen takes 1.8x attack and Burns (35% of attack a second, 5 s). Cooldown 24 s.
- **Price:** 11.7 BP of 11.0 (5.5 BP a round over its cooldown).
- **Look:** Dormama's portal (his sheet's rift pieces) swirls open over the enemies and the heart's dark-flame stream pours across them.

#### Crimson Conqueror's Gauntlet: Conqueror's Charge

- **What it does at best S:** It drives the gauntlet into the front enemy: 2.5x attack, the enemy is Stunned for 1 s, and it gets Guard 20% for 4 s. Cooldown 18 s.
- **Price:** 6.8 BP of 6.8 (4.5 BP a round over its cooldown).
- **Look:** The gauntlet's crimson glow flares; the wearer lunges and a red shockwave bursts from the fist.

#### The Ten Rings of Immortality: Ring Storm

- **What it does at best S:** The ten rings storm the field: every enemy on the screen takes 1.5x attack and is Slowed 20% for 3 s, and the wearer gets Guard 20% for 4 s. Cooldown 24 s.
- **Price:** 11.6 BP of 11.0 (5.5 BP a round over its cooldown).
- **Look:** The ten blue rings rise into a circle over the wearer, flare, fly out in two rows of five and end in a blue shockwave (Xu Wenxu's sheet: the ring circle and the shockwave crescents).

#### Maker's Cerebral Helmet: Cerebral Lock

- **What it does at best S:** It locks onto the enemy at the back: 3x attack, and it's Sealed for 4 s (no specials) and Armor broken 20% for 4 s. Cooldown 18 s.
- **Price:** 6.8 BP of 6.8 (4.5 BP a round over its cooldown).
- **Look:** The visor's cyan slit flares; a targeting grid frames the enemy at the back and snaps shut on it.

#### Reality Rewrite Engine: Grid Collapse

- **What it does at best S:** Grid frames lock every enemy on the screen (Sealed for 3 s), then shatter: 1.8x attack to each, and every hero gets a Shield of 5% of its max HP. Cooldown 24 s.
- **Price:** 11.9 BP of 11.0 (5.5 BP a round over its cooldown).
- **Look:** Drones fly out of the engine and lock each enemy in a square grid frame (The Creator's sheet), then the frames shatter in cyan shards while thin cyan barriers close over the heroes.

#### Draupnir: Ring of Plenty

- **What it does at best S:** Draupnir drips its golden rings: every hero gets 6 energy and Might 12% for 5 s. Cooldown 20 s.
- **Price:** 7.5 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** The ring spins and eight golden rings drop from it, one landing on each hero in a gold flash.

#### Odinforce Heart: Spear Rain

- **What it does at best S:** Spears rain on every enemy on the screen for 1.8x attack, the great spear hits the enemy with the most HP for 3x more, and every hero gets Might 10% for 5 s. Cooldown 26 s.
- **Price:** 12.2 BP of 11.9 (5.5 BP a round over its cooldown).
- **Look:** Odin's gold rune circle opens over the field, spears rain on the enemies, then the great spear falls on the biggest in a pillar of light (Odin's sheet).

#### Crimson Genome Gauntlet: Gene Rip

- **What it does at best S:** The claws rip into the enemy with the most HP: 2.2x attack, it's Weakened 20% and Armor broken 15% for 4 s, and the wearer heals 5% of its max HP. Cooldown 18 s.
- **Price:** 7.1 BP of 6.8 (4.5 BP a round over its cooldown).
- **Look:** The claws rake the strongest enemy in three red streaks, and red helix motes drift back into the wearer.

#### The Prime Genome: Helix Curse

- **What it does at best S:** Helixes rise under the enemies: every enemy on the screen takes 1.6x attack and gets a random curse for 4 s: Weakened 25%, Slowed 25%, Armor broken 20%, Blinded 25% or Sealed. Cooldown 24 s.
- **Price:** 11.5 BP of 11.0 (5.5 BP a round over its cooldown).
- **Look:** Red helixes rise under every enemy and octagon frames close around them (Mister Wicked's sheet), each flashing the color of its curse.

#### Crimson Graviton Scepter: Gravity Well

- **What it does at best S:** A gravity well opens among the enemies and collapses: every enemy in place takes 1.2x attack and is Slowed 20% for 3 s. Cooldown 20 s.
- **Price:** 7.5 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** The scepter's red orb drops among the enemies and swells into a dark well; chevrons drag them in, then it collapses.

#### Singularity of Perfect Evolution: Singularity

- **What it does at best S:** It shares its perfect form: every hero gets Might 12% and Haste 10% for 5 s and a Shield of 4% of its max HP. Cooldown 24 s.
- **Price:** 11.0 BP of 11.0 (5.5 BP a round over its cooldown).
- **Look:** The singularity's DNA orb unfolds into a magenta ring that passes over each hero, leaving a glow and a thin shield.

#### Devourer's Helmet: World Feast

- **What it does at best S:** A world rises over the enemies and the wearer drinks it in: every enemy in place takes 1.4x attack, and every hero gets 6 energy. Cooldown 20 s.
- **Price:** 7.8 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** Galaxus's Earth (his sheet, row 3) rises over the enemies and a purple beam draws it into the helmet's eyes as it cracks and shrinks; it bursts in purple rings over the enemies and motes drift to each hero.

#### Cosmic Titan Chestplate: Titan's Stand

- **What it does at best S:** It swells to titan size for 5 s: it Taunts, takes 25% less damage (Guard), and its attacks also strike every other enemy in place for 0.4x attack. Cooldown 22 s.
- **Price:** 8.9 BP of 8.2 (4.5 BP a round over its cooldown).
- **Look:** The wearer grows (as Galaxus's Titan Form) with the three purple pillars (his sheet, row 3) rising behind it; each attack while it's big lands in a purple ground ring under the enemies.

#### World-Heart Pendant: Living World

- **What it does at best S:** The world in the pendant blooms: every hero regenerates 2.5% of its max HP a second for 5 s and gets a Shield of 6% of its max HP, and the hero with the least HP gets 15 energy. Cooldown 26 s.
- **Price:** 12.1 BP of 11.9 (5.5 BP a round over its cooldown).
- **Look:** The pendant's blue-and-pink world swells and spins over the team, and green-blue light rains from it onto each hero.

#### Power Cosmic Ring: Power Cosmic

- **What it does at best S:** The ring pours out the Power Cosmic: every enemy on the screen takes 2x attack, and the wearer takes it back in: 20 energy and Might 20% for 5 s. Cooldown 24 s.
- **Price:** 11.4 BP of 11.0 (5.5 BP a round over its cooldown).
- **Look:** The ring's gem flares; purple bolts (Galaxus's sheet, row 2) fan out over every enemy and the light streams back into the ring.

#### Eternal Galaxy Armor: Black Hole

- **What it does at best S:** A black hole opens among the enemies and collapses: every enemy in place takes 1x attack, then it bursts on the enemy with the most HP for 2.4x more, and that enemy is Armor broken 15% for 4 s. Cooldown 20 s.
- **Price:** 7.3 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** Infinity's black holes (his sheet, row 3, large to small) swallow the line, then the star burst (row 4) flashes on the strongest enemy.

#### Crown of the Cosmos: Starfall

- **What it does at best S:** Stars fall on every enemy on the screen: 1.2x attack each, and they're Blinded 15% for 3 s. Cooldown 20 s.
- **Price:** 7.2 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** Stars (Infinity's sheet, rows 2 and 6) streak down onto every enemy, each landing in a small white burst.

#### Orb of Eternity: Eternity

- **What it does at best S:** Time turns over: every hero gets 15 energy and Haste 10% for 4 s. Cooldown 26 s.
- **Price:** 12.7 BP of 11.9 (5.5 BP a round over its cooldown).
- **Look:** The orb's galaxy spins out into a ring of blue light that turns once around the team.

#### Pendant of the Infinite: Supernova

- **What it does at best S:** A star goes supernova over the enemies: every enemy on the screen takes 2.8x attack and is Armor broken 10% for 3 s. Cooldown 24 s.
- **Price:** 12.4 BP of 11.0 (5.5 BP a round over its cooldown).
- **Look:** The pendant's star rises over the enemies, swells and bursts into Infinity's white star burst (row 4) with ripples running over the screen.

#### Armor of Omnipotence: Pillars of Light

- **What it does at best S:** Pillars of light rise under every enemy in place: 1.3x attack each, and they're Armor broken 15% for 4 s; the wearer Taunts for 3 s. Cooldown 22 s.
- **Price:** 9.0 BP of 8.2 (4.5 BP a round over its cooldown).
- **Look:** Gold targets (The Above All's sheet, row 7) lock onto the enemies, then his pillars (row 3) rise under them.

#### Crown of Eternity: Judgement

- **What it does at best S:** Judgement falls on the enemy with the most HP: 3x attack, and it's Weakened 20% for 4 s; every hero gets 4 energy. Cooldown 20 s.
- **Price:** 7.1 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** The sun burst (The Above All's sheet, row 3) opens over the strongest enemy and a tall gold pillar comes down on it.

#### Heart of Creation: Let There Be Light

- **What it does at best S:** Light floods the field: every hero heals 10% of its max HP and gets Might 10% for 5 s, and every enemy on the screen is Blinded 20% for 3 s. Cooldown 26 s.
- **Price:** 12.5 BP of 11.9 (5.5 BP a round over its cooldown).
- **Look:** The heart's orb rises and opens into a gold sun; its rays touch each hero and flash in the enemies' eyes.

#### Ring of Absolute Infinity: Absolute Infinity

- **What it does at best S:** Infinity folds over the screen: every enemy on it takes 3.5x attack, and every hero gets 6 energy. Cooldown 30 s.
- **Price:** 15.1 BP of 13.8 (5.5 BP a round over its cooldown).
- **Look:** The ring's star flares and gold halos (The Above All's sheet, row 7) ripple out over every enemy, then collapse on them.

#### Deceptive Scepter: Kneel

- **What it does at best S:** The scepter's gem seizes the mind of the enemy with the most HP: it's Confused 50% for 4 s (half its attacks strike its own side, or miss when it's alone) and Weakened 20% for 4 s. Cooldown 20 s.
- **Price:** 7.3 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** The scepter charges in Deceptive God's blue swirl (his raid sheet, row 2), a blue bolt strikes the strongest enemy in his star burst, and the green ripple ring with its star (row 4) circles its head while it's Confused.

#### Deceptive Helmet: Which One Is Real?

- **What it does at best S:** Two illusions of the wearer step out beside it for 5 s: it Taunts, and it dodges 45% more as the blows strike the illusions. Cooldown 22 s.
- **Price:** 8.6 BP of 8.2 (4.5 BP a round over its cooldown).
- **Look:** The green ripple with its star (Deceptive God's raid sheet, row 4) flashes at the wearer and two copies of it step out, its own sprite tinted like his green copies (row 3); a dodged blow flickers one, and at the end they break into green squares as his copies do.

#### Deceptive Cube: Rift of Lies

- **What it does at best S:** A green rift tears open over the enemies, and a copy of the wearer steps out beside each enemy in place and strikes it: 1.3x attack each. Then the copies burst: those enemies are Blinded 25% for 3 s. Cooldown 18 s.
- **Price:** 8.8 BP of 8.2 (5.5 BP a round over its cooldown).
- **Look:** The two halves of the green rift (Deceptive God's raid sheet, row 4) open over the enemies; his green copies (row 3, the swing) step out by each one and swing, then dissolve into squares (row 3) with the blue star burst (row 2) on each.

#### Mad Robot's Shooter: Extinction Beam

- **What it does at best S:** It charges for a moment, then a screen-long red beam sweeps the enemies: it burns away their Shields, then hits every enemy on the screen for 2.4x attack and Armor breaks them 10% for 4 s. Cooldown 24 s.
- **Price:** 10.8 BP of 11.0 (5.5 BP a round over its cooldown).
- **Look:** The twin orbs (Mad Robot's raid sheet, row 3) glow at the muzzle, the thin screen-long beam (row 4) fires, then the thick one (row 5) sweeps the enemies, with the big burst (row 6) on each.

#### Mad Robot's Plate: Reactor Purge

- **What it does at best S:** It vents its reactor: every enemy in place takes 1.6x attack, and it gets a Shield of 15% of its max HP. Cooldown 20 s.
- **Price:** 7.5 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** The plate's red core flares, the twin bursts (Mad Robot's raid sheet, row 3) ring out around the wearer, the red debris (row 2) sprays over the enemies, and a red Shield hums on it.

#### Mad Robot's Heart: Overload

- **What it does at best S:** Its core overloads: it attacks 40% faster for 6 s, then vents a red blast: every enemy in place takes 1.5x attack. Cooldown 24 s.
- **Price:** 10.5 BP of 11.0 (5.5 BP a round over its cooldown).
- **Look:** Red sparks (Mad Robot's raid sheet, row 2) crackle around the wearer while it's fast; then the big burst (row 6) vents over the enemies in place with the spray of red shards.

#### Mad Robot's Crown: System Reboot

- **What it does at best S:** It reboots the team: every hero ends 2 debuffs and gets a Shield of 8% of its max HP. Cooldown 18 s.
- **Price:** 6.8 BP of 6.8 (4.5 BP a round over its cooldown).
- **Look:** A red scan line (the thin beam, Mad Robot's raid sheet, row 6) runs over the team; each hero's debuffs fall away in red sparks as its Shield comes up.

#### Titan's Dualsword: Twin Cleave

- **What it does at best S:** It spins the dualsword through the line twice: every enemy in place takes 1.8x attack, twice. Cooldown 24 s.
- **Price:** 10.8 BP of 11.0 (5.5 BP a round over its cooldown).
- **Look:** The wearer spins through the line twice, leaving the purple slash ring (Gauntlet Titan's raid sheet, row 4) on each enemy.

#### Titan's Gauntlet: Stones of Ruin

- **What it does at best S:** The gold ring forms over the enemies and the six stones lodge in it; 2 s later it bursts: every enemy in place takes 3x attack, and the enemy with the most HP 2x more. Cooldown 24 s.
- **Price:** 11.0 BP of 11.0 (5.5 BP a round over its cooldown).
- **Look:** The gold ring (Gauntlet Titan's raid sheet, row 4) forms over the enemies, the six stones (row 3) fly into it (the ring set with the stones, row 4), the rainbow swirl (row 3) spins, then the rainbow blast (row 4) bursts on them.

#### Titan's Plate: Titan's Challenge

- **What it does at best S:** It slams the ground and roars: every enemy in place takes 1.2x attack and is Weakened 15% for 4 s, and it Taunts for 4 s. Cooldown 26 s.
- **Price:** 9.1 BP of 9.8 (4.5 BP a round over its cooldown).
- **Look:** The wearer slams the ground; a purple crescent (Gauntlet Titan's raid sheet, row 2) runs through the line and purple star bursts (row 2) pop on each enemy.

#### Titan's Helmet: Restore Balance

- **What it does at best S:** It restores the balance: every hero heals 10% of its max HP, and the hero with the least HP takes 30% less damage (Guard) for 4 s. Cooldown 18 s.
- **Price:** 7.0 BP of 6.8 (4.5 BP a round over its cooldown).
- **Look:** The sparkle ring (Gauntlet Titan's raid sheet, row 2) opens over the team and purple and gold light falls on each hero; the gold ring (row 4) settles on the hero with the least HP.

#### Titan's Gem: Overwhelming Power

- **What it does at best S:** The stone's power floods the wearer for 6 s: it deals 50% more damage (Might) and attacks 20% faster (Haste). Cooldown 22 s.
- **Price:** 8.3 BP of 8.2 (4.5 BP a round over its cooldown).
- **Look:** The purple stone flares; purple dust (Gauntlet Titan's raid sheet, row 4) and sparks (row 2) swirl around the wearer while it's empowered.

#### Demise's Glove: Doom's Dominion

- **What it does at best S:** A great rune circle opens under the enemies and three lightning pillars march across it: every enemy on the screen takes 2.2x attack. Cooldown 20 s.
- **Price:** 7.3 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** The flat circle (Dr Demise's raid sheet, row 3) stretches under the enemies and lights into the circle with rising lightning; the three lightning pillars (row 3) march across it, with the green starburst (row 4) on each enemy.

#### Demise's Staff: Rune Pillar

- **What it does at best S:** A rune circle opens under the enemy with the most HP; 2 s later a lightning pillar erupts from it: 4.5x attack. Cooldown 12 s.
- **Price:** 4.5 BP of 4.5 (4.5 BP a round over its cooldown).
- **Look:** The small rune circle (Dr Demise's raid sheet, row 3, first) opens under the strongest enemy; a lightning pillar (row 3) erupts from it and the sigil burst (row 4) flashes.

#### Demise's Mask: Doom Unleashed

- **What it does at best S:** It rises in the great rune circle: lightning strikes every enemy on the screen for 1.5x attack, and every hero deals 20% more damage (Might) for 6 s. Cooldown 24 s.
- **Price:** 12.8 BP of 13.0 (6.5 BP a round over its cooldown).
- **Look:** The great circle crowned with lightning (Dr Demise's raid sheet, row 4, first) spins under the wearer; green lightning (row 2) rains on every enemy and small runes (row 4) rise around each hero.

#### Demise's Plate: Force Field

- **What it does at best S:** An emerald force field wraps the team: every hero gets a Shield of 11% of its max HP and Reflect 20% for 4 s. Cooldown 18 s.
- **Price:** 8.2 BP of 8.2 (5.5 BP a round over its cooldown).
- **Look:** The big rune circle (Dr Demise's raid sheet, row 3) rises over each hero into an emerald dome that glows while its Shield holds.

#### Demise's Amulet: Chains of Doom

- **What it does at best S:** Emerald chains bind the enemy with the most HP for 4 s: it's Slowed 40% and Armor broken 20%. Cooldown 14 s.
- **Price:** 6.1 BP of 6.4 (5.5 BP a round over its cooldown).
- **Look:** A green sigil (Dr Demise's raid sheet, row 3) closes on the strongest enemy and green lightning (row 2) binds it until the chains fade.

#### Emperor's Hand: Emperor's Dominion

- **What it does at best S:** A great rune circle opens under the enemies and three lightning pillars march across it: every enemy on the screen takes 2.2x attack. Cooldown 20 s.
- **Price:** 7.3 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** Doom's Dominion's scene (Dr Demise's set) with its green turned to ivory and gold.

#### Emperor's Scepter: Pillar of Judgement

- **What it does at best S:** A rune circle opens under the enemy with the most HP; 2 s later a lightning pillar erupts from it: 4.5x attack. Cooldown 12 s.
- **Price:** 4.5 BP of 4.5 (4.5 BP a round over its cooldown).
- **Look:** Rune Pillar's scene (Dr Demise's set) with its green turned to ivory and gold.

#### Mask of the Emperor God: Godhood Unleashed

- **What it does at best S:** It rises in the great rune circle: lightning strikes every enemy on the screen for 1.5x attack, and every hero deals 20% more damage (Might) for 6 s. Cooldown 24 s.
- **Price:** 12.8 BP of 13.0 (6.5 BP a round over its cooldown).
- **Look:** Doom Unleashed's scene (Dr Demise's set) with its green turned to ivory and gold.

#### Emperor's Regalia: Golden Aegis

- **What it does at best S:** A golden force field wraps the team: every hero gets a Shield of 11% of its max HP and Reflect 20% for 4 s. Cooldown 18 s.
- **Price:** 8.2 BP of 8.2 (5.5 BP a round over its cooldown).
- **Look:** Force Field's scene (Dr Demise's set) with its green turned to ivory and gold.

#### Golden Crescent: Chains of Heaven

- **What it does at best S:** Golden chains bind the enemy with the most HP for 4 s: it's Slowed 40% and Armor broken 20%. Cooldown 14 s.
- **Price:** 6.1 BP of 6.4 (5.5 BP a round over its cooldown).
- **Look:** Chains of Doom's scene (Dr Demise's set) with its green turned to ivory and gold.

#### Omega Resonance Cannon: White Noise

- **What it does at best S:** Two walls of sound roll over the line: every enemy in place takes 0.9x attack from each, and is Sealed for 3 s (no specials). Cooldown 22 s.
- **Price:** 8.1 BP of 8.2 (4.5 BP a round over its cooldown).
- **Look:** The cannon's white-hot chamber bursts: two walls of white sound rings roll over the line one after the other, and static crackles over every enemy as its voice is cut.

#### Godpeak Cleaver: Godpeak Falls

- **What it does at best S:** The mountain's peak drops on the line: every enemy in place takes 1.5x attack and is Frozen for 0.75 s. Cooldown 24 s.
- **Price:** 9.0 BP of 9.0 (4.5 BP a round over its cooldown).
- **Look:** Snow blows across the screen, the crystal peak of a mountain drops on the line tip first and shatters, and its blue shards lock every enemy in ice.

#### Spear of the Eternal Dawn: Daybreak

- **What it does at best S:** The spear flies as the sun's first ray: every enemy in place takes 1.7x attack, and every hero heals 6% of its max HP. Cooldown 22 s.
- **Price:** 8.1 BP of 8.2 (4.5 BP a round over its cooldown).
- **Look:** The sun rises behind the heroes in a gold half-disc; the spear crosses the line as its first ray, and the light washes warm over the team.

#### Thunderlash Gauntlets: Whiplash

- **What it does at best S:** One whip takes the front enemy and the other the back one: 2.1x attack each, and both are Stunned for 0.6 s. Cooldown 18 s.
- **Price:** 6.6 BP of 6.8 (4.5 BP a round over its cooldown).
- **Look:** Two live blue whips crack out, one round the front enemy and one round the back one; a jolt runs down both and they snap back.

#### Reality Severer: Cut the World

- **What it does at best S:** One cut through everything: every enemy on the screen takes 2.2x attack, and its armor is broken 10% for 3 s. Cooldown 26 s.
- **Price:** 9.4 BP of 9.8 (4.5 BP a round over its cooldown).
- **Look:** Everything goes still; a thin white line crosses the screen from edge to edge, the world slips along it for a moment, and it snaps back as the cut lands on everyone.

#### Quantum Hornet Stinger: Shrink and Sting

- **What it does at best S:** The wearer shrinks out of reach (enemies can't target it for 1.5 s) and stings five times: 1.1x attack each at random enemies. Cooldown 18 s.
- **Price:** 6.5 BP of 6.8 (4.5 BP a round over its cooldown).
- **Look:** Rings of red light close on the wearer and it shrinks out of sight; the golden stinger zigzags through the enemies with it, trailing gold specks, stings five times and flies home, and the wearer grows back in a gold burst.

#### Crimson Overlord Armor: Crimson Curtain

- **What it does at best S:** A curtain of red plates drops in front of the team: every hero takes 25% less damage (Guard) for 4 s and gets a Shield of 4% of its max HP. Cooldown 24 s.
- **Price:** 8.9 BP of 9.0 (4.5 BP a round over its cooldown).
- **Look:** A curtain of red plates unrolls from the top of the screen in front of the team and hums there, a gold star flaring on it for each hero, until the Guard ends.

#### Iron Monger Warplate: Everything Must Go

- **What it does at best S:** The suit empties its racks: six rockets at random enemies for 1x attack each, then its chest cannon hits the enemy with the most HP for 3x. Cooldown 25 s.
- **Price:** 8.7 BP of 9.4 (4.5 BP a round over its cooldown).
- **Look:** Racks open on the suit: six rockets corkscrew up and drop on the enemies one by one, then the chest cannon fires one thick beam through the strongest.

#### Dragonfire Fists: Twin Dragon Dance

- **What it does at best S:** The two dragons fly off the fists and cross the line one after the other, 1x attack to every enemy in place each, and leave it on fire: every enemy in place Burns (30% of attack a second, 4 s). Cooldown 26 s.
- **Price:** 9.6 BP of 9.8 (4.5 BP a round over its cooldown).
- **Look:** The fists roar and two molten dragons fly out of them. The first sweeps low through the enemies from the front, the second dives back over them, and where they cross, columns of fire shoot up under every enemy.

#### Sovereign's Ten Rings: Ten as One

- **What it does at best S:** The ten rings sweep the line as one, 2.4x attack to every enemy in place, then close around the team: every hero gets a Shield of 6% of its max HP. Cooldown 30 s.
- **Price:** 10.8 BP of 11.2 (4.5 BP a round over its cooldown).
- **Look:** Ten rings fly out spinning in a line and sweep over the enemies in one whirl of gold and blue light, then each hero is closed in a bright ring.

#### Metamorph Blades: Anyone Could Be Her

- **What it does at best S:** Blue doubles of the wearer step out of the line: every enemy in place takes 1.5x attack and is Confused 15% for 3 s. Cooldown 22 s.
- **Price:** 8.3 BP of 8.2 (4.5 BP a round over its cooldown).
- **Look:** The wearer ripples blue and three running shapes break away from it (Morphique's sheet), one through each enemy, and a question of blue sparks turns over each head.

#### Crown of Evolution: The Next Step

- **What it does at best S:** The whole team evolves: every hero gets Might 15% and Haste 10% for 5 s, and 2 energy. Cooldown 24 s.
- **Price:** 10.7 BP of 11.0 (5.5 BP a round over its cooldown).
- **Look:** The crown's helix unwinds into the air over the team, turns once, and a strand of violet and blue light runs up through each hero.

#### Shapeshifter's Hide: Perfect Disguise

- **What it does at best S:** It takes the strongest enemy's shape: 1.5x attack to the enemy with the most HP, then it Taunts and takes 35% less damage (Guard) for 4 s and sends 30% of it back (Reflect). Cooldown 22 s.
- **Price:** 8.3 BP of 8.2 (4.5 BP a round over its cooldown).
- **Look:** The wearer melts into blue and stands up as a dark copy of the enemy with the most HP.

#### Adaptive Core: Search and Destroy

- **What it does at best S:** Every enemy on the screen is locked: 2x attack each, and their armor is broken 10% for 3 s. Cooldown 24 s.
- **Price:** 8.7 BP of 9.0 (4.5 BP a round over its cooldown).
- **Look:** The core opens and gold reticles close on every enemy one after another; then a bolt drops on each (Senti Robot's sheet).

#### Final Directive: Prime Directive

- **What it does at best S:** One target, one order: the enemy with the most HP takes 5x attack, is Stunned for 0.75 s and its armor is broken 20% for 4 s. Cooldown 20 s.
- **Price:** 9.1 BP of 9.2 (5.5 BP a round over its cooldown).
- **Look:** The screen dims to one lit enemy. The great sword hangs over it point down, glowing, and falls.

#### Overseer Warplate: Hunter Protocol

- **What it does at best S:** It draws the fight to itself: it Taunts and takes 30% less damage (Guard) for 5 s, and gets 10 energy. Cooldown 20 s.
- **Price:** 7.9 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** Three plates of purple light fold out round the wearer and lock, and its core flares.

#### Titan's Ruby Heart: Nothing Stops It

- **What it does at best S:** The wearer runs straight through the line: every enemy in place takes 1.75x attack and is Stunned for 0.5 s. Cooldown 22 s.
- **Price:** 8.2 BP of 8.2 (4.5 BP a round over its cooldown).
- **Look:** The heart thumps, the ground shakes in rings, and a fist of orange force (Jugg Titan's sheet) barrels through the line and out the other side.

#### Cataclysm Axe: Split the Mountain

- **What it does at best S:** The axe opens the ground under them: every enemy in place takes 2x attack, Burns (30% of attack a second, 4 s) and has its armor broken 10% for 3 s. Cooldown 24 s.
- **Price:** 11.5 BP of 11.0 (5.5 BP a round over its cooldown).
- **Look:** The axe comes down huge at the front; a glowing crack runs along the floor under every enemy and fire stands up out of it.

#### Living Magma Armor: Walking Volcano

- **What it does at best S:** It Taunts and takes 25% less damage (Guard) for 4 s, and every enemy in place Burns (25% of attack a second, 4 s). Cooldown 20 s.
- **Price:** 7.5 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** Cracks of fire open all over the wearer and embers pour off it onto the line.

#### Crown of Polarity: Iron Storm

- **What it does at best S:** Every scrap of metal in the room flies: eight hits of 0.75x attack at random enemies, and every enemy in place has its armor broken 12% for 4 s. Cooldown 24 s.
- **Price:** 8.8 BP of 9.0 (4.5 BP a round over its cooldown).
- **Look:** The crown rises, violet field lines arch over the screen, and shards of metal (Professor Magnet's sheet) stream along them into the enemies.

#### Poleshift Blade: Crush the Field

- **What it does at best S:** The enemies are dragged together and crushed: every enemy in place takes 2.4x attack and is Stunned for 0.75 s. Cooldown 26 s.
- **Price:** 11.7 BP of 11.9 (5.5 BP a round over its cooldown).
- **Look:** The blade stands in the middle of the line, its violet orb opens, metal plates slam in from both sides and close on the enemies.

#### Magnetic Sovereign Armor: Magnetic Shell

- **What it does at best S:** A field closes round the team: every hero takes 20% less damage (Guard) for 4 s and gets a Shield of 4% of its max HP. Cooldown 20 s.
- **Price:** 7.6 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** Field lines arch from the wearer over each hero and plates of metal hang on them.

#### Abominable Heart: Gamma Quake

- **What it does at best S:** Something huge lands on the line: every enemy in place takes 1.85x attack and is Poisoned (1% of its max HP a second, 6 s). Cooldown 22 s.
- **Price:** 8.2 BP of 8.2 (4.5 BP a round over its cooldown).
- **Look:** The heart beats green; two great stones with green cracks (Abom's sheet) come down on the line and green crystals burst up under the enemies.

#### Gamma King's Gauntlet: Ground Zero

- **What it does at best S:** The enemy with the most HP takes 4.5x attack, and the shock runs out: every enemy in place takes 1.5x attack and is Poisoned (1% of its max HP a second, 6 s). Cooldown 26 s.
- **Price:** 11.7 BP of 11.9 (5.5 BP a round over its cooldown).
- **Look:** The gauntlet drops out of the sky like a meteor onto the strongest enemy; a green dome swells out from it over the whole line and leaves the floor glowing.

#### Absorbing Hide: Stone, Steel, Anything

- **What it does at best S:** It turns to stone, then steel: it takes 40% less damage (Guard) and sends 40% of it back (Reflect) for 5 s. Cooldown 20 s.
- **Price:** 7.7 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** The wearer turns gray as rock from the feet up, then a bright line runs over it and it shines like steel.

#### Redline Core: Red Alert

- **What it does at best S:** Five charges go off at random enemies for 1x attack each, and every enemy in place Burns (35% of attack a second, 4 s). Cooldown 24 s.
- **Price:** 8.9 BP of 9.0 (4.5 BP a round over its cooldown).
- **Look:** A warning light turns over the screen; five round charges bounce into the line, blink faster and faster, and go off one after another in orange.

#### Axe of the Red General: Last Warning

- **What it does at best S:** The axe falls three times, harder each time: every enemy in place takes 0.8x, 1x and 1.4x attack. Cooldown 22 s.
- **Price:** 9.6 BP of 10.1 (5.5 BP a round over its cooldown).
- **Look:** The axe hangs in the air over the line and comes down three times. Each landing is bigger: a ring of dust, a ring of sparks, then a wall of orange fire (Red Angry Hero's sheet).

#### Supergamma Armor: Boiling Over

- **What it does at best S:** For 6 s it deals 40% more damage (Might) and attacks 20% faster (Haste). Cooldown 20 s.
- **Price:** 7.2 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** Steam bursts from the seams, the wearer glows orange at the edges, and the air shakes over it.

#### Fourfold Sigil: All Four at Once

- **What it does at best S:** Every enemy in place takes 1.2x attack, Burns (20% of attack a second, 4 s) and is Slowed 20% for 2 s, and every hero gets a Shield of 2% of its max HP. Cooldown 26 s.
- **Price:** 9.8 BP of 9.8 (4.5 BP a round over its cooldown).
- **Look:** The sigil's four gems leave it one by one: a rock lands on the line, fire runs over it, ice closes on it, and a clear dome opens over the heroes.

#### Wonder Fist: Wonder Punch

- **What it does at best S:** The fist grows as big as a house: every enemy in place takes 2.8x attack and Burns (20% of attack a second, 4 s). Cooldown 24 s.
- **Price:** 10.8 BP of 11.0 (5.5 BP a round over its cooldown).
- **Look:** The rock fist swells until it fills half the screen, catches fire, drives through the whole line (Wonder Skroll's sheet), and breaks up behind it in rock and ice.

#### Unseen Mantle: Nobody There

- **What it does at best S:** The wearer vanishes (enemies can't target it for 3 s) and heals 5% of its max HP, and every hero gets a Shield of 6% of its max HP. Cooldown 20 s.
- **Price:** 7.3 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** The wearer fades from the feet up until only its outline is left, and a clear bubble closes on each hero.

#### Crown of the First One: Only the Strong Remain

- **What it does at best S:** Every enemy in place takes 2x attack, and the one with the least HP 3x more. Cooldown 24 s.
- **Price:** 9.0 BP of 9.0 (4.5 BP a round over its cooldown).
- **Look:** The crown rises and a core of blue light wakes behind it; giant blue fists (Crisis's sheet) drop on the line, the core flares, and one more, slower and bigger, drops on the weakest.

#### Scepter of Evolution: Rewrite the Code

- **What it does at best S:** Every enemy in place takes 1.6x attack and falls into Despair for 4 s: 20% less damage, and its special charges at half speed. Cooldown 26 s.
- **Price:** 11.8 BP of 11.9 (5.5 BP a round over its cooldown).
- **Look:** A tall helix of blue light rises under each enemy; its rungs flip one by one from blue to gray, and the helix snaps shut on them.

#### Celestial Colossus Armor: Stand of the Giant

- **What it does at best S:** It Taunts and takes 30% less damage (Guard) for 5 s, and heals 5% of its max HP. Cooldown 20 s.
- **Price:** 7.6 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** The wearer swells to twice its size with blue light in the seams, and stamps.

#### Scepter of the Underground: Gaginto Wakes

- **What it does at best S:** The floor lifts and he comes up: every enemy in place takes 2.2x attack and is Stunned for 0.5 s. Cooldown 26 s.
- **Price:** 9.6 BP of 9.8 (4.5 BP a round over its cooldown).
- **Look:** Dust falls and the floor bulges in green cracks, then jaws of rock and crystal (Mole Guy & Gaginto's sheet), one row out of the floor and one from above, close on the whole line and snap.

#### Heart of the Deep: Wake the Deep

- **What it does at best S:** Three tremors run through the line: every enemy in place takes 0.9x attack from each and is Slowed 25% for 3 s. Cooldown 28 s.
- **Price:** 13.0 BP of 12.8 (5.5 BP a round over its cooldown).
- **Look:** The amulet's emerald opens like an eye. Three waves of rock roll through the line from the front, each higher than the last, with green light in the cracks.

#### Crystal Golem Armor: Crystal Cavern

- **What it does at best S:** Crystals break out all round: every enemy in place takes 1.1x attack, and every hero gets a Shield of 7% of its max HP. Cooldown 20 s.
- **Price:** 7.5 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** Green crystals grow up from the floor in two rows, one under the enemies and one in front of the heroes.

#### Chronosphere: Stop the Clock

- **What it does at best S:** Every enemy in place is stopped for 1.3 s (Time Stop: it can't act and takes 20% more damage). Cooldown 26 s.
- **Price:** 9.5 BP of 9.8 (4.5 BP a round over its cooldown).
- **Look:** The rings turn faster and faster and stop dead. The enemies' side goes gray behind a line of light and a clock (the Conqueror's sheet) hangs over it, still; the second hand ticks, and it bursts.

#### Eternity's Edge: The Final Hour

- **What it does at best S:** Every hour strikes at once: every enemy on the screen takes 2.2x attack, and every hero gets 10 energy. Cooldown 30 s.
- **Price:** 13.3 BP of 13.8 (5.5 BP a round over its cooldown).
- **Look:** A great clock face opens behind the enemies. Twelve blades of light stand on its numbers, strike one after another round the dial, and close on the middle.

#### Conqueror's Chronal Armor: Paradox

- **What it does at best S:** Time runs for one side only: every hero attacks 15% faster (Haste) for 5 s. Cooldown 20 s.
- **Price:** 7.0 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** A ring of clock light turns backward round the team while the enemies' side turns gray for a blink.

#### Shoutbreaker: Wall of Sound

- **What it does at best S:** The hammer comes down and a wall of sound rolls through the line: every enemy in place takes 1.5x attack and is Stunned for 0.5 s. Cooldown 20 s.
- **Price:** 7.5 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** The hammer drops into the ground in front of the wearer, and Dark Bolt's rings of sound roll out of it along the floor, lifting each enemy as they pass.

#### Vow of Silence: Silence Falls

- **What it does at best S:** Everything goes quiet: every enemy in place is Sealed and Weakened 20% for 4 s. Cooldown 22 s.
- **Price:** 8.8 BP of 8.2 (4.5 BP a round over its cooldown).
- **Look:** The color drains out of the field and a dark ring closes on every enemy at once, without a sound.

#### The Unspoken: Break the Silence

- **What it does at best S:** Everything it never said, at once: every enemy in place takes 1.8x attack, and the one with the most HP takes 3.6x more. Cooldown 24 s.
- **Price:** 9.0 BP of 9.0 (4.5 BP a round over its cooldown).
- **Look:** The pendant's crack opens and a beam of white sound goes through the whole line, then folds together on the strongest enemy and bursts.

#### The Last Word: And That's Final

- **What it does at best S:** It's said once. Every enemy on the screen takes 2.6x attack and is Sealed for 3 s. Cooldown 26 s.
- **Price:** 11.6 BP of 11.9 (5.5 BP a round over its cooldown).
- **Look:** The blade is raised and the field goes dark, but for its edge. It comes down once: one white line across the whole screen, and a moment later every enemy on it is thrown back by the sound.

#### Webbed War Boots: Put Your Foot Down

- **What it does at best S:** Both boots come down on the line: every enemy in place takes 1.7x attack and is Stunned for 0.4 s. Cooldown 20 s.
- **Price:** 7.5 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** The boots drop out of the sky, ten times their size, and slap down on the whole line. The floor cracks and every enemy hops.

#### Decoy Duck: It's a Trap

- **What it does at best S:** The decoy waddles off and enemies can't target the wearer for 2 s. Then it goes off: 2.2x attack to every enemy in place. Cooldown 22 s.
- **Price:** 8.3 BP of 8.2 (4.5 BP a round over its cooldown).
- **Look:** The wearer steps out of sight and the wind-up duck rolls into the middle of the line, its red light blinking faster and faster. It goes off.

#### Mallard Plate: Shoulder Pods

- **What it does at best S:** Every hero gets Guard (25% less damage, 4 s), and four rockets from the shoulders hit random enemies for 1.4x attack each. Cooldown 26 s.
- **Price:** 11.8 BP of 11.9 (5.5 BP a round over its cooldown).
- **Look:** The armor's two pods open over the wearer's shoulders. Four rockets climb out of the top of the screen, and come down one after the other.

#### Nest Egg: It's Hatching

- **What it does at best S:** The egg cracks open: every hero gets a Shield of 8% of its max HP and deals 20% more damage (Might) for 6 s. Cooldown 28 s.
- **Price:** 12.6 BP of 12.8 (5.5 BP a round over its cooldown).
- **Look:** The egg settles in front of the team and shakes, light coming out of its cracks. It bursts, and the light goes to every hero.

#### Quackmageddon: The Sky Is Falling

- **What it does at best S:** Every enemy on the screen takes 4x attack and Burns (25% of attack a second, 4 s), and the one with the most HP takes 5x more. Cooldown 40 s.
- **Price:** 21.5 BP of 21.7 (6.5 BP a round over its cooldown).
- **Look:** The launcher empties itself into the sky and crosshairs open under every enemy. A curtain of rockets comes down across the whole screen, and the last one, the size of a car, lands on the strongest.

<!-- ABILITIES END -->
