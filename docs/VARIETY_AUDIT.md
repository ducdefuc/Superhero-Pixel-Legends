# Variety audit: hero passives, ultimates, pet skills and gear

Claude's audit (2026-12-12). The owner asked for every passive and skill to be grouped by its shape,
the repeated patterns listed, and replacements proposed that keep each one's budget. **Approved by
the owner the same day** ("yes go with them"), with every new mechanic built and no class
restrictions. At the owner's request Codex's Astra (`gpt-6.3-astra`, high reasoning, read-only)
reviewed the proposals with Claude in two rounds; the tables under "Proposals" are the agreed
version. What's built and tested is under "Status" at the end.

- **A shape** is what fires it (the trigger), who it reaches and what it does (its effects and status).
- **Read from the data, not the prose:** hero passives from their blocks in `PassiveDrafts.luau`,
  ultimates from `tools/kits/kits_*.py`, pets from `tools/pets/pet_plan.py`, gear from
  `GearDefinitions` and `tools/gear/gear_plan.py`.
- **Prices** use the plans' own lists: `tools/kits/price.py` for ultimates and abilities, the gear's
  round model for passives (4.5 points are 1 BP a round), `pet_plan.py` for pets. Every proposal is
  within 15% of its budget. "A guess" marks a price the model can't make; the kit lab measures those.
- **Cost of a change:** the hero kits are approved but not built (the passives are drafts, no hero
  has one in `HeroDefinitions`), so changing them now is cheap. The gear passives and the pets are
  built and were tested in Studio, so changing them means a data edit and a re-test.

## What repeats

### Hero passives (88)

A hero can be in more than one row: most passives from Legendary up have two clauses.

| Shape | Heroes | Count |
|---|---|---|
| **An extra hit on other enemies** | | **28** |
| Every Nth attack also hits every enemy in place | Mpaku, Arrow Hero, Rocket Vermin, Shield Hero, Green Imp, Ring Hero, Thunder Hero, Senti Robot, Professor Magnet, Infinity Mad Robot | 10 |
| Each attack also hits one more enemy for 20 to 30% | Zapper, Dr Squid, Laser Eye, Mad Robot, Metal Surfer, Athena | 6 |
| Every few seconds, a hit on a random or weak enemy | Condor, Storm Mutant, Azure Marvel | 3 |
| When an enemy falls, a hit on another | Hellene, God Killer, Skull Rider | 3 |
| Other extra hits (pierce, crit bounce, after its ultimate, a blast, a charge) | Akoya, Cowseye, Star Hero, Cross Skeleton, Magika, Panther Hero | 6 |
| **More damage against a kind of target** (an effect, low HP, a boss, the first hit) | Agent Hero, Dare Demon, Red Skeleton, America Maria, Death Monger, Proxima Night, Flame Hero, Green Imp, Rock Hero, Rowg, Hellene, Senti Robot, God Killer | 13 |
| **Attacks put an effect on their target** | Stinger, Nicholas Furios, Battle Machine, Empathy Alien, Enigma, Stone Giant, Symbiote Vigilante, Flame Hero, Skull Rider, Jean Gravy, Dr Demise | 11 |
| **A flat team aura** | Laser Eye, Shukri, Mind Professor, Sorcerer Hero, Oracle, Athena, Onslay, Professor Magnet, Red Witch, Crisis, Jean Gravy | 11 |
| of which "the heroes take less damage" | Sorcerer Hero, Athena, Onslay, Professor Magnet, Crisis, Jean Gravy | 6 |
| **Something while its own HP is low** | Beasto, Reptile, Cross Skeleton, Insect Man, Deathpool, Mister Positive, Giant Buster, Claw Mutant, Angry Hero | 9 |
| **Cheating death** (Undying, getting back up) | Corve Glavius, Deathpool, Jean Gravy, Sorcerer Hero, Crisis | 5 |
| **Shields** | Trunk, Shukri, Giant Buster, Stretchy Hero, Invisible Hero | 5 |

- **Rarely used triggers:** a dodge (1 hero: Spider Hero), a crit (2), its own ultimate (2), another
  hero dropping low (2).
- **Never in a base passive:** Reflect, Moonless, Freeze, Seal (only inside Red Witch's curse),
  Cleanse and Taunt.
- **The Divines:** a Divine passive should be "a game-changer" (`KIT_PLAN.md`), but four of the seven
  are common clauses put together: Athena (a damage-taken aura and a random extra hit), Azure Marvel
  (a timed extra hit, Jugg Titan's immunity, more HP), Infinity Mad Robot (every 5th attack hits
  every enemy, Regen), Onslay (a damage aura, more ultimate damage).

### Hero ultimates (88)

| Shape | Count |
|---|---|
| One hit on every enemy (in place, on the screen or the front ones), plus riders | 46 |
| Several passes through every enemy | 4 |
| Several hits: on one enemy, on the weakest, at random or along the line | 19 |
| One big hit on one enemy | 8 |
| No direct damage (10 Supports, and Gravelman's giant form) | 11 |

- **Riders:** a hold in 18, Armor break 12, a Taunt on himself 9, Guard on the team 8, Slow 8,
  Wither 7, Burn 7, Despair 7.
- **At the top:** six of the seven Divine ultimates hit every enemy once and add a debuff or a team
  buff; three of them (Gauntlet Titan, Symbiote Father, Onslay) Despair the whole screen.

### Pet skills (25)

| Shape | Pets |
|---|---|
| A Shield or Guard on every hero | Toofs, Invincible Dog, Baby Trunk, Cosmoze, Behemoth, Grand Protector: 6 of the 7 Defense pets |
| Energy for every hero | Pizza Dog, Lila, Alliloki, Locky, Throggy, Phoenix: 6 of the 7 Support pets |
| A hit on every enemy, with Burn or Seal | Ground, Locked, Hell Dino |
| A big hit on one enemy, with a debuff | Morris, Toothlasher, Jeffy, Geese, Fenris, Fon Fong Fan |

A pet's passive is a team stat by rule (owner, 2026-12-10), so the passives aren't in this audit.

### Gear (81 passives, 10 abilities)

The variety pass (`GEAR_PLAN.md`, "Decided", 7) spread the gear over 19 triggers. What's left is
overlap with the heroes and within the gear:

- **A piece that copies a hero's passive:** Last Plate is Corve Glavius's word for word; Radio Check
  is Shukri's (every 8 s, a Shield on the hero with the least HP); and near copies: Under the Jacket
  (Trunk), Find the Seam (Death Monger), Shakedown (God Killer), Visor Down (Gravelman), Field
  Dressing (Reptile), Hard-Hat Reflex (Steel Mutant), Second Wind Dose (Beasto), Pin Down (Corve
  Glavius), Three Bright Faces (Gamble).
- **A hero's own piece that copies the hero** (worn on that hero, it doubles up):

  | Piece | Its hero's passive | How close |
  |---|---|---|
  | Rino's Horn | Rino: the first attack each wave hits harder and stuns | The same |
  | Jobmaster's Sword | Job Master: after another hero's ultimate, the next attack hits harder | The same |
  | Cowseye's Throwing Cards | Cowseye: a crit throws at another enemy | Close |
  | Cold Soldier's Bionic Arm | Cold Soldier: every Nth attack is a metal-arm punch | Close |
  | Zapper's Vibro-Gauntlets | Zapper: his shots shake other enemies | Close |
  | Stinger's Mechanical Tail | Stinger: his attacks Poison | Close |
  | Dr. Squid's Mechanical Arms | Dr Squid: each attack also strikes another enemy | Close |
  | Enigma's Illusion Helmet | Enigma: Blind | Loose |

- **Twins within the gear:** Seismic Hammer and Electric's Lightning Core (when an enemy falls, every
  enemy in place takes about 0.4x); Mafia Suit and Titanium Plating (when hit, at most once every
  6 s); Combat Knife and Cowseye's Adamantium Sai (crits Wither).
- **Abilities that copy an ultimate:** Grid Restart (team Haste and energy) is Nicholas Furios's
  Field Orders; Brace for Impact (team Guard and a Taunt) is Giant Buster's Buster Barrier without
  the damage.

### The owner's examples, across all four

| Pattern | Hero passives | Ultimates | Pets | Gear | In all |
|---|---|---|---|---|---|
| An extra hit on other enemies | 28 | (most of them hit every enemy) | | 11 passives | 39 passives |
| More damage while or against something | 13, and 3 more on low HP | | | 9 | 25 |
| Shields | 5 | 3 | 4 | 7 passives, 3 abilities | 22 |
| Guard on every hero | | 8 | 4 | 1 ability | 13 |

### Twins

Two kits with the same shape doing the same job (beyond the families that repeat on purpose; see
"Kept on purpose"):

| Where | Twins |
|---|---|
| Hero passives | Jugg Titan and Azure Marvel (the same immunity line); Mister Positive and Claw Mutant; Battle Machine and Empathy Alien; Stretchy Hero and Invisible Hero; Senti Robot and God Killer; Deathpool with Reptile (Regen) and Jean Gravy (getting back up) |
| Ultimates | Magika and Senti Robot (the same riders); Agent Hero and Electric (lightning along the line, a stun); Mpaku and Bosspin; Beasto and Angry Hero; Arrow Hero and Cross Skeleton (both Rare); Cowseye and Red Skeleton (both Rare Range); Death Monger, Gamble and Green Imp; Shield Hero and Giant Buster; Crisis and Gauntlet Titan; Jean Gravy and Sorcerer Hero; Gauntlet Titan, Symbiote Father and Onslay (the screen, Despair) |
| Pets | Pizza Dog and Phoenix; Throggy (Locky's energy and Toothhustler's Haste); Locked and Hell Dino |
| Gear | Listed above |

### Why it happens

- **The class menus** (`KIT_PLAN.md`, "What each class does") give a Range passive two options:
  "extra hits on other enemies, debuffs from attacks". So 13 of the 27 Range passives are extra hits.
- **Second clauses.** From Legendary up a passive has two clauses, and the second was often filled
  with a small extra hit (20 to 30% on one more enemy): Dr Squid, Laser Eye, Mad Robot, Metal Surfer,
  Athena.
- **Gear named after a hero** was given the hero's idea, so it copies the hero's passive.
- **Defense and Support pets** each had one job (protect, charge), and both jobs have one obvious
  effect (Shield or Guard, energy).

## Proposals

Each keeps its budget. "Data" means it's built from blocks the engine has; "Engine" names what's new.
A changed hero's ascended version follows its new base (the same idea, one number raised).

### A. Hero passives (16)

| # | Hero | Now (the part that repeats) | Proposed | Price | Build |
|---|---|---|---|---|---|
| A1 | Azure Marvel (Divine Fighter) | Can't be Stunned, Frozen, Slowed or Time stopped, +8% max HP: Jugg Titan's line word for word | Photon Orbs stay. **Annihilate:** an enemy he or his orbs hit below 12% of its HP is wiped out (not a Boss). | Takes the line's ~13 points; a guess | Engine: an execute |
| A2 | Mister Positive (Epic Fighter) | Below 50% HP: 30% more damage, 15% faster (Claw Mutant's) | **Two Faces:** his crits make their target Despair 15% for 2 s, and he deals 15% more to enemies in Despair or Weakened. 15 heroes apply Weaken or Despair; only Red Witch fed on them. Ascended: 20% more. (Astra: 25% was about 20 points.) | 15.2 of 15 (now 14.6) | Data |
| A3 | Deathpool (Epic Fighter) | Regen below 50% (Reptile's); gets back up once, 3 s later (Jean Gravy's) | **Healing Factor:** his crits deal 15% more and heal him 4% of his max HP. He can't stay down: twice a battle, when he falls, he gets back up 5 s later with 20% HP. Ascended: crits heal 6%. | The crit heal 3.9 for the Regen's 3.9; two 20% revives for one 40% | Engine: a revive twice a battle (small) |
| A4 | Stretchy Hero (Legendary Support) | A Shield on every hero at each wave start (Invisible Hero's, and force fields are hers) | **Rubber Body:** every hero sends 15% of the damage it takes back at its attacker (Reflect, all battle). Holds and Slows on him last half as long (kept). Reflect's first passive. Ascended: 18%. | 16.2 for the Shield's; about 22 of 22.5 | Data |
| A5 | Empathy Alien (Epic Support) | Her attacks Weaken 10% for 2 s (Battle Machine's) | Soothe stays. **Lull:** every 10 s the enemy with the most HP falls asleep for 1 s (a hold: on a boss its special is pushed back). Mantis puts people to sleep. Ascended: every 8 s. | 10.8 for 11.7 | Data |
| A6 | Senti Robot (Mythic Range) | 30% more to Elites and Bosses (God Killer's, who hunts gods) | **Target Lock:** every 4th shot is a chest beam through every enemy in place for 50%, and it locks onto the enemy with the most HP: Sealed 2 s. Ascended: 60%. (Astra: Sealing every enemy was a small copy of his ultimate.) | 23.6 of 24 (now 26.0) | Data |
| A7 | Dr Squid (Legendary Fighter) | Each attack also strikes a random enemy for 20% | **Eight Limbs:** a tentacle catches the first hit he takes every 4 s (half damage, kept) and lashes the attacker for 80% of his attack. Ascended: 100%. | 10.8 for 10.8 | Data |
| A8 | Laser Eye (Legendary Range) | His beams bounce to a second enemy for 20% | **Field Leader:** every hero deals 2% more damage, and when he uses Optic Blast every hero deals 8% more (Might) for 4 s. Ascended: 3%. (Astra: 3% and the Might came to 21.4, over the ceiling.) | 17.4 of 18 | Data |
| A9 | Metal Surfer (Mythic Range) | His blasts hit a second enemy for 30% | **Herald:** the kill stack stays; every enemy that falls gives him 6 energy. Ascended: 8 energy. | 12.1 for 13.5 | Data |
| A10 | Mad Robot (Mythic Range) | His lasers pierce for 20% | **Self-Upgrade:** each time he uses his ultimate he upgrades for the battle: 6% more damage and 2% faster energy, up to 5 times. Ascended: 7% damage. (Astra: 5% energy was about 35 points, as it feeds itself.) | About 25.3 of 24; a guess | Data |
| A11 | Athena (Divine Fighter) | Each attack sends a sword at a random enemy for 30% | Every hero takes 2.5% less damage (her aegis, halved: 5% alone was 33 points by KIT_PLAN's defense rule). **Wisdom:** when another hero uses its ultimate, a golden sword strikes the enemy at the back for 110% of her attack (the back, so it isn't Fault Line's). | 31.5 of 32 | Data |
| A12 | Infinity Mad Robot (Divine Fighter) | Every 5th attack hits every enemy in place; Regen 1% | **Gem Wheel:** his attacks turn the wheel, one gem each in turn: Power (50% more damage), Space (40% to every other enemy in place), Reality (Blind 15%, 2 s), Soul (he heals 3% of his max HP), Time (Slow 15%, 2 s), Mind (5 energy). His ultimate picks a random stone already; this ties the kit together. | 33.4 of 32 (now 32.4) | Data: six blocks, every 6th attack with offsets |
| A13 | Mpaku (Rare Tank) | Every 5th attack slams the others for 70%: a damage passive on a Tank | **Gorilla Grip:** when an enemy hits him, 15% of the time he grabs it: Stunned 1 s (on a boss its special is pushed back). Ascended: 20%. | 10.8 of 12 (now 11.6) | Data: a chance on a hit |
| A14 | Green Imp (Legendary Range) | Every 5th shot is a pumpkin bomb on every enemy in place | **Goblin Formula:** when a Poisoned enemy falls, its gas spreads: every enemy in place is Poisoned (1.5% of max HP a second, 4 s). 15% more to Poisoned enemies (kept). Ascended: 2%. | 12.1 for 13.5 | Data (Wildfire's block, for Poison) |
| A15 | Hellene (Mythic Range) | 15% more to Withering enemies (Death Monger's feed) | Her blade when an enemy falls (150%, kept) also makes the enemy it hit Moonless 8% for 2 s (it can't heal). Moonless's first passive. Ascended: the blade deals 175% (200% was over the ceiling). | 27.5 of 24; ascended 30.9 of 28 | Engine: the wound goes on the enemy the blade hit ("Struck") |
| A16 | Onslay (Divine Range) | Every enemy deals 7% less damage (the 6th "less damage" aura) | **Psionic Dread:** while he stands, an enemy in Despair can't charge its special at all (Despair works as a Seal). His ultimate deals 8% more (kept). Every Despair kit and pet feeds it. | About 22 for ~21; a guess (other heroes' Despair) | Engine: a rule (Despair also Seals) |

### B. Hero ultimates (14)

| # | Hero | Twin of | Proposed | Price | Build |
|---|---|---|---|---|---|
| B1 | Magika (Legendary Fighter) | Senti Robot: every enemy in place, Armor break 20%, Sealed 3 s | **Limbo Step:** drops the enemy with the most HP into Limbo (held 2 s), then cuts it as it falls out: 8x attack, Sealed 4 s; the Soulsword cuts the other enemies in place for 2x. Ascended: 9x, Sealed 5 s, 2.5x. | 17.2 of 16.5; ascended 19.5 of 18.5 | Data |
| B2 | Agent Hero (Rare Fighter) | Electric (lightning along the line, a stun), and the "every enemy held" group | **Widow's Line:** swings on her grapple to the back enemy: 5x attack, stunned 1.5 s; her batons shock every enemy in place for 1.5x. Feeds her passive (baton strikes on Stunned enemies). Ascended: 5.5x, 1.8 s, 1.8x. | 12.5 of 12; ascended 14.5 of 14 | Data |
| B3 | Jugg Titan (Legendary Tank) | Rino's charge, and the "every enemy held" group | **Unstoppable Charge:** charges through the whole line to the back: 2x to every enemy in place and 4x more to the back one; he takes 40% less damage (Guard) for 5 s. Nothing stops him, and he stops no one. Ascended: 2.5x. | 15.9 of 16.5; ascended 17.4 of 18.5 | Data |
| B4 | Cross Skeleton (Rare Fighter) | Arrow Hero: the front enemy, a splash behind it, Burn (both Rare) | **Detonator Punch:** punches a charge onto the front enemy (4x attack); 2 s later it blows: 2.5x to every enemy in place. Ascended: 5x, then 3x. | 11.5 of 12; ascended 14.0 of 14 | Engine: a delayed hit |
| B5 | Red Skeleton (Rare Range) | Cowseye: several hits, each on the enemy with the least HP (both Rare Range) | **Cube Surge:** three Cube beams at the enemy with the most HP (2x each), and he gives the order: every hero deals 20% more damage (Might) for 4 s. A Range hero who leads. Ascended: four beams. | 11.2 of 12; ascended 13.2 of 14 | Data |
| B6 | Gamble (Epic Range) | Death Monger and Green Imp: projectiles at random enemies, each with damage over time | **Royal Flush:** five charged cards of 2x at random enemies, each a random suit: hearts heal the hero with the least HP 4%, diamonds break armor 15% for 3 s, clubs Burn, spades deal double. Ascended: six cards. | 13.6 of 14; ascended 16.4 of 16.5 | Engine: a random rider on each hit (Red Witch's random curse, per card) |
| B7 | Green Imp (Legendary Range) | The same as Gamble | **Pumpkin Bomb:** one big pumpkin bomb on the back enemy, 10x attack, and its gas cloud Poisons every enemy in place (2% of max HP a second, 6 s). Feeds A14. Ascended: 11x, 2.5%. | 15.4 of 16.5; ascended 17.8 of 18.5 | Data |
| B8 | Bosspin (Epic Tank) | Mpaku: the front enemies, Weaken 20%, a Taunt | **Kingpin's Crush:** grabs the front enemy and hurls it through the line: 4x to it, and it lands Stunned 1.5 s (on a boss its special is pushed back); every enemy behind it takes 2.5x; he Taunts for 4 s. No Weaken, which Mpaku's slam has. Ascended: 5x, Stunned 2 s, 3x. | 13.6 of 14; ascended 16.6 of 16.5 | Data |
| B9 | Beasto (Rare Tank) | Angry Hero: a hit, a Taunt and Guard on himself | As Bounding Fury, but Beast is agile: he dodges 20% of attacks for 4 s instead of Guard 30% (worth the same points). Fits Bounce Back, also a dodge. | 12.6 of 12 | Engine: a dodge buff from an ultimate (the passive engine has it) |
| B10 | Shield Hero (Epic Tank) | Giant Buster: the front enemies and Guard on the team | **Shield Charge:** charges the front enemies for 2x, the front one stunned 1 s, and he signals the advance: every hero attacks 15% faster (Haste) for 4 s. Haste, not Might, which Red Skeleton (B5) and Laser Eye (A8) give. Ascended (Avengers Assemble): 2.5x, Haste 18%. | 13.6 of 14; ascended 16.2 of 16.5 | Data |
| B11 | Mind Professor (Mythic Range) | The "every enemy held" and Despair groups | **Mind Lock:** takes over the minds of the two enemies with the most HP: for 3 s they attack their own side; every enemy in place Despairs 20% for 4 s. On a boss it's a hold: its special is pushed back. Ascended: 3.5 s, Despair 25% for 5 s. | 21.0 of 21 (their hits on each other are a guess); ascended 26.7 of 24.5 | Engine: turning an enemy |
| B12 | Symbiote Father (Divine Fighter) | Gauntlet Titan and Onslay: the screen and Despair | **King in Black:** as now, but the darkness blinds instead: Blind 35% for 5 s. | 30.0 of 28 (now 30.7) | Data |
| B13 | Gauntlet Titan (Divine Tank) | Crisis (the screen, then team Guard), and the Despair group | **Snap:** half the enemies on the screen (rounded up, the ones with the most HP first) lose half their HP (an Elite a quarter, a Boss a tenth); every hero takes 30% less damage (Guard) for 5 s. | About 24.8 of 28; a guess (it grows with the waves) | Engine: losing a share of HP |
| B14 | Sorcerer Hero (Mythic Support) | Jean Gravy: a team heal, the fallen rise | **Time Loop:** time turns back 5 s for the heroes: each one's HP goes back to what it was then (if that was more), the heroes who fell in those 5 s are back, and every other hero gets 10 energy. Ascended: 16 energy. | About 21.8 of 21; ascended 24.5 of 24.5 | Engine: each hero's HP 5 s ago |

### C. Pet skills (6)

| # | Pet | Now | Proposed | Price |
|---|---|---|---|---|
| C1 | Baby Trunk (Legendary Defense) | A Shield and Guard on every hero | **Root Wall:** roots hold every enemy in reach for 1 s, and every hero regenerates 2% of its max HP a second for 7 s. | 13.0 of 13.6 |
| C2 | Cosmoze (Legendary Defense) | Shields on every hero | **Psi-Push:** lifts the back enemy in reach for 2 s, and a psychic wave Weakens every enemy on the screen 30% for 4 s. (Not Baby Trunk's opening: one target, then the screen.) | 12.6 of 13.6 |
| C3 | Behemoth (Mythic Defense) | Two Shields and Guard on every hero | **Spiked Plating:** two phases: its plates close over the team (Guard 50% for 2 s), then open into spikes (Reflect 60% for 8 s). (Together, Guard cut what Reflect sends back.) | 16.1 of 17.6 |
| C4 | Throggy (Mythic Support) | 15 energy and Haste 18% (Locky's and Toothhustler's) | **Thunder Croak:** lightning strikes every enemy on the screen for 2x, and every hero gets Haste 20% for 5 s. Its passive keeps the energy. | 15.9 of 17.6 |
| C5 | Pizza Dog (Rare Support) | A team heal, energy and Regen 1% (Phoenix's, smaller) | **Slice Service:** slices go to the two heroes with the least HP: each heals 20% of its max HP and regenerates 2.5% a second for 4 s. | 7.5 of 8.0 |
| C6 | Hell Dino (Mythic Attack) | Every enemy, Burn, Seal (Locked's Burn, Ground's Seal) | **Furnace Roar:** 4x attack on every enemy on the screen, and the roar cracks their armor: Armor break 20% for 4 s. | 18.9 of 17.6 |

All data (pet skills take any status), except C5: a new pet step target, "MostHurt" with a count
(the heroes with the least HP left as a share of their max HP), built.

### D. Gear (17 passives, 6 abilities)

The owner's answer to question 1: a hero's own gear complements the hero, it doesn't copy it. So
besides D1 to D9, Astra and Claude redid every other piece that echoed its hero (D10 to D19) and
four more abilities.

| # | Piece | Now | Agreed | Price |
|---|---|---|---|---|
| D1 | Reinforced Tactical Armor (Epic) | **Last Plate:** Corve Glavius's passive | The first time each wave it drops below 30% HP, a plate breaks off and strikes the front enemy for 0.35x attack, and it gets Guard 15% for 3 s. (Not Cross Skeleton's blast on every enemy.) | 7.5 of 7.5 |
| D2 | Tactical Helmet (Rare) | **Radio Check:** Shukri's passive | Every 8 s it calls a target: the enemy with the most HP takes 12% more damage (Armor break) for 3 s. | 5.2 of 5 |
| D3 | Cowseye's Adamantium Sai (Mythic) | **Pin Down:** Corve's same-target stack, and Combat Knife's crit Wither | Its crits pin the target: Slowed 30% and Armor broken 10% for 2 s. | 13.2 of 15 |
| D4 | Jobmaster's Sword (Epic) | **Copycat:** Job Master's own passive | **Parry:** when it's hit (at most once every 4 s), its next attack that lands Weakens the target 13% for 2 s. (Job Master's own passive already empowers his next attack.) | 7.6 of 7.5 |
| D5 | Rino's Horn (Legendary) | **Headlong:** Rino's own passive | **Thick Hide:** the first hit it takes each wave deals half damage and gives it 12 energy. (The opening Stun stays Rino's.) | 10.9 of 11 |
| D6 | Electric's Lightning Core (Mythic) | **Chain Lightning:** Seismic Hammer's passive again, and Electric's ultimate's name | **Arc Relay:** when any hero uses its ultimate, lightning jumps to three random enemies, 0.3x attack each (the same one can be hit twice). Fits Electric, whom ultimates charge. | 14.6 of 15 |
| D7 | Titanium Plating (Rare) | **Panel Reset:** Mafia Suit's trigger (when hit, at most once every 6 s) | At each wave start and every 10 s, its panels reset: a Shield of 3% of its max HP. | 5.3 of 5 |
| D8 | Electric's Lightning Core, ability | **Grid Restart:** Nicholas Furios's Field Orders | **Circuit Breaker:** the core discharges into the enemy with the most HP: 3.5x attack and Sealed 4 s; every other hero gets 8 energy. No ability Seals yet. | 8.3 of 7.5 |
| D9 | Rino's Armored Exoskeleton, ability | **Brace for Impact:** Giant Buster's ultimate without the damage | **Spiked Plates:** for 5 s he Taunts and takes 30% less damage (Guard), and every hero sends 40% of the damage it takes back (Reflect). | 10.4 of 9.4 |
| D10 | Cowseye's Throwing Cards | Cowseye's own trick | **Stacked Deck:** when an enemy it hit falls, +11% crit chance for 4 s. | 11 of 11 |
| D11 | Cold Soldier's Bionic Arm | Cold Soldier's own trick | **Bullet Catch:** when a ranged enemy's shot lands, half the time the arm catches it: half damage, and it throws it back for 1.5x attack. | 14.0 of 15 |
| D12 | Zapper's Vibro-Gauntlets | Zapper's own trick | **Resonance:** for 5 s after its ultimate, it attacks 21% faster. | 10.9 of 11 |
| D13 | Stinger's Mechanical Tail | Stinger's own trick | **Nerve Drain:** each crit Seals its target for 3 s and heals it 3% of its max HP. | 11.1 of 11 |
| D14 | Dr Squid's Mechanical Arms | Dr Squid's own trick | **Extra Hands:** the first time it's hit each wave, it Taunts for 3 s and regenerates 2.5% of its max HP a second for 4 s (it draws attacks into his Eight Limbs). | 14.4 of 15 |
| D15 | Enigma's Illusion Helmet | Enigma's own trick | **Wrong Silhouettes:** its ultimate ends one debuff on it and gives it 10% dodge for 5 s (it feeds the Projector's dodge trigger). | 11.5 of 11 |
| D16 | Mister Positive's Dark Energy Blade | 15% Despair on a crit, now A2's own | **Negative Edge:** its first attack on each enemy Weakens it 15% for 3 s. | 10.9 of 11 |
| D17 | Red Skeleton's Command Coat | Might, now B5's own (the stronger one would swallow it) | **Field Directive:** when it uses its ultimate, every other hero gets 6 energy. | 12.2 of 11 |
| D18 | Stinger's Armored Suit | Stinger's own trick | **Carapace Snap:** every 4th hit it takes strikes the attacker for 0.4x and Slows it 10% for 2 s. | 7.5 of 7.5 |
| D19 | Enigma's Holographic Projector | Enigma's own trick | **Mirror Trick:** after it dodges, the attacker gets a random curse for 3.5 s: Armor break 20%, Slow 25% or Moonless 20%. | 7.5 of 7.5 |

Four more abilities, so they aren't their heroes' ultimates:

| Piece | Agreed ability | BP |
|---|---|---|
| Bosspin's Energy Cane | **Protection Racket:** a team Shield of 8%, and every enemy in place Sealed 4 s. Cooldown 22 s. | 8.4 of 8.25 |
| Cold Soldier's Bionic Arm | **Dead-Stop Piston:** a Shield of 10% on itself; the front enemy takes 3x and Armor break 20% for 3 s. Cooldown 18 s. | 6.7 of 6.75 |
| Dr Squid's Mechanical Arms | **Four-Point Lock:** four strikes of 1.6x, front and back in turn; both are Slowed 15% for 4 s. Cooldown 24 s. | 9.0 of 9 |
| Green Imp's Glider | **Buzzsaw Flyby:** sweeps every enemy in place for 2x, then Haste 20% for 3 s on itself. Cooldown 20 s. | 7.5 of 7.5 |

All data. The abilities wait for the ability runtime (`GEAR_PLAN.md`, "What the engine needs").

### E. Names used twice

| Name | Used by | Proposed |
|---|---|---|
| Hold the Line | HYDRA Combat Helmet's passive, Invincible Dog's skill, the old Tank stand-in | The helmet's becomes **Dig In** |
| Unstoppable | Jugg Titan's passive, Rino's Armored Exoskeleton's passive | The armor's becomes **Armor Plated** |
| Chain Lightning | Electric's ultimate, Electric's Lightning Core's passive | The core's becomes **Arc Relay** (D6; Live Wire is a gear material's name) |
| Aftershock | Seismic Hammer's passive, Zapper's ascended ultimate | The hammer's becomes **Tremor** |
| Overload | Electric's ascended ultimate (Chain Lightning: Overload), D8's first name | D8 becomes **Circuit Breaker** |

### Kept on purpose

- **The synergy families** (`KIT_PLAN.md`, "Synergies"): Stinger and Symbiote Vigilante both Poison
  on hit, Death Monger and Flame Hero both deal 15% more to their own effect. Families are meant to
  share.
- **Signature extra hits:** Thunder Hero's hammer, Ring Hero's rings, Shield Hero's shield, Arrow
  Hero's trick arrows, Akoya's pierce, Magika's discs and Zapper's vibro-blast are what those heroes
  are.
- **Tanks that Taunt** (9 of 20 Tank ultimates): that's a Tank's job. Only the twins change (B3, B8,
  B9).
- **Pet passives:** a team stat, by rule.
- **Hero pieces** were left for the owner (question 1). The answer was to complement the hero, so
  they changed too (D10 to D19).

### After the proposals

| What | Now | After |
|---|---|---|
| Hero passives: each attack also hits one more enemy | 6 | 1 (Zapper) |
| Hero passives: every Nth attack hits every enemy in place | 10 | 7 (and one of Infinity Mad Robot's six gems) |
| Hero passives: "the heroes take less damage" auras | 6 | 5 |
| Hero passives using Reflect, Moonless or Seal | 0 | 3 (Stretchy, Hellene, Senti) |
| Divine passives that are common clauses put together | 4 | 1 (Athena keeps her aura and an extra hit, on a new trigger) |
| Ultimates holding every enemy | 12 | 9 |
| Divine ultimates that Despair the screen | 3 | 1 (Onslay, whose passive now feeds on it) |
| Defense pets that are a Shield or Guard | 6 of 7 | 4 of 7 (Behemoth's is mostly Reflect now) |
| Support pets that give energy | 6 of 7 | 4 of 7 |
| Shields across heroes, pets and gear | 22 | 17 |
| Gear that copies a hero's passive word for word | 4 | 0 |
| Names used twice | 4 | 0 |

## The owner's answers (2026-12-12)

1. **A hero's own gear:** it complements the hero, it doesn't copy it (D4, D5 and D10 to D19).
2. **New mechanics:** build them all, B14 too ("yes go with them").
3. **The class menus:** removed, not widened: "We want to award variety and creative. Most heroes if
   not all are unique afterall." `KIT_PLAN.md`'s class-design section says so.

## Status

- **Kits** (`tools/kits/kits_*.py`, `KIT_PLAN.md`): all the A and B changes, checked with
  `kits.py check`.
- **Gear** (`gear_plan.py`, `GearDefinitions`, `GEAR_PLAN.md`): the 17 passives and the three
  renames are in the game. The six abilities are in the plan; they wait for the ability runtime.
- **Pets** (`pet_plan.py`, `PetDefinitions`, `PET_PLAN.md`): the six skills are in the game, with the
  new "MostHurt" pet step target for Pizza Dog.
- **Passive drafts** (`PassiveDrafts.luau`): the 16 A passives. Nothing in the game reads the drafts
  until each hero's class batch moves them into `HeroDefinitions`.
- **Engine, built** (`Passives`, `PassiveRunner`, `BattleSim`): Execute (A1), getting back up
  `uses` times a battle (A3), the one revive path (`PassiveRunner.reviveHero`, which Phoenix uses
  too), a reflect aura (A4; the stronger of it and a Reflect effect counts), a block `label` and the
  "Nth of every N attacks" text (A12), "Struck" (A15's Moonless on the enemy the blade hit) and
  DespairStops (A16).
- **Tested in Studio** (headless fights in a playtest's server, 2026-12-12):
  - all 88 drafts on their heroes at once, with pets: 22 battles, no errors;
  - Annihilate fells every non-boss enemy left under 12% and never the boss;
  - Deathpool gets back up twice, then stays down;
  - the reflect aura sends back about 15%, and next to Behemoth's 60% the stronger counts;
  - with Onslay standing, an enemy in Despair doesn't charge its special at all (half speed without
    him);
  - Hellene's Moonless always lands on the enemy her blade hit;
  - the gem wheel fires each gem on its own attack, quietly;
  - Pizza Dog's slices reach the two heroes with the least HP share; the other five skills do what
    they say;
  - every gear piece worn in 27 battles, no errors, and the changed passives each do their effect;
  - the menu text of the 16 drafts and the six skills reads right.
- **Engine, not built yet:** the ultimate parts (the queue of later hits for B1 and B4, B6's suits,
  B9's dodge, B11's Charm, B13's HP-share loss, B14's HP history). The new ultimates aren't in the
  game yet; each part comes with its hero's class batch (`HERO_KITS.md` step 2), tested in real fights
  as well as the TEST LAB, whose dummies never attack or fall.
