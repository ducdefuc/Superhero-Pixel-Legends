# Gear plan: stats, passives and abilities

Claude's plan for the 81 gear pieces (2026-12-12). It covers each piece's stats, its passive, and the
Mythic pieces' abilities. The owner took the gear design off Codex and gave it to Claude. This plan
replaces Codex's design in `docs/GEAR_CONCEPTS.md`, which is kept for the record.

**Built so far** (2026-12-13): the stats, the passives and the abilities in battle, build steps 1 to
3 (see "Build order"), and step 4: the ten abilities' scenes (batches G2 and G3).

The numbers are in `tools/gear/gear_plan.py`:
- `python tools/gear/gear_plan.py` checks every piece against its budget.
- `python tools/gear/gear_plan.py doc` also rewrites this file's generated parts: every piece, the
  abilities, the stat counts and the full-set table.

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
9. **Settled before** (owner, 2026-12-10 and 11, in `GearConfig`):
   - every piece has stats and rolls a grade;
   - a piece's act doesn't make it stronger;
   - POWER UP, LIMIT BREAK, REFORGE and CRAFT work as they are now.

## What changes

- **Stats.** The pieces only gave six stats; CRIT DMG, SPECIAL, LIFESTEAL and DODGE weren't on any
  piece. Now each stat goes where it fits the piece, as "Stat counts" below shows:
  - CRIT DMG: on hammers, blades and fists;
  - SPECIAL: on energy weapons and rings;
  - LIFESTEAL: on the symbiote, the demon mask and the dark blade;
  - DODGE: on light armor, boots, wings and illusions.

  Every piece is still worth 1.3 times its points. A weapon is still mostly attack and an armor mostly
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
  - Each may be up to 15% off its budget either way. All 81 passives and all ten abilities are within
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

- **The power ladder holds in the same gear.** Gear raises a hero by shares (+30% attack), and its
  passives and abilities scale with the wearer's attack. So a Divine hero in a given set is still
  about 2.79 times a Rare hero in the same set. Heroes' base stats don't change for gear: the stats
  step (`kits.py stats`) writes the ladder as it is.
- **What a full set adds,** for a Rare hero against the same hero with no gear, in damage a round
  (the kit plan's measure):

<!-- SETS START -->

| Full set (3 pieces at best S) | At +0 | At +10 | Of that, passives and abilities |
|---|---|---|---|
| Rare | 1.36x | 1.59x | +12% of a round |
| Epic | 1.55x | 1.93x | +18% of a round |
| Legendary | 1.85x | 2.44x | +27% of a round |
| Mythic | 3.02x | 4.19x | +85% of a round |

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

## Stat counts

How many pieces give each stat, against before.

<!-- COVERAGE START -->

| Stat | Weapons | Armor | Accessories | Pieces | Before |
|---|---|---|---|---|---|
| HP | 0 | 28 | 5 | 33 | 34 |
| ATK | 30 | 2 | 5 | 37 | 41 |
| SPEED | 7 | 1 | 4 | 12 | 20 |
| CRIT | 8 | 2 | 6 | 16 | 24 |
| CRIT DMG | 5 | 0 | 4 | 9 | 0 |
| ENERGY | 3 | 3 | 8 | 14 | 23 |
| SPECIAL | 5 | 0 | 5 | 10 | 0 |
| LIFESTEAL | 2 | 2 | 2 | 6 | 0 |
| DEFENSE | 0 | 14 | 3 | 17 | 20 |
| DODGE | 0 | 4 | 4 | 8 | 0 |

<!-- COVERAGE END -->

## Every piece

A ★ marks a piece with an ability (below). "x attack" is the wearer's attack. The price is in points
against the passive's budget.

<!-- ITEMS START -->

### Act 1 · Cowseye

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Baseball Bat | Weapon | Rare | +10% ATK, +6% CRIT DMG | **Sweet Spot.** Each attack has a 20% chance to deal 55% more damage. | 5.0 of 5 |
| Brass Knuckles | Weapon | Rare | +10% ATK, +2.4% SPEED | **Double Tap.** Every 3rd attack strikes its target again for 0.35x attack. | 5.2 of 5 |
| Street Fighter Jacket | Armor | Rare | +10% HP, +1.2% DODGE | **Duck and Weave.** After it dodges, its next attack deals 110% more damage. | 5.0 of 5 |
| Gang Bandana | Accessory | Rare | +3.2% CRIT, +6.5% ENERGY | **Street Cred.** Each enemy it finishes gives it 10 energy. | 5.4 of 5 |
| Reinforced Crowbar | Weapon | Epic | +15% ATK, +2.2% CRIT | **Pry Open.** Its first attack on each enemy breaks its armor 10% for 2 s. | 7.3 of 7.5 |
| Vigilante Vest | Armor | Epic | +15% HP, +2.7% DEFENSE | **Step In.** When another hero drops below 50% HP (once per hero each wave), it Taunts for 3 s and gets Guard 30% for 3 s. | 6.9 of 7.5 |
| Cowseye's Throwing Cards | Weapon | Legendary | +22% ATK, +3.3% CRIT | **Stacked Deck.** When an enemy it hit falls, it gets 11% more crit chance for 4 s. | 11.0 of 11 |
| Cowseye's Mask | Armor | Legendary | +22% HP, +3.3% CRIT | **Center the Sight.** Its first crit each wave: Might 25% for 6 s. | 11.8 of 11 |
| Cowseye's Adamantium Sai ★ | Weapon | Mythic | +30% ATK, +18% CRIT DMG | **Pin Down.** Its crits pin their target: Slowed 30% and Armor broken 10% for 2 s. | 13.2 of 15 |

### Act 2 · Bosspin

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Tommy Gun | Weapon | Rare | +10% ATK, +2.4% SPEED | **Long Burst.** Every 5th attack sprays every enemy in place for 0.2x attack each. | 5.4 of 5 |
| Mafia Suit | Armor | Rare | +10% HP, +1.8% DEFENSE | **Keep It Buttoned.** When it's hit (at most once every 6 s), that hit is halved. | 5.6 of 5 |
| Golden Watch | Accessory | Rare | +5.2% SPEED, +6.5% ENERGY | **On the Minute.** Every 12 s in a fight, it gains 8 energy. | 5.4 of 5 |
| Bodyguard Vest | Armor | Rare | +10% HP, +1.8% DEFENSE | **Under the Jacket.** When another hero drops below 40% HP (once each a wave), that hero gets a Shield of 6% of its max HP. | 4.9 of 5 |
| Enforcer's Knuckles | Weapon | Epic | +15% ATK, +9% CRIT DMG | **Shakedown.** It deals 30% more damage to Elites and Bosses. | 7.5 of 7.5 |
| Syndicate Signet Ring | Accessory | Epic | +9.8% ATK, +9.8% SPECIAL | **Pay Up.** Each enemy it finishes gives every hero 3.5 energy. | 7.6 of 7.5 |
| Bosspin's White Suit | Armor | Legendary | +22% HP, +4% DEFENSE | **Untouchable Entrance.** At the start of each wave: a Shield of 8% of its max HP, and Guard 10% for 3 s. | 10.4 of 11 |
| Bosspin's Diamond Ring | Accessory | Legendary | +7.2% CRIT, +28.6% CRIT DMG | **Diamond Due.** Its ultimate breaks the armor of every enemy in place 10% for 4 s. | 11.6 of 11 |
| Bosspin's Energy Cane ★ | Weapon | Mythic | +30% ATK, +9% SPECIAL | **Collect on Contact.** When an enemy it hit falls, it gains 8 energy and the enemy with the most HP takes 1.2x attack. | 16.2 of 15 |

### Act 3 · Cross Skeleton

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Combat Knife | Weapon | Rare | +10% ATK, +1.5% CRIT | **Find the Seam.** Its crits make the target Bleed (18% of attack a second, 4 s). | 4.9 of 5 |
| Tactical Helmet | Armor | Rare | +10% HP, +1.8% DEFENSE | **Radio Check.** Every 8 s it calls a target: the enemy with the most HP is Armor broken 12% for 3 s. | 5.2 of 5 |
| Riot Shield | Accessory | Rare | +6.5% HP, +3.9% DEFENSE | **Visor Down.** It takes 8% less damage from ranged enemies. | 5.3 of 5 |
| Combat Medic Pouch | Accessory | Rare | +6.5% HP, +6.5% ENERGY | **Field Dressing.** While below 50% HP, it regenerates 1.2% of its max HP a second. | 4.9 of 5 |
| Mercenary Assault Rifle | Weapon | Epic | +15% ATK, +3.6% SPEED | **Three-Round Burst.** Each attack has an 18% chance to fire three 0.35x attack shots at random enemies. | 7.7 of 7.5 |
| Reinforced Tactical Armor | Armor | Epic | +15% HP, +2.7% DEFENSE | **Last Plate.** The first time each wave it drops below 30% HP, a plate breaks off and strikes the front enemy for 0.35x attack, and it gets Guard 15% for 3 s. | 7.5 of 7.5 (a guess: about once a round) |
| Cross Skeleton's Skull Mask | Accessory | Legendary | +14.3% ATK, +28.6% CRIT DMG | **Last Rites.** It deals 40% more damage to enemies below 40% HP. | 11.2 of 11 |
| Cross Skeleton's Exoskeleton | Armor | Legendary | +22% HP, +6.6% ATK | **Load-Bearing Frame.** Each hit it takes: 2% less damage taken until the wave ends (up to 10%). | 11.7 of 11 |
| Cross Skeleton's Power Gauntlets ★ | Weapon | Mythic | +30% ATK, +18% CRIT DMG | **Redline.** At the start of each wave, its next 3 attacks deal 110% more damage. | 14.9 of 15 |

### Act 4 · Jobmaster, Cold Soldier

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| HYDRA Rifle | Weapon | Rare | +10% ATK, +1.5% CRIT | **Tracer Paint.** Its first attack each wave breaks its target's armor 10% for 3.5 s. | 5.1 of 5 |
| HYDRA Combat Helmet | Armor | Rare | +10% HP, +1.8% DEFENSE | **Dig In.** Below 50% HP: it takes 10% less damage. | 5.0 of 5 |
| HYDRA Battle Vest | Armor | Rare | +10% HP, +3% ENERGY | **Rally Plate.** When it uses its ultimate, it gets a Shield of 6% of its max HP. | 4.9 of 5 |
| Officer's Insignia | Accessory | Rare | +6.5% ENERGY, +6.5% SPECIAL | **Chain of Command.** When another hero uses its ultimate, it gains 2.5 energy. | 5.1 of 5 |
| HYDRA Heavy Cannon | Weapon | Epic | +15% ATK, +4.5% SPECIAL | **Bore Charge.** Its ultimate also fires a shell: 0.4x attack to every enemy in place and 0.5x to the enemy with the most HP. | 7.7 of 7.5 |
| Jobmaster's Sword | Weapon | Epic | +15% ATK, +3.6% SPEED | **Parry.** When it's hit (at most once every 4 s), its next attack that lands Weakens its target 13% for 2 s. | 7.6 of 7.5 |
| Jobmaster's Shield | Accessory | Legendary | +8.6% DEFENSE, +5.7% DODGE | **Counter Read.** After it dodges, it strikes the attacker for 1.3x attack and gets a Shield of 6% of its max HP. | 10.7 of 11 |
| Cold Soldier's Mask | Accessory | Legendary | +7.2% CRIT, +5.7% DODGE | **Cold Start.** In the first 5 s of each wave: +10% crit chance and 6% faster attacks. | 11.5 of 11 |
| Cold Soldier's Bionic Arm ★ | Weapon | Mythic | +30% ATK, +7.2% SPEED | **Bullet Catch.** When a ranged enemy's shot lands, half the time the arm catches it: half damage, and it throws it back for 1.5x attack. | 15.3 of 15 |

### Act 5 · Red Skeleton

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| HYDRA Energy Pistol | Weapon | Rare | +10% ATK, +3% ENERGY | **Return Current.** Every 3rd attack gives it 2.5 energy. | 5.6 of 5 |
| Scientist's Goggles | Accessory | Rare | +3.2% CRIT, +13% CRIT DMG | **Weak Point.** Its attacks deal 20% more damage to enemies with a debuff. | 5.5 of 5 |
| Experimental Combat Suit | Armor | Rare | +10% HP, +0.9% LIFESTEAL | **Stress Test.** The first time each wave it drops below 60% HP, it gains 8 energy. | 5.4 of 5 |
| Energy Cell | Accessory | Rare | +6.5% ENERGY, +6.5% SPECIAL | **Charge Ramp.** Each attack: +1% energy gain until the wave ends (up to 8%). | 5.2 of 5 |
| Tesseract-Powered Rifle | Weapon | Epic | +15% ATK, +4.5% SPECIAL | **Overexposed.** Every 5 s, the enemy with the most HP Burns (18% of attack a second, 4 s). | 7.8 of 7.5 |
| Super Soldier Armor | Armor | Epic | +15% HP, +3.6% SPEED | **Powered Joints.** Each hit it takes: +3% attack speed until the wave ends (up to 9%). | 8.1 of 7.5 |
| Super Soldier Serum | Accessory | Legendary | +14.3% HP, +14.3% ATK | **Second Wind Dose.** The first time each wave it drops below 50% HP: it heals 6% of its max HP and gets Haste 10% for 4 s. | 11.3 of 11 |
| Red Skeleton's Command Coat | Armor | Legendary | +22% HP, +6.6% ENERGY | **Field Directive.** When it uses its ultimate, every other hero gets 6 energy. | 12.1 of 11 |
| Tesseract Fragment ★ | Weapon | Mythic | +30% ATK, +9% ENERGY | **Three Bright Faces.** Each attack: +5% damage until the wave ends (up to 20%). | 17.0 of 15 |

### Act 6 · Zapper, Rino

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Steel Sledgehammer | Weapon | Rare | +10% ATK, +6% CRIT DMG | **Ringing Blow.** Its crits Stun their target for 0.4 s. | 5.4 of 5 |
| Industrial Helmet | Armor | Rare | +10% HP, +1.8% DEFENSE | **Hard-Hat Reflex.** The first hit it takes each wave: Guard 10% for 4 s. | 5.3 of 5 |
| Reinforced Steel Vest | Armor | Rare | +10% HP, +1.8% DEFENSE | **Angled Ribs.** Every hit it takes deals 0.14x its attack back to the attacker. | 5.0 of 5 |
| Hydraulic Bracers | Accessory | Rare | +6.5% ATK, +5.2% SPEED | **Pressure Release.** Each enemy it finishes: Haste 20% for 3 s. | 5.4 of 5 |
| Seismic Hammer | Weapon | Epic | +15% ATK, +2.2% CRIT | **Tremor.** When an enemy it hit falls, a quake hits every enemy in place for 0.37x attack. | 7.5 of 7.5 |
| Zapper's Insulated Suit | Armor | Epic | +15% HP, +4.5% ENERGY | **Ground Fault.** Every 5th hit it takes puts a random curse on the attacker for 3 s: Weaken 15%, Slow 20% or Blind 15%. | 7.8 of 7.5 |
| Zapper's Vibro-Gauntlets | Weapon | Legendary | +22% ATK, +5.3% SPEED | **Resonance.** For 5 s after it uses its ultimate, it attacks 21% faster. | 10.9 of 11 |
| Rino's Horn | Armor | Legendary | +22% HP, +6.6% ATK | **Thick Hide.** The first hit it takes each wave deals half damage and gives it 12 energy. | 10.9 of 11 |
| Rino's Armored Exoskeleton ★ | Armor | Mythic | +30% HP, +5.4% DEFENSE | **Armor Plated.** It can't be Stunned or Slowed, and every 4th hit it takes gives it a Shield of 5% of its max HP. | 15.8 of 15 (a guess: the stuns and Slows it avoids) |

### Act 7 · Condor, Gravelman, Electric

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Shock Baton | Weapon | Rare | +10% ATK, +3% ENERGY | **Static Build.** When any enemy falls, its next attack Seals its target for 1.2 s (no specials). | 4.9 of 5 |
| Insulated Armor | Armor | Rare | +10% HP, +1.8% DEFENSE | **Grounded.** It can't be Stunned. | 5.0 of 5 (a guess: about 0.8 s of stun a round avoided) |
| High-Voltage Capacitor | Accessory | Rare | +3.2% CRIT, +6.5% ENERGY | **Peak Charge.** Its first crit each wave gives it 7 energy. | 4.7 of 5 |
| Electrical Resistance Boots | Armor | Rare | +10% HP, +1.2% DODGE | **Quick Step.** After it dodges: Haste 15% for 3 s. | 5.1 of 5 |
| Condor's Flight Helmet | Armor | Epic | +15% HP, +2.2% CRIT | **Dive Sight.** For 4 s after its ultimate: +12% crit chance. | 8.0 of 7.5 |
| Gravelman's Sandstone Fist | Weapon | Epic | +15% ATK, +2.2% CRIT | **Grit in the Eyes.** Each attack has a 20% chance to Blind its target 20% for 2 s. | 7.8 of 7.5 |
| Condor's Mechanical Wings | Armor | Legendary | +22% HP, +2.6% DODGE | **Slipstream.** After it dodges, every hero gets Haste 9% for 3 s. | 11.3 of 11 |
| Gravelman's Living Sand Core | Accessory | Legendary | +14.3% HP, +8.6% DEFENSE | **Shifting Sands.** It regenerates 0.8% of its max HP a second. | 10.8 of 11 |
| Electric's Lightning Core ★ | Accessory | Mythic | +15.6% SPEED, +19.5% SPECIAL | **Arc Relay.** When any hero uses its ultimate, lightning jumps to three random enemies (one can be hit twice): 0.3x attack each. | 14.6 of 15 |

### Act 8 · Stinger, Enigma, Dr. Squid

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Robotic Claw | Weapon | Rare | +10% ATK, +1.5% CRIT | **Grip Check.** Its first attack each wave Slows its target 20% for 2.5 s. | 4.9 of 5 |
| Titanium Plating | Armor | Rare | +10% HP, +1.8% DEFENSE | **Panel Reset.** At the start of each wave and every 10 s, its panels reset: a Shield of 3% of its max HP. | 5.3 of 5 |
| Targeting Visor | Accessory | Rare | +6.5% ATK, +3.2% CRIT | **Lock On.** Its first attack on each enemy is a crit. | 4.8 of 5 |
| Repair Module | Accessory | Rare | +6.5% HP, +1.9% LIFESTEAL | **Salvage.** Each enemy it finishes heals it 5.5% of its max HP. | 5.0 of 5 |
| Stinger's Armored Suit | Armor | Epic | +15% HP, +2.7% DEFENSE | **Carapace Snap.** Every 4th hit it takes deals 0.4x its attack back to the attacker and Slows it 10% for 2 s. | 7.5 of 7.5 |
| Enigma's Holographic Projector | Accessory | Epic | +9.8% ENERGY, +3.9% DODGE | **Mirror Trick.** After it dodges, the attacker gets a random curse for 3.5 s: Armor break 20%, Slow 25% or Moonless 20%. | 7.5 of 7.5 |
| Stinger's Mechanical Tail | Weapon | Legendary | +22% ATK, +2% LIFESTEAL | **Nerve Drain.** Its crits Seal their target for 3 s (no specials) and heal it 3% of its max HP. | 11.1 of 11 |
| Enigma's Illusion Helmet | Armor | Legendary | +22% HP, +2.6% DODGE | **Wrong Silhouettes.** When it uses its ultimate, it ends one debuff on itself and dodges 10% more for 5 s. | 11.5 of 11 |
| Dr. Squid's Mechanical Arms ★ | Weapon | Mythic | +30% ATK, +7.2% SPEED | **Extra Hands.** The first time it's hit each wave, it Taunts for 3 s and regenerates 2.5% of its max HP a second for 4 s. | 14.4 of 15 |

### Act 9 · Hob, Green Imp, Mister Positive, the Symbiote

| Piece | Slot | Rarity | Stats at best S (+0) | Passive at best S | Price |
|---|---|---|---|---|---|
| Oscorp Plasma Rifle | Weapon | Rare | +10% ATK, +3% SPECIAL | **Heat Sink.** Each enemy it finishes: +1% damage until the battle ends (up to 5%). | 4.5 of 5 (about +4.5% on average over a battle) |
| Inner Demon Mask | Accessory | Rare | +13% CRIT DMG, +1.9% LIFESTEAL | **Bared Teeth.** Below 50% HP: +8% crit chance. | 4.8 of 5 |
| Oscorp Experimental Armor | Armor | Rare | +10% HP, +1.8% DEFENSE | **Reactive Lining.** Every 4th hit it takes ends a debuff on it and heals it 1.2% of its max HP. | 5.0 of 5 (a guess: what ending a debuff is worth) |
| Corrupted Energy Crystal | Accessory | Epic | +9.8% ENERGY, +9.8% SPECIAL | **Fault Line.** When another hero uses its ultimate, the enemy with the most HP takes 0.55x attack. | 7.4 of 7.5 |
| Hob's Flaming Sword | Weapon | Epic | +15% ATK, +2.2% CRIT | **Wildfire.** Every 5th attack Burns its target (10% of attack a second, 4 s), and when a Burning enemy falls, every enemy in place Burns (10%, 3 s). | 7.7 of 7.5 |
| Green Imp's Pumpkin Bombs | Weapon | Legendary | +22% ATK, +6.6% SPECIAL | **Three Mean Grins.** Its ultimate also throws three pumpkin bombs at random enemies, 0.9x attack each. | 10.9 of 11 |
| Mister Positive's Dark Energy Blade | Weapon | Legendary | +22% ATK, +2% LIFESTEAL | **Negative Edge.** Its first attack on each enemy Weakens it 15% for 3 s. | 10.9 of 11 |
| Green Imp's Glider ★ | Accessory | Mythic | +15.6% SPEED, +7.8% DODGE | **Pedal Down.** At the start of each wave: Haste 20% for 4 s and 8 energy. | 14.4 of 15 |
| Symbiote's Living Armor ★ | Armor | Mythic | +30% HP, +2.7% LIFESTEAL | **Feed and Cling.** It heals 4.5% of the damage it deals (lifesteal), and once a wave, when it would fall, it's left at 10% HP instead. | 15.5 of 15 (a guess: how often it saves the hero) |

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

#### Green Imp's Glider: Buzzsaw Flyby

- **What it does at best S:** The glider sweeps the line: 2x attack to every enemy in place, and the wearer rides the slipstream: Haste 20% for 3 s. Cooldown 20 s.
- **Price:** 7.5 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** The glider screams across the line trailing buzzsaw blades, then swings back under the wearer in a green streak.

#### Symbiote's Living Armor: Black Graft

- **What it does at best S:** Tendrils lash every enemy in place for 1.5x attack, then wrap the wearer: it heals 10% of its max HP and gets a Shield of 7%. Cooldown 20 s.
- **Price:** 8.3 BP of 7.5 (4.5 BP a round over its cooldown).
- **Look:** Black tendrils burst out of the armor, whip across the enemies and pull back around the wearer.

<!-- ABILITIES END -->
