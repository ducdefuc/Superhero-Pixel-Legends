# World Boss: the plan

The owner's World Boss mode (2026-12-14): three giant bosses take turns, a new one every 4 hours.
Every server of the game fights the same boss and shares its HP. Damage adds up, a leaderboard
covers all servers, and loot bags pay out when he falls. This file is the plan: what's decided,
Claude's proposals (marked), the art, the engine and the batches. The batches are also listed in
`docs/BUILD_PLAN.md` ("Phase 6: World Boss"), which holds their status.

`PLAN.md` ("Game modes", "World boss") had the first sketch. This file replaces it.

## Decided (owner, 2026-12-14)

1. **Three bosses, a new one every 4 hours.** They rotate:

   | Boss | Id | Sheet | Gear sheet | Loot bag |
   |---|---|---|---|---|
   | Galaxus | `Galaxus` | `galaxus.png` | `galaxus_gear.png` | Cosmic Loot Bag |
   | Infinity | `Infinity` | `infinity.png` | `infinity_gear.png` | Eternity's Loot Bag |
   | The Above All | `TheAboveAll` | `the_above_all.png` | `the_above_all_gear.png` | Cosmic Creator's Loot Bag |

   All in `src/assets/World_Boss/`. The names follow the sheet files (`PLAN.md` rule 1). The ids are
   Claude's. None of them is taken in `EnemyDefinitions`, `GearDefinitions` or `heroes.json`.
2. **The owner's screenshot is the model** (the WORLD BOSS screen with the Abyssal Devil):
   - one boss shared by every server, with one HP pool;
   - fight him as often as you like. He hits your whole team, harder every 5 seconds, and all
     your damage adds up;
   - TOP DAMAGE (ALL SERVERS), a leaderboard of everyone's damage on this boss;
   - loot bags when he falls, half if he escapes;
   - once he's gone, NEXT WORLD BOSS IN h:mm:ss.
3. **His HP is fixed and huge: 25,000,000,000.** The owner will scale it by hand over time. It's a
   number in `WorldBossConfig`, one for each boss (all 25 billion to start).
4. **The rewards are the screenshot's, as shown:**

   | Loot bags when he falls (half if he escapes) | |
   |---|---|
   | Bags by your damage | 1M: 1, 20M: 2, 75M: 3, 225M: 4, 650M: 5 (since 2026-12-22, `CONTENT_REBALANCE.md`; the screenshot's were 500K, 5M, 25M, 100M, 250M) |
   | Top 10: extra bags | #1: +10, #2: +8, #3: +6, #4: +4, #5 to #10: +2, before the 2x DROPS pass (owner, 2026-12-22; #5 to #10 got +3 until then) |
   | Every bag | 5,000 gems + 150 ore (500 before the 2026-12-16 ore cut) + 20 crest tokens + 1 piece |
   | A bag's piece | Legendary 99.79%, Mythic 0.2%, Secret 0.01% |

   Crest tokens are our emblem tokens (`PLAN.md`, "Crests (built as emblems)"). Bags by damage
   are the total at that much damage, not added up: 650M gives 5 bags. So a kill gives at most 10.
5. **Each boss gets his own kit and his own ultimate scene,** built from his sheet's drawn effects
   and aimed right to left at the team, as the six Origin Bosses have.
6. **Loot bags are BAG items.** Each boss has his own bag with its own art. Bags wait in the BAG
   until the player opens them.

### The gear (the owner's lists)

Six pieces for each boss: two Legendary weapons, two Mythic armors and two Secret accessories, 18
in all. The game has three slots (weapon, armor, accessory), so a helmet and a chestplate both go
in the armor slot, as Dormama's crown and The Creator's helmet do. The ids are Claude's, made from the names.

| Boss | Piece | The list says | Slot | Rarity | Id |
|---|---|---|---|---|---|
| Galaxus | World Devourer's Scepter | Weapon | Weapon | Legendary | `WorldDevourersScepter` |
| | Planetbreaker Gauntlet | Weapon | Weapon | Legendary | `PlanetbreakerGauntlet` |
| | Devourer's Helmet | Armor | Armor | Mythic | `DevourersHelmet` |
| | Cosmic Titan Chestplate | Armor | Armor | Mythic | `CosmicTitanChestplate` |
| | World-Heart Pendant | Accessory | Accessory | Secret | `WorldHeartPendant` |
| | Power Cosmic Ring | Accessory | Accessory | Secret | `PowerCosmicRing` |
| Infinity | Infinity Edge | Weapon | Weapon | Legendary | `InfinityEdge` |
| | Celestial Scepter | Weapon | Weapon | Legendary | `CelestialScepter` |
| | Eternal Galaxy Armor | Chestplate | Armor | Mythic | `EternalGalaxyArmor` |
| | Crown of the Cosmos | Helmet | Armor | Mythic | `CrownOfTheCosmos` |
| | Orb of Eternity | Accessory | Accessory | Secret | `OrbOfEternity` |
| | Pendant of the Infinite | Accessory | Accessory | Secret | `PendantOfTheInfinite` |
| The Above All | Genesis Blade | Weapon | Weapon | Legendary | `GenesisBlade` |
| | Staff of Creation | Weapon | Weapon | Legendary | `StaffOfCreation` |
| | Armor of Omnipotence | Chest armor | Armor | Mythic | `ArmorOfOmnipotence` |
| | Crown of Eternity | Headgear | Armor | Mythic | `CrownOfEternity` |
| | Heart of Creation | Accessory | Accessory | Secret | `HeartOfCreation` |
| | Ring of Absolute Infinity | Accessory | Accessory | Secret | `RingOfAbsoluteInfinity` |

The bags' ids: `CosmicLootBag`, `EternitysLootBag`, `CosmicCreatorsLootBag`.

Each gear sheet draws the bag and the six pieces in the list's order: the bag and four pieces on
the top row, the two accessories under them.

## How it plays (Claude's proposals)

### The clock

- **A boss's time** is a 4-hour window on UTC: 00:00, 04:00, 08:00, 12:00, 16:00 and 20:00. Every
  server works it out from the clock, so they all agree without talking to each other.
- **He's up the whole 4 hours.** If his HP reaches 0, he falls, and the screen shows DEFEATED and
  NEXT WORLD BOSS IN until the window ends (as in the screenshot). If he's still up when it ends,
  he escapes, and the bags are halved.
- **The order** is Galaxus, Infinity, The Above All, then again. With six windows a day and three
  bosses, each boss would always come at the same two hours. So the order moves on one step each
  day: over three days, each boss comes at every hour. (Boss of window `w` on UTC day `d`:
  `(w + d) mod 3`. No boss comes twice in a row.)
- **His HP is set when his window starts,** from `WorldBossConfig`. A change to the number takes
  effect from the next boss.

### The fight

- **The main team,** as the screenshot says ("your whole team"): the team from Heroes, with its
  gear, emblems and pet. Nothing to pick first.
- **The boss alone,** like a Celestial or an Origin Boss: no goons, no waves. The battle's boss bar
  shows the shared HP (for example 24,958,112,004 / 25,000,000,000), which goes down as anyone
  anywhere hits him.
- **Harder every 5 seconds** (decided 2; owner, 2026-12-22): his damage grows by 50% of its start every
  5 s, added up (x2 at 10 s, x5 at 40 s, x7 at 60 s), shown as pips on his bar. It was 25% every 10 s
  (W1), and W1's and W11's fight lengths below were measured with that.
- **His strength follows the team's power** (proposal): his attack is scaled from the team's power,
  so any team's fight lasts about the same, 60 to 90 seconds (W1: about 75). With fixed stats, a new
  team would fall in two seconds and a maxed one would last minutes. This way the damage dealt
  is what shows a team's strength. This breaks on purpose with O10's rule for the other modes
  (`BossScaling`: "use the encounter's recommendation, never the player's team"): there, a
  stronger team should win faster; here there's no win, and a stronger team still deals more.
- **Each boss has** (W1's kits, below):
  - a **trait** on his attacks;
  - an **ultimate** with his cut-in and his own scene (decided 5);
  - a **twist** of his own at 40 s on the fight clock, in place of the Origin Bosses' half-HP
    twist: no single fight brings 25 billion HP to half.
- **Origins are off** (proposal): all three are cosmic beings. With origins on, Mystic teams
  (Mystic beats Cosmic) would always have the edge in a damage race.
- **Bosses can't be stunned** (the owner's kit rule, 2026-12-12).
- **The end:** the fight ends when the team falls, when the player leaves (LEAVE keeps the
  damage), or at a 3-minute cap (proposal, for a team that can't be killed). There's no loss: every
  fight's damage counts.
- **If he falls mid-fight** (this fight's hits or another server's), the fight ends with HE FALLS!
  and the damage up to that moment counts.
- **Damage counts until his window ends.** The server stops the fight at the boundary, even
  when paused. The store allows a final batch of earlier damage to arrive up to 10 seconds late.

### The three bosses (W1, 2026-12-14)

Claude's kits, approved by the owner (2026-12-14: "Approve the kits"). Each is built from what his sheet draws (`The art` lists
the pieces), and each favours a different team:

- **Galaxus** eats energy, so teams that hit hard with normal attacks do best. From 40 s every bolt
  reaches the whole team.
- **Infinity** builds constellations on the heroes. His Star Twin is something to break fast for
  Might.
- **The Above All**'s Final Judgement rewards a team that stays standing: a full team breaks it for
  8 s of big damage, and a broken-down team is finished by it.

All three are ranged (they stand at the back, like a Celestial), can't be stunned, and have the
shared rules above. The numbers are in `tools/world_boss/boss_plan.py`
(`python tools/world_boss/boss_plan.py doc` rewrites the blocks below).

<!-- KITS START -->

#### Galaxus: THE DEVOURER OF WORLDS

- **Attack:** every 1.5 s, 14% crit, range 30. Power Cosmic bolts from his hands (ranged).
- **Trait, Hunger:** Every 3rd bolt devours 25 energy from the hero it hits (about 3 s of filling).
- **Ultimate, Planet Eater:** Every 11 s (first at 6 s): a world rises over the team and he drinks it, then hurls the swallowed power back: 1.6x his attack to every hero, and 15 energy devoured from each.
- **At 40 s, Titan Form:** He swells to his full size (1.3x bigger) and the Power Cosmic spills over: for the rest of the fight every bolt also strikes every other hero for 40% of its damage.
- **Tip (on the screen):** Hunger slows your ultimates, so heroes who hit hard with normal attacks shine here. Bring healing for Titan Form: from 40 s every bolt reaches the whole team.
- **Look (W8 to W10):** Ultimate: the whole Earth (row 3, first piece) rises over the team; a beam (row 2, the long lance) runs from it to his raised hands while it cracks and shrinks (row 3: the half-eaten world, the small one, then the burst); he throws the power back and the purple rings (row 3, the two ellipses) roll out under every hero. Hunger's bite: the purple crescents (row 2 right). Titan Form: the three pillars (row 3 right) rise behind him as he grows, and each splash lands as the ground ring (row 5 right).
- **New engine parts:** energy devoured by a boss's hit and by his ultimate; an enemy's attacks that also strike every other hero (Titan Form; the heroes' giant form, mirrored), and growing on the screen.

#### Infinity: THE LIVING COSMOS

- **Attack:** every 1.4 s, 14% crit, range 30. Comets thrown from his hands (ranged).
- **Trait, Constellation:** Each comet sets a star on the hero it hits. At the 4th star the constellation closes and bursts: 1.2x his attack to that hero, and its stars clear.
- **Ultimate, Galaxy Collapse:** Every 11 s (first at 6 s): a galaxy spins up over the team, collapses into a black hole and explodes in a star burst: 1.5x his attack to every hero, and each gets a star.
- **At 40 s, Star Twin:** The stars peel off his body into a twin of starlight, in front of him. It has the HP your team deals in 8 s (its damage over the first 40 s), 40% of his attack and his Constellation, and no ultimate. Damage to the twin counts as damage to Infinity. When it falls its stars burst over the team: Might (25% more damage) for 8 s. It forms again 15 s later.
- **Tip (on the screen):** Break the Star Twin fast for its Might. A Taunt or quick heals keep the constellations off your damage dealers.
- **Look (W8 to W10):** Ultimate: a galaxy spins up over the team (row 3: the big galaxy, then the smaller ones), is sucked into a black hole (row 3: the three black holes, large to small) and explodes as the white star burst (row 4, second piece) with the ripples (row 4, the ellipses). Constellation: over each hero the stars build up dot by dot (row 4 right: two dots, the line, the triangle, the diamond) and close into the circle before the burst. Star Twin: his own poses, pale blue and see-through, stepping out of the swirl (row 5).
- **New engine parts:** stars counted on each hero, bursting at 4 and shown over the hero; the Star Twin (Clone Vats' addFighter, with HP from the team's own damage, its damage counted for him, the team's Might when it falls, and forming again on a timer).

#### The Above All: THE SOURCE OF ALL CREATION

- **Attack:** every 1.5 s, 14% crit, range 30. Golden arrows of light (ranged).
- **Trait, Prism Light:** Every 3rd arrow splits in three: the hero it hits takes it, and the two heroes behind take half each.
- **Ultimate, Pillars of Creation:** Every 11 s (first at 6 s): gold targets lock onto each hero, then pillars of light rise under them: 1.5x his attack to every hero, and each is Armor broken (20% more damage taken, 4 s).
- **At 40 s, Final Judgement:** He rises and a gold JUDGEMENT bar opens over him for 8 s, and again every 30 s after. It fills with the team's damage: fill it (what your team deals in 6 s, by its damage over the first 40 s) and the judgement breaks: he's Humbled and takes 50% more damage for 8 s. Miss it, and the judgement falls: 3x his attack to every hero. He keeps attacking while it charges.
- **Tip (on the screen):** Keep your team standing for the judgements: a full team breaks them and earns 8 s of big damage. Late in the fight, with heroes down, the judgement is what ends it.
- **Look (W8 to W10):** Ultimate: the gold targets (row 7, the reticles) lock onto each hero and turn, then the pillars of light (row 3, small to large) rise under them. Prism Light: the arrow (row 2) breaks into the three small bolts (row 2, the triple dash). Final Judgement: the sun burst (row 3) opens behind him as he rises; broken, the cracked sphere (row 3, second piece) shatters over him; fallen, the tall pillars come down on every hero with the figure's outline (row 4) flashing over each.
- **New engine parts:** a split to the two heroes behind (Odin's pierce, with a count); Final Judgement: a damage bar on a timer, with a reward and a blow (reusable for the planned Secret bosses' break bar).

<!-- KITS END -->

### How they're priced

There's no win to price against, so W1 adds a model of its own (`boss_plan.py`): it plays each
fight out, a tenth of a second at a time, against a team of four at the boss's own strength, and
reports how long the team lasts and how much damage it gets in first.

- **The team:** four even heroes, the front one hit first. Each deals 60% of its damage with normal
  attacks and 40% with its ultimate, which fires at 100 energy (about every 12 s; energy devoured
  delays it).
- **Its endurance** comes from a measured fight: O10's 40,240 team lost to Teflan in 15.1 s
  (`ORIGIN_BALANCE.md`). Healing isn't played out: it's inside that number.
- **Damage** is counted in seconds of a full team's damage: 56 means as much as four heroes deal in
  56 s with nothing in their way. Each boss's attack multiple is solved so all three give the same
  damage (within 5%), and the fights average 75 s.
- **Its guesses** (marked in the file): the 60/40 split; the Star Twin takes the team's normal
  attacks; the Teflan fight had about 2 s of cut-ins. W11's real fights replace them. The cut-ins
  in a World Boss fight come on top of its seconds.

<!-- PRICE START -->

His attack at 30,000 power is **20x** his base attack (58), times each boss's multiple below, and grows with the team's power as `BossScaling.forPower` grows it.

| Boss | Attack multiple | Fight (s) | Damage (s of a full team's) | Without the twist | A team 2x as tough | 0.5x as tough |
|---|---|---|---|---|---|---|
| **Galaxus** | 0.89 | 81 | 56.1 | 94 s, 60.7 | 116 s, 84.9 | 57 s, 36.2 |
| **Infinity** | 0.92 | 73 | 53.6 | 81 s, 56.7 | 112 s, 86.9 | 48 s, 33.9 |
| **The Above All** | 1.15 | 72 | 55.5 | 72 s, 53.9 | 108 s, 90.3 | 45 s, 31.5 |

<!-- PRICE END -->

"Without the twist" is the same fight with the 40 s twist taken out. Each twist shortens the fight
a little, and Infinity's Might and The Above All's Humbled give back most of what it costs. The
last two columns show the ramp at work: a team twice as tough lasts about 1.5 times as long, not
twice, and one half as tough still lasts 45 to 57 s.

For scale: the Origin Bosses' attack at 30,000 is 105 to 135x their base, the Celestials' 85x.
The World Boss's is lower because his fight is long and his ramp doubles it by 50 s.

#### The shared rules' numbers (WorldBossConfig, W5)

| Rule | Number |
|---|---|
| The ramp | +50% of his starting damage every 5 s, added up (since 2026-12-22; was +25% every 10 s) |
| Hit caps | A hero's cap on a single hit (Titanium Guy's Built Different, 8% of his max HP) follows a quarter of the ramp: +1% every 5 s (2026-12-25) |
| The twist | at 40 fight seconds |
| The cap | 180 fight seconds |
| His attack | 20x his base (58) at 30,000 power, times his multiple, through `BossScaling.forPower` with the team's power |
| The team's damage a second | The team's own, over the fight's first 40 s (W11). The Star Twin's HP is 8 seconds of it and the JUDGEMENT bar 6 seconds. If the team dealt nothing by then, 10,684 DPS at 30,000 power, scaled with team power, stands in. |

### Damage, the leaderboard and the bags

- **Your damage** is everything your side deals him: heroes, pets, gear abilities, Burn and other
  damage over time. The server counts it in `BattleSim`, never the client.
- **It's kept twice:** in the player's save (that's what pays the bags) and on the shared
  leaderboard.
- **TOP DAMAGE (ALL SERVERS)** lists the top 50 (proposal) with rank, name and damage, the player's
  own row highlighted, and YOUR RANK under it.
- **When he falls or escapes,** each player who hit him gets:
  - the bags for their damage (decided 4). A fight from before 2026-12-22 pays the amounts of that time
    (`OLD_BAG_STEPS`, `OLD_TOP_EXTRA`; entries in the save without `rates`);
  - the extra bags for their final rank, top 10 only;
  - halved, rounded up, if he escaped (proposal: rounded up, so the first step always gives at least 1).
- **Players who aren't online** when his window closes are paid when they next join. The window's
  final result (fell or escaped, and the top 10) is kept in a DataStore, so it can still be read
  weeks later.
- **2x Gear & Boss Drops doubles all of a player's bags,** and the menu shows that only for the player: on their own
  row of the TOP 10 (as "+4+(4)", the pass's part in green), in their bag count and on the result page. The
  other rows and the TOP 10 REWARDS box list what everyone gets, and the box tells a player with the pass
  that they get twice that (owner, 2026-12-22). With the pass's upgrades it's up to 3x (`MONETIZATION.md`, "Pass
  upgrades"); part of a bag left over counts toward the next pay.
- **The bags go into the BAG** (decided 6). A banner tells online players: GALAXUS HAS FALLEN!
  +8 COSMIC LOOT BAGS, or GALAXUS ESCAPED: +4 COSMIC LOOT BAGS (HALF).

### Opening a bag

- **In the BAG,** each boss's bag stacks under MISC (proposal) with its art and count. OPEN opens
  one, and OPEN ALL opens them all (proposal).
- **A bag gives** 5,000 gems, 500 ore, 20 emblem tokens and one piece of its boss's gear (decided 4).
  The piece's rarity is rolled with the bag's odds. Then one of that rarity's two pieces, half and
  half (proposal). Its grade is rolled as for any drop.
- **The reveal** (proposal): the bag's art shakes and bursts, and the gems, ore, tokens and the
  piece's card fly out. OPEN ALL shows the total and lists the pieces.
- **A full gear bag:** OPEN is refused with YOUR BAG IS FULL, and OPEN ALL stops there (proposal).
  A bag is opened when the player chooses, so a Secret is never sold by accident. AUTO SELL's
  ticked boxes apply to the Legendary pieces, as for story drops (with the Auto Sell Gear pass, since
  2026-12-24).

### The World Boss screen (the screenshot's layout)

- **Left:** the boss's idle pose, his name, his state (UP NOW, DEFEATED! or ESCAPED), the shared
  HP bar with its numbers, ESCAPES IN h:mm:ss (or NEXT WORLD BOSS IN), YOUR DAMAGE, the rules line,
  and FIGHT (DEFEATED or ESCAPED when he's gone).
- **Right:** TOP DAMAGE (ALL SERVERS) as a scrolling list, then LOOT BAGS WHEN HE FALLS (HALF IF
  HE ESCAPES) with the four boxes as in the screenshot.
- **Added to the screenshot** (proposals):
  - YOUR BAGS: how many bags your damage and rank give right now, and the next step (NEXT BAG AT
    75M);
  - tapping A BAG'S PIECE shows the boss's six pieces with their odds, passives and abilities;
  - NEXT UP: the next two bosses' portraits and the time each comes.
- **The battle's result:** THIS FIGHT's damage, YOUR TOTAL, YOUR RANK and YOUR BAGS, then FIGHT
  AGAIN or LEAVE. With AUTO on and a menu open it waits (2026-12-28, "Results behind menus" in
  `docs/RESULTS_AUDIT.md`).
- **The PLAY card** takes the RAIDS preview slot (W7).

### Music

- `bgm_overdrive` (Omega Overdrive): its manifest already names the World Boss ("World Boss
  Climax"). Proposal: it plays in his fights.

## The gear: how it's designed (W2)

Designed in W2 by the same rules as every other piece (`GEAR_PLAN.md`), in `tools/gear/gear_plan.py`
(proposals until the owner approves):

- `G(0, ..., boss="Galaxus")`: act 0, so no story chapter drops or crafts them. POWER UP and REFORGE
  work as for any piece.
- **Anyone can wear them,** with no origin bonus (proposal): the bosses have no origin in the
  fight.
- **Budgets:** Legendary passive 11; Mythic passive 15 and an ability worth 4.5 BP a round; Secret
  passive 19 and an ability worth 5.5 BP a round. So 18 passives and 12 abilities.
- **Each set plays like its boss:** the rarer pieces carry the boss's moves, so their scenes can
  borrow his sheet's effects (the optional G5).
- **Variety:** new kinds of trigger where they fit, not more of the 30 Origin pieces' shapes.

**Designed (W2, 2026-12-14), approved by the owner (2026-12-14: "Approve the pieces").** Every piece's numbers, text and
look are in `GEAR_PLAN.md` ("World Boss", "Every piece" and "The Mythic abilities"). In short:

| Boss | Legendary weapons | Mythic armor (ability) | Secret accessories (ability) |
|---|---|---|---|
| Galaxus | **World Devourer's Scepter:** every 4th attack bites for 0.5x more and gives 3 energy. **Planetbreaker Gauntlet:** +15% damage to enemies with more max HP (W11; was 25%). | **Devourer's Helmet:** 1.5 energy per hit taken, every 6th Weakens the attacker (World Feast: 1.4x to the line, 6 energy to every hero). **Cosmic Titan Chestplate:** below 50% HP, 15% less damage taken and attacks splash 0.3x (Titan's Stand: titan size for 5 s, Taunt, Guard 25%, attacks splash 0.4x). | **World-Heart Pendant:** every ultimate heals every hero 2% (Living World: team regen, Shields, 15 energy to the weakest hero). **Power Cosmic Ring:** its ultimate gives the others 6 energy and empowers its next 3 attacks (Power Cosmic: 2x to the screen, 20 energy and Might back). |
| Infinity | **Infinity Edge:** a star on its target each attack; at 4 they burst for 1x. **Celestial Scepter:** for 6 s after its ultimate, every attack also throws a 0.55x comet. | **Eternal Galaxy Armor:** +1.5% dodge; a dodge drops a 0.8x star and gives every hero 3 energy (Black Hole: 1x to the line, 2.4x more on the biggest, Armor break). **Crown of the Cosmos:** every hero's ultimate deals 4% more (Starfall: 1.2x to the screen, Blind). | **Orb of Eternity:** every 10 s, +3% damage and +3% energy for the battle, up to 6 times (Eternity: 15 energy and Haste to every hero). **Pendant of the Infinite:** +5% crit; each crit drops a 1.4x star (Supernova: 2.8x to the screen, Armor break). |
| The Above All | **Genesis Blade:** +4% damage per attack on the same enemy, up to 20%. **Staff of Creation:** 25% of attacks split, 0.5x to the two enemies beside the target. | **Armor of Omnipotence:** +6% max HP; once a battle it rises 3 s after falling with 30% HP (Pillars of Light: 1.3x to the line, Armor break, Taunt). **Crown of Eternity:** each wave's start gives every hero Might 10% for 5 s (Judgement: 3x to the biggest enemy, Weaken, 4 energy to every hero). | **Heart of Creation:** +5% max HP; every hero regenerates 0.5% a second (Let There Be Light: heals 10%, Might, Blinds the screen). **Ring of Absolute Infinity:** +8% crit damage; +3.5% damage for each second unhit, up to 35% (W11; was 2.5% up to 25%) (Absolute Infinity: 3.5x to the screen, 6 energy to every hero). |

All 18 are within their budgets: passives 0.95 to 1.07 of budget, abilities 0.95 to 1.13. W11
measured two of the guesses in `gear_plan.py`: `BIGGER` is 0.75 (was 0.45) and `UNHIT` 0.45 (was
0.6). `REVIVE` is still a guess (`WORLD_BOSS_BALANCE.md`).

## The art

- **The three boss sheets** (1229x819) are the usual layout: idle 1 and 2, attack, ultimate, hit
  and death on the top row, then five rows of effect pieces. They go through the sprite pipeline as
  the Origin Bosses did (`tools/sprites/heroes.json`, `flip: true` so they face left, the head rule
  for their size), with an attack effect, a hit effect and the pieces each scene uses.
- **The haze:** each sheet is painted over a coloured haze. 59 to 63% of its visible pixels are
  under alpha 128, like Elevated Evolusionary's (67%), and his cut clean at 128. W3 checks the cut.
  Infinity's and The Above All's sheets also have a dark smudge above the death pose; W3 checks it
  falls under the cut.
- **What each sheet offers the scenes** (for W1's kits):
  - **Galaxus:** a planet whole, cracked and shrinking (eaten); energy orbs and bolts; a dome; a
    vortex and a swirl; three light pillars, small to large; asteroids; rings and chain links.
  - **Infinity:** black holes in three sizes; galaxies; stars and star bursts; ringed planets;
    oval rifts; a constellation drawn dot to dot; blue light pillars; cyan and red rings.
  - **The Above All:** golden light: orbs, arrow beams, a coiled column, three light pillars, a
    sun burst, rune circles and targets, a cracked sphere, a small figure's outline, crystals,
    lightning and a row of halos.
- **The gear sheets** cut as two rows (the `sheets` block in `heroes.json`): the bag and six pieces.
  Galaxus's and Infinity's are 1586x634 (about 300 px a piece). The Above All's is 440x176 (about
  85 px a piece), small like Odin's: it will come out blockier, and a bigger copy would be sharper.
- **The bags** get a BAG icon each (`UiIcons`) and their full art for the reveal.
- **Not supplied, proposals:**
  - a background: until the owner draws one, all three fight in Boss Rush's Celestial arena;
  - the PLAY card's banner, drawn by Claude from the three bosses' idle poses (`tools/ui`), unless
    the owner sends one.

### Done in W3 (2026-12-14)

Everything below is cut, uploaded and on `SpriteSheets` (or `UiIcons`), and was seen in a Studio
playtest: all 72 images load and show (the screenshot is `build/w3/studio_check.jpg`).

- **The three bosses** are under `enemies` in `tools/sprites/heroes.json`, by the ids W4 gives them in
  `EnemyDefinitions`: `Galaxus`, `Infinity`, `TheAboveAll`. Each has its six poses (`flip`: they're
  drawn facing right), an attack effect (Galaxus's bolt, Infinity's comet, The Above All's arrow), a
  hit effect (a star burst each), its icon and card, and the pieces W1's "Look" names. `slam` and
  `fan` are there too, so the shared boss blast can stand in until W8 to W10.
- **Sizes:** The Above All and Infinity at the Celestials' 1.55. Galaxus is at 1.66 by the head rule,
  because his helmet's prongs reach 17 px above its dome. Titan Form's 1.3x comes on top of that in W5.
- **The haze** cuts clean at alpha 128 on all three, with no haze round the poses or pieces.
  Infinity's dark smudge over his death pose and the faint lines on his gear sheet fall under the cut.
  On The Above All's sheet the haze joins some neighbours even at dilate 0: the three pillars, the two
  big rings and the pairs of targets. Those pieces are cut by a box on the sheet: an ultimate piece can
  now be `{"parts": [...], "box": [x0, y0, x1, y1]}` (`tools/sprites/README.md`).
- **The pieces for the scenes** (`SpriteSheets.enemies.<id>.ultimateEffects`):

  | Boss | Pieces |
  |---|---|
  | Galaxus | `earth`, `earthCracked`, `earthSmall`, `earthBurst` (the world eaten), `beam` (the lance), `rings` and `ringsSmall` (the ellipses), `crescent` and `crescentSmall` (Hunger's bite), `pillarSmall`, `pillarMid`, `pillarLarge` (Titan Form), `groundRing` (the splash), `dome`, `swirl`; `slam` is the burst, `fan` the swirl |
  | Infinity | `galaxy`, `galaxySmall`, `galaxyFlat`, `blackHole`, `blackHoleMid`, `blackHoleSmall`, `starBurst`, `ripples`, `ripplesSmall` (Galaxy Collapse), `star`, `starLine`, `starTriangle`, `starDiamond`, `starCircle` (Constellation, 1 to 4 stars and the closed circle), `swirl`, `swirlDark`, `portal` (the Star Twin), `supernova`; `slam` is the star burst, `fan` the galaxy |
  | The Above All | `target`, `targetRed`, `runeTarget` (the reticles), `pillarSmall`, `pillarMid`, `pillarLarge` (Pillars of Creation), `split` (Prism Light's three bolts), `sunBurst`, `crackedSphere`, `figure` (Final Judgement), `halo`; `slam` is the middle pillar, `fan` the sun burst |

  More pieces from the sheets can be added for the scenes: add them in `heroes.json`, cut, and upload
  only the new ones.
- **The gear:** three atlases, `Gear_WorldGalaxus.png`, `Gear_WorldInfinity.png` and
  `Gear_WorldTheAboveAll.png`, six pieces each in the lists' order, on `SpriteSheets.gear` by the
  ids above (ready for W6's `GearDefinitions`). Each sheet's first cell is the bag: a `null` item, so
  the gear cut skips it. The Above All's small sheet comes out whole but blockier (its pieces are grown
  3x by whole pixels). A bigger copy would still be sharper.
- **The bags:** `UiIcons.WorldBossBags.<BagId>`, cut by `tools/ui/make_world_boss_art.py` from each gear
  sheet's first cell into a 320 px square (`src/assets/UI/bag_<BagId>.png`). One image is both the BAG
  icon and the OPEN reveal's picture.
- **The PLAY banner:** `UiIcons.Banners.WorldBoss`, drawn by the same script from the three bosses' idle
  poses before a ring in their colors (`banner_world_boss.png`, 512x384). It's Claude's until the owner
  sends one.

### Done in W4 (2026-12-14)

A boss's window runs, takes damage and pays, with no fight yet. Tested headless on two stand-in
servers (`tools/world_boss/verify_w4.luau`, all checks pass), end to end through the remotes in a
Studio playtest, and once on Roblox's real MemoryStore and DataStore under test-only names.

- **Files:** as "Files (planned)" says, with three changes:
  - `Features/WorldBoss/WorldGear.luau`: stand-in entries for the 18 pieces in `GearDefinitions`
    (name, slot, rarity and stats from `gear_plan.py`, no passives or abilities), so bags give them
    now. W6 puts the real pieces in `GearDefinitions` and removes it, as O5 did with `OriginGear`.
  - `Server/WorldBoss/WorldBossService.luau` holds the clock, the paying and the remote. The state
    and OPEN go on a new `WorldBoss` remote, not on `BattleService`'s (Claude's change: they don't
    need a battle). "StartWorldBoss" and "WorldBossResult" stay on `BattleService` for W5.
  - The fight's numbers (the ramp, the cap) go in `WorldBossConfig` with W5.
- **The clock:** windows are numbered from the Unix epoch (`WorldBossRules.windowOf`), and the boss
  of window `w` is `(w mod 6 + w div 6) mod 3` in Galaxus, Infinity, The Above All order. Checked: day
  0 runs 1,2,3,1,2,3, day 1 runs 2,3,1,2,3,1, no boss twice in a row over 400 days (midnights too),
  and each boss at every hour over 3 days.
- **The shared state** (`WorldBossStore`), as "What the engine needs" says, with these details:
  - his HP is written with the first hit of the window, from the config at that moment;
  - the hit that fells him is cut to the HP left, and nothing counts after it;
  - damage sent up to 10 s after the window ends still counts (`LATE_SECONDS`: a fight's last
    batch); after that it's refused;
  - a window is closed (result written) 10 s after damage stops counting (`CLOSE_AFTER`), so a
    leaderboard update on its way lands first. Two servers closing at once get the one record;
  - a store error is caught and warned: that damage doesn't count and isn't saved, and the state
    or result is tried again on the next read;
  - each server closes the last window every 10 s, and any window its players are owed for.
- **Studio uses the stand-in store** (in the server's memory, gone when the playtest stops), never
  the real ones. Studio's MemoryStore is kept apart from the live game's, but its DataStore isn't:
  a playtest closing a window would write the live game's result. Damage on the stand-in is marked
  `studio` in the save: the live game drops it unpaid, and Studio leaves live damage alone.
- **The save's `worldBoss` block:** `owed` (window, boss, damage, `studio`), `bags` by bag id, and
  `best` by boss (empty until W5). Old saves get it empty. At most 60 unpaid windows are kept.
- **Paying:** on join, and every 30 s, each owed window with a result is paid. The entry leaves the
  save in the same step that adds the bags, so it's paid once (checked: a second pay gives nothing).
  While admin mode is on, both saves are paid. The player gets "Paid" (boss, bag, fell, damage,
  rank, bags) for W7's banner. If no server read a window within the 7 days MemoryStore keeps it,
  its result is written as escaped with no top 10, so the player still gets half their damage's bags.
- **Bags:** the three are in the BAG under MISC (Legendary, a proposal), with W3's art. OPEN opens
  one; for now the answer shows as a pop-up line in the BAG. W7 adds OPEN ALL's button and the
  reveal. The server already takes "Open" with `all`: up to 100, stopping at a full gear bag.
  - A bag gives 5,000 gems, 500 ore, 20 emblem tokens and a piece of its boss's gear.
  - The piece roll was checked over 400,000 rolls: Legendary 99.78%, Mythic 0.21%, Secret 0.01%,
    the two pieces of a rarity half and half.
  - A full gear bag refuses OPEN, and the bag stays. AUTO SELL's ticks sell only Legendaries.
- **Admin commands** (the Admin remote, admin mode on). The panel's buttons come with W7, as the
  Origin Boss's commands have none yet:
  - `WorldBossEnd` "Fell" or "Escaped";
  - `WorldBossNext`, Studio only: ends the window and moves the World Boss clock to the next one. The
    live game's clock is never moved, so every server agrees on it;
  - `WorldBossDamage` (amount, default 1 billion);
  - `WorldBossBags` (count of each, default 10).
  - In the live game `WorldBossEnd` and `WorldBossDamage` change the real, shared boss.
- **The playtest, end to end:**
  1. Admin mode on, +3 of each bag, +2 billion damage: the state showed Infinity at 2,000,000,000 /
     25,000,000,000, with the player #1.
  2. OPEN was refused on the maxed save's full gear bag. With five pieces sold, OPEN and OPEN ALL gave
     Galaxus pieces, gems, ore and tokens.
  3. `WorldBossEnd` "Fell": 10 Eternity's bags were paid 30 s later (5 for 2 billion damage, 5 for
     #1), once, and nothing was left owed.
  4. `WorldBossNext` brought The Above All.
  5. No script errors.
- **On the real stores** (test-only names, Studio): two hits and the felling hit (cut to the HP
  left), the leaderboard's order, one result for both servers, and the result read back from the
  DataStore all worked. A hit takes about 0.65 s there (two updates), fine every 5 s.

### Done in W5 (2026-12-14)

- `StartWorldBoss` uses the main team and equipped pet. A fight sends damage every five seconds
  and at the end. On disconnect the server waits for pending writes before releasing the profile,
  including a previous fight that is still settling.
- At 180 fight seconds combat stops before any more hits can land. A shared kill ends the fight
  immediately on receipt. The result shows the damage accepted by the shared pool.
- The HUD shows shared HP, damage this fight, one pip per 5-second damage increase, and a gold
  Judgement meter with a countdown. The pause banner leaves the meter visible.
- `tools/world_boss/verify_w5.luau` measures damage before the first twist for four team profiles
  against all three bosses with three seeds each. The 36 trials averaged 20,954 DPS at 30,000 power
  (22,123 on 2026-12-22, after the later kit changes and the gear stats by rarity; 10,993 later that
  day, when power began to count abilities: `CONTENT_REBALANCE.md`, "The new power"; 10,684 with his
  faster growth, CB7).
  Run this again after kit changes and review the calibration before changing it.
- Studio on port 34784 passed all 31 W5 checks, including delayed saves, both Judgement outcomes,
  the fight cap and a shared kill. W4's two-server stand-in tests and the Origin Boss and Celestial
  Rush regression suite passed. W5 uses in-memory stores for these checks.
- The temporary result banner returns to Infinite. The PLAY menu and full result screen are W7,
  the three ultimate scenes are W8 through W10, and the broader balance review is W11.

### Done in W6 (2026-12-14)

- All 18 drops now live in `GearDefinitions`. The W4 stand-ins are gone. The IDs stayed the
  same, so pieces already in a bag or equipped gain their effects without a save migration.
- Infinity Edge wearers share a star count on each enemy. The fourth hit bursts at the triggering
  wearer's power. Staff of Creation splits to the two closest other enemies in place.
- Titan's Stand enlarges the wearer for five seconds and adds splash on landed normal attacks.
  Below half HP, Titan's Growth and Titan's Stand can both hit. At best S, each secondary target
  takes 0.3× and 0.4× attack respectively. Snapshots restore stars and growth.
- `tools/world_boss/verify_w6.luau` passed in Studio with all 18 pieces, 18 passive checks and 24
  casts (manual at S and automatic at D). A Studio test save also equipped Infinity Edge, Cosmic
  Titan Chestplate and Heart of Creation together against Infinity. The gear checker passed all
  170 pieces. Custom ability scenes are a separate G5 task.

### Done in W7 (2026-12-14)

- PLAY uses the old RAIDS preview slot for WORLD BOSS. The lobby shows the shared HP, countdown,
  top 50, personal damage, rank and projected bags. BOSS INTEL shows the tip and next two bosses.
  VIEW GEAR & ODDS shows all six possible pieces, individual odds and effects at best S.
- FIGHT and FIGHT AGAIN send the displayed window. The server rejects a stale window and a
  result keeps watching its own leaderboard during rollover. LEAVE returns to Infinite.
  The final payout replaces the estimate and each paid window queues a banner.
- BAG → MISC has OPEN and OPEN ALL. A reveal lists currencies and each piece with its grade,
  whether it was kept or auto-sold, and any bags left. OPEN ALL stops at capacity or 100 bags.
- ADMIN → WORLD BOSS exposes the W4 tools. NEXT BOSS only appears in Studio. In a live game,
  changing the shared boss takes a second press to confirm.
- The Studio playtest used a throwaway save and the in-memory store. Checked desktop and iPhone
  17 Pro in landscape, a 50-row board, fights and retries, a defeat, an escape, a real clock
  rollover, and opening bags with full and partial capacity. Run `tools/world_boss/verify_w7.luau`
  on a Studio client for the leaderboard, result, payout and 1-, 5- and 100-piece reveals.
  W4, W5, W6 and the Origin Boss and Celestial Rush checks also passed.
- The three fights keep the shared blast until W8 through W10.

### Done in W8 (2026-12-14)

- Galaxus uses `Client/Battle/Bosses/PlanetEater.luau` through the same scene registry as the
  Origin Bosses. His cut-in names Planet Eater. Earth rises, breaks into smaller pieces and
  feeds his hands. He sends the power back across the team. Each hit lands as the wave reaches
  its target, with two rings at their feet. The arena keeps his effects loaded for the first cast.
- The server sends a Hunger cue with each successful third bolt. Titan Form raises three pillars
  and adds a ground ring to each splash. If Galaxus transforms during Planet Eater, the growth
  animation waits until the beam clears his hands. The combat bonuses still start on time.
- `tools/world_boss/verify_w8.luau` runs on a Studio client. It checks four targets, one surviving
  hero in Titan Form, hit order and timing, an interrupted cast, and cleanup. W4 through W7 and
  the Origin Boss and Celestial Rush checks passed. Studio footage at 1× with the test team's
  unkillable setting on is in `build/w8/galaxus-planet-eater.mp4`. Infinity and The Above All
  retain the shared blast until W9 and W10.

### Done in W9 (2026-12-14)

- Infinity casts Galaxy Collapse through `Client/Battle/Bosses/GalaxyCollapse.luau`. Two comets
  fly from his palms into a spinning galaxy. The spiral and its satellites fall into a shrinking
  black hole. A white star bursts over the team and sends ripples under each target.
- Each hero’s status row shows the painted Constellation and its count. The fourth mark forms a
  diamond, closes into a circle and bursts. A Twin bolt arriving during the cast preserves mark order.
  Battle snapshots now restore hero marks independently of Infinity Edge marks on enemies.
- The Star Twin steps through a swirling portal, keeps its pale tint after hit flashes and scatters
  starlight to living heroes when it falls. The server still sets damage, Might and timing.
- The Studio client checks in `tools/world_boss/verify_w9.luau` cover four heroes, a lone survivor,
  an interrupted cast, contact timing, a fourth star followed immediately by another bolt, the
  Twin’s tint and cleanup. W4 through W8, Origin Boss and Celestial Rush checks passed. W5 also
  checks the count in a snapshot.
- `build/w9/infinity-galaxy-collapse.mp4` shows Studio gameplay at 1× with the test team set to
  unkillable and music off. The clip skips between casts and the Twin’s defeat.

### Done in W10 (2026-12-14)

- The Above All casts Pillars of Creation through `Client/Battle/Bosses/PillarsOfCreation.luau`.
  Gold reticles follow heroes through dashes, turn red and give way to columns rising from the
  floor. Damage and Armor Break appear on contact.
- Prism Light splits when the first arrow lands. The server names the same rear targets it uses
  for damage, so the two rays can follow moving heroes without guessing their slot order.
- Final Judgement raises the boss against a sun as the meter fills. Breaking it shatters the
  cracked sphere and leaves him Humbled. Missing it brings down columns and flashes a gold
  silhouette on each victim. The server still sets the damage, threshold and timers.
- `tools/world_boss/verify_w10.luau` checks moving targets, a lone survivor, a full team, interrupted
  scenes, contact timing, split rays, the charge, both outcomes and cleanup. W5 also checks the
  split targets against the damage events. W4 through W9, Origin Boss and Celestial Rush passed.
- `build/w10/the-above-all-pillars-of-creation.mp4` cuts between moments in one Studio fight
  at 1× with the test team set to unkillable and music off. The team misses one Judgement
  and breaks a later one with hero ultimates enabled.

### Done in W11 (2026-12-14)

- `tools/world_boss/balance.luau` fights each boss against six teams, from a new player's free
  Rares to a maxed team, 8 fights each. It reports fight length, real seconds at 1x and 3x,
  damage per fight and per hour, the bags, the twists' outcomes and what 25 billion HP means.
  Its "gear" group measures W2's guesses in five modes. The report is `WORLD_BOSS_BALANCE.md`.
- **Fight length (kept, owner 2026-12-14):**
  - Teams without gear last 66 to 79 fight seconds, within W1's 60 to 90.
  - New players' Rares last 92 to 117 s.
  - Teams with level-10 Mythics last 86 to 97 s, and maxed teams with a pet 133 to 153 s.
  - No fight reaches the cap. `ATTACK_AT_30K` and `ATTACK_BY_BOSS` are unchanged.
    (`ATTACK_AT_30K` is 15 since 2026-12-22, was 20: the new power number shows built-up teams higher,
    and his attack follows it.)
  - Damage per hour is within 1 to 6% across the bosses, and 11% for maxed teams (Galaxus
    behind).
- **The twists use the team's own damage (owner 2026-12-14):** the Star Twin's HP and the
  JUDGEMENT bar come from the team's damage per second over its first 40 s, not the average for
  its power. New teams now break 15 of 20 JUDGEMENTs (before: 0 of 16).
  `TEAM_DPS_AT_30K` is only the fallback. This replaces W1's model guesses with real fights.
- **The gear (owner 2026-12-14):** the Planetbreaker Gauntlet is now +15% (was 25%) and the Ring
  of Absolute Infinity 3.5% a second up to 35% (was 2.5% up to 25%). Both are back on their
  budgets after `BIGGER` and `UNHIT` were measured.
- **25 billion HP (reported, not changed):**
  - A maxed player at 3x needs about 43 hours of fighting alone, and the window is 4.
  - When one player fights alone, he always escapes: 3 to 5 bags a window.
  - The report has the hours for other HP and the options.
- `verify_w5.luau` (32 checks) and the W6 checks for the two pieces pass. The playtest had no
  script errors.

## What the engine needs

- **Shared state across servers** (new to the game; only ProfileStore saves today). Roblox's
  MemoryStoreService (checked against its docs, 2026-12-14):
  - **The HP:** one key per window holding the damage dealt so far, added to with `UpdateAsync`
    (it retries on a clash, so two servers can't lose each other's hits). The update that reaches
    the HP records the fall and its time.
  - **The leaderboard:** a sorted map per window, the user id as key, the damage as sort key and
    the name in the value. `GetRangeAsync`, highest first, gives the top 50. It doesn't give a rank,
    so YOUR RANK is shown when the player is in the list, and "50+" otherwise.
  - **Limits:** items live up to 45 days (a window's are set to 7). The memory quota is 64 KB plus
    1.2 KB a player, far more than a window needs. Requests are 1,000 plus 120 a player each minute,
    and reading 50 names costs 50. So each server reads the shared state once every 10 s and sends
    it to its own players, and a fight sends its damage every 5 s, not every hit.
  - **Studio:** memory stores in Studio are kept apart from the live game's, so tests never touch
    the real boss.
- **The window's result:** a DataStore (`WorldBossResults`), one record per window: the boss, his
  HP, fell or escaped, when, and the top 10 user ids. The first server to see the window close
  writes it (`UpdateAsync`, so only once).
- **A stand-in store:** `WorldBossStore` hides MemoryStore and DataStore behind one module, with a
  local stand-in so headless tests can run two "servers" against one boss (a fall mid-fight, both
  closing the window at once, paying once).
- **The run:** `BattleService.startWorldBoss(player)`: the main team against this window's boss, a
  `StagePlan` for one boss as Boss Rush's, his HP from the shared pool, origins off, the 10-second
  ramp, his attack from the team's power, the fight-clock twist, the cap, and his kit's parts
  (below). The damage tally goes to the store every 5 s and at the end.
- **The kits' new parts** (W1). The ultimates keep `EnemyDefinitions`' `special` shape (a hit on
  every hero, then statuses):

  | Part | Who | What it is |
  |---|---|---|
  | Energy devoured | Galaxus | An `attackStatus` kind (every Nth hit) and a special field that take energy from a hero (never below 0). |
  | Titan Form | Galaxus | The twist: for the rest of the fight his attacks also hit every other hero for a share (the heroes' `giant` form, on an enemy), and he grows 1.3x on the screen. |
  | Constellation | Infinity | A count of stars on each hero, added by his hits (and his special's field), bursting at 4 for a hit on that hero; shown over the hero as the constellation's piece for the count. |
  | Star Twin | Infinity | The twist: Clone Vats' `addFighter` for one twin, with HP from the team's power, his trait, no special; the damage it takes counts as his (and comes off the shared pool); its fall gives the team Might for 8 s and starts a 15 s timer to form again. |
  | Split | The Above All | Odin's `attackPierce` with a count: every Nth attack also hits the next two heroes behind. |
  | Final Judgement | The Above All | The twist: every 30 s from 40 s, an 8 s bar over him that fills with the team's damage; full, he takes 50% more damage for 8 s; not full, a hit on every hero. Sent to the screen for the bar. Built to be reused by the planned Secret bosses' break bar. |

  Might, Armor break and the fight clock are there already. Bosses still can't be held.
- **The gear's new parts** (W2, built in W6, each the same code as a boss part above):
  - **Stars on an enemy:** Infinity Edge's passive. A star a hit on its target, bursting at 4
    (Constellation's count, kept on enemies too).
  - **A timed splash:** Titan's Stand. For 5 s the wearer's attacks also hit every other enemy in
    place for a share (Titan Form's splash, on a hero, with the giant form's growth).
- **The save:** a new `worldBoss` block (old saves get it on load):
  - the windows fought and not yet paid: window id, boss, damage;
  - the bags held, by bag id;
  - the best single fight on each boss (proposal, for the screen).
- **Paying:** on join, and every 30 s for players online, the server pays each closed window the
  player is owed, once (the window is marked paid in the same save update).
- **Admin mode:** end this window now (fell or escaped) and start the next; add damage to the
  shared pool; give bags. For testing.

## Files (planned)

- `src/ReplicatedStorage/Features/WorldBoss/`:
  - `WorldBossConfig.luau`: the HP of each boss, the window length, the ramp, the cap, the bag
    steps, the top 10's extras, what a bag gives, the piece odds;
  - `WorldBossDefinitions.luau`: the three bosses: id, name, title, bag, pieces, background, the
    screen's texts;
  - `WorldBossRules.luau`: the window and boss for a time, the bags for a damage and a rank,
    halving, the piece roll.
- `src/ServerScriptService/Server/WorldBoss/`:
  - `WorldBossStore.luau`: the shared HP, the leaderboard and the results, with the stand-in;
  - `WorldBossProgress.luau`: damage in the save, paying the bags, opening them.
- `BattleService`: "StartWorldBoss", "WorldBossResult" (W5). The state (HP, leaderboard, clock,
  sent every 10 s to players watching) and OPEN are on the `WorldBoss` remote (`WorldBossService`, W4).
- `BattleSim`: the run, the ramp, the twists and the kits' new parts.
- `EnemyDefinitions`: the three bosses. `GearDefinitions`: the 18 pieces. `BagItems`: the 3 bags.
- `tools/sprites/heroes.json` and `SpriteSheets`: three boss sheets, three gear sheets.
- `tools/gear/gear_plan.py`: the 18 pieces; `doc` adds "World Boss" tables to `GEAR_PLAN.md`.
- `tools/world_boss/boss_plan.py` (W1): the kits' numbers, priced on the Origin Boss model.
- Client: `Client/WorldBoss/WorldBossMenu.luau` (the screen, the leaderboard, the result), the PLAY
  card, the BAG's OPEN and its reveal, the banners, and `Client/Battle/Bosses/` for the three scenes.

## The batches

One batch per session, as in `BUILD_PLAN.md`: each built, tested and reported before the next. The
owner approves W1 and W2 before W4 starts (both approved 2026-12-14). W3 can go at any time.

| # | What | Ends with |
|---|---|---|
| W1 | **The bosses' kits:** traits, ultimates, fight-clock twists, the 10-second ramp, how his attack follows the team's power, the fight's length; priced; the engine parts each needs. | The three kits in this file, for the owner to approve. |
| W2 | **The gear:** the 18 pieces in `gear_plan.py` (stats, passives, 12 abilities), checked against their budgets; `doc` writes their tables into `GEAR_PLAN.md`. | The pieces, for the owner to approve (approved 2026-12-14). |
| W3 | **The art:** three boss sheets and three gear sheets cut, checked and uploaded; the haze checked; the bag icons and reveal art; the PLAY banner. | Everything on `SpriteSheets`, seen in Studio. |
| W4 | **Shared state and save:** `WorldBoss` config, definitions and rules; the clock and rotation; `WorldBossStore` (shared HP, leaderboard, results, stand-in); the `worldBoss` save; paying the bags (online and offline); the three bags in the BAG with OPEN (rewards and the piece roll); admin commands. Tested headless, two stand-in servers. | A boss's window runs, takes damage and pays, with no fight yet. |
| W5 | **The fight:** the run with the main team, the ramp, the cap, his attack from the team's power, the twists and the kits' new parts in `BattleSim`; damage sent to the store; a fall mid-fight; the shared bar and damage on the battle screen. | A fight started from the server works end to end. |
| W6 | **The gear in the game:** the 18 pieces in `GearDefinitions`, their passives and the 12 abilities' rules (no scenes yet). | The pieces come out of bags and work in battle. |
| W7 | **The menus:** the PLAY card, the World Boss screen, the leaderboard, the result, the BAG's OPEN and its reveal, the banners. Phone-sized check. | **Playable from PLAY,** with the shared boss blast standing in for the scenes. |
| W8 | **Ultimate scene:** Galaxus. | One scene, one video. |
| W9 | **Ultimate scene:** Infinity. | One scene, one video. |
| W10 | **Ultimate scene:** The Above All. | One scene, one video. |
| W11 | **The balance check:** each boss against teams from new to maxed, headless: fight length, damage per fight and per hour, the bags that gives, what 25 billion HP means in fights. The owner's numbers (HP, steps, bags) are reported, not changed. | Numbers for the kits in `WorldBossConfig`, a report for scaling the HP. |
| G5 | **Optional:** the 12 gear ability scenes, on the boss sheets' effects. | Twelve scenes. |
| W12 | **MemoryStore clean-up** (added 2026-12-17, see "W12: MemoryStore clean-up" below): once a window's result is written, its leaderboard and shared HP are deleted from MemoryStore. The 7-day expiry stays as the backstop. | MemoryStore holds only the windows not yet settled. Checked with two stand-in servers and the live Memory Usage chart. |

About 11 sessions, 12 with G5. A proposal for where it goes: right after the Origin Boss and
before the balance pass, so its gear and bosses are balanced with everything else.

### W12: MemoryStore clean-up (implemented 2026-12-17)

The Auction House shares the MemoryStore allowance with World Boss. A leaderboard per four-hour
window kept for seven days can use that allowance long after rewards have been paid.

Only the server that first saves a result removes the settled leaderboard, in batches of 25.
The result holds the top ten for the final board and late payouts. The shared HP record retains
the closed state until rollover so a defeated boss cannot respawn early on another server.
The seven-day expiry still protects an unsettled window when the game is empty and bounds the
lifetime of leftover rows if cleanup is interrupted.

The two-server stand-in check in `tools/world_boss/verify_w4.luau` passed, including the final board,
the closed window and reward checks. The live memory chart still needs verification before AH7.

### Testing (each batch)

As the other batches (`BUILD_PLAN.md`):

- Selene and StyLua clean.
- Headless fights in a playtest's server on the main place (Rojo on 34872).
- The shared state tried directly, with the stand-in store: two servers hitting one boss, a fall
  mid-fight, the window ending mid-fight, both servers closing it at once, a player paid once
  (online and on the next join), the halving, the top 10's extras.
- The clock tried at a window's edge and at a day's edge (the rotation's step).
- One video for each new scene.
- No script errors.
- Nothing committed: the owner handles git.

## Open for the owner

- **A background** for his fights (until then, Boss Rush's Celestial arena), and a bigger copy of The
  Above All's gear sheet (W3 cut it, blockier).
- **The PLAY banner** is Claude's (W3), until the owner sends one.
- **Scaling the HP:** the HP is a number in `WorldBossConfig` (a change needs a publish).
  `WORLD_BOSS_BALANCE.md` (W11) gives the hours to fell him at each HP and stage of a player's
  growth. If the owner wants to change it without publishing, an admin command could set the
  next boss's HP (proposal).
- **The names:** from the files (Galaxus, Infinity, The Above All). W1 gave them titles for the
  screen and the cut-in: THE DEVOURER OF WORLDS, THE LIVING COSMOS and THE SOURCE OF ALL CREATION.
- **W1's kits and W2's pieces:** both approved 2026-12-14, so W4 can start.
