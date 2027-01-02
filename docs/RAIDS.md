# Raids: the plan

The owner's Raids mode (2026-12-15): four raid bosses on a ladder, fought solo or by a party of up
to four players in the same server, each boss dropping five pieces of its own. This file is the
plan: what's decided, Claude's proposals (marked), the art, the engine and the batches. The batches
are also listed in `docs/BUILD_PLAN.md` ("Phase 8: Raids"), which holds their status.

`PLAN.md` ("Game modes", "Boss raids") had the first sketch. This file replaces it. The owner's
screen recording of another game's raid menu (2026-12-15) shows how such a mode usually works; ours
is built with our own bosses, gear and look.

Numbers marked as proposals are starting values. The design batches (RD1 and RD2) price them, and
the owner approves them before anything is built.

## Decided (owner, 2026-12-15)

1. **Four raid bosses, on a ladder** from the easiest to the hardest:

   | # | Boss | Id | Sheet | Gear sheet | The hero with the same sheet |
   |---|---|---|---|---|---|
   | 1 | Deceptive God | `RaidDeceptiveGod` | `deceptive_villain.png` | `deceptive_god_gear.webp` | Deceptive God (Legendary Support, Mystic) |
   | 2 | Mad Robot | `RaidMadRobot` | `mad_robot.png` | `mad_robot_gear.webp` | Mad Robot (Mythic Range, Tech) |
   | 3 | Gauntlet Titan | `RaidGauntletTitan` | `gauntlet_titan.png` | `gauntlet_titan_gear.png` | Gauntlet Titan (Divine Tank, Cosmic) |
   | 4 | Dr Demise | `RaidDrDemise` | `dr_demise.png` | `dr_demise_gear.webp` | Dr Demise (Divine Range, Mystic) |

   All in `src/assets/Raids_Mode/`. Each boss sheet is the same file, byte for byte, as its hero's
   sheet in `src/assets/Heroes/`, so the bosses are these heroes as villains. The order follows the
   gear: Deceptive God's set has the Legendaries, Dr Demise's the only Divine. The ids are Claude's,
   with `Raid` in front so they never clash with the heroes'. **Dr Demise** is the right spelling
   (owner, 2026-12-15); the hero was spelled with a c until 2026-12-24, and his id `DrDemice` still is.
2. **Solo, or a party of up to four players in this server.** A raid team is always four heroes:
   - **solo:** your four heroes;
   - **in a party:** every member brings at least one of their own heroes, and together they make
     four (two players: 2 and 2, or 3 and 1; four players: one each);
   - then the party picks **one pet** from its members' pets.
3. **Every win drops, and AUTO RAID repeats the raid.** No limit on wins; every win pays and rolls
   for gear.
4. **Each boss is a boss of his own, as the Origin Bosses are:** a unique trait, a unique ultimate
   with a new scene, and a unique half-HP twist. Whatever makes it feel like a real boss fight goes
   in: the raid sheets' drawn effects, new engine parts, and new pieces drawn where a sheet has none.
   The owner: "quality over cheapness". This replaces the first answer, which reused each hero's
   own scene turned on the heroes.
5. **The ladder:** each boss has its own recommended power at each difficulty, rising from Deceptive
   God to Dr Demise. The owner set the powers ("Difficulties and the ladder" below).
6. **Sizes stay as they are for now:** the bosses stand at an Origin Boss's size, and their scenes
   are sized as the Origin Bosses' are. The owner's earlier "2x bigger" is dropped for now.
7. **RD1's four kits are approved** (owner, 2026-12-15): as written under "The four bosses", with
   their titles and fights of about 45 s at the recommended power.
8. **RD2's 20 pieces are approved** (owner, 2026-12-15): as in `GEAR_PLAN.md` ("Raids").
9. **The RAIDS card shows the four bosses** (owner, 2026-12-15): RD3's banner
   (`banner_raids_bosses.png`), now `UiIcons.Banners.Raids`, over the UI overhaul's painted one.

### The gear (the owner's list)

Five pieces for each boss, 20 in all. The rarities are the owner's. The names are the owner's list,
capitalised. The slots and ids are Claude's: every set has two weapons, two armors and one
accessory, so each boss can fill all three slots from its own pieces. A glove and a gauntlet are
weapons (as the Crimson Genome Gauntlet is); a helmet, cape, mask, plate and crown are armor.

| Boss | Piece | Slot | Rarity | Id |
|---|---|---|---|---|
| Deceptive God | Deceptive Scepter | Weapon | Mythic | `DeceptiveScepter` |
| | Deceptive Dagger | Weapon | Legendary | `DeceptiveDagger` |
| | Deceptive Helmet | Armor | Mythic | `DeceptiveHelmet` |
| | Deceptive Cape | Armor | Legendary | `DeceptiveCape` |
| | Deceptive Cube | Accessory | Secret | `DeceptiveCube` |
| Dr Demise | Demise's Glove | Weapon | Mythic | `DemisesGlove` |
| | Demise's Staff | Weapon | Mythic | `DemisesStaff` |
| | Demise's Mask | Armor | Divine | `DemisesMask` |
| | Demise's Plate | Armor | Secret | `DemisesPlate` |
| | Demise's Amulet | Accessory | Secret | `DemisesAmulet` |
| Mad Robot | Mad Robot's Shooter | Weapon | Secret | `MadRobotsShooter` |
| | Mad Robot's Sword | Weapon | Legendary | `MadRobotsSword` |
| | Mad Robot's Plate | Armor | Mythic | `MadRobotsPlate` |
| | Mad Robot's Heart | Accessory | Secret | `MadRobotsHeart` |
| | Mad Robot's Crown | Armor | Mythic | `MadRobotsCrown` |
| Gauntlet Titan | Titan's Dualsword | Weapon | Secret | `TitansDualsword` |
| | Titan's Gauntlet | Weapon | Secret | `TitansGauntlet` |
| | Titan's Plate | Armor | Mythic | `TitansPlate` |
| | Titan's Helmet | Armor | Mythic | `TitansHelmet` |
| | Titan's Gem | Accessory | Mythic | `TitansGem` |

In all: 3 Legendary, 9 Mythic, 7 Secret and 1 Divine, so 20 passives and 17 abilities (one ability
square per Mythic or rarer piece, `GEAR_PLAN.md`). None of the ids is taken in `GearDefinitions`.
Each gear sheet draws its five pieces left to right in the list's order, so each cuts as one row of
five, like the Origin Boss sheets.

## How it plays (Claude's proposals)

### Getting in

- **PLAY menu:** a RAIDS card. PLAY has four cards today (Infinite, World Boss, Boss Rush, Origin
  Boss), and World Boss took the old RAIDS preview slot (W7). RD6 adds a fifth card and fits the
  row to it.
- **The RAIDS screen:**
  - the four bosses as tabs across the top, a locked one saying what opens it;
  - the boss on his background, his name and BOSS INFO + DROPS;
  - the difficulty panel, with arrows between Normal, Hard and Nightmare: the boss's level, the
    recommended power, the gems and XP scrolls a win pays, and the gear odds;
  - YOUR TEAM POWER against the recommendation (POWER TARGET MET, or how much is missing);
  - PLAY SOLO, CREATE PARTY and FIND PARTY; AUTO RAID: ON/OFF; RAIDS WON.
- **BOSS INFO + DROPS:** the five pieces (tap one for its stats, passive and ability), the odds
  for each, then the boss's story line, trait, ultimate and twist.
- **Unlocking:** Deceptive God's Normal is open at once. A boss's Hard opens after a Normal win on
  him, and Nightmare after a Hard win. The next boss on the ladder opens after a Normal win on the
  one before.

### Parties (decided 2; the details are proposals)

- **CREATE PARTY:** the leader picks the boss and difficulty and opens a lobby. **FIND PARTY** lists
  this server's open lobbies: the boss, the difficulty, the members and the free hero slots. JOIN
  takes a member in. The leader can also invite players in the server.
- **The lobby:** four hero slots. Each member puts in heroes of their own, from their heroes list.
  A member can take a slot only while enough are left for every member who has none yet, so
  everyone always gets one.
- **The pet:** each member's equipped pet is offered, and the leader picks one. It fights with its
  owner's rolled buffs.
- **READY, then START:** every member ticks READY; the leader starts once the four slots are full.
- **Whose difficulty:** the leader's unlocks decide what the party can pick. A win unlocks the next
  difficulty and the next boss for every member, as a solo win does.
- **Each hero fights as its owner has it:** level, grade, gear, emblem, Bond and ascension.
- **In the fight:** each player taps only their own heroes' ultimates and ability squares. The
  cards show their owner's name. AUTO is per player, for their own heroes. The leader sets the
  speed. A party fight can't be paused.
- **Leaving or a lost connection:** the member's heroes stay in the fight on AUTO, so the others
  aren't let down. A member who leaves gets nothing from that raid.
- **Every member is paid in full** on a win: their own gems, scrolls and their own gear roll.
- **Leader leaves the lobby:** the next member becomes the leader.

### AUTO RAID (decided 3)

- **Solo:** after a win, the same raid starts again after a 3-second countdown, until it's turned
  off, a raid is lost, or the player leaves.
- **Party:** the leader's switch. The party goes again with the same heroes and pet after a
  5-second countdown, in which any member can leave. It stops if a member leaves or the raid is
  lost.
- **A full gear bag stops it,** so a rare piece is never salvaged by accident (the bag salvages
  drops once it holds 100).
- **Behind an open menu** the result waits and the next raid starts without it (2026-12-28,
  "Results behind menus" in `docs/RESULTS_AUDIT.md`).

### The fight

- **The boss alone,** like an Origin Boss: no goons, no waves. Four heroes and one pet.
- **Each boss has** (RD1's kits):
  - a **trait** on his attacks;
  - an **ultimate** about every 10 to 12 s, with his cut-in and a new scene of his own (decided 4);
  - a **half-HP twist** of his own, as the Origin Bosses have, with its own moment on the screen;
  - **Boss Rush's Fury** as the Origin Bosses use it: after 75 s of fighting, more damage and
    faster attacks, growing every 10 s, so no fight stalls. No time limit.
- **Origins count**, as in story, Boss Rush and Origin Boss. Each boss keeps his hero's origin:
  Deceptive God and Dr Demise are Mystic, Mad Robot Tech, Gauntlet Titan Cosmic.
- **Bosses can't be stunned** (the owner's kit rule, 2026-12-12).
- **Win:** the boss falls. **Lose:** all four heroes are down. A loss costs nothing.
- **The team is always four heroes,** so the boss's HP and attack don't change with the party's
  size: only the difficulty sets them.

### The four bosses (RD1: Claude's design, approved by the owner 2026-12-15)

Designed 2026-12-15 and priced with `tools/raids/boss_plan.py` (the Origin Boss model, imported,
with the raid bosses' new parts added). Each boss has a trait, an ultimate every 10 or 11 s with a
new scene, and a half-HP twist with its own moment on the screen (decided 4). None repeats another's
or one of the nine Origin and World bosses':
- Deceptive God's fakes take no damage and hide him. They aren't Clone Vats' or the Star Twin's
  fighters to kill.
- Mad Robot's overheat is a window he opens on a timer. It isn't Final Judgement's bar to fill.
- Dr Demise's pillars march across one great circle. They don't rise under each hero as The Above
  All's do.
`python tools/raids/boss_plan.py doc` writes the kits, the danger table and the stats below.

<!-- KITS START -->

#### Deceptive God (Mystic): THE GOD OF LIES

- **Stats:** HP 6,600, attack 58, an attack every 1.3 s, 14% crit, range 30 (level 1; the owner's powers grow HP and attack). Blue scepter bolts, from the back (ranged).
- **Trait, Silver Tongue:** Every 3rd bolt Confuses the hero it hits for 3 s: 30% of its normal attacks strike the nearest other hero instead, at its own damage (a hero alone just misses).
- **Ultimate, Rift of Lies:** Every 10 s (first at 5 s): a rift tears open over the team and a copy of him steps out beside each hero and strikes: 1.8x his attack to every hero, then the copies burst in their faces: every hero is Blinded for 3 s (30% of its attacks miss).
- **At half HP, Which One Is Real?:** He vanishes in a green ripple and three of him step out in a row, the real one among two fakes, trading places every 8 s; the heroes aim at them as at any enemies. A fake has his look and his bolts at 50% of his attack (with Silver Tongue), takes no damage, and breaks after 10 normal hits or at once when any ultimate reaches it. When the second one breaks, the illusion snaps back on him: his Rift of Lies comes 3 s later. 10 s after, two new fakes step out.
- **Dossier tip:** Bring ultimates that hit every enemy: they break both fakes at once and push his Rift of Lies back. A single-target ultimate may land on a fake and break only it.
- **Look (RD9, RD10):** Bolts: the scepter charges in its blue swirl (row 2, third piece), fires the orb that stretches into the long bolt (row 2), and bursts in the blue star. Rift of Lies: the two halves of the green rift (row 4) open over the team; a green copy (row 3, the casting and scepter-swing copies) steps out by each hero and swings, then dissolves into green squares (row 3, the last two copies) with the blue star burst on each hero. The twist: the green ripple with the star (row 4) where he stands, then three of him in his own colors; a broken fake dissolves like the copies; when the second breaks, the green ripple closes back in on him.
- **New pieces:** A small question-mark pop over each body when they trade places (proposal), drawn in the sheet's green.
- **New engine parts:** Confuse on a hero (its swing hits the nearest other hero); Which One Is Real? (fakes that take no damage and break after hits or any ultimate, trading places, and the snap-back that delays his ultimate).

#### Mad Robot (Tech): THE EXTINCTION ENGINE

- **Stats:** HP 6,800, attack 58, an attack every 1.5 s, 15% crit, range 30 (level 1; the owner's powers grow HP and attack). Red repulsor bolts, from range.
- **Trait, Threat Assessment:** He locks onto the hero that dealt him the most damage in the last 8 s (a red reticle over it) and sends every bolt at it, each one 10% harder than the last, up to 50%. He picks again every 8 s (the front hero first, before anyone has hit him), or when it falls. A hero with Taunt still pulls his bolts, and the climb.
- **Ultimate, Extinction Beam:** Every 11 s (first at 6 s): his hands charge for a second, then the screen-long beam sweeps the team: it burns away every Shield it touches, then hits every hero for 1.5x his attack.
- **At half HP, Overload:** His core overloads and his bolts become twin beams: 50% faster attacks, and Threat Assessment climbs twice as fast and twice as high (20% a bolt, up to 100%). Every 15 s he overheats for 3 s: he vents, can't attack or use his ultimate, and takes 40% more damage.
- **Dossier tip:** Shield and heal whoever he hunts, and save your ultimates for when he overheats.
- **Look (RD9, RD10):** Bolts: the red bolts (row 2) with the small burst on the hero. Threat Assessment: a red reticle over the locked hero (new piece). Extinction Beam: the twin orbs (row 3) glow in his hands, the thin screen-long beam (row 4) fires, then the thick one (row 5) sweeps across the team, with the big burst (row 6) on each hero and the shards of the broken Shields. Overload: the twin beams (row 3) replace his bolts, and the forked beam (row 3) flicks between two heroes when he picks again; overheating, the spray of red shards (rows 2 and 6, right) vents from him.
- **New pieces:** The red target reticle, drawn in the sheet's red and white.
- **New engine parts:** Threat Assessment (bolts at the top damage dealer, climbing); a boss ultimate that ends Shields before it hits; Overload (a faster attack, a steeper climb, overheat windows that take more damage).

#### Gauntlet Titan (Cosmic): THE INEVITABLE

- **Stats:** HP 7,400, attack 62, an attack every 1.6 s, 15% crit, range 20 (level 1; the owner's powers grow HP and attack). Purple power blasts from the gauntlet, from mid range.
- **Trait, The Six Stones:** Every 5th blast fires the next stone of the six, in turn: Power hits for double; Space also strikes the hero furthest back; Reality Blinds (50%, 4 s); Soul heals him 2% of his max HP; Time Slows (40%, 4 s); Mind Seals (3 s). The next stone glows on his gauntlet.
- **Ultimate, Stones of Ruin:** Every 11 s (first at 6 s): the gold ring forms over the team and the six stones lodge in it, glowing over the heroes. 3 s later it closes and bursts: 2.2x his attack to every hero. Shields given in those 3 s count.
- **At half HP, The Snap:** He raises the gauntlet and snaps: the screen goes white, and two heroes at random turn to dust. For 10 s they're gone (they can't act or be hit, and his attacks and Stones of Ruin pass to the others). Then they come back with the HP they had, or at once if the others all fall.
- **Dossier tip:** Keep every hero able to stand alone for 10 s, and shield the team when the ring forms.
- **Look (RD9, RD10):** Blasts: the purple bolts (row 2) with the purple burst; a stone's blast carries its stone (row 3, the six stones) and bursts in its color. Stones of Ruin: the gold ring (row 4) forms over the team, the six stones fly into it (the ring set with the stones, row 4), the rainbow pinwheel spins (row 3), then the rainbow blast (row 4, first) bursts on every hero. The Snap: his snap pose (row 1, fifth), a white screen, the purple slash ring (row 4) around each chosen hero, then the dust (row 4) as it fades; the dust gathers back when they return.
- **New pieces:** A dust-to-hero dissolve: the hero's own sprite breaking into the sheet's purple dust (built from the sprite in the scene, not drawn).
- **New engine parts:** The Six Stones (a turn of six effects on every 5th attack); a boss ultimate that lands 3 s after it's cast; The Snap (heroes sent away for a while, then back).

#### Dr Demise (Mystic): THE IRON SORCERER

- **Stats:** HP 6,800, attack 60, an attack every 1.5 s, 16% crit, range 30 (level 1; the owner's powers grow HP and attack). Green lightning, from range.
- **Trait, Doom's Retort:** Each hero ultimate that hits him opens a rune circle under the hero that cast it, and 2 s later a lightning pillar strikes it: 1.0x his attack, and it's Sealed for 3 s (no energy). Once per hero every 4 s.
- **Ultimate, Doom's Dominion:** Every 11 s (first at 5 s): one great rune circle opens under the whole team and three lightning pillars march across it, from the front hero to the back one: 1.5x his attack to every hero as they pass, and every hero is Hexed for 5 s: healing and Shields it gets are halved.
- **At half HP, Doom Unleashed:** He rises in the great circle and stops holding back: Doom's Dominion comes every 5 s instead of 11, for 1.4x his attack (still Hexing), and each cast burns 1% of his own max HP.
- **Dossier tip:** Every ultimate has a price: spread them out so the pillars don't stack, and bring Shields that land between his casts. At half HP, outlast the storm: it burns him too.
- **Look (RD9, RD10):** Lightning: the green bolts (row 2) branching into the burst. Doom's Retort: the small rune circle (row 3, first) under the caster, a lightning pillar (row 3, right) and the sigil burst (row 4) for the Seal. Doom's Dominion: the flat circle (row 3) stretches under the whole team and lights into the circle with rising lightning (row 3); the three lightning pillars (row 3) march across it from front to back, with the green starburst (row 4) on each hero they pass. Hexed heroes keep a small fading rune (row 4) over them. Doom Unleashed: he rises, and the great circle crowned with lightning (row 4, first) spins under him for the rest of the fight.
- **New pieces:** None: the sheet has every piece.
- **New engine parts:** Doom's Retort (a pillar on the caster of each ultimate that hits him); Hex (a new status: healing and Shields received halved); Doom Unleashed (a faster ultimate that costs him HP).

<!-- KITS END -->

#### How dangerous they are

Measured as for the Origin Bosses (`ORIGIN_BOSS.md`): the damage a squad of four takes over a fight
with the boss's kit at level-1 stats, against the average of Boss Rush's ten Celestials. Each must
land within 15% of it, as every Origin Boss does. They rise a little along the ladder, so the top
rungs feel harder than their power alone makes them. Every twist makes the second half harder, as
the Celestials' does.

<!-- DANGER START -->

| Boss | Danger (Celestials' average = 1.00) | Second half against the first |
|---|---|---|
| **Deceptive God** | **0.91** | 1.29x |
| **Mad Robot** | **0.95** | 1.28x |
| **Gauntlet Titan** | **0.98** | 1.33x |
| **Dr Demise** | **1.07** | 1.31x |
| The six Origin Bosses | 0.96 to 0.99 | |
| The ten Celestials | 0.63 to 1.48 | 1.44x on average |

<!-- DANGER END -->

The new parts' numbers are guesses, listed at the top of the script:
- how hard a Confused hero hits its team;
- how much the heroes shield and heal, for the beam and Hex;
- how often an ultimate reaches every enemy, for the fakes;
- how much two heroes alone risk, for the Snap.

RD4's headless fights replace them, and RD11 checks every boss and difficulty, as O10 did.

#### What's new in the engine (RD4 builds it)

- **Confuse on a hero (Deceptive God).** Confuse today sends a swing to the nearest enemy
  (`enemiesInReach`), so a hero Confused by a lone boss would hit the boss himself. RD4 makes a
  Confused hero's swing go to its own team.
- **The fakes (Deceptive God):** two copies of him on `addFighter`, as Clone Vats' are, but:
  - they take no damage and count the hits that reach them;
  - any ultimate breaks them;
  - they trade places with him;
  - when the second one breaks, his special timer is pushed back.
- **Threat Assessment (Mad Robot):** the damage each hero dealt him over the last 8 s, the lock and
  the climb; his reticle over the hero (a new client marker).
- **A boss ultimate that ends Shields before it hits (Mad Robot)** and **Overload** (a faster
  attack, a steeper climb, overheat windows: no attacks, no ultimate, more damage taken).
- **The Six Stones (Gauntlet Titan):** a turn of six effects on every 5th attack, the next one
  shown on the gauntlet.
- **A boss ultimate that lands 3 s after it's cast (Gauntlet Titan):** heroes' ultimates have
  `delayedBlast`; the boss side is new.
- **The Snap (Gauntlet Titan):** heroes sent away for 10 s. Away, they can't act, be hit or gain
  energy, and they don't count as down. They come back early if the others fall.
- **Doom's Retort (Dr Demise):** a reaction to each hero ultimate that hits him, at most once per
  hero every 4 s.
- **Hex (Dr Demise):** a new status in `StatusEffects`: healing and Shields received halved.
- **Doom Unleashed (Dr Demise):** his special's cooldown and hit change for the second half, and
  each cast costs him 1% of his max HP.

### Difficulties and the ladder

Three difficulties, Normal, Hard and Nightmare (story's names; proposal). **The recommended powers
were approved by the owner on 2026-12-22 (`CONTENT_REBALANCE.md`, CB4; the first ones were 30,000 to
240,000). Each raid is about a third harder than the one before:**

| Boss | Normal | Hard | Nightmare |
|---|---|---|---|
| 1. Deceptive God | 40,000 | 130,000 | 410,000 |
| 2. Mad Robot | 55,000 | 170,000 | 550,000 |
| 3. Gauntlet Titan | 75,000 | 230,000 | 750,000 |
| 4. Dr Demise | 100,000 | 310,000 | 1,000,000 |

**The stats** (RD11's, retuned 2026-12-16 and 2026-12-22)

Bosses use the recommendation for the selected encounter on the shared
`BossScaling` curve. Each has a separate HP multiplier and attack factor.
The opening fight has its own settings to accommodate heroes without gear.
See `CONTENT_REBALANCE.md` for who beats what, and [Raid balance](RAIDS_BALANCE.md) for RD11's
measurements on the first numbers.

<!-- TIERS START -->

| Boss | | Normal | Hard | Nightmare |
|---|---|---|---|---|
| **Deceptive God** | Power | 40,000 | 130,000 | 410,000 |
| | Level shown | 70 | 86 | 102 |
| | HP / attack | 428,207 / 3,343 | 1,223,371 / 8,296 | 2,959,932 / 28,569 |
| **Mad Robot** | Power | 55,000 | 170,000 | 550,000 |
| | Level shown | 74 | 90 | 107 |
| | HP / attack | 607,002 / 4,327 | 1,446,038 / 11,099 | 3,567,969 / 40,269 |
| **Gauntlet Titan** | Power | 75,000 | 230,000 | 750,000 |
| | Level shown | 78 | 94 | 111 |
| | HP / attack | 688,807 / 6,775 | 1,631,008 / 18,751 | 4,048,816 / 63,052 |
| **Dr Demise** | Power | 100,000 | 310,000 | 1,000,000 |
| | Level shown | 82 | 98 | 115 |
| | HP / attack | 995,752 / 8,180 | 2,377,507 / 25,228 | 5,853,048 / 76,131 |

<!-- TIERS END -->

For scale (`PLAN.md`, "Power on the reference game's scale"; `ORIGIN_BOSS.md`, "Tiers"): Origin
Boss asks 60,000, 250,000 and 750,000; a maxed Mythic team in the best Mythic gear is about 1,020,000;
Celestial Rush asks 1,000,000 to 1,500,000, so it starts where Nightmare on Dr Demise ends.

### Rewards after RD11

Every member gets the full payout and an individual gear roll on each win.
The table shows Deceptive God's pay. Multiply gems and ore by 1.15 for Mad
Robot, 1.3 for Gauntlet Titan and 1.5 for Dr Demise, rounded to the nearest
whole unit. Scrolls and tokens stay the same.

| Difficulty | Gems | XP scrolls | Ore | Emblem tokens |
|---|---:|---|---:|---:|
| Normal | 30 | 1 Small | 2 | 1 |
| Hard | 70 | 1 Small | 4 | 1 |
| Nightmare | 160 | 2 Small | 5 | 1 |

Scrolls were 3 Small / 1 Medium / 2 Medium until 2027-01-01 (`docs/PLAN.md`, "XP scrolls cut").

Changed on 2026-12-16 by the owner's rule for what each mode is best at (Story: materials and XP;
Infinite: gems, emblems and scrolls; the modes: high-tier items). Before: gems 60 / 140 / 320,
scrolls 1 Medium / 1 Large / 2 Large, ore 6 / 14 / 28 (`docs/PLAN.md`, "Ore cut and reforge pity
by rarity" and "Best farm per mode").

A win drops at most one piece. The odds are per piece (`RaidsConfig.ODDS`), rolled rarest first,
so a boss with three Mythic pieces has three times the Mythic chance of one piece. Only Deceptive
God and Mad Robot have Legendary drops. Only Dr Demise has a Divine drop. AUTO SELL can sell
Legendary raid drops (free for everyone since 2027-01-01).

| Difficulty | Legendary | Mythic | Secret | Divine |
|---|---:|---:|---:|---:|
| Normal | 1.5% | 0.15% | 0.01% | 0.002% |
| Hard | 3% | 0.3% | 0.02% | 0.005% |
| Nightmare | 5% | 0.6% | 0.04% | 0.01% |

Mythic was 0.05% / 0.1% / 0.2% a piece before 2026-12-16. A Nightmare win now drops a Mythic
1.2% to 1.9% of the time (2 or 3 pieces; 200,000 rolls in Studio), about one every 35 to 55
minutes of AUTO RAID, against about one every 3 hours of Story Nightmare.

On the fitted Mythic squad, Nightmare at 2× solo projects to about 86–91
wins and 27,600–43,800 gems per hour (before the 2026-12-16 gem cut; about half now). This assumes uninterrupted AUTO RAID
and bag space. The [balance report](RAIDS_BALANCE.md) compares party rates,
other gear sets, Infinite and Origin Boss.

**RAIDS WON** counts every win, solo and party, and goes on the profile (`PLAN.md`).

**Not in this plan:** medals (dropped with ascension's cost change, `ASCENSION.md`), event raid
bosses with limited gear, and two bosses at once. They can come later.

## The gear: how it's designed (RD2, approved by the owner 2026-12-15)

All 20 pieces are designed and priced in `tools/gear/gear_plan.py` and registered in `GearDefinitions`.
Their tables, their 17 abilities and their new engine parts are in `GEAR_PLAN.md` ("Raids", "Every
piece" and "The Mythic abilities"). Every passive is within 9% of its budget and every ability within
7% of its own.

- `G(0, ..., boss="Mad Robot")`: act 0, so no story chapter drops or crafts them. POWER UP and
  REFORGE work as for any piece.
- **Anyone can wear them,** with no origin bonus, as the World Boss pieces.
- **Each set plays like its boss's RD1 kit:**
  - **Deceptive God:** Confuse, copies of the wearer, his Rift of Lies.
  - **Mad Robot:** heat and venting, his Extinction Beam, Threat Assessment's Armor break.
  - **Gauntlet Titan:** the six stones, his Stones of Ruin, perfect balance.
  - **Dr Demise:** lightning, rune pillars, power that costs HP, his Doom's Retort turned on the
    enemies.
- **Several answer a raid boss:** they cut ranged hits and specials, answer an enemy's special,
  feed on the debuffs a team piles on one target, or save a hero.

| Boss | Piece | Passive | Ability |
|---|---|---|---|
| Deceptive God | Deceptive Scepter (Mythic weapon) | Glorious Purpose | Kneel |
| | Deceptive Dagger (Legendary weapon) | Hidden Blade | |
| | Deceptive Helmet (Mythic armor) | Silver Tongue | Which One Is Real? |
| | Deceptive Cape (Legendary armor) | Trickster's Exit | |
| | Deceptive Cube (Secret accessory) | Grand Deception | Rift of Lies |
| Mad Robot | Mad Robot's Shooter (Secret weapon) | Overheat | Extinction Beam |
| | Mad Robot's Sword (Legendary weapon) | Red Edge | |
| | Mad Robot's Plate (Mythic armor) | Deflector Plating | Reactor Purge |
| | Mad Robot's Heart (Secret accessory) | Power Grid | Overload |
| | Mad Robot's Crown (Mythic armor) | Threat Assessment | System Reboot |
| Gauntlet Titan | Titan's Dualsword (Secret weapon) | Perfect Balance | Twin Cleave |
| | Titan's Gauntlet (Secret weapon) | The Six Stones | Stones of Ruin |
| | Titan's Plate (Mythic armor) | Inevitable | Titan's Challenge |
| | Titan's Helmet (Mythic armor) | Unbowed | Restore Balance |
| | Titan's Gem (Mythic accessory) | Power Stone | Overwhelming Power |
| Dr Demise | Demise's Glove (Mythic weapon) | Emerald Lightning | Doom's Dominion |
| | Demise's Staff (Mythic weapon) | Forbidden Arts | Rune Pillar |
| | Demise's Mask (Divine armor) | Doom's Retort | Doom Unleashed |
| | Demise's Plate (Secret armor) | Doombot | Force Field |
| | Demise's Amulet (Secret accessory) | Emerald Malice | Chains of Doom |

## The art

RD3 (2026-12-15) cut and uploaded all of it; the names below are the pieces the scenes look up.

- **The bodies** are the heroes' poses, cut again as four enemies (`RaidDeceptiveGod`,
  `RaidMadRobot`, `RaidGauntletTitan`, `RaidDrDemise` in `tools/sprites/heroes.json`) from the
  `Raids_Mode` copies of the sheets, flipped to face left. Each is at 1.55 times his hero's
  `displayScale`: the Celestials' size by the head rule (decided 6), keeping the heroes' "naturally
  bigger" factors, so Mad Robot stays 1.1 and Gauntlet Titan 1.2 times the others
  (`displayScale` 1.933, 1.705, 1.86 and 1.55). Drawing the heroes' own cuts bigger at run time was
  the first plan; a cut at the boss's size is sharper and works as the Origin and World Bosses do, for
  a few more uploads.
- **The loose effects first:** Gauntlet Titan's hit pose had two sparks left out and Dr Demise's
  one; both are listed with their poses now, which fixes the heroes too. `build.py cut` no longer
  warns about either.
- **The pieces** (each boss's `ultimateEffects`, at his body's scale unless sized):
  - *Deceptive God:* `swirl` (round the scepter), `orb`, `bolt`, `boltLong`, `star`, `starSmall`,
    `starGreen`; the green copies `copyIdle`, `copyCast`, `copyThrust`, `copySwing`, `copyFade`,
    `copyFade2`; `riftLeft` and `riftRight`; `ripple`, `rippleLeft`, `rippleRight`, `rippleStar`.
  - *Mad Robot:* `bolt`, `orb`, `boltLong`, `boltThin`, `needle`, `burstSmall`, `burst`, `burstBig`,
    `muzzle`, `cone`, `shards`, `vent`; `twinOrbs` and `handOrb` (one of them); `twinBeams`,
    `forkBeam`; `beamThin` and `beamThick` (3.3 bodies wide, under Roblox's 1,024-pixel cap) and
    `beamStart`, `beamMid`, `beamEnd` to stretch a beam of any length.
  - *Gauntlet Titan:* `orb`, `bolt`, `boltLong`, `crescent`, `burst`, `flare`, `spark`; the six
    stones `stonePower`, `stoneSpace`, `stoneReality`, `stoneSoul`, `stoneMind`, `stoneTime`;
    `pinwheel`, `nova`, `ring`, `stoneRing`, `slashRing`, `dust`.
  - *Dr Demise:* `spark`, `boltSmall`, `bolt`, `boltShort`, `boltFork`, `arc`, `burst`, `starburst`;
    `runeSmall`, `sigil`, `runeCircle`, `circleFlat`, `circleRising`, `crown`, `runeBurst`,
    `sigilBurst`, `hexRune`; `pillarA`, `pillarB`, `pillarC`.
  - Each also has `slam` and `fan`, so the shared boss blast stands in until RD9 and RD10.
  - Their attacks: Deceptive God's long blue bolt and star, Mad Robot's red bolt and small burst,
    Gauntlet Titan's purple bolt and burst, Dr Demise's branching lightning and burst.
- **New pieces** (decided 4), drawn by `tools/raids/draw_pieces.py` on the sheets' own pixel size
  and colors, in `src/assets/Raids_Mode/`:
  - Mad Robot's `reticle` (a ring with four ticks and a center dot) and `brackets` (four corners that
    can close in as the lock climbs);
  - Deceptive God's `question` mark (a proposal);
  - Gauntlet Titan's dust dissolve is built in the scene from the hero's own sprite, so nothing to
    draw.

  Dr Demise's sheet has every piece his scenes need.
- **The four gear sheets** are cut as one row of five each, on four atlases (`Gear_Raid<Boss>.png`,
  the `sheets` block in `heroes.json`), by the RD2 ids.
- **Backgrounds (proposal):** the four unused boss maps in `src/assets/Maps/` are cut as
  `RaidDeceptiveGodMap` (a city street by a grand terminal), `RaidMadRobotMap` (ruins under a red
  beam), `RaidGauntletTitanMap` (a burning battlefield with portals) and `RaidDrDemiseMap` (a
  green-lit castle terrace). Each boss would fight on his.
- **The RAIDS banner:** drawn from the four bosses' idle poses, as the Origin and World Boss cards
  are (`banner_raids_bosses.png`, `tools/ui/make_raid_art.py`: each boss before a pillar of light in
  his color under a blood moon). It's `UiIcons.Banners.Raids` (decided 9); the UI overhaul's painted
  one (`banner_raids.png`) stays in the folder.
- **The four ultimate scenes are new** (decided 4), in `Client/Battle/Bosses/` like the Origin
  Bosses' (O7 to O9): the boss acts the move out on the right and the hits land on the heroes as
  the effects reach them. Each half-HP twist gets its own moment on the screen too (the fakes
  stepping out, the overload, the snap, Doom Unleashed), in the same batches as its boss's
  ultimate.

## What the engine needs

- **The party (new to the game):** `RaidParty` on the server keeps this server's lobbies: create,
  list, join, invite, leave, place and remove heroes, pick the pet, ready, start; the leader and
  who's next. It works on user ids, so headless tests can fill a lobby with stand-in players.
- **A shared run.** Every battle belongs to one player today (`BattleService`, a run per player).
  A raid run belongs to the party:
  - each member's own run (their Infinite) is set aside while they raid, as a story stage sets it
    aside today, and comes back after;
  - its events go to every member;
  - ultimate and ability requests are checked against the hero's owner;
  - AUTO is kept per owner instead of once a battle;
  - the leader's speed; no pause.
- **Heroes from several saves.** The run builds each hero from its owner's save (level, grade,
  gear, emblem, Bond, ascension) and the pet from its owner's. Every hero carries its owner's user
  id.
- **Leaving and disconnects:** the member's heroes switch to AUTO and stay; the member is marked
  unpaid.
- **Pay:** every member who stayed gets their own pay and gear roll in their own save, RAIDS WON
  counted, unlocks given.
- **AUTO RAID** on the server: the countdown, starting the same raid again, the stop rules.
- **The bosses' scenes** play through the Celestial scene path, as the Origin Bosses' do (O7), so
  their hits wait for the scene; each boss's pieces preload as his fight loads. Each ultimate's rule
  is in `EnemyDefinitions`' `special` shape, as the Origin Bosses' are.
- **The kits' new parts:** listed under "The four bosses" ("What's new in the engine"). RD4
  builds them.
- **The save:** a new `raids` block (old saves get it on load): wins by boss and difficulty, the
  unlocks, RAIDS WON, the AUTO RAID switch.
- **Admin mode:** unlock every boss, win a raid at once, force a piece, fill a lobby with stand-in
  members. For testing.

## Files (planned)

- `src/ReplicatedStorage/Features/Raids/`:
  - `RaidsConfig.luau`: the difficulties, the recommended powers and levels, the pay, the ladder's
    factors, the gear odds, the countdowns, the party's size;
  - `RaidsDefinitions.luau`: the four bosses: id, name, title, hero, pieces, background, the
    screen's texts;
  - `RaidsRules.luau`: unlocks, what a win pays, the gear roll, the lobby's slot rule.
- `src/ServerScriptService/Server/Raids/`:
  - `RaidParty.luau`: the lobbies;
  - `RaidsProgress.luau`: wins, unlocks and pay in the save.
- `BattleService`: "StartRaid", "RaidResult", the shared run; `BattleSim`: heroes with owners, AUTO
  per owner, the four kits.
- `EnemyDefinitions`: the four bosses. `GearDefinitions`: the 20 pieces.
- `tools/sprites/heroes.json` and `SpriteSheets`: the four bosses on the heroes' art, four gear
  sheets, four backgrounds.
- `tools/gear/gear_plan.py`: the 20 pieces; `doc` adds "Raids" tables to `GEAR_PLAN.md`.
- `tools/raids/boss_plan.py` (RD1): the kits' numbers, priced on the Origin Boss model.
- Client: `Client/Raids/RaidsMenu.luau` (the screen, BOSS INFO + DROPS, the result),
  `Client/Raids/RaidLobby.luau` (CREATE PARTY, FIND PARTY, the lobby), the PLAY card, the battle
  screen's owner names, and the four bosses' scenes in `Client/Battle/Bosses/`.

## The batches

One batch per session, as in `BUILD_PLAN.md`: each built, tested and reported before the next. The
owner approves RD1 and RD2 before RD4 starts. RD3 can go any time after RD1.

| # | What | Ends with |
|---|---|---|
| RD1 | **The bosses' kits:** unique traits, ultimates and half-HP twists, stats, HP and attack for the owner's powers, the levels shown; priced; the engine parts each needs; each boss's look (the sheet pieces each scene uses, and any new pieces to draw). | The four kits in this file, for the owner to approve. |
| RD2 | **The gear:** the 20 pieces in `gear_plan.py` (stats, passives, 17 abilities), checked against their budgets; `doc` writes their tables into `GEAR_PLAN.md`. | The pieces, for the owner to approve. |
| RD3 | **The art:** the four bosses on their heroes' bodies (the loose effects fixed first), the raid sheets' effect pieces the kits name, any new pieces drawn, the four gear sheets, the four backgrounds, the RAIDS banner. Cut and uploaded. Needs RD1's looks. | Everything on `SpriteSheets`, seen in Studio. |
| RD4 | **The solo raid:** `Raids` config, definitions and rules; the `raids` save; "StartRaid" for one player; the four kits and their twists in `BattleSim`, with Fury; pay, the gear roll, unlocks, RAIDS WON; AUTO RAID on the server; admin commands. Tested headless. | A solo raid started from the server works end to end. |
| RD5 | **The gear in the game:** the 20 pieces in `GearDefinitions`, their passives and the 17 abilities' rules (no scenes yet). | The pieces drop and work in battle. |
| RD6 | **The menus, solo:** the PLAY card, the RAIDS screen, BOSS INFO + DROPS, PLAY SOLO, AUTO RAID, the result. Phone-sized check. | **Playable solo from PLAY,** with the shared boss blast standing in for the scenes. |
| RD7 | **Parties, the server:** `RaidParty`; the shared run; heroes from several saves; inputs checked by owner; AUTO per owner; leaving and disconnects; every member paid; party AUTO RAID. Tested headless with stand-in members. | A party raid runs end to end on the server. |
| RD8 | **Parties, the screens:** CREATE PARTY, FIND PARTY, invites, the lobby (hero slots, the pet pick, READY), the battle screen with owners' names and only your own cards tappable. Tested with 2 to 4 players in Studio. | **Playable in a party.** |
| RD9 | **Scenes:** Deceptive God's and Mad Robot's ultimates and their half-HP moments, new. | Two bosses' scenes, one video each. |
| RD10 | **Scenes:** Gauntlet Titan's and Dr Demise's ultimates and their half-HP moments, new. | Two bosses' scenes, one video each. |
| RD11 | **The balance check:** each boss and difficulty against squads from new to maxed, solo and in parties; wins an hour on AUTO RAID; gems and pieces an hour against Infinite and Origin Boss; the odds and pay tuned. | A report in `RAIDS_BALANCE.md`. |
| G6 | **Optional:** the 17 gear ability scenes, on the boss sheets' effects. | Seventeen scenes. |

About 11 sessions, 12 with G6. The owner approves RD1 before RD3 too, since RD3 cuts the pieces
RD1's looks name. A proposal for where it goes: right after Ascension and before the
balance pass, as the other two boss modes, so its gear and bosses are balanced with everything else.

### Testing (each batch)

As the other batches (`BUILD_PLAN.md`):

- Selene and StyLua clean.
- Headless fights in a playtest's server on the main place (Rojo on 34872).
- Parties tried headless with stand-in members: the slot rule, the pet pick, a member leaving
  mid-fight, the leader leaving the lobby, every member paid once, AUTO RAID stopping on a leave.
- RD8 needs two to four real players: Studio's local server test with several clients (Test >
  Clients and Servers). If the Studio tools can't start one, the owner starts it and Claude drives
  the checks.
- One video for each scene.
- No script errors.
- Nothing committed: the owner handles git.

## RD4 solo raids, 2026-12-15

The solo raid runs on the server. RD5 adds the equipment definitions and
RD6 adds the PLAY card, menus and results. RD7 covers parties.

- Send `StartRaid` on BattleRequest with a boss id, a difficulty name and
  four different owned hero ids in order. With the squad omitted the server
  tries the last raid squad, the complete main team, then the best team.
  The equipped pet joins the fight. `RaidRefused` carries a reason.
- `Snapshot` includes the stage's `raidBoss` and `raidState`. Battle events
  include `RaidState`, `RaidCue` and `Fury`. `RaidResult` carries the pay, the
  rolled piece if any, newly opened keys and the total raids won.
- `SetAutoRaid` takes a boolean. After a win, `RaidAgain` gives the three
  seconds until the next fight. A loss, leaving, switching modes, turning
  the switch off or filling the bag cancels the repeat. A full bag or a
  refused restart sends `AutoRaidStopped`. `LeaveStage` returns to Infinite.
- Each win rolls once. Drops go straight to the bag or follow the player's
  auto-sell settings. Manual overflow uses the bag sale price. A bag that
  fills during an automatic repeat preserves the drop in `raids.pending`.
  Pending gear counts toward the AUTO stop. On load or after a sale, the
  armory delivers waiting pieces at their original quality as space opens up.
- The throwaway admin save supports `RaidsOpen`, `RaidsReset`, `RaidWin`
  and `RaidForce` with a raid gear id for the next victory.

### Local Studio checks

Run the scripts under `tools/raids` on a playtest server. They use synthetic
saves. The separate remote test used Studio's temporary save and admin mode.

- `verify.luau` covered old saves, squad validation, all 12 unlock and
  payout combinations, losses and duplicate settlement, 60 piece checks,
  repeated wins, inventory delivery, overflow and pending recovery.
- `verify_bosses.luau` checked boss immunity, confusion, fake hits, swaps
  and reforming, threat and venting, shield removal, all six stones,
  delayed damage, both Snap returns, Retort, Hex, the half-HP cast cost
  and Fury. Origin Boss, World Boss gear, hero and Energy checks passed.
- A real `StartRaid` request won Deceptive God on Normal without an admin
  win command. It paid 150 gems, two Medium scrolls, 15 ore and one token,
  opened Hard and Mad Robot Normal, and counted one win. Also checked a
  loss, the four admin commands, the full-bag stop, a three-second restart,
  cancellation even after toggling back on and the return to Infinite.

### Timing for RD11

`timing.luau` ran eight seeds per matchup on AUTO with origins enabled.
Angry Hero, Thunder Hero, Storm Mutant and Jean Gravy used grade 5, max
Bond, Avengers emblems, ten +10 benchmark pieces and five-star Allyoth.
Only level varied to match the power recommendation within 4%. All 96
runs reached the twist and won. Mean simulated seconds at 1x include
cut-ins and exclude the result countdown.

| Boss | Normal | Hard | Nightmare |
|---|---:|---:|---:|
| Deceptive God | 30.0 | 29.5 | 28.8 |
| Mad Robot | 29.2 | 29.7 | 29.5 |
| Gauntlet Titan | 39.4 | 36.1 | 36.3 |
| Dr Demise | 29.9 | 29.1 | 29.4 |

This equipped team cleared faster than the proposed 45 seconds. The bosses
usually cast only once or twice. Recheck a wider range of teams in RD11
before tuning fight length, hourly pay or drop odds.

## Open for the owner

- **The hero's spelling:** settled. He is Dr Demise everywhere since 2026-12-24 (owner). Only his id
  `DrDemice` keeps the c: players' saves, trades and auction lots hold him under it.
- **The backgrounds:** the four unused boss maps in `src/assets/Maps/` (above, cut and uploaded in
  RD3), or others.
- **The proposals above,** above all the lobby's rules (who picks the pet, whose unlocks count),
  the pay and the odds.

## RD5 raid gear, 2026-12-15

All four bosses have five registered drops each. The three Legendary pieces
carry a passive. The other 17 pieces also have an ability. The existing
battle controls support manual and AUTO casts. G6 covers the optional scenes.

- Overheat and Forbidden Arts count missed swings too. Overheat pauses
  attacks during the vent. Hidden Blade holds one charge until a hit lands.
- Rune Pillar keeps the target selected at cast time. Stones of Ruin and
  Overload resolve their area attacks on impact. Defeat or a new wave clears
  outstanding delayed attacks. Doom's Retort answers an enemy special once
  per cast, even if it hits several heroes.
- `tools/raids/verify_gear.luau` rolls each piece from its own boss on a
  synthetic save. It checks inventory, equipping, upgrades, reforging,
  descriptions, all 20 passives and 34 casts across S manual and D AUTO.
  It extends both sides' HP for 80 fights to check all 68 ability and boss
  combinations. `verify.luau` also checks recovery of a drop saved before RD5.
- The Studio throwaway save received a forced Mad Robot's Crown through
  the raid result and equipped it on Mpaku. The 96 timing runs above
  reproduced the same results with the benchmark gear seeded explicitly.

## RD6 solo menus, 2026-12-15

- PLAY > RAIDS opens the four bosses. Locked bosses and difficulties
  still show their requirements, rewards and drops. BOSS INFO + DROPS
  shows the selected difficulty's odds per piece and best S stats at +0.
  The lobby adds up only the pieces available from that boss.
- Tap any squad portrait to replace a hero or swap two places. BEST TEAM
  sorts owned heroes by equipped power and puts tanks at the front. A
  fight saves the raid squad separately from the main team. The equipped
  pet joins automatically. The power target is advisory.
- The battle uses the raid map and shared boss blast. The boss bar tracks
  the twist and active mechanics. RD9 and RD10 cover dedicated scenes.
- The result shows payout, gear delivery or sale, unlocks and win count.
  STOP REPEAT cancels the three-second countdown and switches off AUTO
  RAID. RAIDS returns to boss selection. LEAVE returns to Infinite.
  PLAYERS > INSPECT also shows RAIDS WON.
- Studio checks used the local throwaway save. A natural Deceptive God
  win opened Hard and Mad Robot Normal and counted on the player card.
  Checked defeat, retry, a forced gear drop, full-bag stop, automatic
  restart and cancellation. Checked landscape screens at 667 x 375 and
  844 x 390, including the scrollable Six Stones text. Compared the five
  displayed odds to the shared rules for all 12 boss and difficulty pairs.

## RD7 party server, 2026-12-15

The server runs one battle per party and parks each member's Infinite run.
The proposed party rules above are implemented. The menus and the test
with several Studio clients are RD8.

### Requests for RD8

Use `BattleRequest:FireServer("RaidParty", verb, a, b)`. The server takes
the sender's identity from the remote. Lobby IDs last only on this server.

| Verb | Arguments | Effect |
| --- | --- | --- |
| Create | boss ID, difficulty name | Open a lobby from Infinite using the leader's unlocks. |
| Configure | boss ID, difficulty name | The leader changes the fight. |
| List | | Return joinable lobbies in `RaidParties`. |
| Invite | user ID | The leader sends a `RaidInvite` with the lobby view. |
| Join | lobby ID | Join from the list or an invite while a slot is available. |
| State | | Fetch the current `RaidParty` view. |
| Place | slot, hero ID | Put an owned hero in an empty slot or replace one of your own. |
| Remove | slot | Take your own hero out. |
| Pet | user ID | The leader picks a member's equipped pet. Required if anyone offers one. |
| Ready | boolean | Set your readiness. Membership and loadout changes clear readiness. |
| Start | | The leader starts with two to four ready players and four heroes. |
| Lobby | | The leader returns everyone to the lobby from results. |
| Leave | | Leave at any time. During combat the heroes stay on AUTO and the leaver gets no pay. |

- `BattleEvents` sends `RaidParty` on changes or false on exit. The view
  includes id, leader, boss, difficulty, phase (Lobby, Fighting or Result),
  members in join order, slots with explicit indexes, free, petOwner,
  autoRaid and any countdown remaining. Rejections send `RaidPartyRefused`.
- A slot is reserved for each member. Different people may bring the same
  hero. Each player can place a hero only once. The server builds each
  fighter from its owner's equipment and progression. A party leaves the
  solo raid squad alone. A guest who wins higher on the ladder keeps access
  to that boss, the next tier and the next boss.
- The usual Snapshot carries partyId and each hero's ownerId and ownerName.
  Keep the existing battle requests. Only the owner can tap a hero or set
  its AUTO. Only the leader sets speed and AUTO RAID. Pause is disabled.
  LeaveStage leaves the party. Ready on the battle channel resends state
  without awarding anything twice.
- Each member gets a private RaidResult and independent loot roll.
  RaidAgain repeats the original loadouts and pet after five seconds.
  Leaving, a loss, disabling repeat or a full bag stops the loop.
- On a throwaway admin save, create an empty lobby and send the Admin
  command RaidFill. Three ready stand-ins join and all four heroes are
  placed. Ready up and start. RaidWin can finish this test fight. Admin
  parties and regular parties are kept separate.

### Checks

`tools/raids/verify_party.luau` runs in a Studio playtest server with
synthetic profiles. It covers all four slot splits, simultaneous parties,
owner controls, pet selection, promotion, disconnects, individual pay,
ladder access, loss, repeat and cancellation. The local Studio client also
started a filled party, won Deceptive God on Normal, hit the full-bag stop,
returned to the lobby and resumed Infinite. The dedicated test used
Rojo 34874 and temporary saves.

## RD8 party screens, 2026-12-15

- PLAY > RAIDS offers CREATE PARTY and FIND PARTY beside PLAY SOLO.
  The leader can change the raid, invite players and choose the equipped
  pet from a member's row. Tap an open hero slot to pick a hero, or tap
  your own slot to replace or remove that hero. A lone leader must keep
  one slot open for the first guest.
- INVITE PLAYERS and FIND PARTY show a bit over three rows at a time and scroll. Until 2026-12-31 the rows grew with the
  number of players in the server, so that in a full one a single row filled the window (the event's boss uses the same screens).
- In combat, PARTY replaces PAUSE. The owner name, grade and emblem
  follow the hero. Only your own hero and gear buttons accept taps.
  The leader controls speed and AUTO RAID. Leaving mid-fight requires
  confirmation. Results provide a way to leave or return to the lobby.
- The local phone-sized Studio check covered the empty browser, lobby,
  roster, ready and start controls, ownership, leave prompt, win and
  lobby return using stand-ins. Two Studio clients accepted an invite,
  selected a guest pet and placed the same hero from separate accounts.
  Only the leader's client completed the combat HUD assertions before
  a test timing issue stopped the run. The test should wait for at least
  the required number of slots, since a leader can already have filled
  the rest.
- Multiplayer verification remains open for joining via FIND PARTY,
  guest battle controls, rewards and returning to the lobby together.
  A four-client launch on this PC coincided with Windows reporting
  virtual memory exhaustion and an unexpected shutdown. Avoid repeating
  that launch here. Use the existing headless party checks for larger
  groups and another machine with adequate capacity for live testing.

## RD9 raid scenes, 2026-12-15

- Deceptive God's Rift of Lies opens over the team. Each copy swings at
  one hero and dissolves. Which One Is Real? hides the originals during
  the split and swaps. Fakes dissolve on the killing hit, and the ripple
  closes when the last one breaks.
- Mad Robot charges Extinction Beam, fires a thin ray and sweeps a thicker
  beam across the team. Each hit lands when the sweep reaches that hero.
  Shield, barrier and pet shield visuals break on contact. A shield gained
  after the cast survives. Overload changes the bolts to twin beams.
  The reticle follows the lock, including after a reconnect.
- Both use the boss scene registry. RaidScenes drives the client effects
  and RaidFrames calculates positions and contacts. Server damage, shield
  amounts and timings are unchanged. The other two bosses use the shared
  blast until RD10.
- Run `tools/raids/verify_scenes.luau` in Edit mode to check timing and
  sprite keys. The local Luau run used the project sprite metadata and
  a simulated clock. It covered both phases, one to four targets at 7,
  30 and 60 FPS, the half-HP transitions and shield replacement.
- The silent previews in `build/rd9/Rift-of-Lies.mp4` and
  `build/rd9/Extinction-Beam.mp4` use the Luau scene positions and project
  sprites. Live Studio verification is still open after the RD8 shutdown.
  Check sounds, layering, reticle movement, a fake breaking during a swap
  and shield contact in the designated local place when resources allow.

## RD10 raid scenes, 2026-12-15

- Gauntlet Titan's Stones of Ruin lights the gauntlet and sends six
  stones into a spinning ring. The ring waits for the server's Ruin cue.
  Only the heroes present at the burst receive the nova. The Snap scatters
  the selected heroes' idle sprites into 30 fragments each. DustBack
  reverses the motion, including when the remaining heroes fall early.
- Dr Demise's Doom's Dominion lays a rune field beneath the team. Three
  pillars strike from front to back. Each contact releases its damage
  and Hex shows a pulsing rune. Retort markers follow their casters
  separately until Pillar or death. Doom Unleashed lifts the boss over
  a rotating rune and lightning crown.
- RaidFinales handles the visual cues and RaidFinaleFrames calculates
  the animation. BattleView routes Ruin and Pillar impacts and blocks
  directly so a second attack does not play. Damage and battle timing
  stay with BattleSim.
- The local Luau tests covered 48 casts at 7, 30 and 60 FPS with one to
  four heroes, early returns, overlapping Retorts, shields and cleanup.
  Run `tools/raids/verify_finales.luau` in Edit mode for the repeatable
  timing, sprite and fragment checks. The RD9 suite also passed again.
- Silent offline previews are in `build/rd10/Stones-of-Ruin.mp4` and
  `build/rd10/Dooms-Dominion.mp4`. The Snap preview uses an early return.
  Live Studio checks of the sound, layering, speed changes and party
  playback remain open after the RD8 shutdown. RD11 results are in [RAIDS_BALANCE.md](RAIDS_BALANCE.md).
