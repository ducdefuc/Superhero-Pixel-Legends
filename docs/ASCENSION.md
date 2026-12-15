# Ascension: the plan

How the 74 Rare to Mythic heroes ascend: what it costs, what changes in battle, each hero's
ascended ultimate and passive, the art and the batches. **Status (2026-12-15): Claude's plan, with
the owner's answers to its four questions. A1 (the system) is built; A2 (the Rare and Epic kits) is
designed and approved. Next: A3.**

The names are in `docs/ASCENDED_NAMES.md` (approved 2026-12-14). Every hero's kit, base and
ascended, stays in `docs/KIT_PLAN.md` and `tools/kits/`; this file holds the rules and the build.

## What the owner asked (2026-12-15)

- "I just inserted all Ascended heroes in `src/assets/Ascended_Heroes` ... I want us to plan the
  ascended heroes feature in our game, they all need new/upgraded abilities and passives."
- The 74 sheets were converted from WebP to real PNG the same day (`<hero_id>_A.png`, lossless,
  checked pixel for pixel). The owner then sent all 74 at full size (a `correct_size` folder, since removed), and those
  replaced the small ones under the same names.
- The owner's answers:

  | Question | Answer |
  |---|---|
  | How different are the ascended ultimates? | **Art-led, new first:** each one comes from its new sheet. Changed the same day: a new, creative move is the default, and the base move made bigger only where nothing newer and cooler makes sense ("The ultimate"). Bigger scenes than the base, at the next rarity's power; only the 13 Mythics get Big (world-scale) scenes |
  | How do ascended passives change? | **The base passive plus one new line** from the ascended form, at the same power budget as before |
  | Which level rule? | **Ascend at level 60; the cap stays 100** for every hero. Nobody loses levels |
  | The 45 small sheets? | They came out blurry (`build/ascended_size_test.png`), so **the owner sent all 74 at full size**; they replaced the small ones ("The art") |

## What stays from before

Settled by the owner on 2026-12-12 (`KIT_PLAN.md`, "Ascension"):

- Rare, Epic, Legendary and Mythic heroes ascend (74). Secret and Divine heroes don't.
- **Stats x1.10.** An ascended Rare matches an Epic, an ascended Epic a Legendary, and an ascended
  Mythic a Secret ("should be about the same strong").
- **Budgets:** an ascended ultimate has the next rarity's budget (Rare 14 BP, Epic 16.5, Legendary
  18.5, Mythic 24.5); an ascended passive has the ascended column of the ladder (15, 18, 21, 28
  points; x1.25 for a Support).
- **How big the scenes are (owner, 2026-12-15):** "we dont need world affecting ultis on everyone,
  only the mythics that ascend to secret. We still want them to have better and bigger ults though."
  - **Ascended Mythics (13)** reach a Secret's power, so their ultimates are **Big scenes**
    (`KIT_PLAN.md`, "Big ultimates"): one piece at the battlefield's scale, the world reacts (the
    sky, a screen tint, the ground), about 2.5 to 3 s.
  - **Ascended Rares, Epics and Legendaries (61)** get a **bigger and better** scene than their base
    form: bigger pieces, more of them, a stronger finish, new pieces from the ascended sheet. But no
    world-scale layer: no sky change or screen-wide tint, and about as long as a base ultimate
    (1.5 to 2.5 s).
  - Both: the rules stay as the kit says.
- **The cost:** changed 2026-12-15 (below, "The system"): 10,000 gems for every hero, no medals.

## What changes

| Before (2026-12-12) | Now (2026-12-15) |
|---|---|
| The ascended ultimate is the same move, bigger | **A new, creative move** from the ascended form and its sheet, wherever one makes sense; the base move bigger and stronger only where nothing new and cooler fits |
| The ascended passive raises one number or adds one line, "never a new mechanic" | The base passive stays exactly as it is, and the ascended form adds **one new line** of its own. A new mechanic is allowed when the form needs one (it goes in the engine list) |
| Ascend at level 60, then 20 more levels to 80 | Ascend at level 60; the cap stays 100 for everyone |
| No art: the base scene with a gold tint | Each hero's own ascended sheet |

The 74 ascended passives already in `HeroDefinitions` (each a number raised) are replaced by the
new lines in the design batches. The ascended ultimates planned in `tools/kits/` (the base move,
bigger) stay as the fallback for heroes where no new move fits.

## The ascended kits

### The ultimate

The owner (2026-12-15): "i still value creativity and uniqueness for now ultis, it doesnt
necessarily have to be just bigger and stronger. Only for the heroes where nothing new and cooler
makes sense."

- **New is the default.** For each hero, first look for a new move of its own: what the ascended
  form can do that the base form couldn't, from its sheet's new pieces and the character (a new
  shape, a new rule, a combo with its passive, a twist on how it plays). It gets its own name. The
  same tests as every kit: does it fit who they are, is it on budget, does it play well, and is it
  unlike the rest (`docs/VARIETY_AUDIT.md`).
- **Bigger only as the fallback.** Where nothing newer and cooler makes sense (the base move is
  already the character's signature and the sheet only draws it stronger), the ascended ultimate is
  the base move bigger and stronger, from the 2026-12-12 plan's ascended numbers, with the base
  move's name and a subtitle (Thunder Storm: Ragnarok). The design batches say for each hero why it
  was kept.
- **Must be new (9 heroes):** the sheet changes the power, so the old move can't be kept (the art
  review below marks them **New**).
- A new move keeps the hero's class and role: Shukri and Sorcerer Hero stay Supports, so their new
  moves still help the team.
- Both: the ascended budget within 15%, priced by `tools/kits/price.py`; the boss rule (no holds on
  bosses), and the variety checks in `docs/VARIETY_AUDIT.md`.

### The passive

- The base passive is unchanged, and the ascended passive adds **one line**: one trigger with one
  effect, or one always-on effect, that comes from the ascended form (Shield Hero's lightning,
  Arrow Hero's swords, Thunder Hero's Bifrost).
- **What the line is worth:** the ascended budget minus the base passive's points, so about 3 points
  (4 for a Mythic, 3.75 to 5 for a Support). One point is +1% attack and 4.5 points are 1 BP a
  round, so the line is a small one. It is there to make the form read as new; the power comes
  mostly from the stats and the bigger ultimate.
- Each rarity's line follows "Passives get richer with rarity": a Rare's is plain, a Mythic's can
  feed its signature mechanic.

### Where the kits live

As the base kits: `asc_ult` and `asc_passive` in `tools/kits/kits_*.py`, checked with
`python tools/kits/kits.py check` and written into `KIT_PLAN.md` with `doc`. In the game,
`HeroDefinitions` gets each hero's `ascendedUltimate` and `ascendedName`, and its `passive.ascended`
becomes the base blocks plus the new block.

## The art review: what each sheet shows

Claude looked at all 74 sheets against each hero's base kit. The Ultimate column says only what the
sheet allows: **New** where it changes the power, so a new move is a must; "Upgraded: <base move>"
where it still draws the base move, which is the fallback. Those 65 still get a new move in the
design batches wherever a newer and cooler one makes sense ("The ultimate"). Every sheet has the base sheets'
layout: six poses (two idles, attack, ultimate, cast, fallen) and rows of effect pieces.

**Rare (20)**

| Hero | Ascended name | What the sheet shows | Ultimate |
|---|---|---|---|
| Beasto | Wildheart Alpha | Blue energy claw swipes, a ground burst, a shock ring | Upgraded: Bounding Fury |
| Invisible Warrior | Null Specter | Twin red knives, crossed slashes | Upgraded: Destroyer's Spin |
| Mpaku | Apex Warchief | The club, a gorilla spirit rising out of the rocks | Upgraded: Great Ape Slam |
| Reptile | Drakescale | Green claw slashes, acid in the grass | Upgraded: Tail Sweep |
| Rino | Ironhorn Colossus | A gold horn charge, cracks, rock spikes | Upgraded: Rhino Charge |
| Trunk | Worldroot Guardian | Roots, thorn vines, a glowing tree | Upgraded: Root Snare |
| Agent Hero | Crimson Shadow | Shock batons, blue arcs | Upgraded: Widow's Line |
| Akoya | Vibranium Lancer | The spear, cyan thrusts and waves | Upgraded: Spear Storm |
| Condor | Stormwing Ace | Green energy wings and feathers, a vortex | Upgraded: Talon Dive |
| Cross Skeleton | Skullbreaker | Fire gauntlets, flaming punches, a blast | Upgraded: Detonator Punch |
| Dare Demon | Crimson Vigil | Billy clubs on a chain, red radar rings | Upgraded: Billy Club Ricochet |
| Stinger | Deathstinger | The tail, a venom spray | Upgraded: Venom Tail |
| Arrow Hero | Ghost Archer | A swordsman in black: katanas and gold crescent slashes, no bow | **New** (swords, not arrows) |
| Cowseye | Dead Center | Playing cards and knives with target marks | Upgraded: Bullseye (cards join the knives) |
| Galaxy Lord | Nova Outlaw | Cyan blaster bolts, a big burst | Upgraded: Twin Blasters |
| Red Skeleton | Crimson Tyrant | The cube: blue cubes, a cube cage, cube beams | Upgraded: Cube Surge |
| Rocket Vermin | Warhead Vermin | Cyan missiles, a launcher, a target reticle | Upgraded: Grenade Barrage |
| Zapper | Quakebolt | Gold vibro waves from both gauntlets | Upgraded: Vibro Shockwave |
| Nicholas Furios | Shadow Director | Drones, target brackets, a drone strike | **New** (a drone strike with his orders) |
| Wung | Seraph Warden | Gold mandalas, a golden dome | Upgraded: Shield of the Seraphim |

**Epic (20)**

| Hero | Ascended name | What the sheet shows | Ultimate |
|---|---|---|---|
| Bosspin | Crime Emperor | A gold cane, a cane slam with a shock ring | Upgraded: Kingpin's Crush (the cane lands the throw) |
| Cull Obsi | Obsidian Dread | A war axe with lava cracks | Upgraded: Chain Hammer (as the axe) |
| Gravelman | Dune Titan | Sand fists, a sand giant, a sand wave | Upgraded: Sand Giant |
| Insect Man | Microverse Giant | A giant red fist, target marks | Upgraded: Quantum Quake |
| Shield Hero | Vanguard Prime | The shield and a lightning hammer | **New** (the hammer's lightning) |
| America Maria | Stellar Paragon | Purple and cyan stars, star portals | Upgraded: Star Portal Barrage |
| Cold Soldier | Cryo Revenant | The metal arm, red and silver punches | Upgraded: Iron Arm Shockwave |
| Corve Glavius | Eternal Glaivemaster | The purple glaive, crescent throws | Upgraded: Glaive Crescent |
| Death Monger | Grim Harvester | Gold blades, daggers, spears | Upgraded: Blade Volley |
| Deathpool | Mayhem Maximus | Katanas and pistols, bullets | Upgraded: Katana Cyclone (the guns join it) |
| Job Master | Grand Mimic | Sword and round shield, shield throws | Upgraded: Copycat Combo |
| Mister Positive | Duality Eclipse | Black and white darkforce flames | Upgraded: Darkforce Slash |
| Proxima Night | Midnight Spear | Purple and cyan spears in volleys | Upgraded: Starlight Spears |
| Speedy Silver | Hypersonic Blur | Blue speed trails, an X slash | Upgraded: Mach Blitz |
| Battle Machine | Warforge Titan | Red missiles, a reticle, a salvo | Upgraded: Full Arsenal |
| Gamble | Royal Gambit | Pink charged cards, a full hand | Upgraded: Royal Flush |
| Winged Hero | Sky Crusader | The wings and the star shield, shield throws | **New** (the shield joins the wings) |
| Empathy Alien | Eden Empath | Green waves, a bloom dome | Upgraded: Empathic Bloom |
| Enigma | Phantasm Architect | Drones, a green dome, smoke | Upgraded: Fishbowl Drones |
| Shukri | Circuit Sovereign | A panther suit: purple claws, a panther spirit | **New** (the panther spirit, still a team move) |

**Legendary (21)**

| Hero | Ascended name | What the sheet shows | Ultimate |
|---|---|---|---|
| Giant Buster | Titanfall Buster | Cyan repulsors and a long beam | **New** (a beam, where Buster Barrier is a wall) |
| Jugg Titan | Gemforged Juggernaut | A red charge, rocks thrown up | Upgraded: Unstoppable Charge |
| Rock Hero | Monolith Champion | Rock fists, a shock ring, rock spikes | Upgraded: Boulder Crash |
| Steel Mutant | Steelborn Behemoth | Silver shockwaves, ground spikes | Upgraded: Titanium Haymaker |
| Stone Giant | Tectonic Giant | A mace, crystal spikes from the ground | Upgraded: Seismic Slam |
| Symbiote Vigilante | Voidbound Symbiote | Dark tendrils from the ground | Upgraded: Tendril Eruption |
| Claw Mutant | Berserker Prime | Gold claws, an X slash | Upgraded: Feral Lunge |
| Dr Squid | Kraken Overlord | Green-glowing tentacles | Upgraded: Tentacle Rampage |
| Magika | Queen of Limbo | The soulsword, purple portals | Upgraded: Limbo Step |
| Panther Hero | Vibranium Monarch | Purple claws, a purple kinetic burst | Upgraded: Kinetic Burst |
| Rowg | Power Devourer | Green drain swirls | Upgraded: Power Drain |
| Spider Hero | Multiverse Webslinger | A cosmic suit, purple webs | Upgraded: Web Barrage |
| Star Hero | Photon Captain | Gold photon blasts, a star burst | Upgraded: Binary Beam |
| Ebony Mao | Void Whisperer | Purple debris rings | Upgraded: Debris Storm |
| Electric | Voltage Sovereign | Gold lightning, a lightning field | Upgraded: Chain Lightning |
| Flame Hero | Supernova Inferno | Fire tornadoes | Upgraded: Fire Tornado |
| Green Imp | Hallow Overlord | Pumpkin bombs, green blasts | Upgraded: Pumpkin Bombs |
| Laser Eye | Crimson Gaze | A big red beam | Upgraded: Optic Blast |
| Metal Hero | Arc Paragon | Cyan repulsor blasts | Upgraded: Pulse Barrage |
| Deceptive God | Mirage Allfather | Green magic and a world tree | **New** (the world tree, where Trickster's Mirage is illusions) |
| Stretchy Hero | Boundless Genius | Blue elastic domes and shields | Upgraded: Elastic Wall |

**Mythic (13)**

| Hero | Ascended name | What the sheet shows | Ultimate |
|---|---|---|---|
| Angry Hero | Primal Worldbreaker | Green gamma, a gamma ball, a shock ring | Upgraded: Rage Smash |
| Ring Hero | Ten-Ring Emperor | Gold rings in chains and spirals | Upgraded: Ten Rings |
| Thunder Hero | Ragnarok Thunderlord | The hammer, gold lightning, Bifrost circles | Upgraded: Thunder Storm |
| Conqueror | Tyrant of Ages | Cyan and purple time circles | Upgraded: Time Rift |
| Hellene | Helheim Empress | Green swords from the ground, a thorn crown | Upgraded: Blade Field |
| Mad Robot | Dominion Omega | A red ray, rings | Upgraded: Annihilation Ray |
| Metal Surfer | Herald of Worlds | Boards, blue cosmic blasts | Upgraded: Power Cosmic |
| Mind Professor | Psionic Overmind | Purple psychic rings | Upgraded: Mind Lock |
| Senti Robot | Overseer Prime | Gold beams, a hexagon | Upgraded: Sentinel Beam |
| Skull Rider | Hellfire Avenger | Chains and a gun | **New** (chains and gunfire, where Penance Stare is a stare) |
| Storm Mutant | Tempest Queen | Storm clouds, tornadoes, lightning | Upgraded: Thunder Squall |
| Jean Gravy | Phoenix Eternal | Phoenix fire | Upgraded: Phoenix Force |
| Sorcerer Hero | Archmage of Aeons | Dark magenta tentacles and sigils | **New** (dark magic, where Time Loop is the Eye; still a team move) |

**The names stay as approved (owner, 2026-12-15):** Arrow Hero stays "Ghost Archer" though his
sheet has swords, and Sorcerer Hero stays "Archmage of Aeons" though his sheet is dark magic.

## The system

What the game needs around the kits. Claude's proposals where marked.

1. **The save:** `HeroSave` gains `ascended: boolean?` (nil is not ascended), so old saves need no
   change.
2. **Ascending (server):** an `Ascend` request. The server checks the hero is owned, Rare to Mythic,
   level 60 or more and not yet ascended, takes the cost and sets the flag. The level cap stays
   `HeroStats.MAX_LEVEL` (100).
3. **The cost (owner, 2026-12-15): 10,000 gems, flat, for every hero**, Rare to Mythic. No medals:
   the prototype's medal for a Mythic is dropped, so nothing else (ore, Origin Boss drops) is
   needed.
4. **Stats:** x1.10 HP and attack (and so power) in `HeroStats` for an ascended hero. The hero
   details' ascended preview says +25% today (`ASCENDED_STAT_MULT` in `HeroDetailView.luau`); it
   becomes +10%.
5. **Battle:** an ascended hero fights with its ascended ultimate, passive, name and sprites, in
   every mode (story, Infinite, Boss Rush, Origin Boss, World Boss, TEST LAB). The kit lab gets an
   `ascended` option, so each ascended kit is checked against the ascended column of the ladder.
6. **The menus:**
   - Hero details: the ASCEND button works, with the cost and the level it needs. The ASCENDED tab
     keeps its locked silhouette ("ASCEND TO REVEAL") until the hero ascends, then shows the new
     form, its ultimate and passive.
   - **The ascending scene** (proposal): the hero glows, the base form breaks away into the
     ascended one, and a banner reads "THUNDER HERO ASCENDS INTO RAGNAROK THUNDERLORD", as the
     prototype's awakening line does.
   - UPGRADE > ASCENSIONS (COMING SOON today): every hero that can ascend, the ready ones first,
     each with what it still needs.
   - **The name (owner, 2026-12-15): the ascended name only,** on the card, in battle and in the
     menus (RAGNAROK THUNDERLORD, not Thunder Hero). The hero's old name isn't shown once it
     ascends; the BASE FORM tab in the hero details still shows the base form under its old name.
   - The index counts ascended heroes, the PLAYERS list's INSPECT shows the ascended form, and the
     TEST LAB gets an ASCENDED switch for any hero.
7. **Sound:** an ascending sound and the hero's own lines (`HeroAudioMap`), reused.

### What A1 built (2026-12-15)

- **Rules (`HeroStats`):** `ASCEND_LEVEL` 60, `ASCEND_COST` 10,000, `ASCENDED_STATS` 1.1;
  `ascendProblem` (what the button says and the server checks), `displayName` (the ascended name
  once ascended), `ultimateOf` / `ascendedUltimate`, and an `ascended` argument on `multiplier`,
  `sheet`, `stats`, `strength` and `power` (`teamPower` reads it from the save).
- **Names:** `ascendedName` on all 74 heroes in `HeroDefinitions`, from `ASCENDED_NAMES.md`.
- **Stand-in ultimates (Claude's, until each build batch):** a hero with no `ascendedUltimate` yet
  fights with its base ultimate, its damage (`power`, `splash`, `returnPower`, `burstPower`, the
  finisher's and the delayed blast's) times its rarity's ascended budget over its base budget
  (Rare 14/12, Epic 16.5/14, Legendary 18.5/16.5, Mythic 24.5/21). Ultimates with no damage stay as
  they are. The passive is the existing `passive.ascended` blocks.
- **Save and server:** `HeroSave.ascended`, kept by `Progress.normalize` (only for Rare to
  Mythic), `Progress.ascendHero`, the PlayerData `"Ascend"` request; `battleMember` carries the flag,
  so every mode fights with it (BattleSim stats, `PassiveRunner.setup`, the ultimate and its rewind
  window). A team whose ascension changed restarts the wave like a level change.
- **Menus:** the hero details (ASCEND with its cost or what it needs, the real +10% preview, the
  ascended ultimate and passive on the card, an ascended hero opening on its ascended form, base art
  until its sheet is cut); the ASCEND popup and the ascending scene (`AscendModal`); UPGRADE >
  ASCENSIONS (`AscensionsList`, a READY count and a red dot on the card); the ascended name on the
  Heroes cards and team places, the search, the dossier, LEVEL UP, BOND, STATS, SWAP, EMBLEMS, the
  Origin Boss picker, and in battle on the cards, over the fighters and in the cut-in.
- **Testing tools:** the TEST LAB's ASCEND switch (key A); the kit lab's `ascended` option (only the
  subject ascends).
- **Checked in Studio:** the rules on a test save (level 59 and 9,999 gems refused, 10,000 taken
  once, Secret refused, +10% exact); all 74 ascended in the kit lab with no errors (ascended about
  1.15 times the base index at level 60); the whole flow by hand on Angry Hero (list, details,
  popup, scene, stats after); the TEST LAB on Thunder Hero (card and cut-in names).
- **Left for later:** the ascended name in the BAG, the battle STATS rows, the story results, the
  PLAYERS card and INSPECT, and the summon screens; the index's ascended count; the ascending
  scene's own sound (it reuses the summon ones).

## A2: the Rare and Epic kits (Claude's design, approved 2026-12-15)

**Approved by the owner the same day: "approve all"**, with its three choices as designed (Job
Master's Mimic, Gamble's random All In, Cross Skeleton's blast that costs him HP). 40 ascended kits, one per Rare and Epic hero, in
`tools/kits/ascended_rare_epic.py`. Each hero's full kit (the numbers, why, and the scene from its
ascended sheet) is in `KIT_PLAN.md`, under its "Ascended as ..." lines. Nothing changes in the game
until each build batch: until then, ascended heroes fight with A1's stand-ins.

- **New first:** 34 new moves and 6 base moves made bigger. The five that had to be new (Arrow Hero,
  Nicholas Furios, Shield Hero, Winged Hero, Shukri) are new.
- **On budget:** every kit is within 15% (`python tools/kits/kits.py check`). Rare ultimates average
  1.01 of their 14 BP and Epic 0.98 of 16.5; the passives 1.01 and 1.03 of theirs.
- **Variety:** 10 of the 40 are "one hit on every enemy, plus riders", against 46 of the 88 base
  ultimates. New rules: an acid pool (Reptile), Resonance (Zapper), Confuse (Enigma), a bounty
  (Bosspin), the poker hand (Gamble), copying an ally's ultimate (Job Master), strikes that take turns
  (Mister Positive), taking a hero out of the fight (Wung), a Poison that bursts (Stinger), hits that
  grow (Cowseye), and attacks that count as the passive's special one (Agent Hero, Cold Soldier).
- **Classes kept:** the Supports' new moves still help the team (a mark and energy, a rescue and the
  dome, sleep and heals, an illusion, Might and energy).
- **Scenes:** bigger and better than the base ones, from the ascended sheets, with no world-scale
  layer (only the Mythics get one). The darkness in Dare Demon's Lights Out stays round the enemy
  line, not the screen.

**Rare (20)**

| Hero | Ascended name | Ultimate | | In short | Passive line |
|---|---|---|---|---|---|
| Beasto | Wildheart Alpha | Alpha Instinct (1.01) | **New** | Lands in the line, Taunts and dodges; claws back at every dodge | Wildheart: Each attack he dodges makes him deal 3% more damage, up to 15%, until the wave ends. |
| Invisible Warrior | Null Specter | Null Vendetta (0.99) | **New** | Knives through the line twice; a knife back at every hit while he Taunts | Null: The first hit he takes each wave passes through him: it deals no damage. |
| Mpaku | Apex Warchief | Roar of the Jabari (1.08) | **New** | The gorilla spirit rises and roars: Weaken and Seal (specials stop) | Chest Beat: Every 10 s he beats his chest and Taunts for 2 s. |
| Reptile | Drakescale | Acid Mire (1.01) | **New** | An acid pool under the line for 4 s, walk-ins too; armor melts | Acid Blood: When an enemy hits him, 15% of the time his acid blood splashes it: Armor break 10% for 3 s. |
| Rino | Ironhorn Colossus | Rhino Charge: Ironhorn (1.06) | Bigger | The charge, through the line and back | Gold Cracks: His Battering Ram charge also cracks its target's armor: Armor break 10% for 3 s. |
| Trunk | Worldroot Guardian | Worldroot Cocoon (0.99) | **New** | Bark Shields on the whole team; root cage and thorns | Sapling: When he falls, a sapling grows where he stood: every hero regenerates 3% of its max HP a second for 5 s. |
| Agent Hero | Crimson Shadow | Red Room Protocol (0.95) | **New** | Lightning ring Slows the line; her next 3 attacks are baton strikes | Vanish: The first time each wave her HP drops below 40%, she slips into the shadows: she dodges every attack for 2 s. |
| Akoya | Vibranium Lancer | Vibranium Resonance (1.06) | **New** | Five thrusts charge the spear; a chevron shockwave through the line | Loyal: When another hero drops below 30% HP, she deals 20% more damage (Might) for 4 s (once for each hero each wave). |
| Condor | Stormwing Ace | Talon Cyclone (1.07) | **New** | A vortex shreds the line 3 times; dive on the weakest | Scavenger: When an enemy he hit falls, he gets 2 energy. |
| Cross Skeleton | Skullbreaker | Dead Man's Switch (0.98) | **New** | Blows up his vest: a huge blast that costs him 15% HP | Live Wire: While his HP is below 50%, his attacks deal 10% more. |
| Dare Demon | Crimson Vigil | Lights Out (0.97) | **New** | Blinds every enemy on the screen; chained clubs in the dark | Without Fear: Weaken and Despair don't touch him. |
| Stinger | Deathstinger | Venom Burst (0.97) | **New** | Venom on the whole line; the sting makes its target's Poison burst | Venom Feast: When a Poisoned enemy falls, he heals 4% of his max HP. |
| Arrow Hero | Ghost Archer | Ghost Iaido (1.03) | **New** | A katana draw; a beat later the cuts open | Iaido Draw: His first attack each wave is a sword draw: double damage, and its target Bleeds (8% of attack a second, 4 s). |
| Cowseye | Dead Center | Trick Shot (0.94) | **New** | One card ricochets six times, harder each bounce | Target Lock: His crits mark their target: Armor break 5% for 2 s. |
| Galaxy Lord | Nova Outlaw | Twin Blasters: Nova Outlaw (1.01) | Bigger | The volley from his jet boots, and a nova shot | Jet Dodge: The first enemy special aimed at him each wave misses: his jet boots carry him out of the way. |
| Red Skeleton | Crimson Tyrant | Tesseract Cage (1.08) | **New** | A tesseract cage on the strongest enemy; team Might | Tesseract Pulse: Every 10 s the cube pulses and gives him 3 energy. |
| Rocket Vermin | Warhead Vermin | Missile Swarm (1.03) | **New** | Nine homing missiles that break armor | Locked and Loaded: His first shot each wave is a rocket (Big Guns). |
| Zapper | Quakebolt | Resonance (1.03) | **New** | The line resonates: every hit on one shakes its neighbours | Aftershock: His shots deal 15% more to Slowed enemies. |
| Nicholas Furios | Shadow Director | Director's Strike (1.00) | **New** | Marks the strongest enemy, drones strike it, team energy | Eyes Everywhere: Every 15 s a drone marks the enemy with the most HP: Armor break 8% for 3 s. |
| Wung | Seraph Warden | Sling Ring Sanctuary (1.01) | **New** | A portal pulls the weakest hero out for 2 s; the dome | Mandala: Every 8 s a mandala ends one debuff on every hero. |

**Epic (20)**

| Hero | Ascended name | Ultimate | | In short | Passive line |
|---|---|---|---|---|---|
| Bosspin | Crime Emperor | Price on Your Head (0.94) | **New** | A bounty on the strongest enemy: if it falls in 6 s, team energy | Gold Cane: Every 6th attack is a cane strike: it Weakens its target 10% for 2 s. |
| Cull Obsi | Obsidian Dread | Obsidian Eruption (1.05) | **New** | Hardens and Taunts, burns his attackers; the ground erupts | Molten Hide: Each time his hide hardens (every 8 s), lava seeps out: every enemy in place Burns (5% of attack a second, 3 s). |
| Gravelman | Dune Titan | Sand Giant: Dune Titan (1.02) | Bigger | The sand giant, and sand hands grab the front enemy | Sandblast: When a ranged enemy hits him, 20% of the time sand flies back: it's Blinded 20% for 2 s. |
| Insect Man | Microverse Giant | Pym Punch (0.97) | **New** | Shrinks, then grows giant mid-punch under the strongest enemy | Ant Swarm: Every 12 s his ants swarm his target: Armor break 10% for 3 s. |
| Shield Hero | Vanguard Prime | Worthy (0.95) | **New** | Lightning on the line, the hammer thrown, the team's next attacks charged | Lightning Call: Every 10 s lightning strikes the enemy with the most HP: 60% of his attack. |
| America Maria | Stellar Paragon | Star Portal Barrage: Paragon (0.99) | Bigger | The portal punches, and a giant star crashes down | Star Trail: Her first hit on each enemy (Portal Opener) also heals her 2% of her max HP. |
| Cold Soldier | Cryo Revenant | Winter Protocol (1.02) | **New** | The trigger words: a frozen punch, then 5 metal-arm punches | Cryo: Freeze and Slow don't touch him. |
| Corve Glavius | Eternal Glaivemaster | Immortal Zeal (0.94) | **New** | Glaives rain twice; Undying and lifesteal for 4 s | Eternal Zeal: When he changes target, his Zeal drops to half instead of starting over. |
| Death Monger | Grim Harvester | Harvest Moon (1.00) | **New** | Spears make them Bleed; a crescent reaps, double on the Bleeding | Kill Scars: Each enemy he finishes gives him a scar: 1% more damage for the battle, up to 5%. |
| Deathpool | Mayhem Maximus | Katana Cyclone: Maximum Mayhem (0.97) | Bigger | Guns blazing, then the cyclone, the heal and Undying | Back for More: Each time he gets back up, he deals 25% more damage for 6 s. |
| Job Master | Grand Mimic | Mimic (1.00) | **New** | Copies the last ultimate another hero used | Mirror Guard: Every 8th hit he takes, his shield blocks half of it and he strikes back for 100% of his attack. |
| Mister Positive | Duality Eclipse | Yin and Yang (0.96) | **New** | Black and white strikes in turn: Despair, and heals | Eclipse: When an enemy in Despair falls, the light side heals the hero with the least HP 5% of its max HP. |
| Proxima Night | Midnight Spear | Converging Spears (1.00) | **New** | Four spears converge on the weakest, then burst | Midnight Hunt: When an enemy she hit falls, her next attack deals 50% more. |
| Speedy Silver | Hypersonic Blur | Frozen Moment (1.02) | **New** | Stops the world (every enemy held 1 s) and lands 8 hits | Afterimage: Every 10 s he leaves an afterimage: the next enemy attack on him hits it instead. |
| Battle Machine | Warforge Titan | Full Arsenal: Warforge (1.02) | Bigger | The three sweeps, and a missile salvo on the strongest | Covering Fire: When another hero uses its ultimate, he fires a missile at the enemy with the most HP: 25% of his attack. |
| Gamble | Royal Gambit | All In (0.95) | **New** | Five cards show a poker hand; the hand decides the blast | Card Trick: When an enemy he hit falls, its charge bursts: 30% of his attack to the enemies near it. |
| Winged Hero | Sky Crusader | Shield Dive (0.95) | **New** | Dives shield first, a wing gust, climbs back behind the shield | Sky Cover: The hero with the least HP takes 5% less damage while he stands. |
| Empathy Alien | Eden Empath | Eden Lullaby (1.03) | **New** | The whole line falls asleep 1.5 s while the team heals | Gentle Waking: The enemy Soothe lulls to sleep wakes up Weakened 10% for 3 s. |
| Enigma | Phantasm Architect | Illusion Dome (0.94) | **New** | An illusion dome: enemies miss and hit each other (Confuse) | Smoke Screen: The first time each wave a hero drops below 30% HP, smoke hides it: it dodges 40% of attacks for 3 s. |
| Shukri | Circuit Sovereign | Spirit of Bast (0.94) | **New** | The panther spirit runs the line; its roar: team Might and energy | Bast's Blessing: Once a battle, when a hero would fall, the panther spirit saves it: it stays up with 20% of its max HP. |

**The 6 kept (bigger), and why:**

- **Rino:** the horn charge is who he is, and the sheet draws that charge stronger. He charges
  through the line and back now.
- **Galaxy Lord** and **Battle Machine:** the owner kept Twin Blasters and Full Arsenal as they are
  (2026-12-13), and both sheets draw the same weapons with more of them. Each gets a finisher (a nova
  shot, a missile salvo on the strongest enemy).
- **Gravelman:** the sand giant is Sandman, and the sheet draws it bigger (two giant poses). The
  sheet's sand hands are added (they grab the front enemy).
- **America Maria:** punching through star portals is her power, and the sheet draws those stars
  bigger. A giant star crashes down to finish.
- **Deathpool:** the cyclone with its heal and Undying is Deadpool, and the sheet adds his pistols. The
  guns open the cyclone.

**The passive lines** follow "The passive": the base passive stays as it is and adds one line of about
3 points (4 to 5 for a Support). The new triggers and effects spread out: dodges, hits taken, kills,
other heroes' ultimates, an ally in danger, getting back up, falling, timers and immunities.

## The art

- **The sheets:** 74 PNGs in `src/assets/Ascended_Heroes`. Each is cut like a base sheet: its
  poses and effect pieces numbered in `tools/sprites/heroes.json` as its own sprite set (for
  example `ThunderHero_A`).
- **Sizing by the head and the feet (owner, 2026-12-15):** "follow the foot level and the top of
  their head level. I dont want accessories to be included in the sizing." On each hero's first idle
  frame:
  - **The head line** is the top of the head or helmet, without anything above it: helmet spikes,
    horns, antennae, crowns, hair flames, sparks, auras, a raised weapon. Ascended Thunder Hero's
    helmet starts at row 68 of his sheet, but his spikes reach row 31, so measured on the spikes he
    came out about 20% too small.
  - **The feet line** is the soles. Nothing that hangs below them (sparks, an aura, a cape tip) is
    part of the pose, or the hero floats.
  - The scale puts the head line `heroHeight` (180) above the feet line: the pipeline's
    `displayScale` is the frame's height over the head-to-feet height (Thunder Hero's is about
    211 / 173 = 1.22).
  - **An ascended hero keeps its base form's size:** its head on the same line, times the same
    "naturally bigger" factor its base form has, unless the owner asks for a bigger ascended form.
  - Each build batch measures every hero's two lines and checks them in `build/sprites/scene.png`
    next to its base form. `build/ascended_size_test_3.png` shows Thunder Hero and Insect Man sized
    this way.
- **Size:** every sheet is full size since 2026-12-15: 1229x819, as the base sheets (Insect Man
  1394x722). Each hero's first pose is 161 to 259 pixels tall, accessories included, against the
  180 the game draws, so none is blown up much. The first small sheets (up to 2.5 times too
  small, so blurry) were replaced under the same names.
- **Background:** the sheets' background is a faint haze (alpha 1 to 3 of 255), as on the small
  sheets; the cut's alpha threshold clears it.
- **Uploads:** about 26 pieces a hero, so about 1,900 images in all, uploaded batch by batch.

## Engine parts

The New moves and some passive lines may need parts the engine doesn't have. The design batches
list them here, as `KIT_PLAN.md` "What the engine needs" does, and each is built and tested before
the hero that uses it.

**From A2**, by the build batch that needs it first:

| Batch | Part | Heroes |
|---|---|---|
| AT1 | An acid pool: a zone on the ground for some seconds that hurts and debuffs every enemy in it, also the ones walking in | Reptile |
| AT1 | A hit taken that deals nothing (Halve with a share of 0) | Invisible Warrior, Speedy Silver (the afterimage takes the next hit) |
| AT1 | A Fall block that does more than get back up (a team Regen when he falls) | Trunk |
| AT1 | (data only) counters on a dodge after the ultimate, hit-backs while Taunting, a Taunt from a timer: the passive triggers and conditions already have them | Beasto, Invisible Warrior, Mpaku |
| AF1 | The next N attacks count as the passive's every-Nth attack | Agent Hero, Cold Soldier |
| AF1 | A finisher after any shape (after Passes or InPlace, picking the weakest or the strongest) | Condor, Battle Machine, Shield Hero |
| AF1 | The hero loses a share of its own max HP (never below 1 HP) | Cross Skeleton |
| AF1 | A Poison that bursts: the rest of its damage at once | Stinger |
| AR1 | Hits that grow: each hit's power a step more than the last | Cowseye |
| AR1 | Resonance: a status where any hit on the enemy also hits its neighbours for a share | Zapper |
| AR1 | A condition: the hit is an enemy's special | Galaxy Lord |
| AS1 | Out of the fight: a hero no enemy can attack for some seconds (the portal) | Wung |
| AS1 | Confuse: a status where the enemy's misses hit the enemy beside it | Enigma |
| AS1 | A dodge buff on another hero (an ally in danger) | Enigma |
| AT2 | A bounty: if the marked enemy falls within some seconds, every other hero gets energy | Bosspin |
| AT2 | A team Empower from an ultimate (every hero's next attacks deal more) | Shield Hero |
| AF2 | A burst that deals double against an enemy with an effect (Bleeding) | Death Monger |
| AF2 | Strikes that take turns (odd and even hits differ) | Mister Positive |
| AF2 | A buff when the hero gets back up | Deathpool |
| AF3 | Copying the last ultimate another hero used: its damage and its effects on enemies, rescaled to his budget, played as his own scene | Job Master |
| AF3 | Lifesteal as an ultimate's self buff; Zeal that halves on a new target instead of starting over | Corve Glavius |
| AR2 | A random rank table rolled by the server (the poker hand), shown by the scene | Gamble |

The rest uses parts the engine has: shapes and picks, `burstPower`, `delayedBlast`, `lowHp`, holds,
statuses on the screen, the team buffs, energy, and the passive triggers.

## The batches

One batch per session, as in `docs/BUILD_PLAN.md`. The system and the design come first: they don't
need the art.

| Batch | What |
|---|---|
| A1 | **The system:** the save flag, the `Ascend` request and cost, x1.10, the ASCEND button and the ascending scene, UPGRADE > ASCENSIONS, the TEST LAB switch, the kit lab's `ascended` option. Ascended heroes fight with the 2026-12-12 plan's ascended kits and their base art as stand-ins. Playable from here |
| A2 | **Design, Rare and Epic (40):** 40 ascended ultimates (new moves first; the base move bigger only where nothing new fits, each with the reason) and 40 passive lines, in `tools/kits/`, priced. The owner approves |
| A3 | **Design, Legendary and Mythic (34):** 34 ascended ultimates (new first, as A2) and 34 passive lines. The owner approves |
| AT1 | Tanks, Rare: Beasto, Trunk, Mpaku, Invisible Warrior, Reptile, Rino |
| AT2 | Tanks, Epic: Bosspin, Cull Obsi, Gravelman, Insect Man, Shield Hero (New) |
| AT3 | Tanks, Legendary and Mythic: Giant Buster (New), Jugg Titan, Rock Hero, Steel Mutant, Stone Giant, Symbiote Vigilante, Angry Hero |
| AF1 | Fighters, Rare: Agent Hero, Akoya, Condor, Cross Skeleton, Dare Demon, Stinger |
| AF2 | Fighters, Epic: Cold Soldier, Death Monger, Deathpool, Speedy Silver, Mister Positive |
| AF3 | Fighters, Epic: America Maria, Corve Glavius, Job Master, Proxima Night |
| AF4 | Fighters, Legendary: Claw Mutant, Spider Hero, Star Hero, Panther Hero, Rowg |
| AF5 | Fighters, Legendary and Mythic: Dr Squid, Magika, Ring Hero, Thunder Hero |
| AR1 | Range, Rare: Arrow Hero (New), Galaxy Lord, Rocket Vermin, Red Skeleton, Cowseye, Zapper |
| AR2 | Range, Epic and Legendary: Battle Machine, Gamble, Winged Hero (New), Laser Eye, Metal Hero |
| AR3 | Range, Legendary: Ebony Mao, Electric, Flame Hero, Green Imp |
| AR4 | Range, Mythic: Conqueror, Hellene, Mad Robot, Storm Mutant, Metal Surfer |
| AR5 | Range, Mythic: Senti Robot, Skull Rider (New), Mind Professor |
| AS1 | Supports, Rare and Epic: Nicholas Furios (New), Wung, Empathy Alien, Enigma, Shukri (New) |
| AS2 | Supports, Legendary and Mythic: Deceptive God (New), Stretchy Hero, Sorcerer Hero (New), Jean Gravy |

**Each build batch:** the engine parts it needs; each hero's ascended sheet cut and uploaded, its
ascended ultimate's rule and scene (Big for a Mythic), its passive line in `HeroDefinitions`; then the kit lab
(within 15% of the ascended ladder), the TEST LAB with the ASCENDED switch (errors only, and one
video per new scene, as the kit batches did), and a status line below.

**Where it goes in the order** (proposal): before the balance pass, as the Origin Boss and World
Boss were, so the pass covers ascended heroes too. Ascended teams are about 10% stronger at the top,
so the pass re-checks the World Boss and Origin Boss with them.

About 18 sessions: 1 system, 2 design, 15 build.

## Open questions

- A3 (Legendary and Mythic) brings its kits to the owner the same way A2 did.
- Settled with A2 (owner, 2026-12-15, "approve all"): Job Master's Mimic stays (the biggest engine
  part, in AF3), Gamble's All In stays random (2.5x to 12x, 3.7x on average), and Cross Skeleton's
  Dead Man's Switch costs him 15% of his max HP.

## Status

| Batch | Status |
|---|---|
| Plan | written 2026-12-15 (this file); the same day the owner answered its four questions, sent the 74 sheets at full size, set the sizing by the head and the feet, and settled the cost (10,000 gems), the name (the ascended name only) and kept the two names |
| A1 | done 2026-12-15: the system ("What A1 built"), playable on stand-in kits. Not committed |
| A2 | designed 2026-12-15 ("A2: the Rare and Epic kits"): 40 kits, 34 new and 6 bigger, all within 15%, in `tools/kits/ascended_rare_epic.py` and `KIT_PLAN.md`. Approved by the owner the same day ("approve all"). Not committed. Next: A3 |
