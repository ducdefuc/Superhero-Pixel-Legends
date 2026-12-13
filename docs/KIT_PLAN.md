# Hero kit plan: every passive, ultimate and ascension

Every hero's passive, ultimate, ascended passive and ascended ultimate, the rules they come from and
what has to be built for them. **Status (2026-12-12): approved by the owner, the rules and all 88
kits. Being built; "Build order and testing" says what comes when.**

- Claude planned every kit itself: the owner stopped having Codex direct the kits (2026-12-12).
  `docs/HERO_KITS.md` still holds the steps for building them.
- The kits are data in `tools/kits/` (`kits_rare_epic.py`, `kits_legendary_mythic.py`,
  `kits_secret_divine.py`), priced by `tools/kits/price.py`. `python tools/kits/kits.py check`
  checks every kit against its budget. `python tools/kits/kits.py doc` rewrites the generated parts
  of this file: the ladder table, the verdict table and every hero's section. To change a kit, edit
  its file and run `doc`; don't edit the generated text.

## What the owner asked (2026-12-12)

The owner answered the four kit questions, then asked for a full plan:

1. "passives doesnt get stronger as they level"
2. "Yes absolutely, this is actaully what i want. I belive most of these ultis does not fit their
   power levels. Stronger units should have stronger ultis and passives"
3. Team auras: "Yes, but this also has to account for rarities and how good that unit are"
4. "Bosses cant be stunned"
5. "I want you to replan EVERYTHING every ultimate and every passive. Since we already have some
   passives, you also need to make a calculated descion on whether it is good to keep an ability or
   if we need to rework/throw away the whole ability. ... a good progression as heroes get
   stronger/rarer. We dont have it right now either. But remember that each character will have
   ascenions (except divines and secrets)."

No hero has a passive yet: the game has no passive system. What exists are the ultimates: 53 heroes
have their own, and 35 (the new heroes) share four stand-ins (Hold the Line, Finishing Blow,
Barrage, Guardian Field). The keep-or-rework verdicts below are on those 53 ultimates; every passive
is new.

## Where the game is now

- **Stats hardly climbed with rarity** (fixed 2026-12-12: every hero has its planned stats, see
  "Base stats"). Each rarity's average stats before, against its class's Rare stats:

  | Rarity | Attack | HP | Average ultimate (its budget) | Damage a round |
  |---|---|---|---|---|
  | Rare | 1.10x | 0.95x | 14.1 BP (12) | 1.00 |
  | Epic | 1.03x | 1.08x | 14.6 BP (14) | 0.95 |
  | Legendary | 1.04x | 1.13x | 15.5 BP (16.5) | 0.99 |
  | Mythic | 1.11x | 1.09x | 16.0 BP (21) | 1.08 |
  | Secret | 1.18x | 1.11x | 19.8 BP (24.5) | 1.30 |
  | Divine | 1.29x | 1.22x | 19.7 BP (28) | 1.42 |

  An Epic deals less than a Rare, and a Mythic (1 pull in 5,000) only 8% more. "Damage a round"
  is explained under "The power ladder".
- **Ultimates don't follow rarity.** Many Rares are over their budget: Nicholas Furios 2.89 times
  it, Dare Demon 2.08, Trunk 2.00, Mpaku 1.68, Invisible Warrior 1.61. Most Mythics and up are
  under it: Mad Robot 0.38, Storm Mutant 0.54, Laser Eye 0.55 (a Legendary), Onslay 0.58, Crisis
  0.60, Invisible Hero 0.61. Each hero's number is in its section ("Now").
- **35 heroes share four stand-in ultimates.**

## The rules

### Passives are fixed

A passive's numbers don't change with level or grade (owner). A passive that deals a share of
attack ("every 5th attack deals 70% to the others") grows only because attack grows; its
percentages, seconds and counts stay. Only ascension changes a passive: it adds one line or raises
one number.

### The power ladder

Each rarity has a stat step and a budget for its ultimate and its passive. Ascension lifts a hero
about one rarity.

<!-- LADDER START -->

| Rarity | Summon odds | Stats | Ultimate (BP) | Passive (points) | Damage a round | Ascended: stats, ultimate, passive | Ascended damage a round |
|---|---|---|---|---|---|---|---|
| Rare | 80% | 1.00x | 12 | 12 | 1.00 | 1.10x, 14, 15 | 1.21 |
| Epic | 15% | 1.08x | 14 | 15 | 1.18 | 1.19x, 16.5, 18 | 1.44 |
| Legendary | 5% | 1.17x | 16.5 | 18 | 1.42 | 1.29x, 18.5, 21 | 1.68 |
| Mythic | 1 in 5,000 | 1.32x | 21 | 24 | 1.88 | 1.45x, 24.5, 28 | 2.30 |
| Secret | 1 in 20,000 | 1.45x | 24.5 | 28 | 2.29 | doesn't ascend | |
| Divine | 1 in 100,000 | 1.60x | 28 | 32 | 2.79 | doesn't ascend | |

<!-- LADDER END -->

- **Damage a round:** what a hero deals in one 12 s round (one ultimate): its normal attacks, its
  ultimate's budget and its passive's (4.5 passive points are worth 1 BP a round), times its stats.
  A Rare is 1.00. HP climbs by the same stat step.
- **What it gives:** an ascended Rare matches an Epic, an ascended Epic a Legendary, and an ascended
  Mythic a Secret. An ascended Legendary lands halfway to a Mythic: the Mythic step is the biggest,
  as a Mythic is 1 pull in 5,000. A Divine stays alone on top.
- **Budgets** are in BP (an ultimate) and points (a passive), below in "How a kit is priced". A kit
  may be up to 15% off its budget either way. All 88 are within it: each rarity averages 0.99 to
  1.06 of its budgets.
- **Supports** get 1.25 times the passive budget (owner): their attacks are weak, so their passive
  is more of what they bring.

### Ascension

Settled by the owner (2026-12-12).

- Rare to Mythic heroes ascend; Secret and Divine heroes don't.
- Ascending gives three things:
  - **Stats x1.10.**
  - **Its ascended ultimate:** the same ultimate, bigger (more hits, more damage, a longer effect, or
    one more rider), with the next rarity's budget: a Rare's is an Epic's (14), an Epic's a
    Legendary's (16.5), a Legendary's 18.5, a Mythic's a Secret's (24.5).
  - **Its ascended passive:** one more line, or one number raised.
- **Why x1.10:** an ascended Mythic and a Secret "should be about the same strong" (owner). x1.10
  gives 2.30 a round against a Secret's 2.29; `docs/PLAN.md`'s x1.2 would give 2.51.
- **When and what it costs:** as `docs/PLAN.md`'s awakening has it: at level 60, 20 more levels (to
  80), gems, and a medal for a Mythic.
- **Look:** no hero has ascended art for now (owner): the owner will send ascended sheets when they
  exist. Until then an ascended ultimate reuses its hero's scene, made battlefield-sized (see "Big
  ultimates" below), with a gold tint. The two old sheets in `src/assets/Ascended_Heroes/` aren't
  used.

### Big ultimates: Secret, Divine and ascended

The owner (2026-12-12): the strongest ultimates should sometimes be big, a set piece that takes a
large part of the battlefield or the whole screen, not small effects on each enemy, as Dr Demice's
Emerald Hex is (a rune circle opens in the sky, a giant meteor comes down, the ground erupts). This
is for **Secret and Divine ultimates and every ascended ultimate**; Rare to Mythic ultimates stay as
their kits say.

- **One main piece at the battlefield's scale:** it fills the sky or spans most of the screen's
  width (Red Witch's portal is 3.8 of her heights: aim for 3.5 or more, or a piece across the whole
  enemy line).
- **The world reacts:** the screen darkens or takes a color (Chaos Portal's red veil), the sky
  changes, the ground cracks; the zoom and shake are the game's hardest.
- **It builds, lands and settles:** a wind-up (the sky changes, the piece forms), the hit, the
  aftermath. About 2.5 to 3 s, against 1.5 to 2.5 s for the others (BattleView's `SCENE_TIMEOUT`, 3 s,
  has to allow it).
- **The rules don't change:** what it hits and how hard stay as the kit says. A move that picks
  some enemies still looks huge: God Killer's four swords fall from a rift across the sky.
- **Pieces:** cut from the hero's sheet, big (a crisp piece drawn big beats a small one blown up);
  screen tints, gradients, light and particles add what a sheet doesn't have.
- **An ascended ultimate** is its base move at this scale: the same idea and pieces, bigger, plus one
  layer that takes the screen (a sky change, a tint, a piece across the field) and the gold tint.
  Each one's look is planned when ascension is built (build order, step 5).
- Each Secret and Divine hero's look below says what its big moment is ("Big (Secret)", "Big
  (Divine)").

### Bosses can't be held

- The owner: "Bosses cant be stunned". No hold works on a boss: Stun, Freeze, Time stop, webs and
  roots. Today bosses shake Freeze and Stun off in half the time (`BOSS_SHAKE_OFF`); that goes.
- A hold on a boss pushes its special back by the hold's seconds instead, and the boss shows
  RESIST (owner: "Sure"). Without it, every hold in a kit is worth nothing in the fight that matters
  most. Time stop's 20% more damage taken still lands. Elites can still be held.
- Every kit whose ultimate is mostly a hold (Insect Man, Spider Hero, Mind Professor, Conqueror)
  also has damage or a debuff that still works on a boss.

### Team auras, by rarity and by how good the hero is

- The owner: auras yes, but by rarity and by how good the hero is. An aura costs its effect on one
  hero times the heroes it reaches, from the same passive budget. So a hero with an aura gives up
  power of its own for it, and the higher its rarity, the bigger the aura it can afford.
- **Rare and Epic:** small and short, or conditional. Galaxy Lord's Haste at the start of a wave,
  Nicholas Furios's 10 starting energy, Shukri's +5% ultimate damage.
- **Legendary:** small and always on, or short. Laser Eye's +2% damage (and Might after his blast),
  Stretchy Hero's Reflect on every hero.
- **Mythic and up:** real auras. Mind Professor's +6% energy, Sorcerer Hero's 3% less damage taken,
  Oracle's +6% ultimate damage, Athena's 2.5% less damage taken, Symbiote Father's up to +15% damage,
  Gauntlet Titan's Infinity Stones, and Onslay's rule that Despair stops the enemies' specials.

### What a class decides (and what it doesn't)

The owner (2026-12-12): no class restrictions on passives or ultimates. Reward variety and
creativity: most heroes are unique, so their kits should be too.

- **A class decides the stats and how the hero fights:** its HP, attack, speed, crit and range
  (the templates and builds are in "Base stats"), and how its ultimate is staged: a Fighter goes to
  the enemies, a Range hero shoots from a body point (`ULTIMATE_REWORK.md`, "It fits the role").
- **A class doesn't decide what the kit does.** A Tank can have a damage passive, a Range hero can
  protect the team, a Fighter can have a team aura. The only tests are the character (does it fit
  who they are?), the budget, and that it plays well.
- **Pick the hero's own idea first.** Ask what only this character would do, then price it. Shapes
  that are already common are fine when they are the hero's signature (Thunder Hero's hammer,
  Ring Hero's rings), but they are not a filler clause. Before adding one, check
  `docs/VARIETY_AUDIT.md`: extra hits on other enemies, "+X% damage against Y", flat "take less
  damage" auras, Shields at the start of a wave, one hit on every enemy plus a hold, and screen-wide
  Despair are already plenty.
- **A new mechanic is welcome** when a hero needs one. Add it to "What the engine needs" and build
  it before the kit.

### Passives get richer with rarity

| Rarity | A passive is | For example |
|---|---|---|
| Rare | One clause | Reptile: below 50% HP, regenerates 3% a second |
| Epic | A stronger clause, or one with a condition | Mister Positive: his crits Despair, and he deals 15% more to enemies in Despair or Weakened |
| Legendary | Two clauses, or a synergy | Flame Hero: attacks Burn, +15% against Burning enemies |
| Mythic | A signature mechanic | Thunder Hero: every 5th attack throws the hammer there and back |
| Secret | A rule-bender | Saber: his ultimate can crit |
| Divine | A game-changer, often with an aura | Gauntlet Titan: a different Infinity Stone each wave |

Ascension adds one line or raises one number, never a new mechanic.

### Synergies

Effects that some kits apply and others feed on, so teams can be built around them:

| Family | Apply it | Feed on it |
|---|---|---|
| Burn | Arrow Hero, Gamble (clubs), Star Hero, Flame Hero, Skull Rider, Jean Gravy | Flame Hero, Skull Rider |
| Bleed | Invisible Warrior, Reptile, Corve Glavius, Death Monger, Claw Mutant, Saber, Hellene, Symbiote Father | Death Monger |
| Poison | Stinger, Symbiote Vigilante, Green Imp | Green Imp (and the Poison spreads when a Poisoned enemy falls) |
| Armor break | Akoya, Rocket Vermin, Cull Obsi, Battle Machine, Job Master, Steel Mutant, Gamble (diamonds), Dr Squid, Spider Hero, Mad Robot, Senti Robot, Professor Magnet, Azure Marvel; Nicholas Furios's mark | Everyone (it's damage taken) |
| Blind | Dare Demon, Enigma, Deceptive God, Invisible Hero, Symbiote Father, Infinity Mad Robot (Reality) | Dare Demon |
| Slow and holds | Agent Hero, Mpaku (grabs), Bosspin, Zapper, Empathy Alien (sleep), Cold Soldier, Winged Hero, Stone Giant, Magika (Limbo), Spider Hero, Ring Hero, Metal Surfer, Mind Professor | Agent Hero, Cold Soldier |
| Weaken and Despair | Mpaku, Stinger, Battle Machine, Mister Positive, Enigma, Ebony Mao, Rowg, Mind Professor, Skull Rider, Dr Demice, Onslay | Mister Positive, Onslay (Despair stops specials while he stands), Red Witch (2+ debuffs) |
| Energy | Nicholas Furios, Galaxy Lord, Red Skeleton, Panther Hero, Metal Hero, Conqueror, Mind Professor, Sorcerer Hero | Job Master, Electric, Mad Robot, Oracle (on ultimates) |
| Shields | Trunk, Wung, Shukri, Giant Buster, Invisible Hero | |

### Every status effect

All 22 effects in `Features/Battle/StatusEffects` are used, each by heroes it fits. Ascended
versions count.

**On enemies:**

| Effect | Ultimates | Passives | Its place |
|---|---|---|---|
| Burn | Arrow Hero, Gamble, Star Hero, Flame Hero, Jean Gravy, Skull Rider | Flame Hero, Skull Rider, Jean Gravy | Fire and explosions; the commonest damage over time |
| Bleed | Invisible Warrior, Reptile, Corve Glavius, Death Monger, Claw Mutant, Hellene, Saber, Symbiote Father | Death Monger, Invisible Warrior | Blades and claws, mostly Fighters |
| Poison | Stinger, Symbiote Vigilante, Green Imp | Stinger, Symbiote Vigilante, Green Imp | Venom. A share of max HP a second, so it's the damage over time that hurts bosses most; kept to three heroes |
| Freeze | Cold Soldier | | A hold. He's the roster's only cold hero |
| Stun (and roots, webs, grabs, sleep, Limbo) | Agent Hero, Rino, Trunk, Zapper, Bosspin, Cull Obsi, Insect Man, Shield Hero, Dr Squid, Electric, Magika, Laser Eye, Spider Hero, Symbiote Vigilante, Thunder Hero, Crisis, Professor Magnet, Red Witch | Rino, Mpaku, Empathy Alien | Tanks and controllers. Short (0.5 to 2 s) and always beside damage or a debuff; on a boss it delays its special |
| Slow | Reptile, Zapper, Cold Soldier, Winged Hero, Stone Giant, Metal Surfer, Ring Hero, Storm Mutant | Stone Giant, Spider Hero | Wind, quakes, vibration, rings |
| Weaken | Mpaku, Stinger, Enigma, Rowg, Dr Demice | Battle Machine, Dr Demice | The plain "hits softer", mostly Rare to Legendary |
| Despair | Mister Positive, Ebony Mao, Mind Professor, Skull Rider, Onslay | Ebony Mao, Mister Positive | Weaken's stronger form, Epic and up (below) |
| Armor break | Akoya, Rocket Vermin, Battle Machine, Cull Obsi, Job Master, Gamble, Dr Squid, Spider Hero, Steel Mutant, Mad Robot, Senti Robot, Professor Magnet, Azure Marvel | Nicholas Furios | The widest family: every hero's damage gains from it |
| Blind | Dare Demon, Deceptive God, Invisible Hero, Symbiote Father | Enigma, Deceptive God, Gauntlet Titan, Infinity Mad Robot | Tricksters and illusions; Dare Demon feeds on it |
| Seal | Magika, Senti Robot, Dr Demice | Red Witch, Senti Robot | Stops an enemy's special: the answer to a boss |
| Moonless | Hellene, God Killer | Hellene | No healing: the answer to the enemies that heal (their Regen specials) |
| Flattened | Rock Hero | Rock Hero | His signature |
| Time stop | Conqueror | | His signature |

Red Witch's curses pick one of Weaken, Slow, Armor break, Blind and Seal, and her passive feeds on
enemies with two or more debuffs.

**On heroes:**

| Effect | Ultimates | Passives |
|---|---|---|
| Shield | Trunk, Shukri, Invisible Hero | Trunk, Shukri, Giant Buster, Invisible Hero |
| Regen | Reptile, Empathy Alien, Claw Mutant | Reptile, Wung, Empathy Alien, Claw Mutant, Gauntlet Titan |
| Haste | Nicholas Furios, Shield Hero (team), Speedy Silver, Star Hero | Galaxy Lord (team), Speedy Silver, Claw Mutant, Electric, Gauntlet Titan |
| Might | Shukri, Red Skeleton, Oracle, Athena (team); Thunder Hero, Infinity Mad Robot | Laser Eye (team), Cross Skeleton, Steel Mutant, Oracle |
| Guard | Wung, Giant Buster, Stretchy Hero, Jean Gravy, Crisis, Oracle, Gauntlet Titan (team); Rino, Gravelman, Jugg Titan, Angry Hero | Cull Obsi, Steel Mutant, Jean Gravy, Gauntlet Titan |
| Taunt | Beasto, Invisible Warrior, Mpaku, Bosspin, Gravelman, Giant Buster, Steel Mutant, Stone Giant, Angry Hero | Giant Buster |
| Undying | Deathpool | Corve Glavius, Sorcerer Hero |
| Reflect | Invisible Warrior, Panther Hero, Stretchy Hero (team) | Stretchy Hero (team, all battle) |

The effects enemies put on heroes have answers too: Wung ends the team's debuffs, Dr Demice is
immune to them, Jugg Titan can't be held, Thunder Hero can't be Stunned, Dare Demon
can't be Blinded, and holds and Slow on Stretchy Hero last half as long.

**Despair on enemies** (owner, 2026-12-12). On a hero, Despair is Weaken plus "can't gain energy". Enemies
have no energy (their specials run on a timer), so Despair on an enemy used to be exactly Weaken.
Now an enemy's special charges at half speed while it's in Despair. Then the three are a ladder: Weaken (hits softer),
Despair (hits softer and its special comes slower, Epic and up), Seal (no special at all). The
price list counts it (half of Seal's price), and the Despair kits use 20% instead of 25% to stay in
budget. While Onslay stands, Despair goes all the way: an enemy in Despair can't charge its special at
all (his passive, the variety pass of 2026-12-12).

## How a kit is priced

An ultimate is priced in **BP**: multiples of its hero's own attack, dealt as damage. The price list
turns every effect into the damage it's worth in a standard fight: 3 enemies in place (3.3 counting
the ones walking in), against a team of 4 that deals about 6.5 times one hero's attack a second.
The model is good to about 20%; the kit lab tunes it ("Build order and testing").

- **Damage:** power x enemies reached. Shapes:

  | Shape | Enemies | Counts as | In the game (`shape`) |
  |---|---|---|---|
  | One enemy, or the back one | 1 | 1 x power | `One`, with a `pick` |
  | The front enemies, or every enemy in place | 3 | 3 x power | `Front` (with `reach`), `InPlace` |
  | Every enemy on the screen | 3.3 | 3.3 x power | `Screen` |
  | N hits on one enemy | 1 | N x power | `Focus`, with a `pick` |
  | N hits, each on the enemy with the least HP | up to 3 | 0.95 x N x power | `Weakest` |
  | N hits on random enemies | up to 3 | 0.9 x N x power | `Random` |
  | N hits along the line (sweep) | up to 3 | N x power | `Sweep` |
  | N passes through every enemy in place | 3 | 3 x N x power | `Passes` |
  | One enemy, with splash behind it | 3 | power + 2 x splash | `One`, with `splash` |

  In the game, the ultimate's `shape` says which enemies it reaches, and a `pick` which one a `One`
  or `Focus` ultimate aims at (`Front`, `Back`, `MostHp`, `LeastHp`); `shape = "None"` reaches no
  enemy. Its kind only picks the scene (`HeroDefinitions`, built 2026-12-12, `BUILD_PLAN.md` 0b).

- **An effect on enemies**, for one enemy and one second, at strength 1.0:

  | Effect | BP | Note |
  |---|---|---|
  | A hold (Stun, Freeze, root, web) | 2.0 | no strength |
  | Armor break | 2.15 | x1.5 on the one enemy the team is hitting |
  | Moonless | 2.25 | x1.5 the same way |
  | Weaken, Despair | 2.16 | |
  | Slow | 2.175 | |
  | Blind | 2.16 | |
  | Seal | 0.3 | no strength |
  | Burn, Bleed | 1.0 | strength is a share of attack a second |
  | Poison | 15 | strength is a share of the enemy's max HP a second |
  | Flattened, Time stop | their parts | Armor break and Slow; a hold and Armor break |

- **A buff on the team**, a second at strength 1.0: Might 6.5, Guard 6.5, Haste 9.3, Reflect 2.0,
  Regen 50. On the hero alone it's a share of that: for a Tank Might 0.15, Guard 0.45, Haste 0.15,
  Reflect 0.45, Regen 0.4; for the others 0.27, 0.15, 0.27, 0.15, 0.2.
- **Other parts:** Taunt 0.4 a second. Undying 1.5 a second (0.7 on the hero alone). A Shield on
  each hero 60 x its share of max HP (0.3 of that on the hero alone). A heal on each hero 50 x its
  share; on the hero alone 25 x for a Tank, 12 x for the others. Energy: 0.15 BP a point to each of
  the 3 other heroes (10 energy each is 4.5 BP).
- **A passive** is priced in **points**, the gear's currency (`GearConfig`): 1 point is +1% attack,
  HP, energy gain or ultimate damage, +0.8% attack speed, +0.5% crit chance, +2% crit damage, +0.6%
  defense, +0.3% lifesteal or +0.4% dodge. Something worth 1 BP every 12 s round is 4.5 points. +1%
  damage on normal attacks only is 0.55 points. A team aura is its price on one hero times the
  heroes it reaches.

## Base stats

A hero's stats are its class's Rare stats, times its rarity's step on the ladder (1.00 to 1.60),
times its build. Rare stays about where it is today, so the story's balance holds for Rare teams;
the Rare Tanks that used to be Fighters (Beasto, Invisible Warrior, Mpaku, Trunk) swap attack for
HP.

| Class (Rare) | HP | Attack | Attacks every | Crit | Range |
|---|---|---|---|---|---|
| Tank | 1500 | 52 | 1.30 s | 8% | 6 |
| Fighter | 1050 | 64 | 1.00 s | 15% | 6 |
| Range | 760 | 76 | 1.20 s | 15% | 32 |
| Support | 950 | 54 | 1.10 s | 10% | 30 |

| Build | Change from the class |
|---|---|
| Standard | none |
| Wall | +10% HP, -10% attack |
| Bruiser | -8% HP, attacks every 1.15 s |
| Duelist | -5% attack, 22% crit |
| Speedster | -5% HP, -26% attack, attacks every 0.72 s |
| Brawler | +15% HP, -5% attack |
| Assassin | -12% HP, +10% attack, 20% crit |
| Blaster | -10% HP, shoots from range 30 |
| Sniper | +21% attack, attacks every 1.45 s, 20% crit |
| Gunner | -20% attack, attacks every 0.95 s |
| Caster | +8% HP, -5% attack |
| Melee | +30% HP, -10% attack, fights at range 6 |

A build trades a little of one thing for another: HP for damage, damage for speed, crits or reach.
None is stronger overall. Each hero's stats are in its section. They're in the game since 2026-12-12:
`python tools/kits/kits.py stats` writes them into `HeroDefinitions` (change a build in the kit files,
then run it), and `check` says if any hero's stats in the game differ from the plan.

## The verdicts

For the 53 ultimates that exist: **Keep 7** (on budget and right for the hero), **Retune 41** (the
right idea, wrong numbers), **Rework 2** (the right idea, but its look is gone from the redrawn
sheet: Giant Buster, Panther Hero), **Replace 3** (wrong for the hero now: Invisible Warrior is a
Tank, Mpaku's gorilla and Flame Hero's tornadoes are gone). **New 35**: the heroes on stand-ins.

"Now" and "Planned" are each ultimate's price over its budget.

<!-- SUMMARY START -->

| Hero | Rarity | Class | Verdict | Now | Planned | Ascended |
|---|---|---|---|---|---|---|
| Beasto | Rare | Tank | Retune | Bounding Fury 1.05 | Bounding Fury 1.05 | Bounding Fury: Unleashed 1.06 |
| Invisible Warrior | Rare | Tank | Replace | Destroyer's Spin 0.98 | Destroyer's Spin 0.98 | Destroyer's Spin: Twin Blades 0.95 |
| Mpaku | Rare | Tank | Replace | Great Ape Slam 1.03 | Great Ape Slam 1.03 | Great Ape Slam: Chieftain 1.11 |
| Reptile | Rare | Tank | New | Tail Sweep 1.11 | Tail Sweep 1.11 | Tail and Claw 1.06 |
| Rino | Rare | Tank | New | Rhino Charge 1.09 | Rhino Charge 1.09 | Rhino Stampede 1.05 |
| Trunk | Rare | Tank | Retune | Root Snare 1.10 | Root Snare 1.10 | Root Cage 1.10 |
| Agent Hero | Rare | Fighter | Retune | Widow's Line 0.38 | Widow's Line 1.04 | Widow's Line: Red Room 1.04 |
| Akoya | Rare | Fighter | Retune | Spear Storm 1.07 | Spear Storm 1.07 | Spear Storm: Dora Milaje 1.09 |
| Condor | Rare | Fighter | New | Talon Dive 0.25 | Talon Dive 0.99 | Talon Dive: Apex 1.02 |
| Cross Skeleton | Rare | Fighter | New | Detonator Punch 0.33 | Detonator Punch 0.96 | Detonator Punch: Payload 1.00 |
| Dare Demon | Rare | Fighter | Retune | Billy Club Ricochet 1.05 | Billy Club Ricochet 1.05 | Billy Club Ricochet: Without Fear 1.07 |
| Stinger | Rare | Fighter | New | Venom Tail 1.00 | Venom Tail 1.00 | Venom Tail: Spreading Venom 1.11 |
| Arrow Hero | Rare | Range | Retune | Explosive Arrow 0.96 | Explosive Arrow 0.96 | Explosive Volley 0.96 |
| Cowseye | Rare | Range | New | Bullseye 1.04 | Bullseye 1.04 | Bullseye: Never Miss 1.05 |
| Galaxy Lord | Rare | Range | Retune | Twin Blasters 0.99 | Twin Blasters 0.99 | Twin Blasters: Legendary Outlaw 0.97 |
| Red Skeleton | Rare | Range | Retune | Cube Surge 0.93 | Cube Surge 0.93 | Cube Surge: Cosmic Cube 0.94 |
| Rocket Vermin | Rare | Range | Retune | Grenade Barrage 1.07 | Grenade Barrage 1.07 | Grenade Barrage: Heavy Payload 1.03 |
| Zapper | Rare | Range | New | Vibro Shockwave 0.99 | Vibro Shockwave 0.99 | Vibro Shockwave: Aftershock 0.98 |
| Nicholas Furios | Rare | Support | Retune | Field Orders 0.99 | Field Orders 1.00 | Field Orders: Director 1.05 |
| Wung | Rare | Support | New | Shield of the Seraphim 1.02 | Shield of the Seraphim 1.02 | Shield of the Seraphim: Sorcerer's Dome 1.08 |
| Bosspin | Epic | Tank | New | Kingpin's Crush 0.97 | Kingpin's Crush 0.97 | Kingpin's Crush: Kingpin of Crime 1.01 |
| Cull Obsi | Epic | Tank | New | Chain Hammer 1.03 | Chain Hammer 1.03 | Chain Hammer: Black Order 0.96 |
| Gravelman | Epic | Tank | New | Sand Giant 1.06 | Sand Giant 1.06 | Sand Giant: Sandstorm 1.08 |
| Insect Man | Epic | Tank | Retune | Quantum Quake 1.06 | Quantum Quake 1.06 | Quantum Quake: Giant-Size 0.96 |
| Shield Hero | Epic | Tank | Retune | Shield Charge 0.97 | Shield Charge 0.97 | Avengers Assemble 0.98 |
| America Maria | Epic | Fighter | New | Star Portal Barrage 0.64 | Star Portal Barrage 0.96 | Star Portal Barrage: Utopian 0.95 |
| Cold Soldier | Epic | Fighter | Retune | Iron Arm Shockwave 1.02 | Iron Arm Shockwave 1.02 | Iron Arm Shockwave: Winter's Fist 0.96 |
| Corve Glavius | Epic | Fighter | New | Glaive Crescent 0.71 | Glaive Crescent 1.03 | Glaive Crescent: Glaive of Immortality 0.97 |
| Death Monger | Epic | Fighter | Keep | Blade Volley 1.10 | Blade Volley 1.10 | Blade Volley: Death's Harvest 1.05 |
| Deathpool | Epic | Fighter | Keep | Katana Cyclone 1.05 | Katana Cyclone 1.05 | Katana Cyclone: Maximum Effort 0.98 |
| Job Master | Epic | Fighter | New | Copycat Combo 0.57 | Copycat Combo 1.00 | Copycat Combo: Master Mimic 0.97 |
| Mister Positive | Epic | Fighter | New | Darkforce Slash 1.10 | Darkforce Slash 1.10 | Darkforce Slash: Inner Demon 1.07 |
| Proxima Night | Epic | Fighter | New | Starlight Spears 1.03 | Starlight Spears 1.03 | Starlight Spears: Black Order 0.98 |
| Speedy Silver | Epic | Fighter | Retune | Mach Blitz 1.05 | Mach Blitz 1.05 | Mach Blitz: Blur 1.06 |
| Battle Machine | Epic | Range | Retune | Full Arsenal 0.98 | Full Arsenal 0.98 | Full Arsenal: Iron Patriot 0.97 |
| Gamble | Epic | Range | New | Royal Flush 0.96 | Royal Flush 0.96 | Royal Flush: Ace in the Hole 0.97 |
| Winged Hero | Epic | Range | Retune | Wing Storm 0.95 | Wing Storm 0.95 | Wing Storm: Captain's Wings 0.94 |
| Empathy Alien | Epic | Support | Keep | Empathic Bloom 1.07 | Empathic Bloom 1.07 | Empathic Bloom: Full Bloom 1.06 |
| Enigma | Epic | Support | New | Fishbowl Drones 1.02 | Fishbowl Drones 1.02 | Fishbowl Drones: Grand Illusion 1.09 |
| Shukri | Epic | Support | Retune | Pulse Overdrive 1.01 | Pulse Overdrive 1.01 | Pulse Overdrive: Wakandan Tech 1.03 |
| Giant Buster | Legendary | Tank | Rework | Buster Barrier 1.08 | Buster Barrier 1.08 | Buster Barrier: Veronica 1.05 |
| Jugg Titan | Legendary | Tank | New | Unstoppable Charge 0.72 | Unstoppable Charge 0.96 | Unstoppable Charge: Crimson Gem 0.94 |
| Rock Hero | Legendary | Tank | Retune | Boulder Crash 1.08 | Boulder Crash 1.08 | Boulder Crash: Clobbering Time 1.11 |
| Steel Mutant | Legendary | Tank | Retune | Titanium Haymaker 1.02 | Titanium Haymaker 1.02 | Titanium Haymaker: Steel Colossus 1.06 |
| Stone Giant | Legendary | Tank | Retune | Seismic Slam 1.00 | Seismic Slam 1.00 | Seismic Slam: Mountain Breaker 1.00 |
| Symbiote Vigilante | Legendary | Tank | Retune | Tendril Eruption 0.98 | Tendril Eruption 0.98 | Tendril Eruption: Lethal Protector 1.04 |
| Claw Mutant | Legendary | Fighter | Keep | Feral Lunge 1.02 | Feral Lunge 1.02 | Feral Lunge: Weapon X 1.02 |
| Dr Squid | Legendary | Fighter | New | Tentacle Rampage 1.08 | Tentacle Rampage 1.08 | Tentacle Rampage: Superior 1.03 |
| Magika | Legendary | Fighter | New | Limbo Step 0.73 | Limbo Step 1.04 | Limbo Step: Darkchylde 1.05 |
| Panther Hero | Legendary | Fighter | Rework | Kinetic Burst 0.98 | Kinetic Burst 0.98 | Kinetic Burst: King of Wakanda 1.03 |
| Rowg | Legendary | Fighter | New | Power Drain 0.98 | Power Drain 0.98 | Power Drain: Total Absorption 0.99 |
| Spider Hero | Legendary | Fighter | Retune | Web Barrage 1.00 | Web Barrage 1.00 | Web Barrage: Amazing 1.05 |
| Star Hero | Legendary | Fighter | Retune | Binary Beam 1.09 | Binary Beam 1.09 | Binary Beam: Binary 1.05 |
| Ebony Mao | Legendary | Range | New | Debris Storm 1.08 | Debris Storm 1.08 | Debris Storm: Black Order 1.11 |
| Electric | Legendary | Range | New | Chain Lightning 1.03 | Chain Lightning 1.03 | Chain Lightning: Overload 1.03 |
| Flame Hero | Legendary | Range | Retune | Fire Tornado 1.01 | Fire Tornado 1.01 | Fire Tornado: Nova 1.01 |
| Green Imp | Legendary | Range | Retune | Pumpkin Bombs 1.01 | Pumpkin Bombs 1.01 | Pumpkin Bombs: Goblin King 1.01 |
| Laser Eye | Legendary | Range | Retune | Optic Blast 1.03 | Optic Blast 1.03 | Optic Blast: Full Visor 1.00 |
| Metal Hero | Legendary | Range | Retune | Pulse Barrage 1.02 | Pulse Barrage 1.02 | Pulse Barrage: Unibeam Finale 1.06 |
| Deceptive God | Legendary | Support | Retune | Trickster's Mirage 1.08 | Trickster's Mirage 1.08 | Mirage of Asgard 1.05 |
| Stretchy Hero | Legendary | Support | Retune | Elastic Wall 1.02 | Elastic Wall 1.02 | Elastic Wall: Fantastic 1.07 |
| Angry Hero | Mythic | Tank | Retune | Rage Smash 1.09 | Rage Smash 1.09 | World Breaker Smash 1.06 |
| Ring Hero | Mythic | Fighter | Keep | Ten Rings 1.12 | Ten Rings 1.12 | Ten Rings: Master of the Rings 1.06 |
| Thunder Hero | Mythic | Fighter | Retune | Thunder Storm 1.05 | Thunder Storm 1.05 | Thunder Storm: God of Thunder 1.03 |
| Conqueror | Mythic | Range | Retune | Time Rift 1.04 | Time Rift 1.04 | Time Rift: Master of Time 0.96 |
| Hellene | Mythic | Range | Retune | Blade Field 1.08 | Blade Field 1.08 | Blade Field: Queen of the Dead 1.00 |
| Mad Robot | Mythic | Range | Retune | Annihilation Ray 1.05 | Annihilation Ray 1.05 | Annihilation Ray: Omega 0.98 |
| Metal Surfer | Mythic | Range | New | Power Cosmic 1.04 | Power Cosmic 1.04 | Power Cosmic: Sentinel of the Spaceways 0.96 |
| Mind Professor | Mythic | Range | Retune | Mind Lock 0.98 | Mind Lock 0.98 | Mind Lock: Cerebro Amplified 0.97 |
| Senti Robot | Mythic | Range | New | Sentinel Beam 1.09 | Sentinel Beam 1.09 | Sentinel Beam: Mark II 1.00 |
| Skull Rider | Mythic | Range | New | Penance Stare 1.07 | Penance Stare 1.07 | Penance Stare: Spirit of Vengeance 1.00 |
| Storm Mutant | Mythic | Range | Retune | Thunder Squall 1.08 | Thunder Squall 1.08 | Thunder Squall: Goddess of the Storm 1.05 |
| Jean Gravy | Mythic | Support | New | Phoenix Force 1.05 | Phoenix Force 1.05 | Phoenix Force: Rising Flame 1.07 |
| Sorcerer Hero | Mythic | Support | Retune | Time Loop 1.04 | Time Loop 1.04 | Time Loop: Sorcerer Supreme 1.00 |
| Crisis | Secret | Tank | New | Survival of the Fittest 1.07 | Survival of the Fittest 1.07 | none |
| God Killer | Secret | Fighter | Keep | Necrosword Reaping 0.95 | Necrosword Reaping 0.95 | none |
| Saber | Secret | Fighter | New | Daywalker Cross 1.00 | Daywalker Cross 1.00 | none |
| Professor Magnet | Secret | Range | Retune | Iron Sphere 1.06 | Iron Sphere 1.06 | none |
| Red Witch | Secret | Range | Retune | Chaos Hex 1.04 | Chaos Hex 1.04 | none |
| Invisible Hero | Secret | Support | Retune | Force Fields 1.03 | Force Fields 1.03 | none |
| Oracle | Secret | Support | Keep | Radiant Aegis 0.96 | Radiant Aegis 0.96 | none |
| Gauntlet Titan | Divine | Tank | Retune | Snap 0.35 | Snap 0.88 | none |
| Athena | Divine | Fighter | New | Sword Sun 1.12 | Sword Sun 1.12 | none |
| Azure Marvel | Divine | Fighter | New | Antimatter Burst 0.98 | Antimatter Burst 0.98 | none |
| Infinity Mad Robot | Divine | Fighter | New | Infinity Annihilation 0.65 | Infinity Annihilation 0.98 | none |
| Symbiote Father | Divine | Fighter | New | King in Black 1.07 | King in Black 1.07 | none |
| Dr Demice | Divine | Range | Retune | Doom's Judgement 1.11 | Doom's Judgement 1.11 | none |
| Onslay | Divine | Range | New | Psionic Cataclysm 1.12 | Psionic Cataclysm 1.12 | none |

<!-- SUMMARY END -->

## Every hero's kit

By rarity, then class. "Now" is the ultimate in the game today. The numbers in brackets are the
price and the budget.

<!-- KITS START -->

### Rare

Budgets: Ultimate 12, passive 12 (15 for a Support); ascended: ultimate 14, passive 15 (18.75 for a Support). Stats: 1x the class's Rare stats.

#### Beasto (`Beasto`): Rare Tank, Mutant

- **Verdict: Retune.** Bounding from enemy to enemy is still right for Beast (Beasto), but it was a Fighter's move (damage, and Might on himself) and he's a Tank now: less damage, and he draws the enemies onto himself.
- **Now:** Bounding Fury (BoundingFury: 2.5x, Taunt to self), worth 12.6 of 12.
- **Stats** (Bruiser: -8% HP, attacks every 1.15 s): 1380 HP, 52 attack, an attack every 1.15 s, 8% crit, range 6 (in the game).
- **Ultimate: Bounding Fury** (12.6 of 12). Bounds from enemy to enemy: 2.5x attack to every enemy in place. Then he Taunts for 4 s and, agile as ever, dodges 20% of attacks for 4 s.
- **Look:** Kept: the bounding scene he has now.
- **Passive: Bounce Back** (11.6 of 12). The first time each wave his HP drops below 50%, he springs back: he heals 15% of his max HP and dodges 25% of attacks for 3 s.
- **Ascended ultimate: Bounding Fury: Unleashed** (14.9 of 14). As Bounding Fury, and he heals 3% of his max HP for each enemy he hits.
- **Ascended passive** (16.0 of 15). He heals 25% instead of 15%.

#### Invisible Warrior (`InvisibleWarrior`): Rare Tank, Cosmic

- **Verdict: Replace.** Unseen Frenzy (five hits on one enemy, and Blind) is a Fighter's move and cost 1.6 times a Rare's budget; he's a Tank now. Thrown away for a spin with both knives that holds the enemies' attention.
- **Now:** Destroyer's Spin (DestroyersSpin: 2.5x, Bleed to hit, Taunt to self, Reflect to self), worth 11.8 of 12.
- **Stats** (Bruiser: -8% HP, attacks every 1.15 s): 1380 HP, 52 attack, an attack every 1.15 s, 8% crit, range 6 (in the game).
- **Ultimate: Destroyer's Spin** (11.8 of 12). Spins through the enemies with both knives: 2.5x attack to every enemy in place, and they Bleed (8% of attack a second, 4 s). Then he Taunts for 5 s and sends 30% of the damage he takes back at the attacker (Reflect) for 5 s.
- **Look:** New: the redrawn sheet's knives and spin pose; an X of knife cuts on each enemy.
- **Passive: Grudge** (13.0 of 12). When an enemy hits him, he hits back for 30% of his attack (at most once a second).
- **Ascended ultimate: Destroyer's Spin: Twin Blades** (13.3 of 14). Two spins of 1.5x attack each through every enemy in place, with the same Bleed, Taunt and Reflect.
- **Ascended passive** (17.0 of 15). His hit-backs also make the attacker Bleed (8% of attack a second, 4 s).

#### Mpaku (`Mpaku`): Rare Tank, Skill

- **Verdict: Replace.** Great Ape Spirit needs the gorilla, which the redrawn sheet doesn't have, and cost 1.7 times a Rare's budget. Replaced with a club slam that fits his new sheet and a Tank.
- **Now:** Great Ape Slam (GreatApeSlam: 2x, Weaken to hit, Taunt to self), worth 12.4 of 12.
- **Stats** (Standard: the class's usual stats): 1500 HP, 52 attack, an attack every 1.3 s, 8% crit, range 6 (in the game).
- **Ultimate: Great Ape Slam** (12.4 of 12). Leaps and slams his club: 2x attack to the front enemies, they deal 20% less damage (Weaken) for 4 s, and he Taunts for 3 s.
- **Look:** New: the club and slam poses of the redrawn sheet; a crack in the ground under the front enemies.
- **Passive: Gorilla Grip** (10.8 of 12). When an enemy hits him, 15% of the time he grabs it: it's Stunned for 1 s (on a boss, its special is pushed back).
- **Ascended ultimate: Great Ape Slam: Chieftain** (15.6 of 14). 2.5x attack to the front enemies, Weaken 25% for 4 s, and he Taunts for 4 s.
- **Ascended passive** (14.4 of 15). 20% of the time.

#### Reptile (`Reptile`): Rare Tank, Science

- **Verdict: New.** New hero (stand-in: Hold the Line). The Lizard: claws, a tail and limbs that grow back, so a Tank that lasts by healing himself.
- **Now:** Tail Sweep (TailSweep: 2x, Slow to hit, Regen to self), worth 13.3 of 12.
- **Stats** (Standard: the class's usual stats): 1500 HP, 52 attack, an attack every 1.3 s, 8% crit, range 6 (in the game).
- **Ultimate: Tail Sweep** (13.3 of 12). His tail sweeps the front enemies: 2x attack, and they're Slowed 25% for 3 s. He regenerates 3% of his max HP a second (Regen) for 4 s.
- **Look:** New: the tail and claw pieces of his sheet; a tail arc through the front enemies.
- **Passive: Regrowth** (12.2 of 12). While his HP is below 50%, he regenerates 3% of his max HP a second.
- **Ascended ultimate: Tail and Claw** (14.9 of 14). As Tail Sweep, and his claws make every enemy hit Bleed (8% of attack a second, 4 s); the Regen lasts 5 s.
- **Ascended passive** (16.2 of 15). It starts below 60% HP.

#### Rino (`RinoHero`): Rare Tank, Science

- **Verdict: New.** New hero (stand-in: Hold the Line). Rhino: armor and a charge, so both his ultimate and his passive are charges that stun.
- **Now:** Rhino Charge (RhinoCharge: 2.5x, 1.5 s, Guard to self), worth 13.1 of 12.
- **Stats** (Wall: +10% HP, -10% attack): 1650 HP, 47 attack, an attack every 1.3 s, 8% crit, range 6 (in the game).
- **Ultimate: Rhino Charge** (13.1 of 12). Charges through the line: 2.5x attack to every enemy in place, and the front one is stunned for 1.5 s. He takes 30% less damage (Guard) for 3 s.
- **Look:** New: his sheet's charge pose, horn first, dust behind him.
- **Passive: Battering Ram** (12.9 of 12). His first attack in each wave is a charge: double damage, and it stuns its target for 1.5 s.
- **Ascended ultimate: Rhino Stampede** (14.6 of 14). 2x attack to every enemy in place, each stunned for 1 s, and Guard 30% for 3 s.
- **Ascended passive** (16.1 of 15). The charge deals triple damage.

#### Trunk (`Trunk`): Rare Tank, Cosmic

- **Verdict: Retune.** Rooting the front enemies is right for a Tank, but holding them 2.5 s with 3x damage was twice a Rare's budget. A shorter hold, less damage, and bark, which is how Trunk protects.
- **Now:** Root Snare (RootSnare: 1.5x, 1 s, Shield to self), worth 13.2 of 12.
- **Stats** (Wall: +10% HP, -10% attack): 1650 HP, 47 attack, an attack every 1.3 s, 8% crit, range 6 (in the game).
- **Ultimate: Root Snare** (13.2 of 12). Roots burst up under the front enemies: 1.5x attack, and they're held for 1 s. Bark covers him: a Shield of 15% of his max HP.
- **Look:** Kept, with the redrawn sheet's roots and root cage.
- **Passive: Bark Shield** (10.8 of 12). When another hero drops below 30% HP, Trunk wraps it in bark: a Shield of 15% of that hero's max HP (once per hero each wave).
- **Ascended ultimate: Root Cage** (15.4 of 14). As Root Snare, and the hero with the least HP gets a bark Shield of 15% of its max HP too.
- **Ascended passive** (14.5 of 15). The bark Shield is 20%.

#### Agent Hero (`AgentHero`): Rare Fighter, Skill

- **Verdict: Retune.** Shock Chain fits Black Widow (Agent Hero), but a 1.5 s stun on every enemy plus 2.5x was 1.4 times a Rare's budget.
- **Now:** Widow's Line (ShockChain: 1.5x), worth 4.5 of 12.
- **Stats** (Duelist: -5% attack, 22% crit): 1050 HP, 61 attack, an attack every 1 s, 22% crit, range 6 (in the game).
- **Ultimate: Widow's Line** (12.5 of 12). Swings on her grapple line to the enemy at the back: 5x attack, and it's stunned for 1.5 s; her batons shock every enemy in place on the way for 1.5x.
- **Look:** New: her grapple line from the sheet, a swing over the line to the back, and the baton sparks.
- **Passive: Widow's Bite** (13.0 of 12). Every 4th attack is a shock baton strike: 80% more damage, 160% more against a Stunned, Frozen or Slowed enemy.
- **Ascended ultimate: Widow's Line: Red Room** (14.5 of 14). 5.5x to the back enemy, stunned for 1.8 s; the batons deal 1.8x.
- **Ascended passive** (16.2 of 15). Baton strikes deal 100% more, 200% more against a Stunned, Frozen or Slowed enemy.

#### Akoya (`Akoya`): Rare Fighter, Skill

- **Verdict: Retune.** Six spear thrusts that break armor are right for her, but cost 1.4 times a Rare's budget. Lighter thrusts.
- **Now:** Spear Storm (SpearStorm: 1.6x x6 hits, Armor break to hit), worth 12.8 of 12.
- **Stats** (Standard: the class's usual stats): 1050 HP, 64 attack, an attack every 1 s, 15% crit, range 6 (in the game).
- **Ultimate: Spear Storm** (12.8 of 12). Six spear thrusts of 1.6x attack at the front enemy (if it falls, the rest go to the next one); each breaks its armor: Armor break 20% for 5 s.
- **Look:** Kept, with the redrawn sheet's spear.
- **Passive: Spear Through** (13.5 of 12). Every 4th thrust pierces: its target and the enemy behind it each take 100%.
- **Ascended ultimate: Spear Storm: Dora Milaje** (15.2 of 14). Seven thrusts of 1.6x, Armor break 25% for 5 s.
- **Ascended passive** (16.2 of 15). The piercing thrust deals 120% to each.

#### Condor (`CondorHero`): Rare Fighter, Tech

- **Verdict: New.** New hero (stand-in: Finishing Blow). A winged hunter: he circles, then dives on the weakest enemy.
- **Now:** Talon Dive (TalonDive: 1x), worth 3.0 of 12.
- **Stats** (Assassin: -12% HP, +10% attack, 20% crit): 920 HP, 70 attack, an attack every 1 s, 20% crit, range 6 (in the game).
- **Ultimate: Talon Dive** (11.8 of 12). Razor feathers rain on every enemy in place (1x attack each), then he dives onto the enemy with the least HP for 7x. If it falls, he gets 30 energy back.
- **Look:** New: his sheet's mech wings, feathers and dive pose.
- **Passive: Circling** (13.5 of 12). Every 6 s he swoops on the enemy with the least HP for 150% of his attack.
- **Ascended ultimate: Talon Dive: Apex** (14.3 of 14). Feathers of 1.5x each, a dive of 8x, and 30 energy back if it kills.
- **Ascended passive** (16.2 of 15). Every 5 s.

#### Cross Skeleton (`CrossSkeletonHero`): Rare Fighter, Skill

- **Verdict: New.** New hero (stand-in: Finishing Blow). Crossbones: explosive punches and a short temper.
- **Now:** Detonator Punch (DetonatorPunch: 4x), worth 4.0 of 12.
- **Stats** (Brawler: +15% HP, -5% attack): 1210 HP, 61 attack, an attack every 1 s, 15% crit, range 6 (in the game).
- **Ultimate: Detonator Punch** (11.5 of 12). Punches a charge onto the front enemy: 4x attack. 2 s later it blows: 2.5x attack to every enemy in place (it blows even if that enemy has fallen).
- **Look:** New: his sheet's explosive punch; a blinking charge on the enemy, then a blast cloud along the line.
- **Passive: Short Fuse** (13.7 of 12). The first time each wave his HP drops below 50%, he blows up: 150% of his attack to every enemy in place, and Might 30% for 5 s.
- **Ascended ultimate: Detonator Punch: Payload** (14.0 of 14). A 5x punch, and the blast deals 3x.
- **Ascended passive** (16.6 of 15). The blast deals 200%.

#### Dare Demon (`DareDemon`): Rare Fighter, Skill

- **Verdict: Retune.** The billy club bouncing along the line is right, but Blind on every enemy it touched (50% for 4 s) made it twice a Rare's budget.
- **Now:** Billy Club Ricochet (Ricochet: 1.3x x6 hits, Blind to hit), worth 12.7 of 12.
- **Stats** (Duelist: -5% attack, 22% crit): 1050 HP, 61 attack, an attack every 1 s, 22% crit, range 6 (in the game).
- **Ultimate: Billy Club Ricochet** (12.7 of 12). Six bounces of 1.3x attack along the line, front to back and back again; each enemy hit is Blinded 25% for 3 s.
- **Look:** Kept.
- **Passive: Radar Sense** (12.0 of 12). He can't be Blinded, and he deals 40% more damage to Blinded enemies.
- **Ascended ultimate: Billy Club Ricochet: Without Fear** (14.9 of 14). Seven bounces of 1.3x, Blind 30% for 3 s.
- **Ascended passive** (17.0 of 15). 60% more damage to Blinded enemies.

#### Stinger (`StingerHero`): Rare Fighter, Science

- **Verdict: New.** New hero (stand-in: Finishing Blow). Scorpion: a venom tail, so Poison.
- **Now:** Venom Tail (VenomTail: 2.5x x3 hits, Poison to hit, Weaken to hit), worth 12.0 of 12.
- **Stats** (Standard: the class's usual stats): 1050 HP, 64 attack, an attack every 1 s, 15% crit, range 6 (in the game).
- **Ultimate: Venom Tail** (12.0 of 12). The tail stabs the enemy with the most HP three times for 2.5x attack each, Poisons it (2% of its max HP a second, 6 s) and Weakens it 25% for 5 s.
- **Look:** New: his sheet's tail and venom pieces.
- **Passive: Neurotoxin** (12.2 of 12). His attacks Poison their target (1.5% of its max HP a second, 3 s).
- **Ascended ultimate: Venom Tail: Spreading Venom** (15.6 of 14). As Venom Tail, and the Poison spreads to every other enemy in place.
- **Ascended passive** (16.2 of 15). 2% of max HP a second.

#### Arrow Hero (`ArrowHero`): Rare Range, Skill

- **Verdict: Retune.** The explosive arrow is right for Hawkeye (Arrow Hero); it was a little under a Rare's budget. More splash and a hotter Burn.
- **Now:** Explosive Arrow (ExplosiveArrow: 6x, 2x splash, Burn to hit), worth 11.5 of 12.
- **Stats** (Standard: the class's usual stats): 760 HP, 76 attack, an attack every 1.2 s, 15% crit, range 32 (in the game).
- **Ultimate: Explosive Arrow** (11.5 of 12). An arrow bursts on the front enemy: 6x attack, 2x to every enemy behind it, and they all Burn (10% of attack a second, 5 s).
- **Look:** Kept as it is (the owner's review, 2026-12-13: good already).
- **Passive: Trick Arrows** (10.8 of 12). Every 5th shot is an explosive arrow: 60% more damage to its target, and 30% of his attack to every other enemy in place.
- **Ascended ultimate: Explosive Volley** (13.5 of 14). 7x to the front enemy, 2.5x to every enemy behind it, Burn 10% for 5 s.
- **Ascended passive** (13.5 of 15). Every 4th shot.

#### Cowseye (`CowseyeHero`): Rare Range, Skill

- **Verdict: New.** New hero (stand-in: Barrage). Bullseye: he never misses, and he finishes what's hurt.
- **Now:** Bullseye (ArrowRain: 2.3x x5 hits), worth 12.5 of 12.
- **Stats** (Sniper: +21% attack, attacks every 1.45 s, 20% crit): 760 HP, 92 attack, an attack every 1.45 s, 20% crit, range 32 (in the game).
- **Ultimate: Bullseye** (12.5 of 12). Five knives of 2.3x attack, each at the enemy with the least HP at that moment; a knife at an enemy below 30% HP deals double.
- **Look:** Kept (the owner's review, 2026-12-13: good already): the stand-in Barrage's falling knives, now on the enemy with the least HP.
- **Passive: Ricochet Shot** (13.0 of 12). +2% crit chance, and each crit bounces to another enemy for 100% of his attack.
- **Ascended ultimate: Bullseye: Never Miss** (14.7 of 14). Six knives.
- **Ascended passive** (16.0 of 15). The bounce deals 130%.

#### Galaxy Lord (`GalaxyLord`): Rare Range, Tech

- **Verdict: Retune.** Twin Blasters fits Star-Lord (Galaxy Lord); one more shot brings it to a Rare's budget.
- **Now:** Twin Blasters (TwinBlasters: 1.7x x7 hits), worth 11.9 of 12.
- **Stats** (Gunner: -20% attack, attacks every 0.95 s): 760 HP, 61 attack, an attack every 0.95 s, 15% crit, range 32 (in the game).
- **Ultimate: Twin Blasters** (11.9 of 12). Seven blaster shots of 1.7x attack at the front enemy (if it falls, the rest go to the next one).
- **Look:** Kept as it is (the owner's review, 2026-12-13: good already).
- **Passive: Awesome Mix** (13.5 of 12). At the start of each wave, every hero attacks 15% faster (Haste) for 3 s.
- **Ascended ultimate: Twin Blasters: Legendary Outlaw** (13.6 of 14). Eight shots of 1.7x.
- **Ascended passive** (16.6 of 15). And he gets 8 energy at the start of each wave.

#### Red Skeleton (`RedSkeleton`): Rare Range, Tech

- **Verdict: Retune.** The cube's beams on the weakest enemies fit Red Skull (Red Skeleton); a little over budget.
- **Now:** Cube Surge (CubeSurge: 2x x3 hits, Might to team), worth 11.2 of 12.
- **Stats** (Standard: the class's usual stats): 760 HP, 76 attack, an attack every 1.2 s, 15% crit, range 32 (in the game).
- **Ultimate: Cube Surge** (11.2 of 12). Three tesseract beams of 2x attack at the enemy with the most HP, and he gives the order: every hero deals 20% more damage (Might) for 4 s.
- **Look:** Changed (the owner's review, 2026-12-13): he doesn't throw the cube any more; the beams shoot from his gun into the strongest enemy. A red command glow over the team.
- **Passive: Cube Hunger** (12.9 of 12). Every enemy he finishes gives him 20 energy, and he deals 15% more damage to enemies below 50% HP.
- **Ascended ultimate: Cube Surge: Cosmic Cube** (13.2 of 14). Four beams.
- **Ascended passive** (16.5 of 15). 25 energy a kill, and 20% more damage below 50% HP.

#### Rocket Vermin (`RocketVermin`): Rare Range, Tech

- **Verdict: Retune.** Grenades on the front enemies fit Rocket; it was under budget, so they break armor now.
- **Now:** Grenade Barrage (GrenadeBarrage: 3x, Armor break to hit), worth 12.9 of 12.
- **Stats** (Gunner: -20% attack, attacks every 0.95 s): 760 HP, 61 attack, an attack every 0.95 s, 15% crit, range 32 (in the game).
- **Ultimate: Grenade Barrage** (12.9 of 12). Grenades on the front enemies: 3x attack, Armor break 15% for 4 s.
- **Look:** Changed (the owner's review, 2026-12-13): the grenades scatter from the launcher at once, one to each enemy, instead of one cluster round that splits over the line.
- **Passive: Big Guns** (11.8 of 12). Every 4th shot is a rocket: 35% of his attack to every enemy in place.
- **Ascended ultimate: Grenade Barrage: Heavy Payload** (14.4 of 14). 3.5x attack, Armor break 15% for 4 s.
- **Ascended passive** (15.2 of 15). The rocket deals 45%.

#### Zapper (`ZapperHero`): Rare Range, Tech

- **Verdict: New.** New hero (stand-in: Barrage). Shocker: vibro-blasts that shake the whole line.
- **Now:** Vibro Shockwave (VibroShockwave: 2x, Slow to hit), worth 11.9 of 12.
- **Stats** (Standard: the class's usual stats): 760 HP, 76 attack, an attack every 1.2 s, 15% crit, range 32 (in the game).
- **Ultimate: Vibro Shockwave** (11.9 of 12). A shockwave rolls through the line: 2x attack to every enemy in place, Slow 30% for 3 s.
- **Look:** New (the owner's review, 2026-12-13: needs a look of its own): his sheet's vibro waves and ground rings.
- **Passive: Vibro Gauntlets** (11.0 of 12). Each shot also shakes the enemy behind its target: 25% of his attack.
- **Ascended ultimate: Vibro Shockwave: Aftershock** (13.8 of 14). 2.3x to every enemy in place, Slow 30% for 3 s, and the front one is stunned for 0.5 s.
- **Ascended passive** (15.4 of 15). 35%.

#### Nicholas Furios (`NicholasFurios`): Rare Support, Skill

- **Verdict: Retune.** Orders that speed the team up are right for Nick Fury (Nicholas Furios), but +50% attack speed for 6 s and 15 energy was nearly three times a Rare's budget: the strongest ultimate in the game for its rarity.
- **Now:** Field Orders (FieldOrders: 4 s, 10 energy, +20% attack speed), worth 11.9 of 12.
- **Stats** (Standard: the class's usual stats): 950 HP, 54 attack, an attack every 1.1 s, 10% crit, range 30 (in the game).
- **Ultimate: Field Orders** (11.9 of 12). Every hero attacks 20% faster (Haste) for 4 s, and every other hero gets 10 energy.
- **Look:** Kept.
- **Passive: Marked Target** (16.2 of 15). His shots mark their target: it takes 8% more damage from every hero for 3 s (Armor break 8%). At the start of a battle every hero has 10 energy.
- **Ascended ultimate: Field Orders: Director** (14.7 of 14). Haste 20% for 5 s, and 12 energy to every other hero.
- **Ascended passive** (19.7 of 18.75). The mark is 10%.

#### Wung (`Wung`): Rare Support, Mystic

- **Verdict: New.** New hero (stand-in: Guardian Field). Wong: a golden dome, sling-ring portals and healing sparkles.
- **Now:** Shield of the Seraphim (ShieldOfTheSeraphim: 4 s, 0.1 heal, -20% damage taken), worth 12.2 of 12.
- **Stats** (Standard: the class's usual stats): 950 HP, 54 attack, an attack every 1.1 s, 10% crit, range 30 (in the game).
- **Ultimate: Shield of the Seraphim** (12.2 of 12). A golden dome over the team: every hero takes 20% less damage (Guard) for 4 s, heals 10% of its max HP, and loses its debuffs.
- **Look:** New: his sheet's golden dome and heal sparkles.
- **Passive: Ward of Kamar-Taj** (16.2 of 15). Every 5 s, the hero with the least HP regenerates 2% of its max HP a second for 3 s.
- **Ascended ultimate: Shield of the Seraphim: Sorcerer's Dome** (15.1 of 14). Guard 25% for 5 s, heal 10%, debuffs end.
- **Ascended passive** (19.0 of 18.75). The ward also ends one debuff on that hero.

### Epic

Budgets: Ultimate 14, passive 15 (18.75 for a Support); ascended: ultimate 16.5, passive 18 (22.5 for a Support). Stats: 1.08x the class's Rare stats.

#### Bosspin (`BosspinHero`): Epic Tank, Skill

- **Verdict: New.** New hero (stand-in: Hold the Line). Kingpin: a heavyweight who shrugs off hits and crushes the front.
- **Now:** Kingpin's Crush (KingpinsCrush: 4x, 1.5 s, 2.5x splash, Taunt to self), worth 13.6 of 14.
- **Stats** (Wall: +10% HP, -10% attack): 1780 HP, 51 attack, an attack every 1.3 s, 8% crit, range 6 (in the game).
- **Ultimate: Kingpin's Crush** (13.6 of 14). Grabs the front enemy and hurls it through the line: 4x attack to it, and it lands Stunned for 1.5 s (on a boss, its special is pushed back); every enemy behind it takes 2.5x. He Taunts for 4 s.
- **Look:** New: his sheet's brawler grab; the thrown enemy tumbles through the line and lands dazed.
- **Passive: Heavyweight** (16.7 of 15). Every 5th hit he takes deals half damage.
- **Ascended ultimate: Kingpin's Crush: Kingpin of Crime** (16.6 of 16.5). 5x to the thrown enemy, Stunned for 2 s; 3x to the ones behind it.
- **Ascended passive** (18.0 of 18). While he Taunts, every 4th hit is halved instead.

#### Cull Obsi (`CullObsi`): Epic Tank, Cosmic

- **Verdict: New.** New hero (stand-in: Hold the Line). Cull Obsidian: a chain hammer and a hide like rock.
- **Now:** Chain Hammer (ChainHammer: 2.5x, 1.5 s, Armor break to hit), worth 14.4 of 14.
- **Stats** (Bruiser: -8% HP, attacks every 1.15 s): 1490 HP, 56 attack, an attack every 1.15 s, 8% crit, range 6 (in the game).
- **Ultimate: Chain Hammer** (14.4 of 14). Swings the hammer on its chain through the line: 2.5x attack to every enemy in place, the front one stunned for 1.5 s, and every one hit Armor broken 15% for 4 s.
- **Look:** New: his sheet's chain hammer and slam.
- **Passive: Obsidian Hide** (14.6 of 15). Every 8 s his hide hardens: he takes 25% less damage (Guard) for 3 s.
- **Ascended ultimate: Chain Hammer: Black Order** (15.9 of 16.5). 3x attack, with the same stun and Armor break.
- **Ascended passive** (17.5 of 18). Guard 30%.

#### Gravelman (`GravelmanHero`): Epic Tank, Science

- **Verdict: New.** New hero (stand-in: Hold the Line). Sandman: shots pass through sand, and he can grow into a giant.
- **Now:** Sand Giant (SandGiant: Guard to self, Taunt to self), worth 14.8 of 14.
- **Stats** (Standard: the class's usual stats): 1620 HP, 56 attack, an attack every 1.3 s, 8% crit, range 6 (in the game).
- **Ultimate: Sand Giant** (14.8 of 14). Grows into a giant of sand for 5 s: he takes 35% less damage (Guard), Taunts, and his attacks hit every enemy in place.
- **Look:** New: his sheet's giant sand form and sand fists; he grows for the 5 s.
- **Passive: Sand Body** (16.7 of 15). Shots pass through him: he takes 25% less damage from ranged enemies.
- **Ascended ultimate: Sand Giant: Sandstorm** (17.7 of 16.5). The same, for 6 s.
- **Ascended passive** (20.0 of 18). 30% less damage from ranged enemies.

#### Insect Man (`InsectMan`): Epic Tank, Tech

- **Verdict: Retune.** Growing giant and stomping fits Ant-Man (Insect Man), but it dealt no damage and its 2.5 s stun on the whole screen was over budget; and bosses can't be held now.
- **Now:** Quantum Quake (QuantumQuake: 1.5x, 1.5 s), worth 14.8 of 14.
- **Stats** (Bruiser: -8% HP, attacks every 1.15 s): 1490 HP, 56 attack, an attack every 1.15 s, 8% crit, range 6 (in the game).
- **Ultimate: Quantum Quake** (14.8 of 14). Grows giant and stomps: 1.5x attack to every enemy on the screen, each stunned for 1.5 s.
- **Look:** Kept.
- **Passive: Shrink** (15.0 of 15). While his HP is below 50%, he shrinks: he dodges 20% of attacks.
- **Ascended ultimate: Quantum Quake: Giant-Size** (15.8 of 16.5). 1.8x attack, with the same stun.
- **Ascended passive** (18.8 of 18). He dodges 25%.

#### Shield Hero (`ShieldHero`): Epic Tank, Science

- **Verdict: Retune.** The shield charge is Captain America's (Shield Hero), but 4x, a 1.5 s stun on every front enemy and Guard on himself was 1.8 times an Epic's budget. Now he leads the charge: the team speeds up behind him.
- **Now:** Shield Charge (ShieldCharge: 2x, 1 s, Haste to team), worth 13.6 of 14.
- **Stats** (Standard: the class's usual stats): 1620 HP, 56 attack, an attack every 1.3 s, 8% crit, range 6 (in the game).
- **Ultimate: Shield Charge** (13.6 of 14). Charges the front enemies with his shield: 2x attack, the front one stunned for 1 s; he signals the advance: every hero attacks 15% faster (Haste) for 4 s.
- **Look:** Kept.
- **Passive: Shield Bounce** (15.6 of 15). Every 4th attack throws his shield: it bounces through every enemy in place for 50% of his attack.
- **Ascended ultimate: Avengers Assemble** (16.2 of 16.5). 2.5x attack, the front one stunned for 1 s, and Haste 18% for 4 s on the team.
- **Ascended passive** (18.7 of 18). 60%.

#### America Maria (`AmericaMaria`): Epic Fighter, Mystic

- **Verdict: New.** New hero (stand-in: Finishing Blow). America Chavez: she punches through star portals.
- **Now:** Star Portal Barrage (StarPortalBarrage: 2.5x x4 hits), worth 9.0 of 14.
- **Stats** (Brawler: +15% HP, -5% attack): 1300 HP, 66 attack, an attack every 1 s, 15% crit, range 6 (in the game).
- **Ultimate: Star Portal Barrage** (13.5 of 14). Four punches through star portals at random enemies, 2.5x attack each, then a star burst of 1.5x on every enemy in place.
- **Look:** New: her sheet's blue star portals.
- **Passive: Portal Opener** (16.2 of 15). Her first hit on each enemy comes through a portal: 120% more damage.
- **Ascended ultimate: Star Portal Barrage: Utopian** (15.8 of 16.5). Five punches.
- **Ascended passive** (20.0 of 18). 150% more.

#### Cold Soldier (`ColdSoldier`): Epic Fighter, Skill

- **Verdict: Retune.** The metal-arm shockwave with Freeze and Slow is Winter Soldier's (Cold Soldier), but it was 1.5 times an Epic's budget.
- **Now:** Iron Arm Shockwave (ArmShockwave: 5x, 1.5x splash, Freeze to firsthit, Slow to otherhits), worth 14.3 of 14.
- **Stats** (Standard: the class's usual stats): 1130 HP, 69 attack, an attack every 1 s, 15% crit, range 6 (in the game).
- **Ultimate: Iron Arm Shockwave** (14.3 of 14). Punches the front enemy for 5x attack and Freezes it for 1.5 s; the shockwave hits every enemy behind it for 1.5x and Slows them 25% for 3 s.
- **Look:** Kept.
- **Passive: Bionic Arm** (15.5 of 15). Every 4th attack is a metal-arm punch for double damage; against a Slowed or Frozen enemy it's a crit as well.
- **Ascended ultimate: Iron Arm Shockwave: Winter's Fist** (15.8 of 16.5). 5.5x and Freeze 1.5 s on the front one, 2x and Slow 25% for 3 s on the ones behind it.
- **Ascended passive** (20.5 of 18). Every 3rd attack.

#### Corve Glavius (`CorveGlavius`): Epic Fighter, Cosmic

- **Verdict: New.** New hero (stand-in: Finishing Blow). Corvus Glaive: a glaive that keeps him alive.
- **Now:** Glaive Crescent (GlaiveCrescent: 3x, Bleed to return), worth 10.0 of 14.
- **Stats** (Assassin: -12% HP, +10% attack, 20% crit): 1000 HP, 76 attack, an attack every 1 s, 20% crit, range 6 (in the game).
- **Ultimate: Glaive Crescent** (14.5 of 14). Throws the glaive in a crescent through every enemy in place for 3x attack; it comes back through them for 1.5x, and they Bleed (8% of attack a second, 4 s).
- **Look:** New: his sheet's glaive throw and crescents.
- **Passive: Black Order Zeal** (15.8 of 15). Each hit on the same enemy deals 8% more than the last, up to 40% more; a new target starts over. Once a wave, when he would fall, he's left at 1 HP and can't drop below it (Undying) for 2 s.
- **Ascended ultimate: Glaive Crescent: Glaive of Immortality** (16.0 of 16.5). 3.5x out, 1.5x back, and the same Bleed.
- **Ascended passive** (19.0 of 18). Up to 50% more.

#### Death Monger (`DeathMonger`): Epic Fighter, Skill

- **Verdict: Keep.** Blade Volley fits him and is on budget (1.1).
- **Now:** Blade Volley (DaggerVolley: 2x x8 hits, Bleed to hit), worth 15.4 of 14.
- **Stats** (Duelist: -5% attack, 22% crit): 1130 HP, 66 attack, an attack every 1 s, 22% crit, range 6 (in the game).
- **Ultimate: Blade Volley** (15.4 of 14). Eight daggers and spears of 2x attack at random enemies, each making its target Bleed (8% of attack a second, 4 s).
- **Look:** Kept, with the redrawn sheet's dagger and spear.
- **Passive: Bloodletter** (16.3 of 15). His crits make their target Bleed (8% of attack a second, 4 s), and he deals 15% more damage to Bleeding enemies.
- **Ascended ultimate: Blade Volley: Death's Harvest** (17.4 of 16.5). Nine blades, Bleed 10%.
- **Ascended passive** (20.5 of 18). 20% more to Bleeding enemies.

#### Deathpool (`Deathpool`): Epic Fighter, Mutant

- **Verdict: Keep.** Katana Cyclone (damage, a big heal on himself, Undying) is exactly Deadpool (Deathpool), and on budget.
- **Now:** Katana Cyclone (KatanaCyclone: 3x, 0.3 heal, Undying to self), worth 14.7 of 14.
- **Stats** (Brawler: +15% HP, -5% attack): 1300 HP, 66 attack, an attack every 1 s, 15% crit, range 6 (in the game).
- **Ultimate: Katana Cyclone** (14.7 of 14). Spins through every enemy in place for 3x attack, then heals 30% of his max HP and can't drop below 1 HP (Undying) for 3 s.
- **Look:** Kept.
- **Passive: Healing Factor** (15.4 of 15). His crits deal 15% more and heal him 4% of his max HP. And he can't stay down: twice a battle, when he falls, he gets back up 5 s later with 20% HP.
- **Ascended ultimate: Katana Cyclone: Maximum Effort** (16.2 of 16.5). 3.5x attack, with the same heal and Undying.
- **Ascended passive** (17.3 of 18). His crits heal 6%.

#### Job Master (`JobMasterHero`): Epic Fighter, Skill

- **Verdict: New.** New hero (stand-in: Finishing Blow). Taskmaster: he copies every fighting style he sees, with a sword and a bouncing shield.
- **Now:** Copycat Combo (CopycatCombo: 1.5x x4 hits, Armor break to finisher), worth 7.9 of 14.
- **Stats** (Duelist: -5% attack, 22% crit): 1130 HP, 66 attack, an attack every 1 s, 22% crit, range 6 (in the game).
- **Ultimate: Copycat Combo** (13.9 of 14). Throws his shield along the line (four bounces of 1.5x attack), then cuts the front enemy with his sword for 6x and breaks its armor (Armor break 15%, 4 s).
- **Look:** New: his sheet's sword and bouncing shield.
- **Passive: Photographic Reflexes** (13.5 of 15). After another hero uses its ultimate, his next 2 attacks deal 50% more.
- **Ascended ultimate: Copycat Combo: Master Mimic** (16.1 of 16.5). Five bounces, a 6x cut, Armor break 20%.
- **Ascended passive** (16.2 of 18). 60% more.

#### Mister Positive (`MisterPositiveHero`): Epic Fighter, Science

- **Verdict: New.** New hero (stand-in: Finishing Blow). Mister Negative: a dark sword, and two sides to him.
- **Now:** Darkforce Slash (DarkforceSlash: 2.8x, Despair to hit), worth 15.4 of 14.
- **Stats** (Standard: the class's usual stats): 1130 HP, 69 attack, an attack every 1 s, 15% crit, range 6 (in the game).
- **Ultimate: Darkforce Slash** (15.4 of 14). His dark sword cuts every enemy in place for 2.8x attack, and they lose hope: Despair 20% for 4 s (they deal 20% less damage, and their specials charge at half speed).
- **Look:** New: his sheet's dark sword and darkforce.
- **Passive: Two Faces** (15.2 of 15). His crits make their target Despair 15% for 2 s, and he deals 15% more damage to enemies in Despair or Weakened.
- **Ascended ultimate: Darkforce Slash: Inner Demon** (17.7 of 16.5). 3x attack, Despair 20% for 5 s.
- **Ascended passive** (17.7 of 18). 20% more damage.

#### Proxima Night (`ProximaNight`): Epic Fighter, Cosmic

- **Verdict: New.** New hero (stand-in: Finishing Blow). Proxima Midnight: a spear thrower who hunts the weak.
- **Now:** Starlight Spears (StarlightSpears: 1.6x x3 hits), worth 14.4 of 14.
- **Stats** (Assassin: -12% HP, +10% attack, 20% crit): 1000 HP, 76 attack, an attack every 1 s, 20% crit, range 6 (in the game).
- **Ultimate: Starlight Spears** (14.4 of 14). Three starlight spears, each through every enemy in place for 1.6x attack.
- **Look:** New: her sheet's spear volleys.
- **Passive: Hunter's Spear** (15.0 of 15). She always attacks the enemy with the least HP, and deals 25% more to enemies below 50% HP.
- **Ascended ultimate: Starlight Spears: Black Order** (16.2 of 16.5). Three spears of 1.8x.
- **Ascended passive** (19.0 of 18). 35% more.

#### Speedy Silver (`SpeedySilver`): Epic Fighter, Science

- **Verdict: Retune.** Mach Blitz is Quicksilver (Speedy Silver); it was 1.3 times an Epic's budget, so lighter runs.
- **Now:** Mach Blitz (MachBlitz: 1.3x x3 hits, Haste to self), worth 14.7 of 14.
- **Stats** (Speedster: -5% HP, -26% attack, attacks every 0.72 s): 1080 HP, 51 attack, an attack every 0.72 s, 15% crit, range 6 (in the game).
- **Ultimate: Mach Blitz** (14.7 of 14). Three runs through the line, 1.3x attack to every enemy in place on each; then he attacks 30% faster (Haste) for 4 s.
- **Look:** Kept.
- **Passive: First to Move** (16.1 of 15). In the first 5 s of each wave he attacks 40% faster.
- **Ascended ultimate: Mach Blitz: Blur** (17.4 of 16.5). Four runs of 1.2x, then Haste 30% for 4 s.
- **Ascended passive** (20.1 of 18). 50% faster.

#### Battle Machine (`BattleMachine`): Epic Range, Tech

- **Verdict: Retune.** Full Arsenal (every gun along the line, and Armor break) is War Machine (Battle Machine); it was 1.3 times an Epic's budget.
- **Now:** Full Arsenal (FullArsenal: 1.1x x3 hits, Armor break to hit), worth 13.8 of 14.
- **Stats** (Standard: the class's usual stats): 820 HP, 82 attack, an attack every 1.2 s, 15% crit, range 32 (in the game).
- **Ultimate: Full Arsenal** (13.8 of 14). Bullets and missiles sweep the line three times: 1.1x attack to every enemy in place each time, Armor break 15% for 4 s.
- **Look:** Kept as it is (the owner's review, 2026-12-13: good already).
- **Passive: Suppressing Fire** (15.4 of 15). The enemy he shoots deals 10% less damage for 2 s (Weaken), and he attacks 3% faster.
- **Ascended ultimate: Full Arsenal: Iron Patriot** (16.0 of 16.5). Three sweeps of 1.2x, Armor break 20%.
- **Ascended passive** (17.8 of 18). Weaken 12%.

#### Gamble (`Gamble`): Epic Range, Mutant

- **Verdict: New.** New hero (stand-in: Barrage). Gambit: kinetically charged cards.
- **Now:** Royal Flush (RoyalFlush: 2x x5 hits), worth 13.4 of 14.
- **Stats** (Standard: the class's usual stats): 820 HP, 82 attack, an attack every 1.2 s, 15% crit, range 32 (in the game).
- **Ultimate: Royal Flush** (13.4 of 14). Five charged cards of 2x attack at random enemies, each a random suit: hearts heal the hero with the least HP 4% of its max HP, diamonds break armor (Armor break 15%, 3 s), clubs Burn (5% of attack a second, 5 s), spades deal double.
- **Look:** New (the owner's review, 2026-12-13: needs a look of its own): his sheet's charged cards, each showing its suit (a red heart, a blue diamond, a green club, a black spade) as it lands.
- **Passive: Kinetic Charge** (15.4 of 15). Each card he throws is charged more than the last: 7% more damage, up to 35% more, until the wave ends.
- **Ascended ultimate: Royal Flush: Ace in the Hole** (16.1 of 16.5). Six cards.
- **Ascended passive** (17.6 of 18). 8% a card, up to 40%.

#### Winged Hero (`WingedHero`): Epic Range, Skill

- **Verdict: Retune.** Wing Storm is Falcon (Winged Hero); the 4 s Slow on every enemy made it 1.35 times an Epic's budget.
- **Now:** Wing Storm (WingStorm: 2.8x, Slow to hit), worth 13.3 of 14.
- **Stats** (Gunner: -20% attack, attacks every 0.95 s): 820 HP, 66 attack, an attack every 0.95 s, 15% crit, range 32 (in the game).
- **Ultimate: Wing Storm** (13.3 of 14). A storm from his wings: 2.8x attack to every enemy in place, Slow 25% for 3 s.
- **Look:** Changed (the owner's review, 2026-12-13): he flies out over the enemy line, shooting down at each enemy as he passes, then flies home.
- **Passive: Gaining Altitude** (14.0 of 15). For each second he isn't hit he deals 3% more damage, up to 18% more; a hit starts it over.
- **Ascended ultimate: Wing Storm: Captain's Wings** (15.5 of 16.5). 3.2x attack, Slow 30% for 3 s.
- **Ascended passive** (19.0 of 18). Up to 24% more.

#### Empathy Alien (`EmpathyAlien`): Epic Support, Skill

- **Verdict: Keep.** Empathic Bloom (a team heal and Regen) is exactly a healer's ultimate, and on budget.
- **Now:** Empathic Bloom (EmpathicBloom: 0.18 heal, Regen to team), worth 15.0 of 14.
- **Stats** (Standard: the class's usual stats): 1030 HP, 58 attack, an attack every 1.1 s, 10% crit, range 30 (in the game).
- **Ultimate: Empathic Bloom** (15.0 of 14). Every hero heals 18% of its max HP and regenerates 3% a second for 4 s.
- **Look:** Kept.
- **Passive: Soothe** (18.3 of 18.75). When a hero drops below 40% HP, she soothes it: Regen 3% a second for 3 s (once every 10 s for each hero). And every 10 s she lulls the enemy with the most HP to sleep for 1 s (a hold: on a boss, its special is pushed back).
- **Ascended ultimate: Empathic Bloom: Full Bloom** (17.5 of 16.5). Heal 20%, and Regen 3% a second for 5 s.
- **Ascended passive** (21.0 of 22.5). She lulls every 8 s.

#### Enigma (`EnigmaHero`): Epic Support, Tech

- **Verdict: New.** New hero (stand-in: Guardian Field). Mysterio: drones, green smoke and illusions.
- **Now:** Fishbowl Drones (FishbowlDrones: 2x x4 hits, Weaken to screen), worth 14.3 of 14.
- **Stats** (Standard: the class's usual stats): 1030 HP, 58 attack, an attack every 1.1 s, 10% crit, range 30 (in the game).
- **Ultimate: Fishbowl Drones** (14.3 of 14). Four drone beams of 2x attack at random enemies, and green smoke Weakens every enemy on the screen 25% for 4 s.
- **Look:** New: his sheet's drones, green beams and illusion orb.
- **Passive: Smoke and Mirrors** (17.5 of 18.75). His attacks wrap their target in smoke: Blind 15% for 2 s.
- **Ascended ultimate: Fishbowl Drones: Grand Illusion** (17.9 of 16.5). Five beams, Weaken 25% for 5 s.
- **Ascended passive** (23.0 of 22.5). Blind 20%.

#### Shukri (`Shukri`): Epic Support, Tech

- **Verdict: Retune.** Pulse Overdrive (+50% team damage for 6 s) was 1.4 times an Epic's budget, and Shuri's (Shukri's) redrawn sheet is hex shields and heals. Half the boost, and a hex shield with it.
- **Now:** Pulse Overdrive (PulseOverdrive: 5 s, +25% damage, Shield to team), worth 14.1 of 14.
- **Stats** (Standard: the class's usual stats): 1030 HP, 58 attack, an attack every 1.1 s, 10% crit, range 30 (in the game).
- **Ultimate: Pulse Overdrive** (14.1 of 14). The team's gear surges: every hero deals 25% more damage (Might) for 5 s and gets a hex Shield of 10% of its max HP.
- **Look:** Kept, with her sheet's hex domes and shields.
- **Passive: Kimoyo Tech** (18.0 of 18.75). Every 8 s the hero with the least HP gets a hex Shield of 10% of its max HP, and every hero's ultimate deals 5% more (special).
- **Ascended ultimate: Pulse Overdrive: Wakandan Tech** (16.9 of 16.5). Might 30% for 5 s, Shields of 12%.
- **Ascended passive** (22.7 of 22.5). Ultimates deal 8% more.

### Legendary

Budgets: Ultimate 16.5, passive 18 (22.5 for a Support); ascended: ultimate 18.5, passive 21 (26.25 for a Support). Stats: 1.17x the class's Rare stats.

#### Giant Buster (`GiantBuster`): Legendary Tank, Tech

- **Verdict: Rework.** A barrier for the team with a Taunt is right for the Hulkbuster (Giant Buster), but the reactor beam it showed isn't on the redrawn sheet. The same idea shown with his slam and rocks, with a little damage.
- **Now:** Buster Barrier (BusterBarrier: 1.5x, 5 s, -35% damage taken, Taunt to self), worth 17.9 of 16.5.
- **Stats** (Wall: +10% HP, -10% attack): 1930 HP, 55 attack, an attack every 1.3 s, 8% crit, range 6 (in the game).
- **Ultimate: Buster Barrier** (17.9 of 16.5). Slams the ground: 1.5x attack to the front enemies, and every hero takes 35% less damage (Guard) for 5 s (shown by its status icon; the rock walls in front of the team were taken out, owner, 2026-12-13). He Taunts for 5 s.
- **Look:** New look: the redrawn sheet's slam and rocks (the reactor beam is gone); a rock wall in front of each hero.
- **Passive: Modular Armor** (18.8 of 18). The first time each wave his HP drops below 50%, a fresh layer of armor deploys: a Shield of 30% of his max HP. He always takes 5% less damage.
- **Ascended ultimate: Buster Barrier: Veronica** (19.5 of 18.5). Guard 40%.
- **Ascended passive** (21.0 of 21). The fresh armor also Taunts for 3 s.

#### Jugg Titan (`JuggTitan`): Legendary Tank, Mystic

- **Verdict: New.** New hero (stand-in: Hold the Line). Juggernaut: nothing stops him.
- **Now:** Unstoppable Charge (UnstoppableCharge: 2x, Guard to self), worth 11.9 of 16.5.
- **Stats** (Wall: +10% HP, -10% attack): 1930 HP, 55 attack, an attack every 1.3 s, 8% crit, range 6 (in the game).
- **Ultimate: Unstoppable Charge** (15.9 of 16.5). Charges through the whole line to the back: 2x attack to every enemy in place and 4x more to the one at the back; he takes 40% less damage (Guard) for 5 s. Nothing stops him, and he stops no one.
- **Look:** New: his sheet's charge, straight through the line, and a heavy impact on the back enemy.
- **Passive: Unstoppable** (18.7 of 18). Nothing holds him: he can't be Stunned, Frozen, Slowed or Time stopped. +8% max HP, and he takes 4% less damage.
- **Ascended ultimate: Unstoppable Charge: Crimson Gem** (17.4 of 18.5). 2.5x attack.
- **Ascended passive** (20.7 of 21). +10% max HP.

#### Rock Hero (`RockHero`): Legendary Tank, Science

- **Verdict: Retune.** Flattening the front enemies is the Thing's (Rock Hero's) and the best joke in the game, but 6 s of Flattened on all of them was 1.5 times a Legendary's budget.
- **Now:** Boulder Crash (BoulderCrash: 2.5x, Flattened to hit), worth 17.9 of 16.5.
- **Stats** (Wall: +10% HP, -10% attack): 1930 HP, 55 attack, an attack every 1.3 s, 8% crit, range 6 (in the game).
- **Ultimate: Boulder Crash** (17.9 of 16.5). Clobbers the front enemies: 2.5x attack, and they're Flattened for 4 s (they take 20% more damage and attack 20% slower).
- **Look:** Kept.
- **Passive: Rock Skin** (20.5 of 18). He takes 6% less damage, and deals 30% more to Flattened enemies.
- **Ascended ultimate: Boulder Crash: Clobbering Time** (20.5 of 18.5). Flattened for 5 s.
- **Ascended passive** (23.9 of 21). 8% less damage.

#### Steel Mutant (`SteelMutant`): Legendary Tank, Mutant

- **Verdict: Retune.** One huge punch with Armor break is Colossus (Steel Mutant), but as a Tank's move: a little less damage, and he draws the enemies onto himself.
- **Now:** Titanium Haymaker (TitaniumHaymaker: 12x, Armor break to hit, Taunt to self), worth 16.8 of 16.5.
- **Stats** (Standard: the class's usual stats): 1760 HP, 61 attack, an attack every 1.3 s, 8% crit, range 6 (in the game).
- **Ultimate: Titanium Haymaker** (16.8 of 16.5). One huge punch on the enemy with the most HP: 12x attack, Armor break 20% for 5 s; he Taunts for 4 s.
- **Look:** Kept.
- **Passive: Organic Steel** (19.0 of 18). The first time he's hit each wave, he turns to steel: he takes 40% less damage (Guard) and deals 20% more for 4 s.
- **Ascended ultimate: Titanium Haymaker: Steel Colossus** (19.6 of 18.5). 14x attack, Armor break 25%.
- **Ascended passive** (23.8 of 21). For 5 s.

#### Stone Giant (`StoneGiant`): Legendary Tank, Skill

- **Verdict: Retune.** The slam with Slow is right and near budget; it gets a Taunt, as a Tank's should.
- **Now:** Seismic Slam (SeismicSlam: 3x, Slow to hit, Taunt to self), worth 16.5 of 16.5.
- **Stats** (Bruiser: -8% HP, attacks every 1.15 s): 1610 HP, 61 attack, an attack every 1.15 s, 8% crit, range 6 (in the game).
- **Ultimate: Seismic Slam** (16.5 of 16.5). Leaps and slams the ground, rock spikes rising under every enemy in place: 3x attack, Slow 30% for 3 s; he Taunts for 4 s.
- **Look:** Kept, with the redrawn sheet's club and rock spikes.
- **Passive: Mountain's Weight** (17.6 of 18). His attacks Slow their target 15% for 2 s.
- **Ascended ultimate: Seismic Slam: Mountain Breaker** (18.4 of 18.5). Slow 30% for 4 s.
- **Ascended passive** (23.0 of 21). Slow 20%.

#### Symbiote Vigilante (`SymbioteVigilante`): Legendary Tank, Cosmic

- **Verdict: Retune.** Tendrils bursting up across the screen is Venom (Symbiote Vigilante), but it was 1.4 times a Legendary's budget.
- **Now:** Tendril Eruption (TendrilEruption: 2x, 1 s, Poison to hit), worth 16.2 of 16.5.
- **Stats** (Bruiser: -8% HP, attacks every 1.15 s): 1610 HP, 61 attack, an attack every 1.15 s, 8% crit, range 6 (in the game).
- **Ultimate: Tendril Eruption** (16.2 of 16.5). Tendrils burst up under every enemy on the screen: 2x attack, each held for 1 s and Poisoned (1% of its max HP a second, 6 s).
- **Look:** Kept.
- **Passive: We Are Venom** (17.1 of 18). His attacks Poison their target (1% of its max HP a second, 3 s), and when an enemy he hit falls, he heals 8% of his max HP.
- **Ascended ultimate: Tendril Eruption: Lethal Protector** (19.3 of 18.5). 2.5x attack, the same hold, Poison 1.5%.
- **Ascended passive** (21.6 of 21). He heals 12%.

#### Claw Mutant (`ClawMutant`): Legendary Fighter, Mutant

- **Verdict: Keep.** Feral Lunge (one huge hit, Bleed, Regen) is Wolverine (Claw Mutant), on budget, and suits his new Fighter class.
- **Now:** Feral Lunge (FeralLunge: 15x, Bleed to hit, Regen to self), worth 16.8 of 16.5.
- **Stats** (Brawler: +15% HP, -5% attack): 1410 HP, 71 attack, an attack every 1 s, 15% crit, range 6 (in the game).
- **Ultimate: Feral Lunge** (16.8 of 16.5). Leaps at the enemy with the most HP and carves an X: 15x attack, Bleed 16% for 4 s; he regenerates (Regen) for 4 s.
- **Look:** Kept, with the redrawn sheet's claws.
- **Passive: Berserker** (18.0 of 18). He regenerates 1.5% of his max HP a second; below 50% HP he deals 25% more damage and attacks 10% faster.
- **Ascended ultimate: Feral Lunge: Weapon X** (18.8 of 18.5). 17x attack.
- **Ascended passive** (20.3 of 21). 2% a second.

#### Dr Squid (`DrSquidHero`): Legendary Fighter, Tech

- **Verdict: New.** New hero (stand-in: Finishing Blow). Doctor Octopus: tentacles bursting up from the ground.
- **Now:** Tentacle Rampage (TentacleRampage: 1.6x x2 hits, 1.5 s, Armor break to hit), worth 17.8 of 16.5.
- **Stats** (Brawler: +15% HP, -5% attack): 1410 HP, 71 attack, an attack every 1 s, 15% crit, range 6 (in the game).
- **Ultimate: Tentacle Rampage** (17.8 of 16.5). Tentacles burst up under every enemy on the screen and strike twice, 1.6x attack each time; one seizes the front enemy (held 1.5 s), and every one hit is Armor broken 15% for 4 s.
- **Look:** New: his sheet's tentacles bursting from the ground.
- **Passive: Eight Limbs** (19.2 of 18). A tentacle catches the first hit he takes every 4 s: half damage, and it lashes the attacker for 80% of his attack.
- **Ascended ultimate: Tentacle Rampage: Superior** (19.1 of 18.5). 1.8x each time.
- **Ascended passive** (21.9 of 21). The lash deals 100%.

#### Magika (`Magika`): Legendary Fighter, Mystic

- **Verdict: New.** New hero (stand-in: Finishing Blow). Magik: the Soulsword and stepping discs.
- **Now:** Limbo Step (LimboStep: 8x, 2x splash), worth 12.0 of 16.5.
- **Stats** (Assassin: -12% HP, +10% attack, 20% crit): 1080 HP, 82 attack, an attack every 1 s, 20% crit, range 6 (in the game).
- **Ultimate: Limbo Step** (17.2 of 16.5). Drops the enemy with the most HP through a disc into Limbo: it's held for 2 s, then the Soulsword cuts it as it falls out: 8x attack, and it's Sealed for 4 s (no specials). A boss resists Limbo's hold but still takes the cut. The Soulsword cuts the other enemies in place for 2x.
- **Look:** New: her sheet's Soulsword and golden teleport discs; the enemy drops through a disc and falls back out of another into the cut.
- **Passive: Stepping Discs** (17.3 of 18). Every 5th attack she steps through a disc and cuts the enemy at the back for 160%.
- **Ascended ultimate: Limbo Step: Darkchylde** (19.5 of 18.5). A 9x cut, Sealed for 5 s, and 2.5x to the others.
- **Ascended passive** (21.6 of 21). 200%.

#### Panther Hero (`PantherHero`): Legendary Fighter, Skill

- **Verdict: Rework.** Storing and releasing kinetic energy for the team is right for Black Panther (Panther Hero), slightly over budget; the redrawn sheet's spear and shield replace the claw dashes.
- **Now:** Kinetic Burst (KineticBurst: 3x, 15 energy, Reflect to self), worth 16.2 of 16.5.
- **Stats** (Duelist: -5% attack, 22% crit): 1230 HP, 71 attack, an attack every 1 s, 22% crit, range 6 (in the game).
- **Ultimate: Kinetic Burst** (16.2 of 16.5). Releases the stored energy on every enemy in place: 3x attack; every other hero gets 15 energy, and he sends 30% of the damage he takes back (Reflect) for 5 s.
- **Look:** New look: the redrawn sheet's spear and shield; a purple kinetic ring bursting out of the shield.
- **Passive: Kinetic Release** (17.7 of 18). Every 12 hits he takes charge his suit, and his next attack releases it: 100% of his attack to every enemy in place, and 5 energy to every hero.
- **Ascended ultimate: Kinetic Burst: King of Wakanda** (19.1 of 18.5). 3.5x attack, 18 energy.
- **Ascended passive** (21.0 of 21). Every 10 hits.

#### Rowg (`Rowg`): Legendary Fighter, Mutant

- **Verdict: New.** New hero (stand-in: Finishing Blow). Rogue: her touch drains life and power.
- **Now:** Power Drain (PowerDrain: 8x, 0.1 heal, Weaken to hit), worth 16.2 of 16.5.
- **Stats** (Brawler: +15% HP, -5% attack): 1410 HP, 71 attack, an attack every 1 s, 15% crit, range 6 (in the game).
- **Ultimate: Power Drain** (16.2 of 16.5). Grabs the enemy with the most HP and drains it: 8x attack, it's Weakened 30% for 5 s, and every hero heals 10% of its max HP.
- **Look:** New: her sheet's green drain and absorb pose.
- **Passive: Leech Touch** (17.6 of 18). She heals 20% of the damage she deals, and deals 20% more to enemies with more max HP than her.
- **Ascended ultimate: Power Drain: Total Absorption** (18.2 of 18.5). 9x attack, heal 12%.
- **Ascended passive** (22.0 of 21). 25% of the damage, 25% more.

#### Spider Hero (`SpiderHero`): Legendary Fighter, Science

- **Verdict: Retune.** Webbing every enemy is Spider-Man (Spider Hero), but 2.5 s on all of them was over budget, and bosses can't be held now.
- **Now:** Web Barrage (WebBarrage: 1.5x, 2 s), worth 16.5 of 16.5.
- **Stats** (Duelist: -5% attack, 22% crit): 1230 HP, 71 attack, an attack every 1 s, 22% crit, range 6 (in the game).
- **Ultimate: Web Barrage** (16.5 of 16.5). Web shots at every enemy in place: 1.5x attack, each stuck for 2 s.
- **Look:** Kept.
- **Passive: Spider-Sense** (18.5 of 18). He dodges 7% of attacks; after a dodge, his next attack webs its target (Slow 20%, 2 s).
- **Ascended ultimate: Web Barrage: Amazing** (19.3 of 18.5). 1.8x, stuck for 2 s, and they take 15% more damage while stuck (Armor break 15%, 2 s).
- **Ascended passive** (21.0 of 21). He dodges 8%.

#### Star Hero (`StarHero`): Legendary Fighter, Cosmic

- **Verdict: Retune.** Binary Beam fits Captain Marvel (Star Hero) and was under budget; stronger, and she goes Binary after it.
- **Now:** Binary Beam (BinaryBeam: 4.5x, Burn to hit, Haste to self), worth 18.0 of 16.5.
- **Stats** (Blaster: -10% HP, shoots from range 30): 1110 HP, 75 attack, an attack every 1 s, 15% crit, range 30 (in the game).
- **Ultimate: Binary Beam** (18.0 of 16.5). 4.5x attack to every enemy in place, Burn 10% for 5 s; she attacks 30% faster (Haste) for 4 s.
- **Look:** Kept.
- **Passive: Binary Afterglow** (18.0 of 18). For 5 s after her ultimate, her blasts also hit every other enemy in place for 40%.
- **Ascended ultimate: Binary Beam: Binary** (19.5 of 18.5). 5x attack.
- **Ascended passive** (22.5 of 21). 50%.

#### Ebony Mao (`EbonyMao`): Legendary Range, Mystic

- **Verdict: New.** New hero (stand-in: Barrage). Ebony Maw: telekinetic debris and a silver tongue.
- **Now:** Debris Storm (DebrisStorm: 2x x7 hits, Despair to hit), worth 17.8 of 16.5.
- **Stats** (Caster: +8% HP, -5% attack): 960 HP, 84 attack, an attack every 1.2 s, 15% crit, range 32 (in the game).
- **Ultimate: Debris Storm** (17.8 of 16.5). Hurls seven pieces of debris at random enemies (2x attack each) while he whispers to them: every enemy hit Despairs 20% for 3 s (deals 20% less damage, and its special charges at half speed).
- **Look:** New (the owner's review, 2026-12-13: needs a look of its own): his sheet's telekinetic debris.
- **Passive: Silver Tongue** (19.6 of 18). Every 4th attack whispers to its target: Despair 20% for 3 s.
- **Ascended ultimate: Debris Storm: Black Order** (20.6 of 18.5). Eight pieces, Despair 25%.
- **Ascended passive** (23.3 of 21). Despair 25%.

#### Electric (`ElectricHero`): Legendary Range, Science

- **Verdict: New.** New hero (stand-in: Barrage). Electro: chain lightning, and every jolt in the fight makes him faster.
- **Now:** Chain Lightning (ChainLightning: 2x x8 hits, 0.5 s), worth 17.0 of 16.5.
- **Stats** (Gunner: -20% attack, attacks every 0.95 s): 890 HP, 71 attack, an attack every 0.95 s, 15% crit, range 32 (in the game).
- **Ultimate: Chain Lightning** (17.0 of 16.5). Lightning jumps eight times along the line, 2x attack each, and the first enemy hit is stunned for 0.5 s.
- **Look:** New (the owner's review, 2026-12-13: needs a look of its own): his sheet's chain lightning.
- **Passive: Static Charge** (18.8 of 18). Each time any hero uses its ultimate, he attacks 5% faster until the wave ends (up to 25% faster).
- **Ascended ultimate: Chain Lightning: Overload** (19.0 of 18.5). Nine jumps.
- **Ascended passive** (22.5 of 21). Up to 30% faster.

#### Flame Hero (`FlameHero`): Legendary Range, Science

- **Verdict: Retune.** A fire tornado running down the line is Flame Hero's, and the owner kept it (2026-12-13; the plan had replaced it with a ring of fire). It was 0.7 of a Legendary's budget: hotter now, and he becomes the team's Burn hero.
- **Now:** Fire Tornado (FireTornado: 2.4x x6 hits, Burn to hit), worth 16.6 of 16.5.
- **Stats** (Gunner: -20% attack, attacks every 0.95 s): 890 HP, 71 attack, an attack every 0.95 s, 15% crit, range 32 (in the game).
- **Ultimate: Fire Tornado** (16.6 of 16.5). A fire tornado runs down the line and touches down six times, 2.4x attack each, and every enemy it touches Burns (15% of attack a second, 5 s).
- **Look:** Kept as it is (the owner's review, 2026-12-13: good already).
- **Passive: Flame On** (17.0 of 18). His attacks Burn their target (5% of attack a second, 4 s), and he deals 15% more damage to Burning enemies.
- **Ascended ultimate: Fire Tornado: Nova** (18.6 of 18.5). 2.6x attack, Burn 20%.
- **Ascended passive** (21.7 of 21). 20% more to Burning enemies.

#### Green Imp (`GreenImp`): Legendary Range, Tech

- **Verdict: Retune.** Pumpkin bombs that Poison are Green Goblin (Green Imp), and the owner kept the six bombs (2026-12-13; the plan had one big bomb). A little under budget: a stronger Poison now.
- **Now:** Pumpkin Bombs (PumpkinBombs: 2.1x x6 hits, Poison to hit), worth 16.7 of 16.5.
- **Stats** (Standard: the class's usual stats): 890 HP, 89 attack, an attack every 1.2 s, 15% crit, range 32 (in the game).
- **Ultimate: Pumpkin Bombs** (16.7 of 16.5). Six pumpkin bombs at random enemies, 2.1x attack each, and every enemy hit is Poisoned (2% of max HP a second, 6 s).
- **Look:** Kept as it is (the owner's review, 2026-12-13: good already).
- **Passive: Goblin Formula** (18.2 of 18). When a Poisoned enemy falls, its gas spreads: every enemy in place is Poisoned (1.5% of max HP a second, 4 s). He deals 15% more to Poisoned enemies.
- **Ascended ultimate: Pumpkin Bombs: Goblin King** (18.6 of 18.5). Seven bombs.
- **Ascended passive** (22.2 of 21). The spreading gas Poisons 2% a second.

#### Laser Eye (`LaserEye`): Legendary Range, Mutant

- **Verdict: Retune.** Optic Blast was the weakest Legendary ultimate (0.55 of its budget). Full power now, and the blast knocks the front enemy off its feet.
- **Now:** Optic Blast (OpticBlast: 5x, 1 s), worth 17.0 of 16.5.
- **Stats** (Standard: the class's usual stats): 890 HP, 89 attack, an attack every 1.2 s, 15% crit, range 32 (in the game).
- **Ultimate: Optic Blast** (17.0 of 16.5). A full-power beam through the line: 5x attack to every enemy in place, the front one stunned for 1 s.
- **Look:** Kept as it is (the owner's review, 2026-12-13: good already).
- **Passive: Field Leader** (17.4 of 18). Every hero deals 2% more damage, and when he uses Optic Blast every hero deals 8% more (Might) for 4 s.
- **Ascended ultimate: Optic Blast: Full Visor** (18.5 of 18.5). 5.5x attack.
- **Ascended passive** (21.4 of 21). 3% more damage.

#### Metal Hero (`MetalHero`): Legendary Range, Tech

- **Verdict: Retune.** Repulsor blasts on the biggest enemy fit Iron Man (Metal Hero); one more blast brings it to budget.
- **Now:** Pulse Barrage (PulseBarrage: 2.8x x6 hits), worth 16.8 of 16.5.
- **Stats** (Caster: +8% HP, -5% attack): 960 HP, 84 attack, an attack every 1.2 s, 15% crit, range 32 (in the game).
- **Ultimate: Pulse Barrage** (16.8 of 16.5). Six repulsor blasts of 2.8x attack at the enemy with the most HP.
- **Look:** Changed (the owner's review, 2026-12-13): he stays on the ground (no jet lift), and every blast goes into the one enemy.
- **Passive: Arc Reactor** (18.0 of 18). He charges energy 10% faster and his ultimate deals 8% more; his shots always go to the enemy with the most HP.
- **Ascended ultimate: Pulse Barrage: Unibeam Finale** (19.6 of 18.5). Seven blasts.
- **Ascended passive** (21.0 of 21). 12% faster, 9% more.

#### Deceptive God (`DeceptiveGod`): Legendary Support, Mystic

- **Verdict: Retune.** Illusion clones that make the enemies miss are Loki (Deceptive God) and his redrawn sheet; it was a little under budget.
- **Now:** Trickster's Mirage (Mirage: 5 s, Blind to screen), worth 17.8 of 16.5.
- **Stats** (Standard: the class's usual stats): 1110 HP, 63 attack, an attack every 1.1 s, 10% crit, range 30 (in the game).
- **Ultimate: Trickster's Mirage** (17.8 of 16.5). Illusions of the heroes appear beside them: every enemy on the screen is Blinded 50% for 5 s, and its misses hit the illusions.
- **Look:** Kept, with the redrawn sheet's illusion clones.
- **Passive: Mischief** (21.0 of 22.5). Every 5 s a random enemy is Blinded 30% for 3 s.
- **Ascended ultimate: Mirage of Asgard** (19.3 of 18.5). Blind 45% for 5 s, and the illusions strike every enemy on the screen for 1x attack.
- **Ascended passive** (26.0 of 26.25). Every 4 s.

#### Stretchy Hero (`StretchyHero`): Legendary Support, Science

- **Verdict: Retune.** Stretching into a wall that guards the team is Mister Fantastic (Stretchy Hero), but it was under budget; a stronger wall and a small heal.
- **Now:** Elastic Wall (ElasticWall: 5 s, 0.05 heal, -35% damage taken, Reflect to team), worth 16.9 of 16.5.
- **Stats** (Melee: +30% HP, -10% attack, fights at range 6): 1440 HP, 57 attack, an attack every 1.1 s, 10% crit, range 6 (in the game).
- **Ultimate: Elastic Wall** (16.9 of 16.5). Stretches into a wall in front of the team: every hero takes 35% less damage (Guard) and sends 30% back (Reflect) for 5 s, and heals 5% of its max HP.
- **Look:** Kept, with the redrawn sheet's body wall.
- **Passive: Rubber Body** (22.2 of 22.5). Every hero sends 15% of the damage it takes back at its attacker (Reflect). Stuns, Freezes and Slows on him last half as long.
- **Ascended ultimate: Elastic Wall: Fantastic** (19.8 of 18.5). For 6 s.
- **Ascended passive** (25.4 of 26.25). 18% back.

### Mythic

Budgets: Ultimate 21, passive 24 (30 for a Support); ascended: ultimate 24.5, passive 28 (35 for a Support). Stats: 1.32x the class's Rare stats.

#### Angry Hero (`AngryHero`): Mythic Tank, Science

- **Verdict: Retune.** Rage Smash with a Taunt is Hulk (Angry Hero), but it was 0.8 of a Mythic's budget; stronger, and he can take the hits he draws.
- **Now:** Rage Smash (RageSmash: 5x, Taunt to self, Guard to self), worth 22.9 of 21.
- **Stats** (Bruiser: -8% HP, attacks every 1.15 s): 1820 HP, 69 attack, an attack every 1.15 s, 8% crit, range 6 (in the game).
- **Ultimate: Rage Smash** (22.9 of 21). Smashes the front enemies: 5x attack; he Taunts for 5 s and takes 40% less damage (Guard) for 5 s.
- **Look:** Kept.
- **Passive: The Madder He Gets** (22.5 of 24). He deals 1% more damage for every 2% of HP he's missing (up to 40% more); below 30% HP he also takes 20% less damage.
- **Ascended ultimate: World Breaker Smash** (25.9 of 24.5). 6x attack.
- **Ascended passive** (27.0 of 28). Up to 50% more, and 25% less damage below 30% HP.

#### Ring Hero (`RingHero`): Mythic Fighter, Skill

- **Verdict: Keep.** Ten Rings along the line with Slow is Shang-Chi (Ring Hero), and on budget (1.1).
- **Now:** Ten Rings (TenRings: 1.3x x10 hits, Slow to hit), worth 23.4 of 21.
- **Stats** (Duelist: -5% attack, 22% crit): 1390 HP, 80 attack, an attack every 1 s, 22% crit, range 6 (in the game).
- **Ultimate: Ten Rings** (23.4 of 21). Ten rings of 1.3x attack along the line, front to back and again, each Slowing its target 40% for 4 s.
- **Look:** Kept.
- **Passive: The Ten Rings** (24.7 of 24). Every 10th attack recalls the rings: 100% of his attack to every enemy in place. He dodges 4% of attacks.
- **Ascended ultimate: Ten Rings: Master of the Rings** (26.0 of 24.5). Twelve rings.
- **Ascended passive** (28.4 of 28). Every 8th attack.

#### Thunder Hero (`ThunderHero`): Mythic Fighter, Cosmic

- **Verdict: Retune.** A storm over the whole screen is Thor (Thunder Hero), but it was 0.63 of a Mythic's budget; stronger, the lightning stuns for a moment, and he's charged up after it.
- **Now:** Thunder Storm (ThunderStorm: 5x, 0.5 s, Might to self), worth 22.0 of 21.
- **Stats** (Brawler: +15% HP, -5% attack): 1590 HP, 80 attack, an attack every 1 s, 15% crit, range 6 (in the game).
- **Ultimate: Thunder Storm** (22.0 of 21). Lightning strikes every enemy on the screen: 5x attack, each stunned for 0.5 s; he deals 25% more damage (Might) for 5 s.
- **Look:** Kept.
- **Passive: Mjolnir** (23.6 of 24). Every 5th attack throws the hammer: 60% of his attack to every enemy in place, and it hits his target again on the way back. He can't be Stunned.
- **Ascended ultimate: Thunder Storm: God of Thunder** (25.3 of 24.5). 6x attack.
- **Ascended passive** (29.0 of 28). 75%.

#### Conqueror (`Conqueror`): Mythic Range, Cosmic

- **Verdict: Retune.** Stopping time on every enemy is Kang (Conqueror), but 2 s on all of them was 1.24 times a Mythic's budget, and bosses can't be held now.
- **Now:** Time Rift (TimeRift: 3x, 1.5 s), worth 21.9 of 21.
- **Stats** (Caster: +8% HP, -5% attack): 1080 HP, 95 attack, an attack every 1.2 s, 15% crit, range 32 (in the game).
- **Ultimate: Time Rift** (21.9 of 21). Rifts open under every enemy on the screen: 3x attack, and time stops for them for 1.5 s (they take 20% more damage while stopped).
- **Look:** Kept as it is (the owner's review, 2026-12-13: good already).
- **Passive: Temporal Acceleration** (24.3 of 24). Whenever a hero uses its ultimate, every other hero gets 3 energy.
- **Ascended ultimate: Time Rift: Master of Time** (23.6 of 24.5). 3.5x attack.
- **Ascended passive** (28.4 of 28). 3.5 energy.

#### Hellene (`Hellene`): Mythic Range, Cosmic

- **Verdict: Retune.** Blades from the ground across the screen with Bleed are Hela (Hellene) and her redrawn sheet; it was 0.68 of a Mythic's budget. Stronger, and her wounds don't heal.
- **Now:** Blade Field (BladeField: 4.5x, Bleed to hit, Moonless to hit), worth 22.8 of 21.
- **Stats** (Sniper: +21% attack, attacks every 1.45 s, 20% crit): 1000 HP, 121 attack, an attack every 1.45 s, 20% crit, range 32 (in the game).
- **Ultimate: Blade Field** (22.8 of 21). Swords burst up under every enemy on the screen: 4.5x attack, Bleed 12% for 5 s, and Moonless for 4 s (20% more damage taken, no healing).
- **Look:** Kept as it is (the owner's review, 2026-12-13: good already).
- **Passive: Goddess of Death** (25.2 of 24). When an enemy falls, a blade erupts under the enemy with the least HP for 150% of her attack, and its wound can't heal: Moonless 8% for 2 s.
- **Ascended ultimate: Blade Field: Queen of the Dead** (24.4 of 24.5). 5x attack.
- **Ascended passive** (28.2 of 28). The blade deals 175%.

#### Mad Robot (`MadRobot`): Mythic Range, Tech

- **Verdict: Retune.** Annihilation Ray was 0.38 of a Mythic's budget, the weakest ultimate in the game for its rarity. Now it's a real boss killer.
- **Now:** Annihilation Ray (AnnihilationRay: 18x, Armor break to hit), worth 22.0 of 21.
- **Stats** (Sniper: +21% attack, attacks every 1.45 s, 20% crit): 1000 HP, 121 attack, an attack every 1.45 s, 20% crit, range 32 (in the game).
- **Ultimate: Annihilation Ray** (22.0 of 21). A red ray at the enemy with the most HP: 18x attack, Armor break 25% for 5 s.
- **Look:** Kept as it is (the owner's review, 2026-12-13: good already).
- **Passive: Self-Upgrade** (25.3 of 24). Each time he uses his ultimate he upgrades, until the battle ends: 6% more damage and 2% faster energy, up to 5 times.
- **Ascended ultimate: Annihilation Ray: Omega** (24.0 of 24.5). 20x attack.
- **Ascended passive** (28.5 of 28). 7% more damage a time.

#### Metal Surfer (`MetalSurfer`): Mythic Range, Cosmic

- **Verdict: New.** New hero (stand-in: Barrage). Silver Surfer: the Power Cosmic, and a herald who grows stronger with every enemy he finishes.
- **Now:** Power Cosmic (PowerCosmic: 4x, Slow to hit), worth 21.8 of 21.
- **Stats** (Standard: the class's usual stats): 1000 HP, 100 attack, an attack every 1.2 s, 15% crit, range 32 (in the game).
- **Ultimate: Power Cosmic** (21.8 of 21). Surfs across the screen and blasts every enemy on it: 4x attack, Slow 30% for 4 s.
- **Look:** New (the owner's review, 2026-12-13: needs a look of its own): his sheet's cosmic blasts and board.
- **Passive: Herald** (22.2 of 24). Every enemy he finishes gives him 5% more attack until the wave ends (up to 30% more), and every enemy that falls gives him 6 energy.
- **Ascended ultimate: Power Cosmic: Sentinel of the Spaceways** (23.5 of 24.5). 4.5x attack.
- **Ascended passive** (26.2 of 28). 8 energy a fall.

#### Mind Professor (`MindProfessor`): Mythic Range, Mutant

- **Verdict: Retune.** Holding minds still with Despair is Professor X (Mind Professor), but with a 2 s hold it was 1.25 times a Mythic's budget. The owner kept the move (2026-12-13; the plan had him take over two enemies): a shorter hold.
- **Now:** Mind Lock (MindLock: 1.5x, 1.5 s, Despair to hit), worth 20.5 of 21.
- **Stats** (Caster: +8% HP, -5% attack): 1080 HP, 95 attack, an attack every 1.2 s, 15% crit, range 32 (in the game).
- **Ultimate: Mind Lock** (20.5 of 21). A psychic wave locks the mind of every enemy in place: 1.5x attack, held for 1.5 s (on a boss, its special is pushed back), and they Despair 20% for 4 s.
- **Look:** Kept as it is (the owner's review, 2026-12-13: good already).
- **Passive: Cerebro** (24.0 of 24). Every hero charges energy 6% faster.
- **Ascended ultimate: Mind Lock: Cerebro Amplified** (23.9 of 24.5). Despair 25% for 5 s.
- **Ascended passive** (28.0 of 28). 7% faster.

#### Senti Robot (`SentiRobot`): Mythic Range, Tech

- **Verdict: New.** New hero (stand-in: Barrage). A Sentinel: a giant hunter robot with a chest beam.
- **Now:** Sentinel Beam (SentinelBeam: 5x, Armor break to hit, Seal to hit), worth 22.9 of 21.
- **Stats** (Caster: +8% HP, -5% attack): 1080 HP, 95 attack, an attack every 1.2 s, 15% crit, range 32 (in the game).
- **Ultimate: Sentinel Beam** (22.9 of 21). The chest beam sweeps the line: 5x attack to every enemy in place, Armor break 20% for 4 s, and their powers shut down: Sealed for 3 s (no specials).
- **Look:** New (the owner's review, 2026-12-13: needs a look of its own): his sheet's chest beam.
- **Passive: Target Lock** (23.6 of 24). Every 4th shot is a chest beam through every enemy in place for 50% of his attack; it locks onto the enemy with the most HP and Seals it for 2 s (no specials).
- **Ascended ultimate: Sentinel Beam: Mark II** (24.4 of 24.5). 6x attack, Armor break 25%.
- **Ascended passive** (27.0 of 28). The beam deals 60%.

#### Skull Rider (`SkullRider`): Mythic Range, Mystic

- **Verdict: New.** New hero (stand-in: Barrage). Ghost Rider: the penance stare and a hellfire chain.
- **Now:** Penance Stare (PenanceStare: 14x, 2x splash, Burn to firsthit, Despair to firsthit), worth 22.4 of 21.
- **Stats** (Standard: the class's usual stats): 1000 HP, 100 attack, an attack every 1.2 s, 15% crit, range 32 (in the game).
- **Ultimate: Penance Stare** (22.4 of 21). Stares into the enemy with the most HP: 14x attack, it Burns (20% of attack a second, 5 s) and Despairs 25% for 5 s; the hellfire chain lashes every other enemy in place for 2x.
- **Look:** New (the owner's review, 2026-12-13: needs a look of its own): his sheet's penance eye, chain and hellfire.
- **Passive: Hellfire** (24.3 of 24). His attacks Burn their target (8% of attack a second, 4 s); a Burning enemy that falls explodes in hellfire: 100% of his attack to every enemy in place.
- **Ascended ultimate: Penance Stare: Spirit of Vengeance** (24.4 of 24.5). 16x attack.
- **Ascended passive** (28.0 of 28). The explosion deals 120%.

#### Storm Mutant (`StormMutant`): Mythic Range, Mutant

- **Verdict: Retune.** A lightning squall over random enemies is Storm (Storm Mutant), but it was 0.54 of a Mythic's budget. More bolts, and the winds Slow.
- **Now:** Thunder Squall (ThunderSquall: 2.2x x9 hits, Slow to hit), worth 22.7 of 21.
- **Stats** (Gunner: -20% attack, attacks every 0.95 s): 1000 HP, 80 attack, an attack every 0.95 s, 15% crit, range 32 (in the game).
- **Ultimate: Thunder Squall** (22.7 of 21). Nine bolts of 2.2x attack at random enemies, and the winds Slow each enemy hit 25% for 3 s.
- **Look:** Kept as it is (the owner's review, 2026-12-13: good already).
- **Passive: Lightning Storm** (21.6 of 24). Every 3 s lightning strikes a random enemy for 120% of her attack.
- **Ascended ultimate: Thunder Squall: Goddess of the Storm** (25.7 of 24.5). Ten bolts, Slow 30%.
- **Ascended passive** (26.0 of 28). Every 2.5 s.

#### Jean Gravy (`JeanGravy`): Mythic Support, Mutant

- **Verdict: New.** New hero (stand-in: Guardian Field). Phoenix: telekinesis, and a fire that brings the fallen back.
- **Now:** Phoenix Force (PhoenixForce: 0.15 heal, Guard to team, Burn to screen), worth 22.1 of 21.
- **Stats** (Standard: the class's usual stats): 1250 HP, 71 attack, an attack every 1.1 s, 10% crit, range 30 (in the game).
- **Ultimate: Phoenix Force** (22.1 of 21). The Phoenix spreads its wings: every hero heals 15% of its max HP, the first fallen hero rises with 40% HP, every hero takes 25% less damage (Guard) for 5 s, and every enemy on the screen Burns (15% of attack a second, 5 s).
- **Look:** New: her sheet's phoenix fire and telekinesis.
- **Passive: Rebirth** (30.0 of 30). Her telekinesis shields the hero with the least HP: it takes 20% less damage. Her attacks Burn. Once a battle, when she falls, she rises 3 s later with 50% HP.
- **Ascended ultimate: Phoenix Force: Rising Flame** (26.2 of 24.5). Heal 18%, the fallen hero rises with 50% HP, Guard 30%.
- **Ascended passive** (36.0 of 35). 25% less damage.

#### Sorcerer Hero (`SorcererHero`): Mythic Support, Mystic

- **Verdict: Retune.** Time Loop (a team heal that brings back the fallen) is Doctor Strange (Sorcerer Hero) and the team's safety net, but under budget: it heals more and charges the team.
- **Now:** Time Loop (TimeLoop: 10 energy), worth 21.8 of 21.
- **Stats** (Standard: the class's usual stats): 1250 HP, 71 attack, an attack every 1.1 s, 10% crit, range 30 (in the game).
- **Ultimate: Time Loop** (21.8 of 21). Time turns back 5 s for the heroes: each one's HP goes back to what it was then (if that was more), the heroes who fell in those 5 s are back, and every other hero gets 10 energy.
- **Look:** Kept: the Time Loop scene, now played backwards: the heroes' bars run back as the green rings turn.
- **Passive: Eye of Agamotto** (27.7 of 30). Once a wave, when a hero would fall, time turns back for it: it's left at 1 HP and can't drop below it (Undying) for 2 s. Every hero takes 3% less damage.
- **Ascended ultimate: Time Loop: Sorcerer Supreme** (24.5 of 24.5). 16 energy.
- **Ascended passive** (34.6 of 35). 4% less damage.

### Secret

Budgets: Ultimate 24.5, passive 28 (35 for a Support). Stats: 1.45x the class's Rare stats.

#### Crisis (`Crisis`): Secret Tank, Mutant

- **Verdict: New.** New hero (stand-in: Hold the Line). Apocalypse (Crisis): only the strong survive, so he's the Tank who keeps the team standing when it's losing.
- **Now:** Survival of the Fittest (SurvivalOfTheFittest: 3x, 1 s, Guard to team), worth 26.2 of 24.5.
- **Stats** (Standard: the class's usual stats): 2180 HP, 75 attack, an attack every 1.3 s, 8% crit, range 6 (in the game).
- **Ultimate: Survival of the Fittest** (26.2 of 24.5). Shakes the ground under every enemy on the screen: 3x attack, each held for 1 s. Every hero takes 30% less damage (Guard) for 5 s.
- **Look:** Big (Secret): his sheet's pieces. The sky darkens to a dusty red as he raises his arms; the ground splits across the whole screen, glowing cracks run under every enemy and the slabs heave and drop (each a hit), while a gold guard shimmers over the heroes.
- **Passive: The Strong Survive** (30.0 of 28). +10% max HP. Every hero below 50% HP takes 15% less damage. Once a battle, when he would fall, he's restored to 50% HP instead.

#### God Killer (`GodKiller`): Secret Fighter, Cosmic

- **Verdict: Keep.** Necrosword Reaping (four shadow swords, each on the enemy with the least HP, and no healing for them) is Gorr (God Killer), it's on budget (0.95), and it suits a hunter of gods.
- **Now:** Necrosword Reaping (Reaping: 4x x4 hits, Moonless to hit), worth 23.3 of 24.5.
- **Stats** (Assassin: -12% HP, +10% attack, 20% crit): 1340 HP, 102 attack, an attack every 1 s, 20% crit, range 6 (in the game).
- **Ultimate: Necrosword Reaping** (23.3 of 24.5). Four shadow swords of 4x attack drop, each on the enemy with the least HP at that moment, and every enemy hit is Moonless for 6 s (20% more damage taken, no healing).
- **Look:** Big (Secret): the redrawn sheet's Necrosword. The screen dims to black and violet, a rift tears open across the sky, and four giant shadow swords (about 3.5 of his heights) plunge out of it onto their targets.
- **Passive: Butcher of Gods** (26.8 of 28). He deals 40% more damage to Elites and Bosses, and has +5% crit chance. When an enemy he hit falls, a shadow strikes the enemy with the least HP for 100% of his attack.

#### Saber (`Saber`): Secret Fighter, Skill

- **Verdict: New.** New hero (stand-in: Finishing Blow). Blade (Saber): a sword, and the only hero whose ultimate can crit.
- **Now:** Daywalker Cross (DaywalkerCross: 3.5x x2 hits, 0.15 heal, Bleed to hit), worth 24.6 of 24.5.
- **Stats** (Duelist: -5% attack, 22% crit): 1520 HP, 88 attack, an attack every 1 s, 22% crit, range 6 (in the game).
- **Ultimate: Daywalker Cross** (24.6 of 24.5). Two sword cuts in a cross through every enemy in place, 3.5x attack each, and they Bleed (15% of attack a second, 4 s). He heals 15% of his max HP.
- **Look:** Big (Secret): his sheet's sword. The screen flashes dark red; two blood-red slashes as wide as the screen cut the battlefield in an X, glow for a beat, and the enemies bleed.
- **Passive: Daywalker** (28.5 of 28). His ultimate can crit, his crits deal 25% more, and he heals 15% of the damage he deals.

#### Professor Magnet (`ProfessorMagnet`): Secret Range, Mutant

- **Verdict: Retune.** The iron sphere crushing the front enemies is Magneto (Professor Magnet), but it was 0.86 of a Secret's budget; it breaks their armor now.
- **Now:** Iron Sphere (IronSphere: 3.5x, 1.5 s, Armor break to hit), worth 25.9 of 24.5.
- **Stats** (Caster: +8% HP, -5% attack): 1190 HP, 105 attack, an attack every 1.2 s, 15% crit, range 32 (in the game).
- **Ultimate: Iron Sphere** (25.9 of 24.5). Crushes the front enemies in a sphere of scrap metal: 3.5x attack, held for 1.5 s, and Armor broken 20% for 5 s.
- **Look:** Big (Secret), built 2026-12-13 after all (the owner first kept the old scene, then asked for the set piece): the redrawn sheet's metal sphere. Magnetic waves ripple across the screen and pull scrap from every side into a giant sphere (3.6 of his heights) over the front enemies, which slams down and bursts apart.
- **Passive: Master of Magnetism** (30.4 of 28). Ranged enemies deal 15% less damage to every hero. Every 4th attack sends metal shards through every enemy in place for 30%.

#### Red Witch (`RedWitch`): Secret Range, Mystic

- **Verdict: Retune.** Chaos Portal (the whole screen held 2 s) is Scarlet Witch (Red Witch) and near budget, but a long hold on every enemy is what bosses now shrug off. A shorter hold, and the chaos curses them.
- **Now:** Chaos Hex (ChaosPortal: 3.5x, 1 s), worth 25.4 of 24.5.
- **Stats** (Standard: the class's usual stats): 1100 HP, 110 attack, an attack every 1.2 s, 15% crit, range 32 (in the game).
- **Ultimate: Chaos Hex** (25.4 of 24.5). Chaos magic erupts under every enemy on the screen: 3.5x attack, each held for 1 s, and each gets a random curse for 4 s (Weaken, Slow, Armor break, Blind or Seal).
- **Look:** Big (Secret): kept, the Chaos Portal filling the sky (3.8 of her heights) with its red veil over the screen, and the redrawn sheet's red chaos magic erupting under every enemy.
- **Passive: Chaos Magic** (29.6 of 28). Each attack has a 25% chance to hex its target with a random curse for 3 s (as Chaos Hex). Enemies with 2 or more debuffs take 12% more damage from every hero.

#### Invisible Hero (`InvisibleHero`): Secret Support, Science

- **Verdict: Retune.** Force Bubbles (a 25% shield on each hero) is Invisible Woman (Invisible Hero), but 0.61 of a Secret's budget. Stronger fields, and she turns the enemies' sight against them.
- **Now:** Force Fields (ForceBubbles: 6 s, 0.3 absorb, Blind to screen), worth 25.1 of 24.5.
- **Stats** (Standard: the class's usual stats): 1380 HP, 78 attack, an attack every 1.1 s, 10% crit, range 30 (in the game).
- **Ultimate: Force Fields** (25.1 of 24.5). Every hero gets a force field: a Shield of 30% of its max HP. She turns invisible light on the enemies: every enemy on the screen is Blinded 25% for 4 s.
- **Look:** Big (Secret): the redrawn sheet's force bubbles. A shimmering dome spans the whole heroes' side, the screen ripples with bent light, and a flare of it sweeps across the enemies' side (the Blind).
- **Passive: Unseen** (38.0 of 35). At the start of each wave every hero gets a force field: a Shield of 14% of its max HP. Her Shields are 10% stronger. While another hero is standing, enemies can't target her.

#### Oracle (`Oracle`): Secret Support, Tech

- **Verdict: Keep.** Radiant Aegis (the team deals 30% more and takes 30% less for 6 s) is exactly a Secret support's ultimate, and on budget.
- **Now:** Radiant Aegis (RadiantAegis: 6 s, -30% damage taken, +30% damage), worth 23.4 of 24.5.
- **Stats** (Standard: the class's usual stats): 1380 HP, 78 attack, an attack every 1.1 s, 10% crit, range 30 (in the game).
- **Ultimate: Radiant Aegis** (23.4 of 24.5). Every hero deals 30% more damage (Might) and takes 30% less (Guard) for 6 s.
- **Look:** Big (Secret): the redrawn sheet's radiant light. A column of light breaks through the sky over the heroes, a huge halo opens behind them, and golden light washes across the screen.
- **Passive: Foresight** (36.6 of 35). When any hero uses its ultimate, it deals 10% more damage (Might) for 4 s. Every hero's ultimate deals 6% more.

### Divine

Budgets: Ultimate 28, passive 32 (40 for a Support). Stats: 1.6x the class's Rare stats.

#### Gauntlet Titan (`GauntletTitan`): Divine Tank, Cosmic

- **Verdict: Retune.** Gem Cataclysm fits Thanos (Gauntlet Titan) but was 0.78 of a Divine's budget, and he's a Tank now: the snap reaches the whole screen, and the gauntlet's light guards the team.
- **Now:** Snap (GemCataclysm: Guard to team), worth 9.8 of 28.
- **Stats** (Standard: the class's usual stats): 2400 HP, 83 attack, an attack every 1.3 s, 8% crit, range 6 (in the game).
- **Ultimate: Snap** (24.8 of 28). Snaps his fingers: half the enemies on the screen (rounded up, the ones with the most HP first) lose half their HP; an Elite loses a quarter and a Boss a tenth. Every hero takes 30% less damage (Guard) for 5 s.
- **Look:** Big (Divine): the redrawn sheet's gauntlet. He raises it and the six gems flare; the screen freezes for a beat, and at the snap a gold and purple wave of gem light washes across the screen; half the enemies flake half away as it passes.
- **Passive: Infinity Stones** (31.6 of 32). At the start of each wave one stone glows, in turn, and its effect lasts the wave: Power (every hero deals 9% more damage), Space (every hero takes 9% less damage), Reality (every enemy is Blinded 15%), Soul (every hero regenerates 0.5% of its max HP a second), Time (every hero attacks 9% faster), Mind (every hero charges energy 12% faster).

#### Athena (`Athena`): Divine Fighter, Skill

- **Verdict: New.** New hero (stand-in: Finishing Blow). A goddess of war and wisdom: golden swords, and a team that fights better beside her.
- **Now:** Sword Sun (SwordSun: 2.5x x3 hits, Might to team), worth 31.2 of 28.
- **Stats** (Standard: the class's usual stats): 1680 HP, 102 attack, an attack every 1 s, 15% crit, range 6 (in the game).
- **Ultimate: Sword Sun** (31.2 of 28). Three volleys of golden swords rain on every enemy on the screen, 2.5x attack each volley; every hero deals 20% more damage (Might) for 5 s.
- **Look:** Big (Divine): golden swords from her sheet. A golden sun ringed with swords rises over the battlefield and empties in three volleys over every enemy, the screen glowing gold.
- **Passive: Aegis of Wisdom** (31.5 of 32). Every hero takes 2.5% less damage, and when another hero uses its ultimate, a golden sword strikes the enemy at the back for 110% of her attack.

#### Azure Marvel (`AzureMarvel`): Divine Fighter, Science

- **Verdict: New.** New hero (stand-in: Finishing Blow). A cosmic powerhouse: one huge antimatter burst, photon orbs, and what they leave standing, they wipe out.
- **Now:** Antimatter Burst (AntimatterBurst: 7x, Armor break to hit), worth 27.4 of 28.
- **Stats** (Brawler: +15% HP, -5% attack): 1930 HP, 97 attack, an attack every 1 s, 15% crit, range 6 (in the game).
- **Ultimate: Antimatter Burst** (27.4 of 28). An antimatter burst through every enemy in place: 7x attack, Armor break 20% for 5 s.
- **Look:** Big (Divine): a blue antimatter burst from the sheet's pose. An antimatter star swells over the battlefield until it fills the sky, then collapses and bursts through every enemy in a blue-white flash.
- **Passive: Photon Orbs** (34.6 of 32). Every 2 s a photon orb flies at a random enemy for 80% of attack. Annihilate: an enemy he or his orbs hit below 12% of its HP is wiped out (not a Boss).

#### Infinity Mad Robot (`InfinityMadRobot`): Divine Fighter, Tech

- **Verdict: New.** New hero (stand-in: Finishing Blow). Ultron with the stones (Infinity Mad Robot): every stone's power at once.
- **Now:** Infinity Annihilation (InfinityAnnihilation: 3x x6 hits, Might to self), worth 18.3 of 28.
- **Stats** (Standard: the class's usual stats): 1680 HP, 102 attack, an attack every 1 s, 15% crit, range 6 (in the game).
- **Ultimate: Infinity Annihilation** (27.3 of 28). Six gem beams of 3x attack at random enemies, then a spear thrust of 6x at the front one; a random stone adds its effect (as Infinity Stones), and he deals 20% more damage (Might) for 6 s.
- **Look:** Big (Divine): his sheet's gem wheel and spear. The gem wheel grows behind him until it fills the sky, six beams in the gems' colors fire from it across the screen, then the spear thrust cuts the line in a flash.
- **Passive: Gem Wheel** (33.4 of 32). His attacks turn the gem wheel, one gem each, in turn: Power (50% more damage), Space (40% of his attack to every other enemy in place), Reality (Blind 15% for 2 s), Soul (he heals 3% of his max HP), Time (Slow 15% for 2 s), Mind (5 energy).

#### Symbiote Father (`SymbioteFather`): Divine Fighter, Cosmic

- **Verdict: New.** New hero (stand-in: Finishing Blow). Knull (Symbiote Father): the god of the symbiotes, and every fall feeds the hive.
- **Now:** King in Black (KingInBlack: 5x, Blind to hit, Bleed to hit), worth 30.0 of 28.
- **Stats** (Brawler: +15% HP, -5% attack): 1930 HP, 97 attack, an attack every 1 s, 15% crit, range 6 (in the game).
- **Ultimate: King in Black** (30.0 of 28). Darkness swallows every enemy on the screen: 5x attack, they're Blinded 35% for 5 s, and they Bleed (8% of attack a second, 4 s).
- **Look:** Big (Divine): his sheet's black symbiote tendrils. Darkness creeps in from the edges and swallows the whole screen; giant tendrils rise out of it over every enemy, only their outlines and his eyes showing, before it lifts.
- **Passive: Hive Mind** (35.0 of 32). Each enemy that falls gives every hero 3% more damage until the battle ends (up to 15% more).

#### Dr Demice (`DrDemice`): Divine Range, Mystic

- **Verdict: Retune.** Emerald Hex (4x to every enemy in place, Weaken) is Doctor Doom (Dr Demice), but 0.72 of a Divine's budget. It reaches the whole screen now and stops their specials.
- **Now:** Doom's Judgement (EmeraldHex: 5x, Weaken to hit, Seal to hit), worth 31.2 of 28.
- **Stats** (Caster: +8% HP, -5% attack): 1310 HP, 116 attack, an attack every 1.2 s, 15% crit, range 32 (in the game).
- **Ultimate: Doom's Judgement** (31.2 of 28). Emerald sorcery strikes every enemy on the screen: 5x attack, Weaken 30% for 5 s, and Sealed for 4 s (no specials).
- **Look:** Big (Divine), built 2026-12-13 after all (the owner first kept the old scene, then asked for the set piece): Emerald Hex's rune circle in the sky (now the redrawn sheet's, 3.8 of his heights), the giant meteor and the ground eruption, with the redrawn sheet's emerald magic (a crown of fire, a ring of runes across the ground, a pillar under each enemy) and a green veil over the screen.
- **Passive: Sorcery and Science** (32.8 of 32). Debuffs can't touch him. His attacks alternate between sorcery (Weaken the target 15% for 2 s) and science (50% more damage). +3% crit chance.

#### Onslay (`Onslay`): Divine Range, Mutant

- **Verdict: New.** New hero (stand-in: Barrage). Onslaught (Onslay): psionic waves that crush the enemies' will.
- **Now:** Psionic Cataclysm (PsionicCataclysm: 2.2x x3 hits, Despair to hit), worth 31.4 of 28.
- **Stats** (Sniper: +21% attack, attacks every 1.45 s, 20% crit): 1220 HP, 147 attack, an attack every 1.45 s, 20% crit, range 32 (in the game).
- **Ultimate: Psionic Cataclysm** (31.4 of 28). Three psionic waves sweep the whole screen, 2.2x attack each, and every enemy Despairs 20% for 5 s.
- **Look:** Big (Divine) (the owner's review, 2026-12-13: needs a look of its own): his sheet's psionic waves. The sky turns red and violet and the screen ripples; three psionic waves, each as tall as the screen, sweep across the whole battlefield.
- **Passive: Psionic Dread** (28.3 of 32). While he stands, an enemy in Despair can't charge its special at all (Despair alone halves it), and his ultimate deals 8% more.

<!-- KITS END -->

## What the engine needs

- **The passive system:** a `passive` field in `HeroDefinitions` (name, text, its blocks and their
  numbers, and the ascended line), run by `BattleSim` through the status-effect system, and shown in
  the hero details, the INDEX and the TEST LAB. Built 2026-12-12 (`Passives`, `PassiveRunner`); a
  hero waiting to get back up holds off the wave's defeat (owner, 2026-12-12).
- **Triggers:** every Nth attack; on a crit; on a dodge; when an enemy the hero hit falls; when any
  enemy falls; when hit (a hit-back at most once a second, every Nth hit halved, a charge every N
  hits); HP first below a share each wave; the start of a wave or a battle; for N s after its own
  ultimate; when any hero uses its ultimate; when another hero drops below a share (once per hero
  per wave, or a cooldown); every N seconds; once a wave or once a battle (Undying, getting back up).
- **Conditions:** the target has an effect (Burning, Bleeding, Poisoned, Blinded, Stunned, Frozen or
  Slowed, Flattened, two or more debuffs); the target is below a share of HP; a boss or an elite; the
  target has more max HP; the hero's own HP below a share, or HP missing; seconds since last hit;
  hits on the same target; the first hit on each target; the first attack of a wave.
- **Effects:** an extra hit (on the target, the one behind it, every enemy in place, a random one,
  the one with the least HP, the back one); an effect on the target, itself, the team or the hero
  with the least HP; a heal, a shield, energy; buffs that stack to a cap for the wave or the battle;
  attacks that hit every enemy for a while; always attacking the enemy with the least or the most
  HP; immunity to holds, Slow, Blind or all debuffs; less damage from ranged enemies; can't be
  targeted while another hero stands; an ultimate that can crit; Gauntlet Titan's stone each wave.
- **New ultimate parts:** ending the team's debuffs; a heal per enemy hit; bringing back one fallen
  hero, or all; a random curse; energy back if the target falls; double damage below 30% HP; a
  second strike, more volleys or a returning glaive; a giant form whose attacks hit every enemy;
  aiming at the enemy with the most HP (built 2026-12-12 with the ultimates' shapes: a `One` or
  `Focus` ultimate's `pick`, `MostHp` or `LeastHp`).
- **The boss rule:** holds don't work on bosses, and push the boss's special back instead (RESIST).
  Built 2026-12-12.
- **Despair on an enemy:** its special charges at half speed. Built 2026-12-12.
- **The variety pass's new parts** (`docs/VARIETY_AUDIT.md`, approved 2026-12-12, designed with
  Codex's Astra as a second reviewer), in this order:
  1. *Foundations:* one place that starts and cancels revives (passive revives, Phoenix, Time Loop,
     a cleared wave); a strike and its status landing on the same enemy; a queue of hits that land
     later, on fighting time (not during cut-ins), dropped when the wave ends. **Built 2026-12-12:**
     the revive path (`PassiveRunner.reviveHero`, Phoenix uses it; a revive a passive had under way
     is dropped) and "Struck" (a Status on the enemies the block's Strike just hit). The queue of
     later hits comes with B1 and B4.
  2. *Passives:* an execute (Azure Marvel's Annihilate: an enemy he or his orbs hit below 12% falls,
     not a boss; not from damage over time, Reflect, pets or gear); getting back up twice a battle
     (Deathpool); a Reflect aura (Stretchy Hero; the stronger of it and a timed Reflect counts); the
     menu text for every Nth attack with offsets (Infinity Mad Robot's gem wheel shows each gem);
     Despair stops specials while Onslay stands (the timer waits, and goes back to half speed when
     he falls). **Built and tested in Studio 2026-12-12** (headless fights; `VARIETY_AUDIT.md`,
     "Status"). A block can also carry a `label` the text and the screen use (the gem names).
  3. *Ultimates:* a dodge buff (Beasto); a random suit on each hit, rolled by the server (Gamble;
     **built 2026-12-13 with R2:** the ultimate's `suits`, each hit's suit on its Hit event);
     the delayed hits (Magika's Limbo, Cross Skeleton's charge: it blows even if its enemy fell);
     losing a share of HP (Gauntlet Titan's snap: from one snapshot, rounded up, not through shields,
     at least 1 HP left); each hero's HP 5 s ago (Sorcerer Hero's Time Loop: a history on fighting
     time, cleared each wave). **Not built yet:** each comes with its hero's class batch, as the new
     ultimates go in. Taking over enemies (Mind Professor's Charm) is dropped: the owner kept his
     Mind Lock as it plays (2026-12-13, "The owner's review of the Range heroes").
  Test them in real fights as well as the TEST LAB: its dummies never attack or fall, so they can't
  show an execute chain, revives or a defeat held off.
- **The stats:** all 88 heroes' stats from the ladder and their builds, in one change. **Built
  2026-12-12** (`kits.py stats`).

## Build order and testing

1. **The owner approves** the rules and the kits: done (2026-12-12).
2. **The engine** above, each building block tested in the TEST LAB before any hero uses it.
3. **The kit lab:** a headless run of `BattleSim` that puts each hero in a standard team against
   standard waves many times and reports its damage a round. It checks the ladder (a Rare 1.00, a
   Divine 2.79) and tunes the price list where the model is off. **Built 2026-12-12**
   (`Server/Battle/KitLab.luau`; how it measures and how to run it are in `docs/HERO_KITS.md`, step
   2, piece 6). Its first readings, for the balance pass:
   - *The price list:* damage, Armor break, Might and holds come out within 7% of their prices
     (`KitLab.calibrate()`). Haste comes out at about half its price, and energy given to the team at
     about nothing. Ultimates go one at a time (a 1 s cut-in, then ULTIMATE_GAP), so energy that
     fills several heroes at once makes them queue, and a full hero waiting in line loses the energy
     its attacks bring. Energy and Haste kits read low in the lab for that reason.
   - *Attack timing* (fixed 2026-12-12, owner: "yes fix the attack timer"): every attack came a tick
     (0.1 s) late, 1.0 s attacks every 1.1 s and Speedy Silver's 0.72 s every 0.8 s, because a
     rounding leftover kept `BattleSim`'s attack timer above 0 and the time past 0 was dropped. Now
     the timer carries up to a tick past 0 into the next attack, and every interval lands exactly,
     with and without Haste (checked headless for all eight build intervals). Heroes and enemies
     attack 4 to 10% more often than before, and heroes fire about 0.88 ultimates a round. (An
     enemy's special still comes a tick after its cooldown, a 1% effect, left as it was.)
   - *The kits now:* with the new stats, the old ultimates and no passives, 25 of 88 heroes are
     within 15% of their rarity's damage a round (35 with the drafted passives); most Mythics and up
     read 0.6 to 0.8 of theirs. The class batches bring them up.
   - *The waves:* a level 1 Rare team (Mpaku, Agent Hero, Arrow Hero, Nicholas Furios) on AUTO
     reached wave 30 in all 5 runs within 8 minutes of battle, but lost 2 to 7 fights on the way.
     `TEST_TEAM_POWER`'s "none of 10 runs lost" was measured with other heroes, their old stats and
     the old timing, so the two don't compare; it's for the balance pass.
4. **The kits**, in batches of 4 to 6 heroes, class by class (Tanks, Fighters, Range, Supports), as
   `docs/HERO_KITS.md` says: each batch built, tested in the TEST LAB against 1, 3 and 5 dummies and
   a boss, and reported.
5. **Ascension**, when the owner settles it. The ascended kits are planned here; they're built with
   the ASCENSIONS screen (`docs/PLAN.md` has awakening in Update 1, with raids). Each ascended
   ultimate gets a battlefield-sized look then ("Big ultimates").
6. **The story re-check:** stronger high-rarity heroes make the story easier for lucky players, as
   rarity should; the kit lab re-runs each chapter with a Rare team to check it still holds, wearing
   the gear the chapters before it drop. Gear doesn't change heroes' base stats: it raises every hero
   alike, so the ladder holds in the same gear (`docs/GEAR_PLAN.md`, "Gear and hero stats").

## Decided

The owner's answers (2026-12-12):

1. **Ascension stats:** x1.10, so an ascended Mythic and a Secret are "about the same strong".
2. **Ascension's level and cost:** as `docs/PLAN.md`'s awakening (at level 60, to 80, gems, a
   medal for a Mythic).
3. **Ascended art:** none for now; the owner sends the sheets when they exist.
4. **Bosses:** a hold on a boss pushes its special back (RESIST).
5. **The stat ladder** and the builds: approved.
6. **Support passives** at 1.25 times the budget: approved.

7. **The kits** (all 88) and **Despair on enemies** slowing their specials: approved ("Approve
   both").
8. **Big ultimates:** Secret, Divine and ascended ultimates are battlefield-sized set pieces, like
   Emerald Hex ("yes add scale rule, should be for secret divine and ascensions").
9. **The variety pass** (`docs/VARIETY_AUDIT.md`): approved, with every new mechanic built ("yes go
   with them"). No class restrictions on passives or ultimates: "We want to award variety and
   creative. Most heroes if not all are unique afterall." The owner had Codex's Astra review the
   proposals with Claude; the agreed version changed 29 kits.

## The owner's review of the Range heroes (2026-12-13)

Before the Range batches, the owner played every Range hero's ultimate as it is in the game and
sorted them. The kits above carry it (each one's "Look", and three rules); the batches in
`docs/BUILD_PLAN.md` follow it.

- **Good already, no change to the look** (passives and the kit's statuses and numbers still go in):
  Arrow Hero, Battle Machine, Conqueror, Cowseye, Dr Demice, Flame Hero, Galaxy Lord, Green Imp,
  Hellene, Laser Eye, Mad Robot, Mind Professor, Professor Magnet, Storm Mutant.
  - Cowseye keeps the stand-in Barrage's falling knives (its `ArrowRain` drawing), now on the enemy
    with the least HP.
  - Dr Demice and Professor Magnet first kept their scenes as they were; later the same day the
    owner asked for their Big set pieces after all, and both were built.
  - Three kits had planned a different move, and the owner kept today's (asked 2026-12-13, each the
    recommended option): Flame Hero keeps Fire Tornado (six touches of 2.4x, Burn 15% for 5 s,
    instead of the Supernova Ring), Green Imp keeps six Pumpkin Bombs (2.1x each, Poison 2% for 6 s,
    instead of one big bomb and a gas cloud), and Mind Professor keeps Mind Lock's hold on every
    enemy in place (1.5x, held 1.5 s, Despair 20% for 4 s, instead of taking over two enemies). That
    drops two engine parts: the gas cloud and Charm.
- **Small tweaks:** Red Skeleton shoots the beams from his gun instead of throwing his cube; Rocket
  Vermin's grenades scatter from the launcher at once instead of one round that splits.
- **Changed looks:** Metal Hero stays on the ground (no jet lift) and puts every blast into one enemy
  (he was on both lists; the note wins); Winged Hero flies out over the enemies and shoots down at
  them.
- **Need a look of their own** (the new heroes, still on the stand-in Barrage): Ebony Mao, Electric,
  Gamble, Metal Surfer, Onslay, Senti Robot, Skull Rider, Zapper. Their planned looks stand.
- Red Witch wasn't on the lists; her plan stands.
