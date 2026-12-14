# Origin Boss: the plan

The owner's new mode (2026-12-14): six bosses, one for each origin, and each can only be fought by a
squad of its own origin. This file is the plan: what's decided, Claude's proposals (marked), the art,
the engine and the batches. The batches are also listed in `docs/BUILD_PLAN.md` ("Phase 5: Origin
Boss"), which holds their status.

Numbers marked as proposals are starting values. The design batches (O1 and O2 below) price them
properly, and the owner approves them before anything is built.

## Decided (owner, 2026-12-14)

1. **Six bosses, one per origin.** Only heroes of that origin can enter:

   | Origin | Boss | Sheet | Gear sheet |
   |---|---|---|---|
   | Mystic | Dormama | `dormama.png` | `dormamas_gear.png` |
   | Skill | Xu Wenxu | `xu_wenxu.png` | `xu_wenxus_gear.png` |
   | Tech | The Creator | `the_creator.png` | `the_creators_gear.png` |
   | Cosmic | Odin | `odin.png` | `odins_gear.png` |
   | Mutant | Mister Wicked | `mister_wicked.png` | `mister_wickeds_gear.png` |
   | Science | Elevated Evolusionary | `elevated_evolusionary.png` | `elevated_evolusionarys_gear.png` |

   All in `src/assets/Origin_Mode/`. The names follow the sheet files (`PLAN.md` rule 1); see "Open
   for the owner" for the names in the owner's message.
2. **Always open, 3 wins a day for each boss.** Every boss can be fought at any time. Each boss can
   be beaten 3 times a day; after its third win it waits for the daily reset.
3. **A squad of 1 to 4 heroes.** Up to four heroes of the boss's origin. Fewer is allowed, and just
   harder. The squad is picked on a screen before the fight, filled in with the player's strongest
   heroes of that origin. The main team isn't touched. The pet comes along (pets have no origin).
4. **Anyone can wear the gear, with an origin bonus.** On a hero of the boss's origin, a piece's
   passive is stronger. Claude proposed +25%, and the owner picked the option with that number.
5. **Each boss gets its own ultimate scene,** built from its sheet's drawn effects and aimed right
   to left at the heroes. They don't use the shared boss blast that story and Boss Rush bosses use.

### The gear (the owner's lists)

Five pieces for each boss: three Legendary, one Mythic and one Secret, 30 in all. The rarities are
the tiers in the owner's lists (headed "Visual rarity", "Design tier" or "Rarity"). The ids are
Claude's, made from the names.

| Boss | Piece | Slot | Rarity | Id |
|---|---|---|---|---|
| Dormama | Dark Dimension Scepter | Weapon | Legendary | `DarkDimensionScepter` |
| | Dread Lord's Cuirass | Armor | Legendary | `DreadLordsCuirass` |
| | Ember of the Dark Dimension | Accessory | Legendary | `EmberOfTheDarkDimension` |
| | Infernal Sovereign's Crown | Armor | Mythic | `InfernalSovereignsCrown` |
| | Heart of the Dark Dimension | Accessory | Secret | `HeartOfTheDarkDimension` |
| Xu Wenxu | Ten Rings Warlord Blade | Weapon | Legendary | `TenRingsWarlordBlade` |
| | Immortal Warlord's Battle Armor | Armor | Legendary | `ImmortalWarlordsBattleArmor` |
| | Immortal Dynasty Jade Pendant | Accessory | Legendary | `ImmortalDynastyJadePendant` |
| | Crimson Conqueror's Gauntlet | Armor | Mythic | `CrimsonConquerorsGauntlet` |
| | The Ten Rings of Immortality | Weapon | Secret | `TheTenRingsOfImmortality` |
| The Creator | Elastic Disruptor | Weapon | Legendary | `ElasticDisruptor` |
| | Maker's Black Carapace | Armor | Legendary | `MakersBlackCarapace` |
| | Dimensional Calculator | Accessory | Legendary | `DimensionalCalculator` |
| | Maker's Cerebral Helmet | Armor | Mythic | `MakersCerebralHelmet` |
| | Reality Rewrite Engine | Accessory | Secret | `RealityRewriteEngine` |
| Odin | Gungnir | Weapon | Legendary | `Gungnir` |
| | All-Father's Battleplate | Armor | Legendary | `AllFathersBattleplate` |
| | Odin's Golden Eyepatch | Accessory | Legendary | `OdinsGoldenEyepatch` |
| | Draupnir | Accessory | Mythic | `Draupnir` |
| | Odinforce Heart | Accessory | Secret | `OdinforceHeart` |
| Mister Wicked | Essex Genetic Scepter | Weapon | Legendary | `EssexGeneticScepter` |
| | Sinister's Ceremonial Cuirass | Armor | Legendary | `SinistersCeremonialCuirass` |
| | Essex DNA Signet | Accessory | Legendary | `EssexDnaSignet` |
| | Crimson Genome Gauntlet | Weapon | Mythic | `CrimsonGenomeGauntlet` |
| | The Prime Genome | Accessory | Secret | `ThePrimeGenome` |
| Elevated Evolusionary | Graviton Gauntlet | Weapon | Legendary | `GravitonGauntlet` |
| | Evolutionary Carapace | Armor | Legendary | `EvolutionaryCarapace` |
| | Genetic Reconstructor | Accessory | Legendary | `GeneticReconstructor` |
| | Crimson Graviton Scepter | Weapon | Mythic | `CrimsonGravitonScepter` |
| | Singularity of Perfect Evolution | Accessory | Secret | `SingularityOfPerfectEvolution` |

Every boss can fill all three slots from its own five pieces. Each sheet shows its pieces left to
right in the order of the list, so each sheet cuts as one row of five.

## How it plays (Claude's proposals)

### Getting in

- **PLAY menu:** an ORIGIN BOSS card takes the place of the CRISIS RUSH "coming soon" card. `PLAN.md`
  ("Modes") already planned that slot as "six bosses, one for each origin", from the prototype's
  Elemental rush.
- **The ORIGIN BOSS screen:** the origin ring (the layout of `Client/UI/OriginRing.luau`), with each
  boss's portrait at its origin and its wins left today (3/3) under it. Tapping a boss opens its
  dossier.
- **The dossier:** name, title and origin; NORMAL, HARD and NIGHTMARE tabs (each opened by beating
  the one before), each with its level, its recommended power and your squad's power; TRAIT,
  ULTIMATE, AT HALF HP and MORE INFO; DROPS: its five pieces with each tier's odds and the ORIGIN
  BONUS line; the SIGILS it has paid and CRAFT (see "Rewards"); WINS TODAY n/3 with the time to the
  reset; the SQUAD and FIGHT.
- **The squad** (decided 3): four slots, filled in with the strongest owned heroes of the boss's
  origin. Tapping a slot opens a list of only that origin's heroes. Each origin's squad is saved
  (proposal), so the same pick comes back next time. FIGHT works with 1 to 4 heroes; with none of
  that origin it says what's missing (for example "YOU HAVE NO MYSTIC HEROES").
- **The server checks** every hero is owned and of the boss's origin, 1 to 4 of them, that the tier
  is open, and that the boss has a win left today.

### The fight

- **The boss alone,** like a Boss Rush Celestial: no goons, no waves.
- **Origins count** (`BattleSim`'s `origins` on), as in story and Boss Rush. The squad and the boss
  share an origin, so every matchup is even. The origin icons still show over the HP bars.
- **Each boss has** (O1's kits, below):
  - a **trait** on its attacks;
  - an **ultimate** about every 10 to 12 s, with its cut-in and its own scene (decided 5);
  - a **half-HP twist** of its own, in place of Boss Rush's shared Celestial mode;
  - **Boss Rush's Fury** as it is: after 75 s of fighting, more damage and faster attacks, growing
    every 10 s, so a weak squad can't stall forever.
- **Bosses can't be stunned** (the owner's kit rule, 2026-12-12).
- **Win:** the boss falls. **Lose:** every hero is down. A loss and leaving the fight use no win.

### The six bosses (O1, 2026-12-14)

Claude's kits, approved by the owner (2026-12-14: "Approve"). Each is built from what its sheet draws, and each has a
twist of its own at half HP, where a Celestial turns Celestial. The numbers are in
`tools/origin_boss/boss_plan.py` (`python tools/origin_boss/boss_plan.py doc` rewrites the blocks
below).

<!-- KITS START -->

#### Dormama (Mystic): LORD OF THE DARK DIMENSION

- **Stats:** HP 6,600, attack 58, an attack every 1.5 s, 14% crit, range 30 (level 1; the tiers grow HP and attack). Dark fireballs from the back (ranged).
- **Trait, Dread Flame:** 40% of his fireballs set the hero on fire: Burn for 15% of his attack a second, 5 s.
- **Ultimate, Dark Dimension Gate:** Every 10 s (first at 5 s): a portal tears open and pours dark flame over the squad: 1.8x his attack to every hero, and every hero Burns (15% of his attack a second, 5 s).
- **At half HP, The Realm Spills Over:** The Dark Dimension floods the arena: for the rest of the fight the ground burns under the squad, so every hero Burns all the time, and his flames grow hotter: 25% of his attack a second (renewed every 3 s).
- **Dossier tip:** He wins by attrition, not burst. Bring healers and cleansers, and kill him before the realm burns your squad down.
- **Look (O7 to O9):** The portal grows from the sheet's rift pieces (row 3: the closed rift, the dark oval, the swirl), spews the long dark-flame stream across the squad (row 4), then the crystal flame pillars (row 4 right, row 5 left) burst up under each hero.
- **New engine parts:** none (Burn on a timer, from the twist hook).

#### Xu Wenxu (Skill): THE IMMORTAL WARLORD

- **Stats:** HP 6,000, attack 58, an attack every 1.3 s, 18% crit, range 28 (level 1; the tiers grow HP and attack). Thrown rings, from mid range.
- **Trait, Warlord's Footwork:** He dodges 25% of the heroes' normal attacks (ultimates and passives always land).
- **Ultimate, Ten Rings Barrage:** Every 11 s (first at 5 s): his ten rings fly at random heroes, 0.4x his attack each (4x in all), then a shockwave hits every hero for 0.6x and Slows them 30% for 3 s.
- **At half HP, Ring Guard:** The ten rings circle him, and again every 10 s after. Each hit on him knocks one away and deals half, and the ring flies back at that hero for 0.4x his attack.
- **Dossier tip:** Strip the rings with quick normal attacks, then fire your ultimates into an empty guard.
- **Look (O7 to O9):** The rings rise into a circle over him (row 3: the ring circle, then the glowing circle), flare white (the circle with the burst), fly at the heroes in two rows of five (row 4 left), and the blue shockwave crescents (row 4 right) roll over the squad.
- **New engine parts:** dodge on an enemy, random hits on a boss ultimate, Ring Guard.

#### The Creator (Tech): THE MAKER OF WORLDS

- **Stats:** HP 6,800, attack 60, an attack every 1.5 s, 12% crit, range 30 (level 1; the tiers grow HP and attack). Stretching punches that reach the back line.
- **Trait, Elastic Reach:** His punches stretch past the front line: they hit the hero furthest back. A hero with Taunt still pulls them.
- **Ultimate, Reality Rewrite:** Every 11 s (first at 6 s): drones lock each hero in a grid frame (Sealed for 3 s: no energy), then the frames shatter: 1.7x his attack to every hero.
- **At half HP, Recalculate:** He starts calculating: every 8 s he works out what hurt him more in the last 8 s, ultimates or attacks, and takes 50% less of that kind for the next 8 s. His frame glows blue against ultimates and gold against attacks.
- **Dossier tip:** Protect the back line (a Taunt or shields on your Range heroes), and switch between ultimates and attacks to beat his calculations.
- **Look (O7 to O9):** Drones fly out of the sheet's node pieces (row 3 left), snap into square frames over each hero (row 3: the frame, then the grid frame), the grid fills (row 4 left), and the frames shatter into the cyan shards (row 4 right).
- **New engine parts:** attacks aimed at the back hero, Recalculate.

#### Odin (Cosmic): THE ALL-FATHER

- **Stats:** HP 7,400, attack 56, an attack every 1.6 s, 15% crit, range 8 (level 1; the tiers grow HP and attack). Gungnir thrusts, up close.
- **Trait, Gungnir:** His thrusts can't be dodged or Blinded, and every 4th one pierces: the hero behind the target takes 0.8x his attack too.
- **Ultimate, Rain of Gungnir:** Every 11 s (first at 6 s): a gold rune circle opens over the field and spears rain on the squad, 1.3x his attack to every hero; then the great spear lands on the hero with the most HP for 2x more and Armor breaks it (20% more damage taken, 5 s).
- **At half HP, Odinsleep:** He falls into the Odinsleep for 4 s: he can't be hurt and heals 2.5% of his max HP a second (10%). Then he wakes with Might (25% more damage) for the rest of the fight.
- **Dossier tip:** Hold your ultimates while he sleeps: nothing lands. Keep your tank's HP topped up for the great spear.
- **Look (O7 to O9):** The gold rune circle (row 3, second piece) opens over the field, the fan of spears (row 3 right) rains down on the squad, then the great spear (row 5 left) drops on one hero into the pillar of light (row 5 right).
- **New engine parts:** attacks that can't be dodged or Blinded, a pierce to the hero behind, a boss ultimate's extra hit on the hero with the most HP, Odinsleep.

#### Mister Wicked (Mutant): THE GENE THIEF

- **Stats:** HP 6,200, attack 58, an attack every 1.4 s, 15% crit, range 28 (level 1; the tiers grow HP and attack). DNA bolts, from range.
- **Trait, Gene Theft:** Every 3rd bolt rips one buff off the hero it hits (the newest). If it took one, he gets Might for 5 s (20% more damage).
- **Ultimate, Genome Rewrite:** Every 10 s (first at 5 s): helixes rise under the squad and lock each hero in an octagon: 1.6x his attack to every hero, and each gets a random curse for 4 s (Weaken, Slow, Armor break, Blind or Seal).
- **At half HP, Clone Vats:** Two clones step out in front of him, each with 10% of his max HP and 35% of his attack. They fight like him but have no ultimate, and unlike him they can be Stunned.
- **Dossier tip:** Spread your buffs out, and clear the clones fast with hits that reach every enemy.
- **Look (O7 to O9):** Helix strands rise under each hero (row 3, small to large), octagon frames close around them (row 3: the frame, then the frame with the helix), and the red bursts (row 2) mark each curse.
- **New engine parts:** ending a buff with a hit, random curses from a boss ultimate, Clone Vats.

#### Elevated Evolusionary (Science): THE PERFECTIONIST

- **Stats:** HP 6,600, attack 55, an attack every 1.5 s, 14% crit, range 28 (level 1; the tiers grow HP and attack). Graviton crescents, from range.
- **Trait, Adaptive Evolution:** Every 12 s of fighting he evolves: 8% more damage each time, up to 40%.
- **Ultimate, Graviton Collapse:** Every 10 s (first at 5 s): a gravity well opens among the squad, drags them in and collapses: 1.6x his attack to every hero, and they're Slowed (40% slower attacks, 4 s).
- **At half HP, Perfect Form:** He evolves all the way at once (40% more damage) and wraps himself in a Shield of 10% of his max HP.
- **Dossier tip:** He only gets stronger. Bring your hardest hitters and end it fast.
- **Look (O7 to O9):** The dark orb (row 3) swells into the gravity well, the chevrons (row 3 right) drag the heroes toward it, and it collapses into the X slash.
- **New engine parts:** evolution stacks.

<!-- KITS END -->

### How they're priced

There's no price list for bosses yet, so O1 adds one: `boss_plan.py` prices each boss against Boss
Rush's ten Celestials, the bosses already in the game at this power.

- **The model.** It splits a fight into two halves by the boss's HP. In each half it works out three
  things against a squad of four:
  - **pressure:** the damage the boss deals the squad a second (its attacks, trait, ultimate,
    damage over time, and the debuffs that make the heroes take more);
  - **toughness:** how much longer the squad needs (dodges, halved hits, damage cuts, shields, heals,
    clones to chew through);
  - **suppression:** how much of the squad's damage is left (Weaken, Slow, Blind, Seal...).
- **Danger** is the pressure times how long each half lasts, summed, times the boss's base attack and
  HP.
- **The target:** every Origin Boss within 15% of the Celestials' average. So a squad at a tier's
  recommended power fights it about as it would fight an average Celestial at that power. The
  Celestials themselves spread wide (Teflan 0.63, Scataan 1.48: his heal counts for a lot).
- **Its guesses** (marked in the file): a half lasts 30 s at recommended power; normal attacks are 60%
  of a squad's damage; a hit on the back hero is worth 1.3 on the front one; squads dodge 5% on
  average; a hero has a buff to steal 40% of the time; a squad that doesn't play around Recalculate
  still dodges a quarter of it. O10's fights replace these.
- **Fury:** every Origin Boss gets Boss Rush's Fury as it is (`BossRushConfig`: after 75 s of
  fighting, 50% more damage and 25% faster attacks, plus 25% more damage every 10 s after). The model
  leaves it out for both sides.

<!-- DANGER START -->

| Boss | Danger (Celestials' average = 1.00) | Second half against the first |
|---|---|---|
| **Dormama** | **0.97** | 1.35x |
| **Xu Wenxu** | **0.96** | 1.50x |
| **The Creator** | **0.97** | 1.29x |
| **Odin** | **0.96** | 1.50x |
| **Mister Wicked** | **0.99** | 1.53x |
| **Elevated Evolusionary** | **0.97** | 1.58x |
| The ten Celestials | 0.63 to 1.48 | 1.44x on average (the Celestial mode) |

<!-- DANGER END -->

"Second half against the first" is how much more danger the half after the twist carries, against
the half before it. The Celestial mode adds 1.44x on average; each twist was tuned to land near it,
so the half-HP moment matters about as much. The Creator's is lowest (1.29x) because Recalculate only
defends, and Elevated Evolusionary's highest (1.58x) because he never stops growing.

### Tiers (proposal)

Three tiers share the boss's 3 wins a day. The displayed level matches Story's power scale.
O10 scales HP and attack with the strength behind each tier's fixed power recommendation.
The table includes Xu Wenxu's 0.8 attack multiplier, Mister Wicked's 1.3 and Elevated
Evolusionary's 1.15. The earlier danger table compares the original base kits.

| Tier | Opens |
|---|---|
| Normal | at once |
| Hard | after a Normal win on that boss |
| Nightmare | after a Hard win on that boss |

<!-- TIERS START -->

| Tier | Recommended power | Display level | HP x | Base attack x |
|---|---|---|---|---|
| Normal | 30,000 | 65 | 30 | 105.0 |
| Hard | 95,000 | 82 | 73 | 254.8 |
| Nightmare | 225,000 | 94 | 141 | 636.0 |

| Boss | Base HP | Base attack | Normal HP / attack | Hard HP / attack | Nightmare HP / attack |
|---|---|---|---|---|---|
| Dormama | 6,600 | 58 | 198,000 / 6,090 | 480,556 / 14,781 | 932,802 / 36,888 |
| Xu Wenxu | 6,000 | 58 | 180,000 / 4,872 | 436,869 / 11,825 | 848,001 / 29,510 |
| The Creator | 6,800 | 60 | 204,000 / 6,300 | 495,118 / 15,290 | 961,068 / 38,160 |
| Odin | 7,400 | 56 | 222,000 / 5,880 | 538,805 / 14,271 | 1,045,868 / 35,616 |
| Mister Wicked | 6,200 | 58 | 186,000 / 7,917 | 451,431 / 19,215 | 876,268 / 47,954 |
| Elevated Evolusionary | 6,600 | 55 | 198,000 / 6,641 | 480,556 / 16,119 | 932,802 / 40,227 |

For scale, Boss Rush's first Celestial (Teflan, 350,000) has 1,111,828 HP and 29,252 attack, and its last (Arish, 450,000) 1,686,184 and 42,315.

<!-- TIERS END -->

For scale (`PLAN.md`, "Power on the reference game's scale"): story at level 80 recommends 84,000, a
maxed Mythic team is about 260,000, and Boss Rush asks for 350,000 to 450,000. A single-origin squad
can be weaker than a player's best team, so the tiers sit below Boss Rush. See [O10](ORIGIN_BALANCE.md)
for timings and wins.

### The day and the reset

- The day is the daily quests' day (`RewardsConfig.DAY_SECONDS`, UTC midnight), so all of the
  game's dailies reset together.
- After a boss's third win, its portrait and FIGHT show the time to the reset.

## Rewards after O10

Every win pays, and may drop one piece:

| Tier | Gems | Ore | Sigils | Legendary drop | Mythic drop | Secret drop |
|---|---|---|---|---|---|---|
| Normal | 50 | 20 | 1 | 24% | | |
| Hard | 100 | 45 | 2 | 30% | 5% | |
| Nightmare | 150 | 90 | 3 | 36% | 10% | 1.5% |

- **A win drops at most one piece.** Which Legendary is even odds among the three. Grades roll as
  story drops' do.
- **First win on each tier** of each boss pays extra gems once (proposal: 300, 600, 1,000).
- **Origin Sigils** (proposal, the bad-luck path): each boss pays sigils of its own origin, and
  sigils craft that boss's pieces from its dossier (Legendary 15, Mythic 60, Secret 200), as
  CELESTIAL SEEDS craft a Celestial's Divine. With 3 Nightmare wins a day (9 sigils), a Mythic takes
  about a week and a Secret about three weeks on one boss. Six kinds of sigil, so the easiest boss
  can't pay for the hardest boss's pieces.
- **For scale:** a story boss stage pays 40 gems on Normal and 120 on Nightmare; a Celestial pays 200
  to 740 into its pile. Six bosses at 3 wins each is at most 18 wins a day.
- Hero XP and Bond work as in Boss Rush.

## The gear: how it's designed

Designed in O2 (2026-12-14) and built in O5 the same day (the owner asked for O5): the 30 pieces' stats, passives and 12
abilities are in `tools/gear/gear_plan.py`, and their tables in `docs/GEAR_PLAN.md` ("Origin Boss",
and under "Every piece" and "The Mythic abilities"). All 30 passives are within 0.92 to 1.10 of their
budgets and the 12 abilities within 0.96 to 1.08, by the same rules as every other piece:

- `G(0, ..., boss="Dormama", origin="Mystic")`: act 0, so no story chapter drops or crafts them, and
  POWER UP and REFORGE work as for any piece. They're in `GearDefinitions` since O5.
- Budgets: Legendary passive 11; Mythic passive 15 and an ability worth 4.5 BP a round; Secret
  passive 19 and an ability worth 5.5 BP a round.
- **The origin bonus** (decided 4): on a hero of the piece's origin, the passive's strengths are
  1.25x. It scales what the grade scales (damage, heals, shields, energy, an effect's size, a hold's
  length) and not counts, thresholds, lengths or cooldowns. Pieces are priced at budget without the
  bonus, so on their own origin they're 25% over it: that's the reward for building the origin. The
  ability isn't changed by it (the owner's option named the passive).
- **Each set plays like its boss and suits its origin's squads:**

  | Boss | The set's theme | Weapon | Armor | Accessory | Mythic ★ | Secret ★ |
  |---|---|---|---|---|---|---|
  | Dormama | Burn, Seal, dark flame; works from the back for Mystic's Range heroes and Supports | **Dark Kindling:** first hit on each enemy Burns | **Dread Silence:** below 50% HP, Seals every enemy in place | **Ember Leap:** a Burning enemy's fall spreads its Burn and gives energy | Crown, **Sovereign's Pyre:** its ultimate Burns the line; **Sovereign's Decree:** Seal and team Shields | Heart, **Burning Realm:** burns the line every 10 s, more damage to Burning; **Open the Gate:** dark flame over the screen |
  | Xu Wenxu | The opening blow, dodges and counters, the ten rings; for Skill's Fighters | **Warlord's Opening:** first 3 attacks each wave +80% | **Flowing Counter:** a dodge gives Guard and a counter | **Undying Dynasty:** once a wave, left at 25% HP | Gauntlet, **Conqueror's Wrath:** stronger with each hit taken; **Conqueror's Charge:** a Stunning blow and Guard | Rings, **Tenth Ring:** every 10th attack the rings hit the line; **Ring Storm:** the screen hit and Slowed |
  | The Creator | Reach to the back, shields, the grid's Seal; for Tech's Range heroes | **Full Extension:** every 3rd attack also hits the back enemy | **Self-Repair:** a Shield when hit unshielded | **Calculated Follow-Up:** others' ultimates add a hit on the biggest enemy | Helmet, **Precomputed Defense:** team Shields each wave; **Cerebral Lock:** the back enemy hit, Sealed and Armor broken | Engine, **Rewrite Cycle:** every 8 s, a debuff ended and energy for all; **Grid Collapse:** the screen Sealed and hit, team Shields |
  | Odin | The spear that returns, team auras and Might; the Support Cosmic lacks | **Return to Hand:** a kill sends Gungnir on to the biggest enemy | **All-Father's Shelter:** the team takes 3% less | **Wisdom of the Eye:** crits give the team energy | Draupnir, **Ninth Night:** every ultimate, team damage grows; **Ring of Plenty:** team energy and Might | Heart, **Odinforce:** team +5% damage; **Spear Rain:** the screen hit, the biggest twice, team Might |
  | Mister Wicked | Random curses and stolen life, for Mutant | **Gene Splice:** a 20% chance to curse | **Harvested Vigor:** a heal when its prey falls | **DNA Sample:** a heal and energy from each new enemy | Gauntlet, **Genome Rend:** crits Weaken and heal; **Gene Rip:** the biggest enemy hit, Weakened, Armor broken | Prime Genome, **Prime Strain:** team lifesteal; **Helix Curse:** the screen hit and cursed |
  | Elevated Evolusionary | Gravity Slows and stacks that grow over the battle, for Science's Tanks | **Heavy Hand:** first hit on each enemy Slows | **Adaptive Plating:** less damage taken every 10 s, all battle | **Reconstruct:** below 50% HP, a heal and debuffs ended | Scepter, **Graviton Crescent:** every 4th attack hits the line; **Gravity Well:** the line hit and Slowed | Singularity, **Perfect Evolution:** each ultimate +6% damage all battle, team energy; **Singularity:** team Might, Haste and Shields |

- **The rarer pieces carry the boss's moves** (Dormama's gate, Xu Wenxu's rings, The Creator's grid,
  Odin's spear rain, Mister Wicked's helix curse, Elevated Evolusionary's perfect form), so their
  scenes can borrow the boss sheets' effects (G4).
- **Variety:** 15 kinds of trigger across the 30 passives, and 3 of the 9 weapons fire on every Nth
  attack (`GEAR_PLAN.md`, decided 7).
- **New engine parts** (built in O5): the origin bonus itself, lifesteal in an aura (Prime Strain), and a
  random curse on every enemy from an ability (Helix Curse). The rest is in the passive engine.
- **Ability scenes:** Boss Rush's 30 abilities still have no scenes (their effects show at once).
  The 12 origin abilities' scenes are the optional batch G4 below.

## The art

- **The six boss sheets** are the usual layout: idle 1 and 2, attack, ultimate, hit and death on the
  top row, then the effect pieces. They go through the sprite pipeline like the Celestials
  (`tools/sprites/heroes.json`, `flip: true` so they face left, a `displayScale` like Boss Rush's
  1.55), with an attack effect, a hit effect, and the ultimate pieces each scene uses.
- **Elevated Evolusionary's sheet** is painted over a purple-grey haze: 64% of its pixels are
  half-transparent, against about 18% on the other sheets. The pipeline's alpha cut (128) should
  drop most of it, but the glow near the pieces may leave fringes. O3 checks the cut, and a
  cleaner copy from the owner would help if it doesn't come out clean.
- **The gear sheets** cut as one row of five (the `sheets` block in `heroes.json`, like
  `teflan_items.png`). Odin's and Elevated Evolusionary's are small (440×146, about 88 px a piece)
  where the others are 1,738×579. They should do for icons; bigger copies would be sharper.
- **Not supplied, proposals:**
  - A background. Until the owner draws one (one Origin arena, or one per origin), each boss fights
    on an existing background that suits it (O6's picks are in "Done in O6").
  - The PLAY card's banner: drawn by Claude from the six bosses' idle poses (`tools/ui`), unless the
    owner sends one.
  - Each boss's sigil icon (`tools/ui/make_icons.py`, on its origin's icon and color).

### Done in O3 (2026-12-14)

Everything below is cut, uploaded and on `SpriteSheets` (or `UiIcons`), and was seen in a Studio
playtest: all 94 images load and show.

- **The six bosses** are under `enemies` in `tools/sprites/heroes.json`, by the ids O4 gives them in
  `EnemyDefinitions`: `Dormama`, `XuWenxu`, `TheCreator`, `Odin`, `MisterWicked`,
  `ElevatedEvolusionary`. Each has its six poses (the faint aura wisps round each pose are kept with
  it), an attack effect, a hit effect, its icon and card, and the ultimate pieces its "Look" names.
  `slam` and `fan` are also there so the shared boss blast can stand in for the scenes until O7 to O9
  (a `slam` lands at each hero's feet, a `fan` bursts in front of the boss).
- **Sizes:** the Celestials' 1.55, with the head rule (`tools/sprites/README.md`): a boss whose first
  idle frame reaches above his head is scaled so his head is where the Celestials' heads are. Odin's
  spear takes him to 1.86, Mister Wicked's helix wisps to 1.72, Dormama's flame tips to 1.7 (his
  flame is his head, so only its tips are left out).
- **The pieces for the scenes** (`SpriteSheets.enemies.<id>.ultimateEffects`), sized against the
  boss as the sheet draws them:

  | Boss | Pieces |
  |---|---|
  | Dormama | `rift`, `oval`, `portal`, `swirl` (the gate opening), `stream` (the long dark-flame stream), `pillar` (the crystal flame pillar), `flame` (the small one); `slam` is the small pillar, `fan` the swirl |
  | Xu Wenxu | `ring`, `ringCircle`, `glowCircle`, `burstCircle` (the flare), `ringRow` (a row of five), `shockwave`; `slam` is the ring burst, `fan` the flaring circle |
  | The Creator | `drone`, `droneSide`, `frame`, `gridFrame`, `grid`, `shatter`, `shards`; `slam` is the shatter, `fan` the three drones |
  | Odin | `runeCircle`, `spear` (one falling), `spearFan`, `greatSpear`, `pillar` (the pillar of light); `slam` is the spear landing in its burst, `fan` the rune circle |
  | Mister Wicked | `helixSmall`, `helix`, `helixLarge`, `octTop` and `octBottom` (the octagon's halves, to close round a hero), `octHelix`, `burst` (the curse); `slam` is the octagon with its helix, `fan` the burst |
  | Elevated Evolusionary | `orb`, `well`, `chevronsRight`, `chevronsLeft`, `xSlash` (the collapse); `slam` is the X slash, `fan` the well |

  More pieces from the sheets can be added for the scenes: add them in `heroes.json`, cut, and
  upload only the new ones.
- **Elevated Evolusionary's haze** cuts clean at alpha 128: his frames keep about as much soft edge
  as the other bosses' and Teflan's (11% of their pixels half-transparent), and no haze shows round
  him. A cleaner copy isn't needed.
- **The gear:** six atlases, `Gear_Origin<Boss>.png`, five pieces each in the lists' order, on
  `SpriteSheets.gear` by the ids above (ready for O5's `GearDefinitions`). Odin's and Elevated
  Evolusionary's small sheets come out whole but blockier (their pieces are grown 3x by whole
  pixels); bigger copies would still be sharper.
- **The sigils:** `UiIcons.OriginSigils.<Origin>`, drawn by `tools/ui/make_origin_boss_art.py`: the
  origin's icon on a hex token in its color (`src/assets/UI/icon_sigil_<origin>.png`, 256 px).
- **The PLAY banner:** `UiIcons.Banners.OriginBoss`, drawn by the same script from the six bosses'
  idle poses in front of the origin ring (`banner_origin_boss.png`, 512x384 like the other mode
  banners). It's Claude's until the owner sends one.

### Done in O4 (2026-12-14)

Built by Codex in its own worktree (branch `codex/studio-34784`) and merged into main by Claude.
Everything in "What the engine needs" below is in, but for the boss scenes (O7 to O9) and the origin
bonus in the gear passives (O5).

- **Files:** as "Files (planned)" says, under `Features/OriginBoss/` (`OriginBossConfig`,
  `OriginBossDefinitions`, `OriginBossRules`, and `OriginGear`) and
  `Server/OriginBoss/OriginBossProgress`.
  - `OriginBossDefinitions` holds each boss's twist name and ultimate name, for the screen.
  - `OriginGear` gives the 30 pieces stand-in entries in `GearDefinitions`: name, slot, rarity,
    origin and stats, no passives or abilities. That way drops and crafting work now. O5 replaced
    them with `gear_plan.py`'s pieces in `GearDefinitions` itself, and `OriginGear` is gone.
- **The run:** `BattleService.startOriginBoss(player, boss, tier, squad)`.
  - It checks the squad: 1 to 4 owned heroes of the boss's origin, no repeats, no gaps.
  - With no squad sent, it takes the origin's saved squad, or else `Progress.bestTeam(save, origin)`.
  - It saves the squad for the origin and fights with it. The main team isn't touched, and the
    squad can't be changed mid-fight.
  - Refusals come back as "OriginBossRefused" (TIER LOCKED, HERO NOT OWNED, NO WINS LEFT TODAY, ...).
  - The end comes as "OriginBossResult": won, paid, first win, gems, ore, sigils, the drop, wins
    left. "CraftOriginPiece" (gear id) answers "OriginPieceCrafted" or "OriginPieceRefused".
- **The fight** (`BattleSim`):
  - The plan's boss gets an `originFight`.
  - The twist fires once, the moment its HP falls to half or below, so the rest of a combo already
    meets it.
  - Fury runs on Boss Rush's numbers and clock (`furyAt`/`furyScale`, shared with `tickRush`).
  - What the screen needs goes out as an "OriginState" event and in the snapshot: twisted, rings,
    resistance, sleeping, evolution, fury.
  - The fight ends when the boss falls, even with clones still standing.
- **Differences from the table below:**
  - Evolution isn't an `evolve` field: it's fixed in `tickOrigin` (a stack every 12 s, +8% damage
    each, 5 at most) and only Elevated Evolusionary has it.
  - Curses use Red Witch's five (Weaken, Slow, Armor break, Blind, Seal) through
    `PassiveRunner.curse`.
  - Buff theft takes the newest buff by a new `applied` count on each status.
  - Odin's focus hit always Armor-breaks.
  - `PlayerDataConfig` wasn't changed: `Progress.normalize` gives old saves the `originBoss` block.
- **The screen:**
  - The top bar says ORIGIN BOSS, the tier and the origin.
  - The boss comes in with its cut-in.
  - The twist plays a banner with its name.
  - The boss bar shows RINGS n with pips, the resisted kind (-50%, colored frame), EVO n/5 or
    IMMUNE. During Odinsleep, hits on Odin show IMMUNE.
  - The clones are drawn from Mister Wicked's sheet, smaller and tinted purple.
  - It used Boss Rush's background until O6; each boss now has its own (O6).
- **Admin:** "ResetOriginWins" and "OpenOriginTiers" on the admin remote (admin mode on).
- **Tested:**
  - Selene and StyLua are clean.
  - `tools/origin_boss/verify.luau` (Codex's) passes in a playtest's server. It covers:
    - the squad check, locked tiers, the 3 wins a day and the day changing;
    - double payment, first wins, crafting, a full bag and auto-sell;
    - every boss's ultimate and twist, Fury, and each trait;
    - Boss Rush, Infinite and story still working.
  - Its 18 headless fights (each boss on each tier, the origin's best four at level 80) had no
    errors. They won every Normal fight and lost every Hard and Nightmare one; tuning that is O10's
    job.
  - On the main place, through the real remotes:
    - a locked tier and an unowned hero were refused;
    - a level-1 Mystic squad lost to Dormama, with nothing paid and no win used;
    - in admin mode, three Odin wins paid (300 first-win gems on the first) and a fourth was
      refused;
    - both admin commands worked, and a Nightmare first win paid 1,000;
    - crafting with too few sigils was refused;
    - on Xu Wenxu, after the twist, the boss bar counted the rings down and they came back to 10.
  - No script errors.

### Done in O5 (2026-12-14)

- **The 30 pieces** are in `GearDefinitions` with their stats, passives (as blocks, like every other
  piece's), the 12 abilities and their `origin`. Codex's stand-ins (`OriginGear.luau`) are gone.
  `python tools/gear/gear_plan.py` checks them all against the plan: 152 pieces, 0 problems.
- **The origin bonus:** `GearStats.passiveStrength(gearId, quality, origin)` is the grade's strength,
  times `OriginBossConfig.ORIGIN_BONUS` (1.25) when the hero's origin is the piece's.
  `PassiveRunner.setup` builds the passive with it. So it scales what the grade scales, and the
  ability isn't changed.
- **Lifesteal in an aura** (Prime Strain): `PassiveRunner.lifesteal` adds the standing heroes'
  lifesteal auras to each hero's own lifesteal when it deals damage.
- **A curse on each enemy struck** (Helix Curse): a `Curse` with `to = "Struck"` rolls one for every
  enemy the Strike before it hit.
- **The menus:**
  - The gear picker's PASSIVE line shows the passive at the hero's strength, with ORIGIN BONUS +25%
    in the origin's color after its name. On a hero of another origin it shows "+25% ON MYSTIC" in
    grey.
  - The picker and the gear page say ORIGIN BOSS in place of BOSS RUSH.
  - The bag says where a piece comes from: the Mystic Origin Boss, or CRAFT with Mystic sigils.
- **Tested in Studio** (headless, in a playtest's server on the main place):
  - Selene and StyLua are clean.
  - Each of the 30 pieces was worn by the front hero of a squad of its origin, at wave 25 for 70 s,
    beside the same fight without it. There were no errors, each Mythic and Secret piece fired its
    ability, and 23 passives changed the fight.
  - The other seven were forced:
    - Flowing Counter: 19 dodges, 19 counters and Guard.
    - Undying Dynasty: left at 31% HP with 7.5 energy.
    - Dread Silence: Sealed the 2 enemies in place.
    - Reconstruct: healed 10% and ended Weaken and Slow.
    - Ember Leap: the Burn leapt to the enemy with the most HP.
    - All-Father's Shelter: the team took 0.962 as much damage.
    - Wisdom of the Eye: fired on crits.
  - The bonus:
    - Dark Kindling Burns at 0.3125 of attack on a Mystic wearer (0.25 x 1.25).
    - A Boss Rush piece and a hero of another origin get 1.0.
    - Prime Strain gives every Mutant hero 3.125% lifesteal.
  - The 12 abilities, fired on 5 enemies with a lot of HP: each hit, status, Shield (6% and 4% in
    a fresh battle) and energy as its text says. Helix Curse gave each of the 5 enemies it hit a
    curse.
  - The menu text of all 30 read back, at the best roll and with the bonus.
  - The ORIGIN BONUS line in the picker wasn't looked at on screen: no save in the test owns an
    Origin Boss piece yet. O6's dossier shows the bonus for every piece.
- **Something to know:** "its first attack on each enemy" (Dark Kindling, Heavy Hand, DNA Sample)
  is the passive engine's `firstHit`: the wearer hasn't hit that enemy yet this wave, by any means.
  On a hero whose ultimate or own passive hits every enemy first (Infinity Mad Robot), these rarely
  fire. The game's five earlier first-hit pieces work the same way.

### Done in O6 (2026-12-14)

- **The PLAY card:** ORIGIN BOSS takes CRISIS RUSH's slot, with O3's banner, a LIVE badge and WINS
  LEFT TODAY n / 18. Its button opens the Origin Boss menu.
- **The menu** (`Client/OriginBoss/OriginBossMenu.luau`), opened from the card. It has three parts:
  - **The ring:**
    - The six bosses sit at their origins round the ring (OriginRing's layout and lines). Each shows
      its icon, its origin badge, its name and WINS n/3.
    - The middle shows the time to the reset.
    - Beside the ring are the rules in five lines and the six kinds of sigil the player has.
    - Tapping a boss opens its dossier. "<" goes back to PLAY.
  - **The dossier:**
    - The left side has the portrait (the boss's card art in its origin's frame), name, title and
      origin.
    - The NORMAL, HARD and NIGHTMARE tabs show LOCKED until opened. Each shows the tier's level and
      recommended power, YOUR SQUAD's power (green at or over the recommendation, amber from 70%,
      red under), what a win pays and the first-win gems while unpaid.
    - TRAIT, ULTIMATE, AT HALF HP and MORE INFO share one text box. MORE INFO holds the tip, Fury,
      no stuns and "a loss uses no win".
    - DROPS shows the five pieces with the tier's odds ("--" where the tier can't drop it) and the
      player's sigils of that origin.
    - Tapping a piece shows its name, rarity and slot, its passive at grade S with the origin bonus,
      its ability, the ORIGIN BONUS line and CRAFT with the price and what the player has.
    - The bottom row has the SQUAD with its power, WINS TODAY n/3 with the time to the reset, and
      FIGHT (NO WINS LEFT when there are none). A refusal shows in red over the bottom row.
    - "<" goes back to the ring.
  - **The squad:**
    - It starts as the squad saved with the last fight of that origin, else the four strongest
      (tanks in front, as `Progress.bestTeam`).
    - Tapping a slot lists only that origin's owned heroes, strongest first, with power and level.
      Heroes already in the squad are marked #n.
    - Picking a hero already in the squad swaps the two. A slot past the end adds the hero. REMOVE
      empties the slot.
    - FIGHT with none of the origin says YOU HAVE NO MYSTIC HEROES. The server saves the squad when
      the fight starts.
- **The result** (from "OriginBossResult"):
  - A win shows "DORMAMA FALLS!", the time and the pay (gems, ore and sigils, with the sigils held).
    It adds the first-win gems and "HARD IS OPEN!", and the piece (its card, or "SOLD (BAG FULL)").
    It ends with the wins left.
  - A loss shows DEFEATED, "a loss uses no win" and the boss's tip.
  - FIGHT AGAIN reopens the dossier on the same tier. LEAVE (or X) goes back to the Infinite run.
- **CRAFT** sends "CraftOriginPiece". The answer shows as a toast: CRAFTED … IN YOUR BAG, or the
  server's reason. Too few sigils is caught in the menu before it asks.
- **Backgrounds** (Claude's pick, until the owner draws one): Dormama and Odin in the Boss Rush
  arena, Xu Wenxu in Chinatown, The Creator in the Robotics Lab, Mister Wicked in the Hydra Lab and
  Elevated Evolusionary in the Oscorp Lab (`OriginBossDefinitions`' `background`).
- **Tested in Studio** on the main place, by clicking through the real menus:
  - Selene and StyLua are clean.
  - Playable from PLAY: the card opened the ring, a tap opened Dormama's dossier, and FIGHT started
    the fight with the picked squad (one hero swapped in the picker). The fight showed the boss and
    its HP on the Boss Rush arena.
  - The level-1 squad lost: DEFEATED with the tip, 3/3 wins left. FIGHT AGAIN came back with the
    same squad.
  - On the admin save, a Normal win paid 50 gems, 20 ore, 1 sigil and the 300 first-win gems, and
    said HARD IS OPEN.
  - Nightmare wins paid 3 sigils each and dropped pieces. The full bag sold one: "SOLD (BAG FULL):
    +40 GEMS".
  - CRAFT with 16 sigils and a full bag: YOUR BAG IS FULL. With one slot freed it CRAFTED DARK
    DIMENSION SCEPTER (GRADE B), and the sigils went from 16 to 1.
  - Xu Wenxu fought in Chinatown. After the loss, LEAVE went back to the Infinite wave.
  - **Phone size:** the canvas was set to 693x390 (a phone in landscape). Everything fits, and FIGHT,
    the slots, the bosses and the pieces are easy to tap. The small text (a Secret piece's ability,
    the pay line) is as small as Boss Rush's at that size.
  - Console: no game errors (only the old `rbxassetid://203785492`).
- **Not seen on screen:** YOU HAVE NO … HEROES (the test save owns every hero), and a win that
  pays nothing because the wins ran out mid-fight.

### Done in O7 (2026-12-14)

O7 gave Dormama and Xu Wenxu their own scenes. O8 and O9 cover the other four below.
Nothing changed on the server.

- **Where:** `Client/Battle/Bosses/`.
  - `OriginScenes.luau` lists the scenes by enemy id. It has `has`, `play`, the impact word
    (`word`) and `preload`.
  - `BossKit.luau` holds what the scenes share: sizing a piece, sparks, embers, a piece that pops
    in and out, the wash, and the squad's line.
  - `DarkDimensionGate.luau` and `TenRingsBarrage.luau` are the two scenes.
- **How it plays:** `BattleView`'s `onUltimate` treats an Origin Boss that has a scene like a
  Celestial. His ultimate's hits wait in the pending scene, and `playScene` hands them to
  `OriginScenes.play`, which lands each one when its animation gets there (statuses with it).
  - The cast's `awakened` is the fight's `originState.twisted`.
  - The impact is the usual big one (zoom, shake, flash), with the boss's word (SCORCH!, SHATTER!)
    and his impact sound.
  - `HeroAudioMap.ULTIMATE` has cast, hit and impact cues for both bosses, keyed by their ids, as
    the Celestials' are.
- **Dark Dimension Gate:**
  1. A rift tears open between Dormama's hand and the squad. It widens to the dark oval, then to
     the portal with the fire swirl turning in it.
  2. The dark-flame stream pours out across the squad.
  3. A crystal flame pillar rises out of the ground under each hero, front to back. His hit and the
     Burn land there.
  - Past half HP the wash is darker, the pillars are taller and a small flame stays at each hero's
    feet.
- **Ten Rings Barrage:**
  1. The ten rings leave Xu Wenxu's arms and rise into a circle over his head. It glows, then
     flares white.
  2. The rings fly down through the squad in two rows of five. Each ring lands one of the ten
     random hits as its row passes that hero; a hero picked twice takes the second a moment later.
  3. The blue crescents roll from his feet over the squad, landing the hit on every hero and its
     Slow.
  - The scene takes the first ten hits as the rings and the rest as the shockwave, the order
    `useSpecial` deals them in.
- **Preload:** when an Origin fight loads, `OriginScenes.preload` loads that boss's pieces. The
  battle's preload of every image was still running at the first cast (5 s in), and the circle,
  which shows for about a fifth of a second, never appeared on that cast.
- **Tested in Studio** (admin save, heroes unkillable, fights started through `StartOriginBoss`):
  - Both scenes played with no errors. Every hit landed with its number, Burn and Slow showed, and
    the word and zoom came on the last hit.
  - A first cast in a fresh playtest showed every piece, after the preload.
  - One video each: `build/o7/dark-dimension-gate.mp4` and `build/o7/ten-rings-barrage.mp4`.
  - Console: no game errors (only the old `rbxassetid://203785492`).
- **Not seen on screen:** Dormama's scene past half HP (the taller pillars and the lingering flames).
  On Normal he's level 65 with about 1.4 million HP, too much to bring to half in a test, and no
  admin command sets a boss's HP.

### Done in O8 (2026-12-14)

- **Reality Rewrite** sends The Creator's drones to the corners of a cage around each hero.
  When the last cage locks, the scene shows Seal from the support queue. A scan fills the grids,
  then each grid shatters on its own hit. Recalculate adds a large projection behind the squad.
- **Rain of Gungnir** opens a gold rune and sends a spear into each target. Only a second hit on
  a survivor calls down the great spear, the pillar and Armor Break. The server chooses that
  survivor. If the volley wipes the squad, the last regular spear gets the impact instead.
  After Odin wakes, a second rune turns against the first and the final spear grows.
- `BossKit.center` and `BossKit.follow` keep effects on heroes as they move. Both scenes use
  the existing Origin Boss playback and audio tables. Their impact words are CRASH! and SMITE!
- The clips are `build/o8/reality-rewrite.mp4` and `build/o8/rain-of-gungnir.mp4`.

### Done in O9 (2026-12-14)

- **Genome Rewrite** sends strands from Mister Wicked's hands to the squad. Each helix grows
  from the feet up. Two halves close around it, then a red burst lands the hit and its curse.
  After Clone Vats, two more strands spiral behind the boss.
- **Graviton Collapse** throws an orb that swells into a gravity well. The chevrons converge
  as the heroes slide toward it. The X slash lands their hits and Slow together. A solo hero
  gets an offset well so the pull still shows. Perfect Form adds a counter-rotating outer well.
  The pull only moves the fighters' pictures and overheads.
- Their impact words are MUTATE! and CRUSH! All six bosses now have their own scenes.
  These batches leave the server's combat rules unchanged.
- The clips are `build/o9/genome-rewrite.mp4` and `build/o9/graviton-collapse.mp4`.

**O8 and O9 checks** ran in the isolated Studio session on Rojo port 34784. The client played
snapshots and events from controlled BattleSim fights in both phases. Checks included a moving
target, a lone hero, blocked hits and Odin's opening volley killing the whole squad. The four
clips show the second phase. The combined reel is `build/Origin-Boss-O8-O9.mp4`.

A fresh Studio playtest also launched each fight through `StartOriginBoss` on Normal with
unkillable heroes. The first casts produced four fractures, one sun pillar, four curse bursts
and one collapse. No scene errors appeared.

`tools/origin_boss/verify.luau` passed on the Studio server. All 18 fights finished with 94 boss
casts, 7 twists, 6 squad wins and 12 losses. The script also checked squad eligibility, tier
locks, rewards, the daily win limit and the day change.

### Done in O10 (2026-12-14)

All six bosses ran on all three tiers with five squads per origin. Median time across the
900 seeded fights went from 76.1 to 12.7 seconds at 1x. The longest new fight took 44.3 seconds.
The [O10 report](ORIGIN_BALANCE.md) covers the test protocol, results by boss and tier,
rewards and the separate adjustments to Story, Celestial Rush and Infinite.

## What the engine needs

- **A squad in place of the team:** `BattleService.newRun` takes the team from
  `Progress.battleTeam(save)`. It gets a list of hero ids instead (checked first), so the main team
  and its places stay as they are.
- **The mode's run:** a `StagePlan` for one boss on one tier, as `BossRushRules.plan` makes for Boss
  Rush, with Boss Rush's Fury (`tickRush`) and, in place of its Celestial mode, a hook that fires the
  boss's own twist once at half HP.
- **New boss mechanics** (O1's kits). The boss's ultimate keeps `EnemyDefinitions`' `special` shape
  (a hit on every hero, then statuses) and gains a few optional fields:

  | Part | Who | What it is |
  |---|---|---|
  | Enemy dodge | Xu Wenxu | `dodge` on an enemy: that share of the heroes' normal attacks miss (ultimates and passive hits land), as a hero's dodge works. |
  | Random hits | Xu Wenxu | `special.random = { count, hit }`: hits on random living heroes before the hit on every hero. |
  | Ring Guard | Xu Wenxu | The twist: a count of rings that comes back every 10 s; each hit on him while one is up is halved and spends it, and the ring hits back that hero. Shown as rings round his HP bar. |
  | Back target | The Creator | `targetBack` on an enemy: its attacks go to the hero furthest back (Taunt still comes first; `nearestOpponent`). |
  | Recalculate | The Creator | The twist: the boss tallies the damage it takes from ultimates and from the rest over 8 s, then takes 50% less of the bigger kind for the next 8 s. Sent to the screen for the frame's color. |
  | True hits | Odin | `trueHits` on an enemy: its attacks skip the heroes' dodge (gear, pets, passives) and its own Blind. |
  | Pierce | Odin | `attackPierce = { every, power }`: that attack also hits the hero behind its target. |
  | Focus hit | Odin | `special.focus = { hit, statuses }`: an extra hit on the hero with the most HP, with its own statuses. |
  | Odinsleep | Odin | The twist: 4 s in which he takes no damage (the screen shows IMMUNE), doesn't act and Regens, then Might for the rest of the fight (a Might with no end). The Fury clock keeps running. |
  | Buff theft | Mister Wicked | An `attackStatus` kind that ends the newest buff on the hero hit (`endStatus`) and, if it ended one, gives him Might. |
  | Curses from a special | Mister Wicked | A status `Curse` on a special: each hero gets a random one of Red Witch's five (`HeroDefinitions` CURSES), as Chaos Hex rolls them. |
  | Clone Vats | Mister Wicked | The twist: two new enemies join the fight in front of him (`addFighter`), with a share of his HP and attack and his trait, no special, not bosses (so they can be held). Drawn from his sheet, smaller and tinted. They don't count toward the win: the fight ends when he falls. |
  | Evolution | Elevated Evolusionary | `evolve = { every, step, max }`: stacks of more damage that grow with fighting seconds; the twist sets them to the top. Shown as a counter on his bar. |
  | Realm Burn | Dormama | The twist: every 3 s every hero gets his Burn at the twist's strength. Nothing new but the hook. |

  Burn, Seal, Slow, Armor break, Shields, Regen and Might are there already. Bosses still can't be
  held (Stun, Freeze and Time stop push their ultimate back instead).
- **Boss ultimate scenes:** a boss plays his own scene when he has one, and the shared blast
  otherwise (built in O7 through `onUltimate`, not `onBossUltimateStart`, which still plays the
  cut-in; see "Done in O7"). A new folder, `Client/Battle/Bosses/`, holds the six, drawn
  right to left. The screen holds each hit back until the scene lands it, as for heroes.
- **The origin bonus** in the gear passives: where `Passives.scaled` applies the grade, times 1.25
  when the wearer's origin is the piece's.
- **The save:** a new `originBoss` block in `PlayerDataTypes` and `PlayerDataConfig` (old saves get
  it on load):
  - the highest tier beaten on each boss;
  - today's day number and each boss's wins that day;
  - the first wins paid on each tier;
  - each origin's saved squad;
  - each origin's sigils.

## Files (planned)

- `src/ReplicatedStorage/Features/OriginBoss/`:
  - `OriginBossConfig.luau`: wins a day, tiers, pay, drop odds, sigils, the bonus;
  - `OriginBossDefinitions.luau`: the six bosses: id, origin, name, title, tier levels and power,
    dossier texts, pieces;
  - `OriginBossRules.luau`: the plan for a boss and tier, wins left today, the squad check, the drop
    roll.
- `src/ServerScriptService/Server/OriginBoss/OriginBossProgress.luau`: pay, drops, sigils, wins and
  crafting.
- `BattleService`: "StartOriginBoss" (boss, tier, squad), "OriginBossResult", "CraftOriginPiece".
- `BattleSim`: the twists, the Fury and the new boss mechanics.
- `EnemyDefinitions`: the six bosses. `GearDefinitions`: the 30 pieces, each with its `origin`.
- `tools/sprites/heroes.json` and `SpriteSheets`: six boss sheets and six gear sheets.
- `tools/gear/gear_plan.py`: the 30 pieces; `doc` adds "Origin Boss" tables to `GEAR_PLAN.md`.
- Client: `Client/OriginBoss/OriginBossMenu.luau` (the ring, the dossier, the squad and the results),
  the PLAY card in `Client/Play/PlayMenu.luau`, `Client/Battle/Bosses/` for the six scenes, and the
  gear picker's ORIGIN BONUS line.
- Admin mode: reset today's wins and open every tier, for testing.

## The batches

One batch per session, as in `BUILD_PLAN.md`: each built, tested and reported before the next. The
owner approves O1 and O2 before O4 starts. O3 can go at any time.

| # | What | Ends with |
|---|---|---|
| O1 | **The bosses' kits:** traits, ultimates, half-HP twists and stats for each tier, priced; the engine parts each needs. | The six kits in this file, for the owner to approve. |
| O2 | **The gear:** the 30 pieces in `gear_plan.py` (stats, passives, 12 abilities), checked against their budgets; `doc` writes their tables into `GEAR_PLAN.md`. | The pieces, for the owner to approve. |
| O3 | **The art:** the six boss sheets and six gear sheets cut, checked and uploaded; Elevated Evolusionary's haze checked; the sigil icons and the PLAY banner. | Everything on `SpriteSheets`, seen in Studio. |
| O4 | **Engine and save** (likely two sessions: the run, save and pay first, then the boss mechanics): `OriginBoss` config, definitions and rules; the `originBoss` save; the squad run; the twists, the Fury and the new mechanics; pay, drops, sigils, crafting and the 3 wins a day; admin commands. Tested headless. | A boss fight started from the server works end to end, with no menu yet. |
| O5 | **The gear in the game:** the 30 pieces in `GearDefinitions`, the origin bonus in the passives, lifesteal in an aura and curses on every enemy (Prime Strain, Helix Curse), the 12 abilities' rules (no scenes yet), the picker's ORIGIN BONUS line. | The pieces drop and work in battle. |
| O6 | **The menus:** the PLAY card, the ring, the dossier, the squad picker, the results, CRAFT. Phone-sized check. | **Playable from PLAY,** with the shared boss blast standing in for the scenes. |
| O7 | **Ultimate scenes:** Dormama and Xu Wenxu. | Two scenes, one video each. |
| O8 | **Ultimate scenes:** The Creator and Odin. | Two scenes. |
| O9 | **Ultimate scenes:** Mister Wicked and Elevated Evolusionary. | Two scenes. |
| O10 | **The balance check:** each boss on each tier, headless, against a strong, a middling and a two-hero squad of its origin; tiers' power, pay and odds tuned. | Numbers in `OriginBossConfig`, a report. |
| G4 | **Optional:** the 12 gear ability scenes, on the boss sheets' effects. | Twelve scenes. |

About 11 sessions (O4 likely takes two), 14 with G4. A proposal for where it goes: before the balance pass, so its gear
and bosses are balanced with everything else.

### Testing (each batch)

As the other batches (`BUILD_PLAN.md`, and the owner's pace for kit batches):

- Selene and StyLua clean.
- Headless fights in a playtest's server on the main place (Rojo on 34872), starting hard.
- The squad check and the 3 wins a day tried directly: a fifth hero, a hero of another origin, a
  hero not owned, a fourth win, a closed tier, and the day changing between two fights.
- One video for each new scene.
- No script errors.
- Nothing committed: the owner handles git.

## Open for the owner

- **O2's pieces** ("The gear: how it's designed", and `GEAR_PLAN.md`, "Origin Boss"): built in O5
  as designed, since the owner asked for O5. Say if any should change.
- **The names.** The sheets say Dormama, Xu Wenxu, The Creator, Odin, Mister Wicked and Elevated
  Evolusionary; the owner's message said Dormamu, Xu Xenwu, The Maker, Odin, Mister Sinister and High
  Evolutionary. This plan follows the sheets (rule 1). The gear keeps the owner's names as given.
  "Evolusionary" is spelled as the file has it; say if it should be "Evolutionary".
- **Tiers.** Three tiers sharing the 3 wins a day is Claude's reading; the owner's answer didn't say.
- **Sigils and crafting:** in, or drops only?
- **The numbers** now use the O10 playtest results. Live squad mixes and gear progression remain unmeasured.
- **A background** for the mode, and whether to send bigger copies of the two small gear sheets.
