# Status effects: which heroes and pets give them

A review of all 54 heroes' ultimates and all 25 pets' skills, with a proposal for which ones should
give which of the 22 status effects (`docs/PLAN.md`, "Status effects: the shared system"). The owner
asked Claude to do this review instead of Codex (2026-12-10).

**Built on 2026-12-10, as written below.** The owner said "Build all of it", the Enemies section
included. `docs/PLAN.md`, "Status effects: who gives them", has how it was built and tested. Where
the build fills in what this review left open:

- **Enemies:** the Thug's Wither comes on a quarter of its attacks, and the Drone's Blind (30%,
  3 s) on every 4th. The Brute gives Armor break on every hit. Demise's special comes every 10 s,
  and its Despair lasts 4 s. These numbers are Claude's proposals.
- **Batty and Alliloki:** their Blind is a skill step on every enemy on the screen.
- **Deceptive God:** the decoys stay as art, and a blinded attack on a hero hits the decoy.
- **Unused code:** the four ultimate kinds stay, because `HeroDefinitions` keeps them for new
  heroes.

## What the review found

- **Most of the effects have no source.** Only Stun, Guard, Might, Haste and Shield come from
  anything in the game. The other 17 effects work in battle but only show up in Studio tests.
- **Too many stuns.** 13 of the 54 ultimates stun, and so does one pet. Stun is the Tanks' tool, but
  Rangers and Fighters use it too. So many ultimates end the same way.
- **Ultimates with the same rule.** The friend's ultimates reuse a few rules, so some heroes differ
  only in their numbers:
  - Seven heroes just hit every enemy in reach once: Gauntlet Titan, Beasto, Mpaku, Star Hero, Dr
    Demise, Laser Eye and Winged Hero.
  - Claw Mutant and Steel Mutant both hit the strongest enemy once for 15x.
  - Giant Buster's Reactor Barrier and Stretchy Hero's Elastic Wall are the same rule: the team
    takes half damage for 5 s.

  Status effects are the cheapest way to make each of them play differently. The look stays as it
  is: the icons and the effect names pop up on their own when the hit lands.
- **Seal does nothing against today's enemies.** Seal stops energy and specials, and the Infinite
  enemies have neither. Despair and Moonless lose half their meaning against them too: enemies
  don't gain energy or heal.
- **Heroes never get debuffed.** No enemy gives any effect, so the heroes never show Seal,
  Despair, Moonless, Blind or the rest, and buffs like Undying and Regen have nothing to answer.
  See "Enemies" below.
- **Ten heroes still have the friend's look:** Thunder Hero, Speedy Silver, Star Hero, Ring Hero,
  Mpaku, Invisible Warrior, God Killer, Dare Demon, Trunk and Empathy Alien. Their ultimates were
  never reworked (`docs/ULTIMATE_REWORK.md`, "Batches done"). Eight of them get a new effect below,
  so their rework batch could design the look around it.
- **Dead code:** the ultimate kinds `WebTrap`, `Unibeam`, `ArrowRain` and `ShieldWall` are in the
  code, but no hero uses them any more.

## How the picks were made

- **It fits the hero.** The effect matches the name, the powers and what the ultimate already
  shows. A fire hero burns, blades make enemies wither, a speedster gets Haste.
- **It fits the role:**
  - Tanks get control (stuns, Slow, Flattened) and buffs that keep them up or pull enemies onto them
    (Taunt, Guard, Reflect).
  - Fighters and Rangers get damage over time and debuffs that help the team hit harder (Burn,
    Wither, Armor break, Weaken, Blind). Fighters who act alone get buffs on themselves.
  - Supports keep giving team buffs.
- **One effect per ultimate,** two at most. 20 of the 54 stay as they are: not every hero needs one.
- **Every useful effect gets a source.** Seal is the exception: it waits for enemies that use
  energy.
- **The usual numbers** from the plan, unless a line says otherwise. An effect that adds damage
  trims the ultimate's power where it would get too strong. The balance pass can tune it all.
- **"On each enemy hit"** means every enemy the ultimate hits gets the effect. **"Self"** means the
  hero who fired it.

## Heroes

### Tanks (11)

| Hero | Ultimate now | Proposal | Why |
|---|---|---|---|
| Angry Hero | Rage Smash: 5x to the front enemies | **+ Taunt** on self, 5 s | A Tank with no control: his rage pulls every enemy onto him and off the back line |
| Rock Hero | Boulder Crash: 3x to the front enemies, 2 s stun | **Stun becomes Flattened** (6 s) | A boulder lands on them: flat as a drawing. Fewer stuns, and the cartoon effect has a home |
| Shield Hero | Shield Charge: 4x to the front enemies, 1.5 s stun | Keeps the stun, **+ Guard** on self (30%, 5 s) | Shield up after the charge |
| Symbiote Vigilante | Tendril Eruption: 3.5x to every enemy on the screen, 2 s stun | **+ Poison** on each enemy hit; the stun goes to 1.5 s and the power to 3x | It's venom |
| Claw Mutant | Feral Lunge: 15x to the strongest enemy | **+ Wither** on the target (twice the usual: 16% a second), **+ Regen** on self | Claws, and his healing factor. No longer the same as Steel Mutant |
| Insect Man | Quantum Quake: no damage, 2.5 s stun on every enemy on the screen | No change | Pure control is his whole identity |
| Steel Mutant | Titanium Haymaker: 15x to the strongest enemy | **+ Armor break** on the target (5 s) | The punch cracks it open, and the team piles on |
| Gauntlet Titan | Gem Cataclysm (the Snap): 4x to every enemy in reach | **+ Despair** on each enemy hit (6 s) | The Snap. A Divine hero should do more than hit everything once |
| Giant Buster | Reactor Barrier: the team takes 50% less damage for 5 s | Keeps the Guard, **+ Taunt** on self (5 s) | The giant suit draws the fire while the team is shielded. No longer the same as Elastic Wall |
| Stone Giant | Seismic Slam: 3x to the front enemies, 1.5 s stun | **Stun becomes Slow** (40%, 4 s) | The quake leaves them stumbling. Fewer stuns |
| Trunk King | Thorn Lash: 8x and a 2 s stun on the back enemy | No change | Already distinct: the only one that grabs the back enemy |

### Fighters (17)

| Hero | Ultimate now | Proposal | Why |
|---|---|---|---|
| Agent Hero | Shock Chain: 2.5x to every enemy in reach, 1.5 s stun | No change | An electric shock is the classic stun |
| Akoya | Spear Storm: 6 hits of 2.2x, front first | **+ Armor break** on each enemy hit | Spears pierce armor |
| Beasto | Bounding Fury: 3.5x to every enemy in reach | **+ Might** on self (25%, 5 s) | The fury keeps going after the ultimate |
| Cold Soldier | Iron Arm Shockwave: 7x to the front enemy, 2x to the rest | **+ Freeze** on the front enemy (1.5 s), **+ Slow** on the rest (4 s) | His name: the shockwave is cold |
| Dare Demon | Billy Club Ricochet: 6 bounces of 2x | **+ Blind** on each enemy hit | The blind hero makes them fight in his world |
| Death Monger | Blade Volley: 8 blades of 2x at random | **+ Wither** on each enemy hit | Blades |
| Deathpool | Katana Cyclone: 3x to every enemy in reach, heals himself 30% | Keeps the heal, **+ Undying** on self (3 s) | His joke is that he can't die |
| God Killer | Necrosword Reaping: 4 hits of 4x on the weakest | **+ Moonless** on each enemy hit | The Necrosword's darkness: no healing, and they take more |
| Invisible Warrior | Unseen Frenzy: 5 hits of 3x on the strongest | **+ Blind** on each enemy hit | It can't see who's hitting it |
| Mpaku | Great Ape Spirit: 4x to every enemy in reach | **+ Weaken** on each enemy hit | The ape spirit's roar |
| Panther Hero | Kinetic Burst: 3.5x to every enemy in reach, 20 energy to the team | Keeps the energy, **+ Reflect** on self (30%, 5 s) | His suit stores the hits and sends them back |
| Ring Hero | Ten Rings: 10 hits of 1.3x along the line | **+ Slow** on each enemy hit | The rings bind them |
| Speedy Silver | Mach Blitz: 3 runs through the line, 1.6x | **+ Haste** on self (30%, 5 s) | A speedster |
| Spider Hero | Web Barrage: 1.5x to every enemy in reach, 2.5 s stun | No change | Webbed in place is the right stun |
| Star Hero | Binary Beam: 4x to every enemy in reach | **+ Burn** on each enemy hit | The heat of two stars |
| Thunder Hero | Thunder Storm: 4x to every enemy on the screen | No change | The strongest plain hit on the whole screen. Keep it plain |
| Trunk | Root Snare: 3x to the front enemies, 2.5 s stun | No change | Roots holding them is the right stun |

### Supports (8)

| Hero | Ultimate now | Proposal | Why |
|---|---|---|---|
| Deceptive God | Trickster's Mirage: enemy attacks on heroes miss 40% for 5 s | **The dodge becomes Blind** on every enemy on the screen (40%, 5 s). The decoys stay | The same help, but now in the system, with icons. Enemies that arrive later aren't blinded, where the old dodge covered them |
| Empathy Alien | Empathic Bloom: every hero heals 30% | **Heals 18% now, + Regen** (3% a second for 4 s, so 30% in all) | No longer the same as Time Loop's heal |
| Invisible Hero | Force Bubbles: a bubble of 25% of max HP on each hero, 6 s | No change | It already shows the Shield icon |
| Nicholas Furios | Field Orders: the team attacks 50% faster for 6 s, 15 energy | No change | Already Haste |
| Oracle | Radiant Aegis: +30% damage dealt and 30% less taken, 6 s | No change | Already Might and Guard |
| Shukri | Pulse Overdrive: +50% damage dealt, 6 s | No change | Already Might |
| Sorcerer Hero | Time Loop: heals 25% and revives the fallen | No change | The only revive. Distinct already |
| Stretchy Hero | Elastic Wall: the team takes 50% less damage for 5 s | **Guard 30% + Reflect 30%** on the team, 5 s | Attacks bounce off the elastic wall. No longer the same as Reactor Barrier |

### Rangers (18)

| Hero | Ultimate now | Proposal | Why |
|---|---|---|---|
| Arrow Hero | Explosive Arrow: 6x to the front enemy, 1.5x to the rest | **+ Burn** on each enemy hit | The explosion sets them alight |
| Battle Machine | Full Arsenal: 3 runs of 1.3x through the line | **+ Armor break** on each enemy hit | Armor-piercing rounds |
| Conqueror | Time Rift: 3x and a 2 s stun to every enemy on the screen | **The stun becomes Time stop** (2 s; they also take 20% more damage) | The scene already puts a stopped clock on each enemy |
| Dr Demise | Emerald Hex: 4x to every enemy in reach | **+ Weaken** on each enemy hit | The hex saps their strength |
| Flame Hero | Fire Tornado: 6 hits of 1.8x along the line | **+ Burn** on each enemy hit | Fire |
| Galaxy Lord | Twin Blasters: 6 shots of 1.8x, front first | No change | A plain, early-game damage hero |
| Green Imp | Pumpkin Bombs: 6 bombs of 2.1x at random | **+ Poison** on each enemy hit | Green gas bombs |
| Hellene | Blade Field: 4x to every enemy on the screen | **+ Wither** on each enemy hit | A field of blades |
| Laser Eye | Optic Blast: 3x to every enemy in reach | No change | Kept plain. The only one left of the seven "hit everyone once" heroes |
| Mad Robot | Annihilation Ray: 8x to the strongest enemy | No change | A plain nuke on the strongest |
| Metal Hero | Pulse Barrage: 5 hits of 3x on the strongest | No change | Distinct already |
| Mind Professor | Mind Lock: 1.5x and a 3 s stun to every enemy in reach | The stun goes to 2 s, **+ Despair** (6 s) | The mind lock leaves them shaken after it lets go |
| Professor Magnet | Iron Sphere: 4x to the front enemies, 1.5 s stun | No change | The plates pinned at their boots are the right stun |
| Red Skeleton | Cube Surge: 4 hits of 3.5x on the weakest | No change | Distinct already |
| Red Witch | Chaos Portal: 3x and a 2 s stun to every enemy on the screen | No change | Distinct already |
| Rocket Vermin | Grenade Barrage: 3x to the front enemies | No change | Kept plain |
| Storm Mutant | Thunder Squall: 7 bolts of 1.8x at random | No change | Kept plain |
| Winged Hero | Wing Storm: 2.8x to every enemy in reach | **+ Slow** on each enemy hit | The gale of his wings |

**In all:** 34 heroes change and 20 stay as they are. Stuns go from 13 ultimates to 10.

## Pets

Pets give effects the same way, through a new `status` field on a skill step. Damage pets trade
a little damage for their effect to stay inside the strength budget (`docs/PETS.md`). The numbers
are at grade S.

| Pet | Skill now | Proposal | Why |
|---|---|---|---|
| Ant Tony (Rare, Attack) | Buzz Brigade: 3 stings of 0.5x on every enemy | Stings 0.4x, **+ Poison** on every enemy | Stings |
| Morris (Epic, Attack) | Quill Drop: 3 quills of 1.95x on the back enemy | Quills 1.8x, **+ Wither** | Quills |
| Batty (Epic, Defense) | Ghost Step: enemy attacks miss 26% for 6 s | **The dodge becomes Blind** on every enemy (26%, 6 s) | The same help, in the system (like Mirage) |
| Toothlasher (Epic, Attack) | Ram Check: 4.68x to the front enemy | 4.2x, **+ Armor break** | The ram cracks it open |
| Alliloki (Legendary, Support) | Look Over There: 25.5 energy, attacks miss 17% for 6 s | Keeps the energy, **the dodge becomes Blind** on every enemy (17%, 6 s) | "Look over there": they're looking the wrong way |
| Locked (Legendary, Attack) | Bellows Breath: 0.85x, then 1.7x, on every enemy | 0.75x and 1.5x, **+ Burn** on every enemy | A fire breath |
| Geese (Mythic, Attack) | Grab Bag: 8.3x to the strongest enemy, 0.6 s stun | **The stun becomes Weaken** (5 s) | It yoinks the enemy's weapon. One less stun |
| Fenris (Mythic, Attack) | Two-Wolf Hunt: 4.95x to the front and to the back enemy | 4.6x each, **+ Wither** on both | Wolf bites |
| Hell Dino (Mythic, Attack) | Furnace Roar: 2.64x to every enemy on the screen | 2.4x, **+ Burn** on every enemy | A furnace |
| Fon Fong Fan (Secret, Attack) | Jade Lattice: 8.1x to the strongest enemy, then 2.7x to every enemy | 7.5x, **+ Armor break** on the strongest | The lattice splits its armor |

The other 15 pets stay as they are:
- Already in the system: Toofs, Baby Trunk, Cosmoze and Behemoth (Shield); Invincible Dog, Baby
  Trunk and Grand Protector (Guard); Toothhustler and Throggy (Haste); Ground (Stun).
- Heals and energy, which aren't effects: Pizza Dog, Lila, Locky and Phoenix.
- Plain damage that's distinct already: Jeffy (finishes the weakest) and Allyoth.

## Where each effect comes from

| Effect | Heroes | Pets |
|---|---|---|
| Burn | Star Hero, Arrow Hero, Flame Hero | Locked, Hell Dino |
| Poison | Symbiote Vigilante, Green Imp | Ant Tony |
| Wither | Claw Mutant, Death Monger, Hellene | Morris, Fenris |
| Freeze | Cold Soldier | |
| Stun | Shield Hero, Symbiote Vigilante, Insect Man, Trunk King, Agent Hero, Spider Hero, Trunk, Mind Professor, Professor Magnet, Red Witch | Ground |
| Time stop | Conqueror | |
| Slow | Stone Giant, Cold Soldier, Ring Hero, Winged Hero | |
| Weaken | Mpaku, Dr Demise | Geese |
| Armor break | Steel Mutant, Akoya, Battle Machine | Toothlasher, Fon Fong Fan |
| Blind | Dare Demon, Invisible Warrior, Deceptive God | Batty, Alliloki |
| Seal | (none: waits for enemies that use energy) | |
| Despair | Gauntlet Titan, Mind Professor | |
| Moonless | God Killer | |
| Flattened | Rock Hero | |
| Shield | Invisible Hero (its bubbles) | Toofs, Baby Trunk, Cosmoze, Behemoth |
| Regen | Claw Mutant, Empathy Alien | |
| Haste | Speedy Silver, Nicholas Furios | Toothhustler, Throggy |
| Might | Beasto, Oracle, Shukri | |
| Guard | Shield Hero, Giant Buster, Oracle, Stretchy Hero | Invincible Dog, Baby Trunk, Grand Protector |
| Taunt | Angry Hero, Giant Buster | |
| Undying | Deathpool | |
| Reflect | Panther Hero, Stretchy Hero | |

## Enemies (a separate proposal)

The owner asked about heroes and pets, but half the debuffs only make sense on heroes. Today no enemy
gives an effect, so a team never has to deal with one. A small start, for later:

- **Thug:** some attacks give Wither (a knife).
- **Drone:** every few attacks it flashes and gives Blind.
- **Brute:** its hits give Armor break.
- **Demise (the boss):** a special every 10 s or so. It gives Seal to the hero with the most
  energy, then Despair to the team. This is where Seal would finally matter.

## How it would be built

- **Heroes:** one optional list on each ultimate in `HeroDefinitions`. Each entry names an effect,
  who gets it (each enemy hit, the hero himself, or the team), and its seconds and strength if not
  the usual. `BattleSim` applies it after each hit, so most heroes need no new code. The few rule
  changes (Rock Hero, Stone Giant, Conqueror, Deceptive God, Empathy Alien, Stretchy Hero, Cold
  Soldier's front and rest) are small.
- **Pets:** a `status` field on a skill step, and the menus' skill text names the effect.
- **The look:** nothing new is needed. The icons, the names that pop up and the tints already show
  when the hit lands. The ten heroes still on the friend's look can get theirs in a rework batch, as
  usual.
- **The hero's details and the pet menu** would name the effect in the ultimate's and the skill's
  text ("... and Burns them for 5 s").
- **Testing:** the same Studio checks as the status-effect system (`docs/PLAN.md`), plus each
  changed hero fired once in a playtest.
