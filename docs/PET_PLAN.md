# Pet plan: passives and skills

Claude's plan for the 25 pets' passives and skills (2026-12-12). The owner took the pets off Codex and
gave them to Claude, passives and skills both. This plan replaces those parts of Codex's design (the
table in `docs/PETS.md` and `docs/PET_CONCEPTS.md`). Codex's looks stay: every skill keeps its scene,
its sheet pieces and its comic word. **Nothing in it is built yet.** The game still runs Codex's
numbers.

The numbers are in `tools/pets/pet_plan.py`:
- `python tools/pets/pet_plan.py` checks every pet against its budget.
- `python tools/pets/pet_plan.py doc` also rewrites this file's generated parts.

## Decided

1. **Claude designs the pets,** passives and skills, as it does the hero kits and gear (owner,
   2026-12-12: "Claude").
2. **Both passives and skills are redone** (owner: "Passives and skills"), even where the Rare
   batch's skills are built.
3. **Every stat in the game is used.** The pets' passives gave six stats; CRIT DMG, SPECIAL, LIFESTEAL
   and DODGE weren't on any pet (the owner: "same thing goes for pets").
4. **The plan is approved** (owner, 2026-12-12: "Approve it").
5. **Settled before** (owner, 2026-12-10, `docs/PETS.md`), unchanged:
   - one equipped pet;
   - a passive that is a team stat for the whole battle;
   - a skill that fires by itself;
   - grades D to S;
   - eggs only drop.

## What changes

- **One price list for heroes, gear and pets.** Codex priced pet skills in "units" from a small table,
  in which energy and team speed-ups were cheap. By the kit plan's price list (what the hero ultimates
  and the gear use), the old skills ranged from half their budget to more than twice it:
  - **The Support pets were far over:**
    - Locky: 40.8 energy to every hero every 12 s, 2.2 times its budget;
    - Throggy: 2.0 times;
    - Lila: 1.9 times;
    - Alliloki and Toothhustler: 1.7 times;
    - Phoenix: 1.6 times, before its revive.
  - **Most Attack and Defense pets were under:**
    - Hell Dino 0.50, Allyoth 0.52, Locked 0.55;
    - Jeffy and Fenris 0.56;
    - Fon Fong Fan 0.65;
    - Cosmoze and Behemoth 0.75.

  Now every pet is within 5% of its budget. Support pets give less energy and speed, and Attack and
  Defense pets hit and shield harder.
- **Passives use every stat,** where each fits the pet:
  - CRIT DMG: Ant Tony's stings, Morris's quills, Fenris and Fon Fong Fan;
  - SPECIAL (ultimate damage): Lila, Locky, Throggy and Phoenix, the pets that power ultimates;
  - LIFESTEAL: Pizza Dog's food, Jeffy's snacks and Allyoth's gulp;
  - DODGE: Batty the ghost, Alliloki the trickster and the Geese.

  A passive is still worth the same points as before. The battle already reads all ten stats from a
  pet's passive, so this is data only.
- **Skills use the game's newer effects** where they fit:
  - Seal (Ground, Geese, Hell Dino);
  - Despair (Alliloki, Allyoth);
  - Moonless (Morris);
  - Slow (Ant Tony, Fenris, Fon Fong Fan);
  - Might (Lila), Guard (Behemoth and the Defense pets) and Regen (Pizza Dog, Phoenix).

  Pet skills can already give any status effect, so this is data too.
- **Kept as they were:** Batty, Invincible Dog and Grand Protector, which were on budget and right.

## The rules

- **Numbers are at grade S.** The grade scales them from half (quality 0) to all (quality 1), as
  before: strengths scale, counts and seconds don't.
- **A passive** is a stat on every hero for the whole battle, priced in the gear's points
  (`GearConfig.POINT`) on one hero.
  - Its budget is unchanged: Rare 5, Epic 8, Legendary 12, Mythic 16, Secret 20, Divine 25.
  - It may split across two stats.
- **A skill** is priced with the kit plan's price list (`docs/KIT_PLAN.md`, "How a kit is priced").
  "x attack" is the team's average attack.
  - **The budget** (Claude's proposal) is 8 BP for a Rare pet's 15 s skill, times the rarity's step
    as before: Epic 1.3, Legendary 1.7, Mythic 2.2, Secret 2.7, Divine 3.3. A longer cooldown buys
    more in proportion.
  - Each may be up to 15% off its budget either way.
- **Everything else in `docs/PETS.md` holds:**
  - the skill timer;
  - pets can't be hit;
  - a skill fires only when it has something to do;
  - the look standard.

## Pets and hero stats

- **What a pet adds next to a hero of its rarity** (one round, the kit plan's measure: its passive on
  four heroes plus its skill):

<!-- POWER START -->

| Rarity | Pet a round (BP) | A hero of its rarity a round (BP) | Pet against that hero |
|---|---|---|---|
| Rare | 10.8 | 27.6 | 0.39 |
| Epic | 15.4 | 32.7 | 0.47 |
| Legendary | 21.5 | 39.1 | 0.55 |
| Mythic | 28.3 | 51.8 | 0.55 |
| Secret | 35.1 | 63.3 | 0.55 |
| Divine | 43.3 | 76.8 | 0.56 |

<!-- POWER END -->

- A Rare pet is about 0.4 of a Rare hero, and a Legendary or rarer one about 0.55 of a hero of its
  rarity. That's fine for the one sidekick a team has, and eggs rarely give the high rarities.
- **Like gear,** a pet raises every hero alike, so heroes' base stats don't change for it. The story
  re-check (the kit plan's build order, step 6) runs each chapter with a pet of the rarity a player
  there would have.

## Building it

**Built 2026-12-12.** All data, in `PetDefinitions`:
- each pet's `passive`;
- each skill's steps;
- its `text` for the menus.

The one engine change: when Phoenix revives a hero, the standing heroes still get the step's Regen
(`BattleSim.runPetStep`). Before, the revive's heal and energy replaced the whole step.

**Tested in Studio** (headless fights in a playtest's server):
- all 25 pets fire their skills with no errors;
- their passives reach the heroes, energy and attack speed included;
- the menu text fills in with no leftover `{...}`, at grade S and at grade D;
- on wave 25 and wave 60, every new effect lands: Seal, Despair, Moonless, Slow, Weaken, Regen and
  Might;
- Phoenix revived a fallen hero twice.

On wave 1, a big hit (Geese, Hell Dino, Allyoth) kills its targets before the Seal or Despair that
follows it, so those effects only show against enemies tough enough to live through the hit. That's
as planned: the price list counts them that way.

Not seen yet: the skills in the TEST LAB with their scenes on screen.

The Rare batch's scenes stay. What a skill adds (a Seal, a Slow, a Regen) shows with the game's
status markers. The other batches' scenes are built as before, five at a time, from Codex's looks
in `docs/PET_CONCEPTS.md`.

## Stat counts

How many pets' passives give each stat, against before.

<!-- COVERAGE START -->

| Stat | Pets | Before |
|---|---|---|
| HP | 7 | 7 |
| ATK | 10 | 11 |
| SPEED | 3 | 8 |
| CRIT | 1 | 6 |
| CRIT DMG | 4 | 0 |
| ENERGY | 6 | 7 |
| SPECIAL | 4 | 0 |
| LIFESTEAL | 3 | 0 |
| DEFENSE | 5 | 5 |
| DODGE | 3 | 0 |

<!-- COVERAGE END -->

## Every pet

<!-- PETS START -->

### Rare

#### Pizza Dog (Support)

- **Why:** Food where it's needed: the variety pass (2026-12-12) took it off Phoenix's team heal; a big slice to the two most hurt heroes instead.
- **Passive** (every hero, all battle): +2% max HP, +1% lifesteal. (5.3 of 5 points.)
- **Skill: Slice Service** (ORDER UP!), every 15 s. Reworked. Slices go to the two heroes with the least HP left (as a share of their max HP): each heals 20% of its max HP and regenerates 2.5% a second for 4 s. (7.5 of 8.0 BP.)
- **Look:** Kept, with slices only to the two most hurt heroes; a warm glow (Regen) stays on them.

#### Ant Tony (Attack)

- **Why:** Stings that land hard (crit damage), and a swarm that slows the line.
- **Passive** (every hero, all battle): +2% attack, +6% crit damage. (5.0 of 5 points.)
- **Skill: Buzz Brigade** (BZZZ-ZIP!), every 15 s. Retuned. Three 0.4x attack stings on every enemy in reach; each is Poisoned (1% of its max HP a second, 4 s) and Slowed 15% for 3 s. (8.3 of 8.0 BP.)
- **Look:** Kept; the swarm stays on them a moment (Slow).

#### Lila (Support)

- **Why:** The team's heartbeat: its 22.5 energy each was 1.9 times its price; now ultimates come sooner and hit harder, and the beat pumps them up.
- **Passive** (every hero, all battle): +3% energy gain, +2% ultimate damage (special). (5.0 of 5 points.)
- **Skill: Heart Sync** (BEEP-BEAT!), every 15 s. Retuned. Every hero gets 8 energy, heals 2% of its max HP and gets Might 10% for 4 s. (8.4 of 8.0 BP.)
- **Look:** Kept; the heartbeat pulse turns red on the heroes (Might).

#### Toofs (Defense)

- **Why:** Kept as it was, a bigger shield to fit the new price.
- **Passive** (every hero, all battle): +5% max HP. (5.0 of 5 points.)
- **Skill: Spare Wheels** (HUB-LOCK!), every 15 s. Retuned. A Shield of 13% of max HP on every hero for 6 s. (7.8 of 8.0 BP.)
- **Look:** Kept.

#### Ground (Attack)

- **Why:** The long stun was over the price and bosses shrug holds off now; a short stun and a Seal still stop them.
- **Passive** (every hero, all battle): +5% attack. (5.0 of 5 points.)
- **Skill: Feedback Bark** (KRRR-EEP!), every 15 s. Reworked. 0.6x attack and a 0.6 s Stun on every enemy in reach, and the feedback Seals them for 3 s (no specials). (8.1 of 8.0 BP.)
- **Look:** Kept; a static crackle stays on the enemies (Seal).

### Epic

#### Morris (Attack)

- **Why:** Quills that stick: the back enemy can't heal and takes more from everyone.
- **Passive** (every hero, all battle): +3.2% attack speed, +8% crit damage. (8.0 of 8 points.)
- **Skill: Quill Drop** (FUFF-THUNK!), every 15 s. Retuned. Three 2.5x attack quills on the back enemy in reach; it Withers (10% of attack a second, 4 s) and is Moonless for 5 s (20% more damage taken, no healing). (10.2 of 10.4 BP.)
- **Look:** Kept; the quills stay stuck in the enemy (Moonless).

#### Batty (Defense)

- **Why:** A ghost: the team is harder to hit (dodge), and the skill already fit.
- **Passive** (every hero, all battle): +2.4% dodge, 1.2% less damage taken. (8.0 of 8 points.)
- **Skill: Ghost Step** (FOOOF!), every 15 s. Kept. Every enemy on the screen is Blinded 25% for 6 s. (10.7 of 10.4 BP.)
- **Look:** Kept.

#### Invincible Dog (Defense)

- **Why:** On budget and right for it.
- **Passive** (every hero, all battle): +6% max HP, 1.2% less damage taken. (8.0 of 8 points.)
- **Skill: Hold the Line** (STAY BACK!), every 10 s. Kept. Every hero takes 26% less damage (Guard) for 4 s. (6.8 of 6.9 BP.)
- **Look:** Kept.

#### Toothlasher (Attack)

- **Why:** The right idea; a harder ram.
- **Passive** (every hero, all battle): +6% attack, +1% crit chance. (8.0 of 8 points.)
- **Skill: Ram Check** (KLOK!), every 12 s. Retuned. 5x attack on the front enemy in reach, and its armor breaks 20% for 5 s. (8.2 of 8.3 BP.)
- **Look:** Kept.

#### Toothhustler (Support)

- **Why:** The team speed-up (39% for 5 s) was 1.7 times its price; 22% fits.
- **Passive** (every hero, all battle): +4% energy gain, +3.2% attack speed. (8.0 of 8 points.)
- **Skill: Rainbow Relay** (GO-GO-GO!), every 15 s. Retuned. Every hero gets Haste 22% for 5 s. (10.2 of 10.4 BP.)
- **Look:** Kept.

### Legendary

#### Jeffy (Attack)

- **Why:** A biter that was under its price (0.56): bigger bites, and it shares the snack (lifesteal, a heal).
- **Passive** (every hero, all battle): +8% attack, +1.2% lifesteal. (12.0 of 12 points.)
- **Skill: Snack Attack** (CHOMP-CHOMP!), every 15 s. Retuned. A 7x attack bite on the enemy in reach with the least HP, then a 4x bite on the one with the least HP then; the snack heals every hero 5% of its max HP. (13.5 of 13.6 BP.)
- **Look:** Kept; crumbs of green light fall on the heroes as they heal.

#### Alliloki (Support)

- **Why:** A trickster: its skill (25.5 energy each and a Blind) was 1.7 times its price; the trick now makes the enemies fight worse.
- **Passive** (every hero, all battle): +8% energy gain, +1.6% dodge. (12.0 of 12 points.)
- **Skill: Look Over There** (PSST!), every 15 s. Reworked. Every hero gets 10 energy, and every enemy on the screen Despairs 15% for 5 s (deals 15% less, and its special charges at half speed). (13.8 of 13.6 BP.)
- **Look:** Kept; the trick's green smoke hangs on the enemies (Despair).

#### Baby Trunk (Defense)

- **Why:** A young tree: roots that hold the line and sap that mends the team. The variety pass (2026-12-12) took it off Shields and Guard, which six of the seven Defense pets gave.
- **Passive** (every hero, all battle): +12% max HP. (12.0 of 12 points.)
- **Skill: Root Wall** (TWIG-LOCK!), every 15 s. Reworked. Roots burst up and hold every enemy in reach for 1 s, and every hero regenerates 2% of its max HP a second for 7 s. (13.0 of 13.6 BP.)
- **Look:** New: roots burst from the ground and wrap the enemies in reach; green leaves glow on the heroes (Regen).

#### Locked (Attack)

- **Why:** The right idea, under its price (0.55); hotter breaths.
- **Passive** (every hero, all battle): +8% attack, +3.2% attack speed. (12.0 of 12 points.)
- **Skill: Bellows Breath** (FUFF-FWOOSH!), every 15 s. Retuned. Two breaths on every enemy in reach: 1.2x attack, then 2.4x and Burn (15% of attack a second, 5 s). (13.1 of 13.6 BP.)
- **Look:** Kept.

#### Locky (Support)

- **Why:** 40.8 energy to every hero every 12 s was 2.2 times its price; 18 fits, and the passive now powers ultimates up (special).
- **Passive** (every hero, all battle): +6% energy gain, +6% ultimate damage (special). (12.0 of 12 points.)
- **Skill: Pocket Outlet** (PLUG IN!), every 12 s. Retuned. Every hero gets 18 energy. (10.8 of 10.9 BP.)
- **Look:** Kept.

#### Cosmoze (Defense)

- **Why:** A space dog with telekinesis: the variety pass (2026-12-12) took it off Shields; it pushes the enemies around instead, on other targets than Baby Trunk's roots.
- **Passive** (every hero, all battle): +8% max HP, 2.4% less damage taken. (12.0 of 12 points.)
- **Skill: Psi-Push** (PSI-CLICK!), every 15 s. Reworked. Telekinesis lifts the back enemy in reach for 2 s, and a psychic wave Weakens every enemy on the screen 30% for 4 s. (12.6 of 13.6 BP.)
- **Look:** New: a violet glow lifts the back enemy off its feet; a psychic ring ripples out over the screen.

### Mythic

#### Geese (Attack)

- **Why:** Thieves: the team slips away (dodge), and they steal the big enemy's special.
- **Passive** (every hero, all battle): +12% attack, +1.6% dodge. (16.0 of 16 points.)
- **Skill: Grab Bag** (YOINK-SNAP!), every 15 s. Retuned. 13x attack on the enemy in reach with the most HP; it's Weakened 30% for 5 s and Sealed for 4 s (the geese run off with its special). (17.4 of 17.6 BP.)
- **Look:** Kept; the geese flap off with a glowing bundle (Seal).

#### Throggy (Support)

- **Why:** A thunder frog: its passive keeps charging ultimates (energy gain); the variety pass (2026-12-12) gave the skill the storm instead of more energy, which six of the seven Support pets gave.
- **Passive** (every hero, all battle): +10% energy gain, +6% ultimate damage (special). (16.0 of 16 points.)
- **Skill: Thunder Croak** (KA-CHARGE!), every 15 s. Reworked. Lightning strikes every enemy on the screen for 2x attack, and every hero gets Haste 20% for 5 s. (15.9 of 17.6 BP.)
- **Look:** Kept: the hammer's charge, now croaked up into the sky; the lightning comes down on the enemies.

#### Fenris (Attack)

- **Why:** Wolves hamstring their prey; it was under its price (0.56).
- **Passive** (every hero, all battle): +12% attack, +8% crit damage. (16.0 of 16 points.)
- **Skill: Two-Wolf Hunt** (GRR-RAAH!), every 15 s. Retuned. 6x attack on the front enemy in reach and 6x on the back one (one enemy alone takes both); each Withers (12% of attack a second, 4 s) and is Slowed 30% for 4 s. (18.2 of 17.6 BP.)
- **Look:** Kept; the bitten enemies limp (Slow).

#### Hell Dino (Attack)

- **Why:** A roar that cracks armor, so the team hits harder: the variety pass (2026-12-12) took it off Locked's Burn and Ground's Seal.
- **Passive** (every hero, all battle): +16% attack. (16.0 of 16 points.)
- **Skill: Furnace Roar** (BRAAARR!), every 15 s. Reworked. 4x attack on every enemy on the screen, and the roar cracks their armor: Armor break 20% for 4 s. (18.9 of 17.6 BP.)
- **Look:** Kept; the enemies' outlines crack orange (Armor break).

#### Behemoth (Defense)

- **Why:** Armor that bites back: the variety pass (2026-12-12) took it off Shields; two phases, a short wall and then long spikes.
- **Passive** (every hero, all battle): +10% max HP, 3.6% less damage taken. (16.0 of 16 points.)
- **Skill: Spiked Plating** (KLIK-KLANK!), every 15 s. Reworked. Its plates close over the team: every hero takes 50% less damage (Guard) for 2 s. Then they open into spikes: every hero sends 60% of the damage it takes back at its attacker (Reflect) for 8 s. (16.1 of 17.6 BP.)
- **Look:** New: grey plates snap shut over the heroes, then flip open into spikes.

### Secret

#### Grand Protector (Defense)

- **Why:** On budget and right for it.
- **Passive** (every hero, all battle): +12% max HP, 4.8% less damage taken. (20.0 of 20 points.)
- **Skill: Breakwater** (HUSH-WHOOM!), every 15 s. Kept. Every hero takes 48% less damage (Guard) for 3 s, then 30% less for 6 s. (21.1 of 21.6 BP.)
- **Look:** Kept.

#### Fon Fong Fan (Attack)

- **Why:** A martial artist's lattice, under its price (0.65); harder strikes.
- **Passive** (every hero, all battle): +14% attack, +12% crit damage. (20.0 of 20 points.)
- **Skill: Jade Lattice** (KRAK-SPLIT!), every 20 s. Retuned. 10x attack on the enemy in reach with the most HP, whose armor breaks 25% for 5 s; then the lattice cracks through every enemy in reach for 4x and Slows them 20% for 3 s. (29.9 of 28.8 BP.)
- **Look:** Kept; the jade cracks stay glowing under them (Slow).

### Divine

#### Allyoth (Attack)

- **Why:** A god of the deep, under its price (0.52): a storm that breaks their will, and the team feeds (lifesteal).
- **Passive** (every hero, all battle): +18% attack, +2.1% lifesteal. (25.0 of 25 points.)
- **Skill: Stormmouth** (GULP-BOOM!), every 15 s. Retuned. 4x attack on every enemy on the screen, which Despairs 20% for 4 s; then a 6x gulp on the one it hit with the least HP left. (26.9 of 26.4 BP.)
- **Look:** Kept; a dark storm hangs over the enemies (Despair).

#### Phoenix (Support)

- **Why:** Its heal and 49.5 energy each were 1.6 times its price before the revive; the revive now has a fixed 25% and the rest fits.
- **Passive** (every hero, all battle): +15% energy gain, +10% ultimate damage (special). (25.0 of 25 points.)
- **Skill: Second Sunrise** (RISE UP!), every 15 s. Reworked. Every hero heals 20% of its max HP, gets 15 energy and Regen 1% of max HP a second for 5 s. If a hero is down (once a wave), the one who fell last rises with 25% of its max HP. (25.5 of 26.4 BP.)
- **Look:** Kept; the rising sun's glow stays on the heroes (Regen).

<!-- PETS END -->
