# Ascension: the plan

How the 74 Rare to Mythic heroes ascend: what it costs, what changes in battle, each hero's
ascended ultimate and passive, the art and the batches. **All 74 ascended kits are built
and tested locally as of 2026-12-15.** The roster includes 18 Tanks, 24 Fighters,
23 Range heroes and nine Supports. [KIT_BALANCE.md](KIT_BALANCE.md) covers the combined balance passes.
The A2 and A3 tables below record the original design prices. See [KIT_PLAN.md](KIT_PLAN.md) for current values.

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
- **Stats x1.10.** An ascended Rare matches an Epic. An ascended Epic matched a Legendary and an
  ascended Mythic a Secret until 2026-12-22, when the owner made a new pull of a higher rarity
  stronger than a maxed hero of the one below, from Mythic up (`KIT_PLAN.md`, "The power ladder").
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
- **Testing tools:** the TEST LAB's ASCEND switch (key A: the tested hero ascended or in base form)
  and, with ALLIES on, TEAM ASCEND (key T) for the allies, which idle unless TEAM ACTIVE (key I) is
  on (`PLAN.md`, "Admin mode: the TEST LAB"); the kit lab's `ascended` option (only the subject
  ascends).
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
| Reptile | Drakescale | Acid Mire (1.01) | **New** | An acid pool under the line for 4 s, walk-ins too; armor melts | Acid Hide: When an enemy hits him, 15% of the time his acid hide splashes it: Armor break 10% for 3 s. |
| Rino | Ironhorn Colossus | Rhino Charge: Ironhorn (1.06) | Bigger | The charge, through the line and back | Gold Cracks: His Battering Ram charge also cracks its target's armor: Armor break 10% for 3 s. |
| Trunk | Worldroot Guardian | Worldroot Cocoon (0.99) | **New** | Bark Shields on the whole team; root cage and thorns | Sapling: When he falls, a sapling grows where he stood: every hero regenerates 3% of its max HP a second for 5 s. |
| Agent Hero | Crimson Shadow | Red Room Protocol (0.95) | **New** | Lightning ring Slows the line; her next 3 attacks are baton strikes | Vanish: The first time each wave her HP drops below 40%, she slips into the shadows: she dodges every attack for 2 s. |
| Akoya | Vibranium Lancer | Vibranium Resonance (1.06) | **New** | Five thrusts charge the spear; a chevron shockwave through the line | Loyal: When another hero drops below 30% HP, she deals 20% more damage (Might) for 4 s (once for each hero each wave). |
| Condor | Stormwing Ace | Talon Cyclone (1.07) | **New** | A vortex shreds the line 3 times; dive on the weakest | Scavenger: When an enemy he hit falls, he gets 2 energy. |
| Cross Skeleton | Skullbreaker | Dead Man's Switch (0.98) | **New** | Blows up his vest: a huge blast that costs him 15% HP | Live Wire: While his HP is below 50%, his attacks deal 10% more. |
| Dare Demon | Crimson Vigil | Lights Out (0.97) | **New** | Blinds every enemy on the screen; chained clubs in the dark | Without Fear: Weaken and Despair don't touch him. |
| Stinger | Deathstinger | Venom Burst (0.97) | **New** | Venom on the whole line; the sting makes its target's Poison burst | Venom Feast: When a Poisoned enemy falls, he heals 4% of his max HP. |
| Arrow Hero | Ghost Archer | Ghost Iaido (1.03) | **New** | A katana draw; a beat later the cuts open | Iaido Draw: His first attack each wave is a sword draw: double damage, and its target Withers (8% of attack a second, 4 s). |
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
| Death Monger | Grim Harvester | Harvest Moon (1.00) | **New** | Spears make them Wither; a crescent reaps, double on the Withering | Kill Scars: Each enemy he finishes gives him a scar: 1% more damage for the battle, up to 5%. |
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

## A3: the Legendary and Mythic kits (Claude's design, approved 2026-12-15)

**Approved by the owner the same day: "Approve"**, with its three choices as designed (the
turned enemies, Symbiote Vigilante's Devour, the new rules' prices checked by the kit lab).
34 ascended kits, one per Legendary and Mythic hero, in `tools/kits/ascended_legendary_mythic.py`. Each hero's full kit (the numbers, why,
and the scene from its ascended sheet) is in `KIT_PLAN.md`, under its "Ascended as ..." lines.
Nothing changes in the game until each build batch: until then, ascended heroes fight with A1's
stand-ins.

- **New first:** 28 new moves and 6 base moves made bigger. The four that had to be new (Giant
  Buster, Deceptive God, Skull Rider, Sorcerer Hero) are new. Six base moves the owner kept as they
  are (Flame Hero, Conqueror, Hellene, Mad Robot, Storm Mutant, Mind Professor) get new ascended
  moves all the same, as "The ultimate" asks; Flame Hero's keeps the tornado (one on each enemy,
  merging into a giant one).
- **On budget:** every kit is within 15% (`python tools/kits/kits.py check`). Legendary ultimates
  average 1.01 of their 18.5 BP and Mythic 1.01 of 24.5; the passives 1.03 and 1.01 of theirs.
- **Variety:** about 9 of the 34 are "one hit on every enemy, plus riders". New rules: rings that
  reach one enemy further each, so the front enemy takes all three (Steel Mutant), a planted mace
  that hits every second, harder each time (Stone Giant), throwing an enemy into its own line (Rock
  Hero), devouring the weakest enemy (Symbiote Vigilante), more slashes the more he's hurt (Claw
  Mutant), four parts at once, each with its own target (Dr Squid), absorbing hits and giving them
  back (Panther Hero), more bolts for the passive's stacks (Electric), an enemy turned to fight for
  the heroes (Ebony Mao) and the fallen rising to (Hellene), a time loop where every hit lands again
  (Conqueror), the team dodging because he reads the enemies' minds (Mind Professor), a containment
  grid (Senti Robot), a tempest that lasts (Storm Mutant), and a pact that costs its caster
  (Sorcerer Hero).
- **Classes kept:** the four Supports' moves still help the team (the world tree's Regen and
  illusions, the dome, the phoenix, the pact's Might, lifesteal and energy). Five of the seven Tanks
  Taunt; Jugg Titan guards himself, and Rock Hero's move Flattens the line, as his base move does.
- **Scenes:** the 21 Legendaries' are bigger and better than their base ones, with no world-scale
  layer. The 13 Mythics' are Big scenes (`KIT_PLAN.md`, "Big ultimates"): each look starts "Big:"
  and says its world layer (the sky, a tint, a piece across the battlefield).

**Legendary (21)**

| Hero | Ascended name | Ultimate | | In short | Passive line |
|---|---|---|---|---|---|
| Giant Buster | Titanfall Buster | Unibeam Overdrive (1.01) | **New** | Overcharges and Taunts; the unibeam pulses through the line 3 times; a rocket fist | Arc Plating: While his Modular Armor's Shield holds, blue lightning runs over it: he sends 40% of the damage it takes back at the attacker (Reflect). |
| Jugg Titan | Gemforged Juggernaut | Crimson Earthbreaker (1.00) | **New** | Charges through; the torn ground Slows the line, then erupts | Can't Stop Me: Each time a Stun, Freeze, Slow or Time stop fails to touch him (Unstoppable), the gem gives him 4 energy. |
| Rock Hero | Monolith Champion | Clobberin' Time (1.02) | **New** | Clobbers the front enemy and throws it into the line: all Flattened | Shake It Off: Every 10 s his rock skin shakes off one debuff. |
| Steel Mutant | Steelborn Behemoth | Steelquake (0.98) | **New** | Three spiked rings ripple out: the front enemy takes all three | Steelborn: While he's steel (Organic Steel), every enemy that hits him cracks its armor on him: Armor break 10% for 2 s. |
| Stone Giant | Tectonic Giant | Tectonic Mace (0.97) | **New** | Plants the mace in the line: spikes every second, each bigger; Slow | Molten Core: His attacks on Slowed enemies also Burn them (5% of attack a second, 3 s). |
| Symbiote Vigilante | Voidbound Symbiote | Devour (0.97) | **New** | Tendrils seize the line; the symbiote devours the weakest (below 25% HP) | Lethal Protector: When another hero drops below 30% HP, he Taunts for 3 s (once each wave). |
| Claw Mutant | Berserker Prime | Berserker Frenzy (0.97) | **New** | Slashes along the line, more the more he's hurt; claws burst out of the strongest | Adamantium Edge: His crits carve an X: their target Withers (8% of attack a second, 4 s). |
| Dr Squid | Kraken Overlord | Kraken Protocol (0.99) | **New** | Four tentacles, four jobs: a hold, a beam, the weakest hammered, a guard | Long Reach: When another hero drops below 30% HP, a tentacle catches it: a Shield of 8% of its max HP (once for each hero each wave). |
| Magika | Queen of Limbo | Limbo Gates (1.02) | **New** | Limbo portals fire growing sword volleys; five converge on the strongest | Soul Cut: Her Stepping Disc cut also Seals its target for 1.5 s (no specials). |
| Panther Hero | Vibranium Monarch | Vibranium Absorption (1.03) | **New** | Taunts and absorbs every hit for 3 s, then releases them all | King's Rally: Each time his Kinetic Release goes off, every hero deals 5% more damage (Might) for 3 s. |
| Rowg | Power Devourer | Devouring Vortex (1.06) | **New** | A drain vortex for 3 s: Weakens the line, team heal, she grows stronger | Stolen Strength: When an enemy she hit falls, she keeps a piece of its power: 3% more damage until the wave ends (up to 15%). |
| Spider Hero | Multiverse Webslinger | Shatterweb (1.00) | **New** | A cosmic web holds the line, then shatters into shards (Armor break) | Cosmic Sense: Each attack he dodges, a web shard flies back at the attacker: 100% of his attack. |
| Star Hero | Photon Captain | Binary Beam: Photon Captain (1.02) | Bigger | Binary Beam sweeps the line and back | Photon Absorption: When an enemy's special hits her, she absorbs it: she takes 30% less from it and gets 10 energy. |
| Ebony Mao | Void Whisperer | Void Whisper (1.00) | **New** | Whispers the strongest enemy into fighting for him; debris on the rest | Debris Ring: When an enemy hits him, 20% of the time orbiting debris strikes back: it Despairs 15% for 2 s. |
| Electric | Voltage Sovereign | Sovereign Storm (1.04) | **New** | A lightning field Slows; sky bolts, one more for each Static Charge | Last Spark: When he falls, his charge bursts out of him: every enemy in place is stunned for 1 s (on a boss, its special is pushed back). |
| Flame Hero | Supernova Inferno | Firestorm (1.05) | **New** | A fire tornado on each enemy, then they merge into a giant one | Wildfire: Every 6 s the fire spreads: each Burning enemy sets the one behind it Burning (8% of attack a second, 3 s). |
| Green Imp | Hallow Overlord | Pumpkin Bombs: Hallow Overlord (0.99) | Bigger | Growing bomb volleys from the glider (15 bombs); the gas stays | Glider Swoop: Every 10 s his glider swoops at the enemy with the least HP: 60% of his attack. |
| Laser Eye | Crimson Gaze | Optic Blast: Crimson Gaze (1.03) | Bigger | The visor wide open: the beam grows over three pulses | Opening Orders: For the first 5 s of each wave, every hero deals 4% more damage (Might). |
| Metal Hero | Arc Paragon | Nano Arsenal (0.97) | **New** | Every nano weapon on the strongest: converging beams, wing blades, the unibeam | Reactor Surge: When an enemy falls to his ultimate, he gets 12 energy back. |
| Deceptive God | Mirage Allfather | Yggdrasil (1.01) | **New** | The world tree: team Regen and illusions (Might); roots Slow the screen | Mirage Guard: Every 6 s an illusion steps in front of the hero with the least HP and takes the next hit meant for it. |
| Stretchy Hero | Boundless Genius | Elastic Wall: Boundless Dome (1.05) | Bigger | The wall becomes a dome over the team; it snaps out at the end | Bounce Back: Once a wave, when a hero is Stunned or Frozen, his arm snaps it out: the hold ends at once. |

**Mythic (13)**

| Hero | Ascended name | Ultimate | | In short | Passive line |
|---|---|---|---|---|---|
| Angry Hero | Primal Worldbreaker | Worldbreaker (1.04) | **New** | Three thunderclaps across the screen, each harder; Taunts and Guards | Gamma Healing: Below 30% HP he regenerates 3% of his max HP a second. |
| Ring Hero | Ten-Ring Emperor | Ten-Ring Dominion (0.96) | **New** | The rings wall off the team (Guard), then a vortex sweeps the screen 3 times | Returning Ring: When an enemy he Slowed falls, its ring comes back to him: he gets 5 energy. |
| Thunder Hero | Ragnarok Thunderlord | Thunder Storm: Ragnarok (1.00) | Bigger | The storm through a Bifrost circle, twice; three hammers | Bifrost Mark: Where his hammer throw (Mjolnir) lands, a rune circle stays under its target: the next hit any hero lands on it deals 50% more. |
| Conqueror | Tyrant of Ages | Temporal Echo (1.04) | **New** | A time loop: every hit on the enemies in it lands again at 35% | Time Slip: Every 15 s time stops for the enemy with the most HP for 0.5 s (it takes 20% more damage while stopped; on a boss, its special is pushed back). |
| Hellene | Helheim Empress | Army of Hel (1.00) | **New** | Helheim opens: swords, Moonless, and the enemies who fall rise to fight for her | Thorn Crown: The first time each wave her HP drops below 50%, her crown flares: every enemy in place is Moonless 10% for 3 s. |
| Mad Robot | Dominion Omega | Legion of Ultron (1.06) | **New** | A ring portal: his legion's 12 rays, then the long ray on the strongest | Learning Machine: When another hero uses its ultimate, he learns from it: his next shot deals 30% more. |
| Metal Surfer | Herald of Worlds | Comet Run (1.00) | **New** | Three comet dives through the line, then the board across the screen and back | Mark for Galactus: When an enemy falls, he marks the next world: the enemy with the most HP takes 6% more damage (Armor break 6%) for 3 s. |
| Mind Professor | Psionic Overmind | Overmind (0.98) | **New** | Cerebro reads every enemy: Despair, and the team dodges 20% | Foresight: Every 8 s he reads the mind of the enemy closest to its special: its special is pushed back 2 s. |
| Senti Robot | Overseer Prime | Containment Grid (0.99) | **New** | A hexagon grid Seals and Armor breaks the line; the double beam twice | Mutant Hunter: He deals 15% more damage to Sealed enemies. |
| Skull Rider | Hellfire Avenger | Hellfire Judgment (1.07) | **New** | Hellfire chains hold the screen; twin pistols, the bullets flare on Burning enemies | Spirit of Vengeance: When another hero falls, he deals 25% more damage for 8 s. |
| Storm Mutant | Tempest Queen | Tempest (0.99) | **New** | A 5 s tempest: 11 bolts, the winds Slow, a tailwind Hastes the team | Storm Front: At the start of each wave a storm cloud hangs over the enemy line for 5 s: lightning strikes a random enemy each second for 50% of her attack. |
| Jean Gravy | Phoenix Eternal | Phoenix Force: Eternal (0.97) | Bigger | The phoenix over the battlefield: heals, burns debuffs, every fallen hero rises | Ashes: When she rises (Rebirth), the flames heal every hero 20% of its max HP. |
| Sorcerer Hero | Archmage of Aeons | Dread Pact (1.01) | **New** | A pact with a demon: tentacles Weaken the screen; team Might, lifesteal, energy; costs him HP | Mirror Sigil: Once a wave, the first enemy special that hits a hero is caught in a sigil: the hero takes half of it, and the other half goes back at the enemy. |

**The 6 kept (bigger), and why:**

- **Star Hero:** her Binary Afterglow passive is built on Binary Beam (her blasts splash for 5 s
  after it), and the sheet draws the same beam bigger. It sweeps the line and back now.
- **Green Imp** and **Laser Eye:** the owner kept Pumpkin Bombs and Optic Blast as they are
  (2026-12-13), and both sheets draw the same move in growing sizes. The bombs come in growing
  volleys from the glider and their gas stays; the beam grows over three pulses.
- **Stretchy Hero:** the body wall is Mister Fantastic, and the sheet draws it as a dome. The dome
  snaps out at the end (the sheet's elastic punch).
- **Thunder Hero:** the storm over the whole screen is Thor, and this plan's own example of a kept
  move (Thunder Storm: Ragnarok). The sheet adds the Bifrost circle and three hammers.
- **Jean Gravy:** Phoenix Force is her whole kit (the heal, the rebirth, the fire), and the sheet
  draws the phoenix bigger. Every fallen hero rises now, not just the first, and the fire burns
  their debuffs away.

**The passive lines** follow "The passive": the base passive stays as it is and adds one line,
sized to the room its base passive leaves under the ascended budget (1.9 points for Rock Hero,
whose base passive is nearly at it, to 7.5 for Storm Mutant, whose base passive is low). The
triggers spread out: crits, dodges, hits taken, kills, an ally in danger, an ally falling, the hero
falling or getting back up, enemy specials, other heroes' ultimates, an immunity, the wave's start
and timers. Four effects base passives don't use come in: Reflect (Giant Buster), Seal (Magika),
Taunt (Symbiote Vigilante) and ending debuffs or holds (Rock Hero, Stretchy Hero).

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
- **Uploads:** about 26 pieces a hero, so about 1,900 images in all, uploaded batch by batch: the
  sheets, cards, icons and attack effects in AA1 to AA3 (about 4 a hero), the ultimate pieces in
  each kit batch.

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
| AF2 | A burst that deals double against an enemy with an effect (Withering) | Death Monger |
| AF2 | Strikes that take turns (odd and even hits differ) | Mister Positive |
| AF2 | A buff when the hero gets back up | Deathpool |
| AF3 | Copying the last ultimate another hero used: its damage and its effects on enemies, rescaled to his budget, played as his own scene | Job Master |
| AF3 | Lifesteal as an ultimate's self buff; Zeal that halves on a new target instead of starting over | Corve Glavius |
| AR2 | A random rank table rolled by the server (the poker hand), shown by the scene | Gamble |

The rest uses parts the engine has: shapes and picks, `burstPower`, `delayedBlast`, `lowHp`, holds,
statuses on the screen, the team buffs, energy, and the passive triggers.

**From A3**, by the build batch that needs it first. Four of A2's parts are needed sooner than its
table says: hits that grow (AR1) in AT3 (Stone Giant, Angry Hero); the finisher after any shape
(AF1) in AT2 already (Shield Hero is an Epic Tank) and in AT3 (Giant Buster); the condition "the hit
is an enemy's special" (AR1) in AF4 (Star Hero); and a dodge buff on other heroes (AS1) in AR5 (Mind
Professor's, on every hero).

| Batch | Part | Heroes |
|---|---|---|
| AT3 | Hits by reach: rings that each reach one enemy further, so the front enemy is hit by all three | Steel Mutant |
| AT3 | A planted zone that hits every second, harder each time (A2's zone, and its hits that grow) | Stone Giant |
| AT3 | A zone that Slows, then erupts when it ends | Jugg Titan |
| AT3 | An ultimate's execute: the weakest enemy below a share of its HP falls (a boss takes a hit instead), with a self heal | Symbiote Vigilante |
| AT3 | A trigger: a status the hero's immunity stopped | Jugg Titan |
| AT3 | (data only) Rock Hero's throw (Focus on the front, then `burstPower` with Flattened), Angry Hero's rings (Screen runs that grow), and the lines: Reflect while a Shield holds, a Taunt for an ally in danger, a self cleanse on a timer, Armor break on attackers while steel, Burn on Slowed targets, Regen below 30% | Rock Hero, Angry Hero, Giant Buster, Symbiote Vigilante, Steel Mutant, Stone Giant |
| AF4 | More hits for the HP the hero is missing | Claw Mutant |
| AF4 | Absorbing: hits taken deal nothing for some seconds, and each one adds to the release's power | Panther Hero |
| AF4 | A drain zone that hits every second, and a self Might for each enemy in it | Rowg |
| AF4 | A delayed shatter after the hold, with its own statuses (`delayedBlast` with statuses) | Spider Hero |
| AF5 | Several parts in one ultimate, each with its own pick (a hold on the strongest, a beam on all, hits on the weakest, a self Guard) | Dr Squid |
| AF5 | Volleys that grow (1, 2 and 3 random, then 5 on one) | Magika |
| AF5 | A Shield on an ally in danger | Dr Squid |
| AF5 | A mark: the next hit any hero lands on the enemy deals more | Thunder Hero |
| AR2 | Passes that grow (the beam widening) | Laser Eye |
| AR2 | Hits on the other enemies during a Focus, and a finisher that carries to the next enemy | Metal Hero |
| AR3 | Turned: an enemy fights for the heroes for some seconds (a boss isn't turned: it Despairs instead) | Ebony Mao |
| AR3 | Hits for the hero's passive stacks (one more bolt a Static Charge) | Electric |
| AR3 | A Fall block that stuns every enemy in place | Electric |
| AR4 | A time loop: the hits on the enemies for some seconds land again, for a share, when it ends | Conqueror |
| AR4 | The fallen rise: an enemy that falls within some seconds is Turned (AR3's) for some seconds | Hellene |
| AR4 | A wave-start effect that lasts (a storm cloud striking for 5 s) | Storm Mutant |
| AR5 | A trigger: another hero falls | Skull Rider |
| AR5 | Pushing back the special of the enemy nearest to it (a pick by special charge) | Mind Professor |
| AS2 | Every fallen hero rises, not only the first | Jean Gravy |
| AS2 | Lifesteal on every hero (A2's lifesteal, on the team) | Sorcerer Hero |
| AS2 | A special turned back: a share of an enemy's special goes back at it | Sorcerer Hero |
| AS2 | Ending a hold on a hero | Stretchy Hero |
| AS2 | A decoy on a timer for the hero with the least HP (his base kit's decoys) | Deceptive God |
| AS2 | A team heal when she gets back up (A2's getting-back-up trigger) | Jean Gravy |

The rest of A3 uses parts the engine has or A2 adds: the zones (Senti Robot's grid, Green Imp's
gas), Passes with `burstPower` (Flame Hero's merging tornadoes), the finisher after Random (Mad
Robot's long ray), `returnPower` (Metal Surfer's board), the team buffs (Ring Hero, Storm Mutant,
Deceptive God), the HP cost (Sorcerer Hero), and the passive triggers.

## AT1: the Rare Tanks (built 2026-12-15)

The six Rare Tanks fight with their A2 kits and their ascended sheets.

- **The sheets:** six sprite sets in `tools/sprites/heroes.json` (`Beasto_A`, `Trunk_A`, `Mpaku_A`,
  `InvisibleWarrior_A`, `Reptile_A`, `RinoHero_A`): idle, attack, ultimate, hit and death poses and
  their ultimate pieces, 59 images cut and uploaded.
  - **Each pose with its effects** (owner, 2026-12-15: "Make sure that the background effects are
    always included"): the first cut left out the loose effects drawn round each pose (Trunk's
    leaves, Beasto's blue sparks, Mpaku's gold wisps, Rino's embers, Invisible Warrior's red
    flames, Reptile's green flames). Each pose now lists them with its body; 28 images re-cut and
    uploaded. Beasto's and Reptile's first idle frames grew (sparks and flames above their heads),
    so their `displayScale` went up (1.13 to 1.17, 1.25 to 1.37) and their pieces' heights down by
    the same ratio, so neither the body nor the pieces changed size. Every later batch does this
    from its first cut (`tools/sprites/README.md`, step 2).
  - **How they were sized:** each ascended form's head-to-feet height in game pixels matches its
    base form's (the base form's measured on screen). Accessories are left out: Trunk's antlers,
    Rino's horn and back spikes. Checked side by side at game size (`build/asc/compare.png`).
    `displayScale` (with the effects in the first idle frame): Beasto 1.17, Trunk 1.17, Mpaku 1.10,
    Invisible Warrior 1.11, Reptile 1.37, Rino 1.11.
- **The ascended art in the game:** `HeroArt` (`Features/Sprites/HeroArt.luau`) picks a hero's
  ascended set when it's ascended and its set is uploaded, else the base set. It's used in battle
  (the fighters, the cards, the cut-in), in HEROES (the tiles, the team places, the details
  picture) and in the ascending scene's flash. Still on the base art (for later): LEVEL UP, BOND,
  SWAP, the Origin Boss picker, the player card, summons and the other `MenuKit.showArt` callers.
- **The engine parts** (the table above):
  - *The acid pool* (`Ultimate.pool`): the cast's hit is tick 1, then the server's blasts tick
    every `every` seconds for the rest, hurting and debuffing every enemy in reach, also those that
    walk in, with a `PoolTick` event for the client's bursts.
  - *Halve with a share of 0*: that hit deals nothing ("Null", once a wave).
  - *A Fall block without a Revive* fires each time the hero falls ("Sapling": the living heroes
    get Regen).
  - *Ultimate blocks* (`Ultimate.blocks`): passive blocks that come with an ultimate, run as the
    hero's own, with `afterUltimate` for their window (Wildheart Alpha's claw on each dodge, Null
    Specter's hit-back while Taunting). The ultimate's text lists them.
  - *The InPlace target* for an ultimate's statuses: every enemy its shape hits.
- **The kits** (A2's, in `HeroDefinitions`): `ascendedUltimate` and `passive.ascended` (the base
  blocks plus the new line). The 2026-12-12 stand-in tweaks are gone (Beasto's heal 0.15, Mpaku's
  chance 0.15, Trunk's shield 0.15, Grudge without Wither).
- **The scenes**, each with its sound in `HeroAudioMap` and its word on screen:
  - Alpha Instinct ("RRRAAAWR!"): a high leap onto the middle of the line, the blue eruption,
    spikes, rocks and shock ring, a claw swipe on each enemy, a bound home.
  - Worldroot Cocoon ("I AM ROOTED!"): the tree rises behind the team, a cocoon on each hero, the
    root cage on the front enemy, thorn vines and sprouts on the others.
  - Roar of the Jabari ("HOOO-RAAAH!"): the club swing, rock ridges under the front, then the ape
    spirit rises behind him and its golden ring rolls over the line.
  - Null Vendetta ("SHHK-SHHK!"): both knives out through the line and back, a red X on each
    enemy going out and a crescent cut coming back, a burst at the turn.
  - Acid Mire ("HSSSSS!"): the rake, the green fire pool under the line for 4 s, an acid burst
    under each enemy on the cast and on each tick.
  - Rhino Charge: Ironhorn ("KA-RAMMM!!"): Rhino Charge there and back, the gold push and trail,
    cracks and rocks under each enemy, a skid at each end.
- **The kit lab** now prices an ascended hero a rarity up (its step and its target), so an
  ascended Rare is checked against an Epic's 1.18. Before AT1 it kept the base rarity's.
- **Tests:**
  - *The kit lab, dummies, ascended* (index, ratio against 1.18): Beasto 1.02 (0.86), Trunk 0.98
    (0.83), Mpaku 1.10 (0.93), Invisible Warrior 0.93 (0.78), Reptile 1.04 (0.88), Rino 1.01
    (0.86). Four of six within 15%.
  - *Ascended over base* (dummies): Beasto 1.06, Trunk 1.12, Mpaku 1.22, Invisible Warrior 1.01,
    Reptile 1.13, Rino 1.15, against the 1.18 a rarity step is worth.
  - *Real waves* (`fight = "Waves"`, ratio against 1.18): Beasto 1.29 (his base reads 1.44, so
    Bounce Back), Trunk 1.03, Mpaku 1.04, Invisible Warrior 0.80, Reptile 0.83, Rino 1.06.
  - *Why some read low:* dummies never attack or fall, so Wildheart, the dodge claw, Null, the
    Taunt hit-back and Sapling never fire there. Trunk passes in waves. Invisible Warrior reads low
    in both, and his base kit does too (0.91 dummies, 0.83 waves): the lab doesn't price a hit
    that deals nothing. Reptile's waves read is noisy (8 runs) and his dummies read passes.
  - *The TEST LAB with ASCEND on*, all six against 1, 3 and 5 dummies: no errors; each fires once,
    Acid Mire's pool ticks 3 times after the cast, Worldroot Cocoon and Ironhorn hold the front
    enemy. One video per scene; Worldroot Cocoon's tree was moved back and made smaller (it hid
    Trunk), and the ape spirit's hold shortened (it stayed into his next attack).
  - *Headless, wave 39 (boss on 40), level 12, heroes kept alive:* every new line and ultimate
    block fires (Wildheart, the dodge claw, Null, the Taunt hit-back, Chest Beat, Acid Hide, Gold
    Cracks, the pool's ticks); with Trunk's HP pinned so he falls, Sapling gives the living heroes
    Regen each fall.
  - StyLua and Selene clean.

## AA1 (2026-12-15) — Tank and Support art

The 12 Tanks in AT2 and AT3 and the nine Supports in AS1 and AS2 now use their ascended art.
Each has two idle poses, attack, ultimate, hit and defeat poses, a card, a head icon and a basic
attack effect. The eight ranged Supports also have impact art. Cull Obsi's overhead swing
needs a second atlas, bringing the batch to 93 uploads.

- The contact sheet at `build/aa1/AA1.png` shows the 21 base forms beside all 126 new poses.
  Each pair uses the same floor and head height at battle scale, excluding raised equipment,
  antennae, horns and effects. Insect Man uses the largest airborne pose for the ultimate.
  The smaller transition poses remain on his source sheet for AT2.
- `FighterView.ultimatePieces` prefers uploaded ascended pieces by name and fills any gaps
  with the base form's pieces. TEST LAB switches the portrait with ASCEND. BattleView preloads
  the hit effects with the shots. AT2, AT3, AS1 and AS2 will add the new ultimate effects and rules.
- Run `tools/sprites/verify_ascended.luau` on a Studio playtest client after recording each batch.
  It checks art selection, image loading and the ultimate pieces for all wired forms.
  In AA1, all 93 uploads loaded, all 145 base effects were available to the 21 stand-in kits
  and every subject fired its ultimate in TEST LAB with ASCEND on. No AA1 pose warnings remained.

## AA2 (2026-12-15) — Fighter art

All 24 Fighters in AF1 through AF5 now have their ascended poses, card, icon and basic attack
effect. Condor, Stinger, Mister Positive, Job Master and Star Hero also have separate hit effects.
The 24 atlases, 48 menu pictures, 24 attack effects and five hit effects total 101 uploads.

- The contact sheet in `build/aa2/AA2.png` puts all 144 poses beside their base forms. The
  eight comparison scenes in `build/aa2/group0` through `group7` show each pair at battle size.
  Sizing uses the head and soles, excluding details such as Stinger's tail, Dr Squid's arms,
  Star Hero's crest and Thunder Hero's helmet spikes. The poses keep those details.
- AA2 supplies the ultimate poses. The stand-in scenes continue to use their base pieces through
  the AA1 fallback until AF1 through AF5 add the new abilities and their effects.
- Studio loaded all 101 AA2 uploads and found all 160 inherited ultimate pieces. Each Fighter
  fired their current ultimate in TEST LAB with ASCEND on. No AA2 pose warnings remained.

## AA3 (2026-12-15) — Range art

The 23 Range heroes in AR1 through AR5 each have six poses, a card, a head icon, a projectile
and a hit effect. Each set fits on one atlas plus four separate images, for 115 uploads.
Ghost Archer sends a gold crescent from his sword and Sky Crusader throws his shield.

- `build/aa3/AA3.png` shows all 138 poses and the shots and impacts. `build/aa3/scene.jpg`
  compares each pair at battle size. Head and foot alignment excludes details such as
  Hellene's antlers, Skull Rider's flames and the exhaust below Green Imp's glider.
- AR1 through AR5 will add the new abilities and their effects. Until then, the current
  ultimates use the ascended poses and the 193 base pieces available through the AA1 fallback.
- Studio loaded all 115 images. All 23 heroes fired their current ultimate in TEST LAB with
  ASCEND on. The full sprite cut reported no ascended pose warnings.

## AT2 (2026-12-15) — Epic Tank kits

The five ascended Epic Tanks keep their base passive and gain the additional line approved in A2.
The new scenes use 34 pieces from the five ascended sheets. The individual recordings and
the combined reel, `AT2.mp4`, are in `build/at2/`.

| Hero | Ultimate and scene | Added passive |
|---|---|---|
| Crime Emperor | Price on Your Head drops a gold cane on the enemy with the most HP. The ring hits the others. A coin marks the target for six fighting seconds. If it falls, even to the cane itself, the other living heroes gain 20 energy each. | Gold Cane weakens the target on every sixth attack. |
| Obsidian Dread | Obsidian Eruption plants the axe and splits the ground. Guard, Taunt and retaliation burns last four seconds. The blast then hits the enemies now in place in that wave. | Molten Hide burns the line when his hide hardens. |
| Dune Titan | Sand Giant raises a giant for five seconds. Sand hands close around the front enemy for a one-second hold. Bosses keep their normal hold resistance. | Sandblast can blind ranged attackers. |
| Microverse Giant | Pym Punch shrinks him, then grows him mid-uppercut against the enemy with the most HP. A stomp hits the others. The impact flash waits for the stomp so the punch stays visible. | Ant Swarm breaks his current target's armor every 12 seconds. |
| Vanguard Prime | Worthy strikes the line with lightning, stuns the front and throws the hammer at the survivor with the most HP. It returns and sparks charge each living hero's next two attacks by 40%. | Lightning Call hits the enemy with the most HP every 10 seconds. |

The bounty uses the server's fighting clock and expires independently of Armor Break. Team
Empower uses each hero's own attack counter, including heroes without a passive. Timer effects
aimed at a target use the normal attack selector between attacks. The existing finisher and
delayed blast handle Worthy's hammer and Obsidian Eruption.

**Kit lab** at level 1, 90 seconds per seed. The first two columns are ratios to the ascended
target of 1.42. The last two show the measured wave indices before and after ascension.

| Hero | Three dummies, 8 seeds | Waves from 10, 96 seeds | Base index | Ascended index |
|---|---:|---:|---:|---:|
| Bosspin | 0.66 | 0.92 | 0.94 | 1.30 |
| Cull Obsi | 1.01 | 0.81 | 1.01 | 1.15 |
| Gravelman | 0.80 | 0.95 | 1.07 | 1.35 |
| Insect Man | 0.89 | 0.88 | 1.09 | 1.25 |
| Shield Hero | 0.99 | 0.92 | 0.93 | 1.31 |

Four pass the 15% wave check. Cull Obsi reads low in waves. A wave can end before his
four-second eruption, while the dummy fight always allows it to land. Dummies never fall or
attack, so they cannot trigger a bounty payout or Sandblast. Kept the approved A2 numbers.

**Verification** covered all five in TEST LAB with ASCEND on against one, three and five
dummies. Reviewed the five recordings and repeated both adjusted scenes at all three counts.
Studio loaded all 402 ascended images. Run `tools/kits/verify_epic_tanks.luau` on a Studio
playtest server for the five passives and ultimates, including bounty kills and expiry, the
delayed blast, ranged-only Blind, timed targeting and independent attack charges.

## AT3 (2026-12-15) — Legendary and Mythic Tank kits

The final seven Tanks keep their base passive lines. Their new scenes use 50 additional pieces
from their ascended sheets. The individual recordings and combined reel are in `build/at3/`.

| Hero | Ultimate | Added passive |
|---|---|---|
| Giant Buster | Unibeam Overdrive sweeps the line three times, then fires a fist at the survivor with the most HP. | Arc Plating reflects 40% of damage absorbed by his own shield. |
| Jugg Titan | Crimson Earthbreaker charges through the line, strikes the back and leaves a slowing trail that erupts after three seconds. | Can't Stop Me gives four energy per resisted control effect. |
| Rock Hero | Clobberin' Time hits the front twice and throws it into the line. Against bosses he throws a boulder. | Shake It Off cleanses one debuff every ten seconds. |
| Steel Mutant | Steelquake reaches one more place each ring. The front three lose 24%, 16% and 8% armor respectively. | Steelborn breaks attackers' armor during Organic Steel. |
| Stone Giant | Tectonic Mace erupts on landing and three more times, growing from 0.6× to 1.2× attack. | Molten Core burns Slowed targets. |
| Symbiote Vigilante | Devour poisons the line and checks the survivor with the least HP. Below 25% it falls, or takes a 4× hit if it is a boss. The caster heals 15% on cast. | Lethal Protector grants Taunt when another hero falls below 30% HP, once per wave. |
| Angry Hero | Worldbreaker sends three growing gamma rings across the screen. The final ring stuns. | Gamma Healing restores 3% of max HP per second below 30%. |

The server marks each hit with its pass for the scene, so losing a target mid-combo does
not shift the remaining hits. Ground effects run on fighting time, slow later arrivals for
the remaining duration and clear at the wave boundary.

**Kit lab** at level 1, 90 seconds per seed. The first two columns are ratios to the target
for the next rarity. The last two show the measured wave indices.

| Hero | Three dummies, 8 seeds | Waves from 10, 48 seeds | Base index | Ascended index |
|---|---:|---:|---:|---:|
| Giant Buster | 0.71 | 1.14 | 1.82 | 2.15 |
| Jugg Titan | 0.70 | 0.74 | 1.42 | 1.39 |
| Rock Hero | 0.74 | 0.66 | 0.94 | 1.23 |
| Steel Mutant | 0.80 | 1.30 | 1.92 | 2.44 |
| Stone Giant | 0.92 | 0.63 | 1.13 | 1.18 |
| Symbiote Vigilante | 1.05 | 0.99 | 1.39 | 1.86 |
| Angry Hero | 0.86 | 0.94 | 1.83 | 2.16 |

Jugg Titan, Rock Hero and Stone Giant read low against the 15% wave band. Steel Mutant reads
high. A second Jugg Titan run over 128 seeds gave 1.42 base and 1.48 ascended (0.79 of
target). Kept the approved A3 numbers for a later balance pass.

Studio loaded all 452 ascended images. Tested all seven casts with one, three and five dummies.
The Devour recording uses a hurt enemy in the isolated playtest to show the execute.
Run `tools/kits/verify_ascended_tanks.luau` on a Studio playtest server for the seven kits,
including shield ownership, late arrivals, zone expiry, ring stacks and the boss exception.

## AF1 (2026-12-15) — Rare Fighter kits

These six Fighters keep their base passive and gain an additional line. Their scenes use
36 pieces from the AA2 sheets. Individual recordings and the reel are in `build/af1/`.

| Fighter | Ultimate | Added passive |
|---|---|---|
| Agent Hero | Red Room Protocol Slows the line and triggers Widow's Bite on her next three attacks. The normal fourth-attack count continues. | Vanish gives two seconds of guaranteed dodge the first time her HP drops below 40% each wave. |
| Akoya | Vibranium Resonance delivers five armor-breaking thrusts, switching targets after a kill. The final shockwave hits the whole line. | Loyal grants Might when another hero falls below 30% HP, once per ally each wave. |
| Condor | Talon Cyclone makes three passes, then dives at the survivor with the least HP. A lethal dive returns 30 energy. | Scavenger returns 2 energy when an enemy he hit falls. |
| Cross Skeleton | Dead Man's Switch Burns the line and costs 15% of max HP. It can trigger Short Fuse and leaves him at 1 HP or higher. | Live Wire boosts normal attacks by 10% below half health. |
| Dare Demon | Lights Out Blinds the screen before six bouncing strikes. Only the enemy formation darkens. | Without Fear adds immunity to Weaken and Despair. |
| Stinger | Venom Burst poisons the line, stings twice and consumes the final target's remaining poison ticks in one hit. | Venom Feast heals 4% of max HP for each Poisoned enemy that falls, including one killed by the burst. |

**Kit lab** at level 1, 90 seconds per seed. The first two columns are ratios to the ascended
target. The last two show the measured wave indices.

| Fighter | Three dummies, 8 seeds | Waves from 10, 96 seeds | Base index | Ascended index |
|---|---:|---:|---:|---:|
| Agent Hero | 0.890 | 0.846 | 0.783 | 1.002 |
| Akoya | 1.105 | 0.865 | 0.892 | 1.024 |
| Condor | 1.078 | 1.097 | 0.803 | 1.299 |
| Cross Skeleton | 0.916 | 1.041 | 0.813 | 1.233 |
| Dare Demon | 0.940 | 0.830 | 0.836 | 0.983 |
| Stinger | 1.212 | 0.719 | 0.828 | 0.851 |

All six beat their base wave indices. Agent Hero, Dare Demon and Stinger missed the lower
wave bound of 0.85. Stinger also exceeded the upper dummy bound of 1.15. Keep these results
for the balance pass. The kits use the approved A2 values.

Studio loaded all 488 ascended images. Tested all six scenes against one, three and five
dummies. Run `tools/kits/verify_rare_fighters.luau` on a Studio playtest server for these
mechanics. The AT2 and AT3 suites also passed after the shared combat changes.

## AF2 (2026-12-15) — Epic Fighter kits

The five Fighters keep their base passives. Their new scenes use 30 pieces from the AA2
sheets. The individual recordings and combined reel are in `build/af2/`.

| Fighter | Ultimate | Added passive |
|---|---|---|
| Cold Soldier | Winter Protocol freezes the front enemy, Slows the rest and empowers the next five attacks with Bionic Arm. | Cryo grants immunity to Freeze and Slow. |
| Death Monger | Harvest Moon inflicts Wither with four random strikes. The final sweep deals double damage to Withering targets. | Kill Scars adds 1% damage per kill, up to 5% for the battle. |
| Deathpool | Katana Cyclone: Maximum Mayhem fires six shots, slices through the line, restores 25% of max HP and grants Undying for three seconds. | Back for More grants 25% Might for six seconds after each revival. |
| Speedy Silver | Frozen Moment stuns the screen, sweeps eight times and grants 30% Haste for three seconds. | Afterimage absorbs the next normal attack every ten seconds of combat. Only one can be held. |
| Mister Positive | Yin and Yang alternates three black strikes that apply Despair with three white strikes that each heal the hero with the lowest HP percentage for 6%. | Eclipse heals the most injured hero for 5% when an enemy with Despair falls. |

**Kit lab** at level 1, 90 seconds per seed. The first two columns are ratios to the
ascended target of 1.4176. The last two show the measured wave indices.

| Fighter | Three dummies, 8 seeds | Waves from 10, 96 seeds | Base index | Ascended index |
|---|---:|---:|---:|---:|
| Cold Soldier | 0.952 | 0.844 | 0.953 | 1.196 |
| Death Monger | 0.985 | 0.785 | 0.953 | 1.113 |
| Deathpool | 0.862 | 0.913 | 1.158 | 1.294 |
| Speedy Silver | 0.792 | 1.019 | 1.104 | 1.445 |
| Mister Positive | 0.832 | 0.810 | 0.937 | 1.149 |

All five beat their base wave indices. Cold Soldier, Death Monger and Mister Positive
fell below the 0.85 wave bound. Speedy Silver and Mister Positive also scored below
0.85 against dummies. Dummies never attack or fall, so the dummy test misses the value
of Afterimage, kills and healing. Keep the approved A2 values for the balance pass.

Studio loaded all 518 ascended images. Tested the scenes against one, three and five
dummies. Run `tools/kits/verify_epic_fighters.luau` on a Studio playtest server to check
the mechanics. The AF1, AT2 and AT3 suites also passed.

## AF3 (2026-12-15) — Epic Fighter kits

These four Fighters use 24 new effects from the AA2 sheets. Individual recordings and
the reel are in `build/af3/`. The reel includes Athena casting Sword Sun so the reflected
portrait and copied attacks are visible in Grand Mimic's scene.

| Fighter | Ultimate | Added passive |
|---|---|---|
| America Maria | Star Portal Barrage: Paragon punches through five portals and drops a giant star on the line. | Star Trail heals 2% of max HP on the first hit against each enemy. |
| Corve Glavius | Immortal Zeal rains glaives twice, applies Wither and grants four seconds of Undying and 25% lifesteal. | Eternal Zeal keeps half of his accumulated damage bonus on a target change. |
| Job Master | Mimic copies the last allied ultimate's damage and enemy effects, scaled to 16.5 BP. | Mirror Guard halves every eighth incoming hit and counters for 100% attack. |
| Proxima Night | Converging Spears locks four spears on the lowest-HP enemy, moving on if it falls. The spears double below 30% HP. The final burst hits the full line at normal strength. | Midnight Hunt adds 50% damage to her next attack when an enemy she hit falls. Multiple kills refresh the same charge. |

Mimic remembers casts across waves and forgets them on a battle restart. He uses Copycat
Combo if nobody else has cast or the latest cast has no hostile component. Damage and
enemy effects use the price list's reference formation. Percent HP loss, executions and
other conditional hits have estimated prices. Friendly buffs, heals and energy are excluded.

**Kit lab** at level 1, 90 seconds per seed. The first two columns are ratios to the
ascended target of 1.4176. The last two show the measured wave indices.

| Fighter | Three dummies, 8 seeds | Waves from 10, 96 seeds | Base index | Ascended index |
|---|---:|---:|---:|---:|
| America Maria | 0.895 | 1.210 | 1.445 | 1.715 |
| Corve Glavius | 1.105 | 1.120 | 1.223 | 1.588 |
| Job Master | 0.939 | 0.926 | 0.892 | 1.312 |
| Proxima Night | 1.181 | 0.917 | 1.119 | 1.300 |

All four beat their base wave indices. America Maria exceeded the 1.15 upper bound in
waves and Proxima Night exceeded it against dummies. Keep the approved A2 values for
the balance pass.

Studio loaded all 542 ascended images and played all four scenes against one, three and
five dummies. Run `tools/kits/verify_mimic_fighters.luau` on a Studio playtest server
to check the mechanics and exercise all 162 base and ascended forms as Mimic sources.
The AF1, AF2, AT2 and AT3 suites passed too.

## AF4 and AF5 (2026-12-15) — Legendary and Mythic Fighter kits

These nine kits complete the 24 Fighters. AF4 uses 30 effects and AF5 uses 29, all
from the AA2 sheets. Individual clips and both reels are in `build/af45/`.

| Batch | Fighter | Ultimate | Added passive |
|---|---|---|---|
| AF4 | Claw Mutant | Berserker Frenzy adds up to five slashes for missing HP and finishes on the enemy with the most HP. | Adamantium Edge makes critical hits inflict Wither. |
| AF4 | Spider Hero | Shatterweb traps the line. A second later the web shatters and breaks the armor of surviving captives. | Cosmic Sense counters dodged attacks with a shard. |
| AF4 | Star Hero | Photon Captain sweeps the line in both directions, inflicts Burn and grants Haste. | Photon Absorption cuts special damage by 30% and restores 10 energy per special hit. |
| AF4 | Panther Hero | Vibranium Absorption taunts for three seconds. Absorbed hits strengthen the release, which gives other heroes 8 energy. | King's Rally gives the team 5% Might for three seconds on Kinetic Release. |
| AF4 | Rowg | Devouring Vortex weakens the line, heals the team once and gives 10% Might per distinct enemy drained. | Stolen Strength adds 3% damage per tagged kill up to 15% for the wave. |
| AF5 | Dr Squid | Kraken Protocol grabs the toughest enemy, fires through the line, punches the weakest three times and guards the caster. | Long Reach gives each other hero an 8% shield once per wave below 30% HP. |
| AF5 | Magika | Limbo Gates fires volleys of one, two and three swords. Five more converge on the highest-HP enemy, pinning and sealing it. | Soul Cut seals the target struck by Stepping Disc. |
| AF5 | Ring Hero | Ten-Ring Dominion guards the team before three sweeps that slow enemies across the screen. | Returning Ring restores 5 energy when an enemy falls under his Slow. |
| AF5 | Thunder Hero | Ragnarok hits the screen twice and drops hammers on up to three distinct survivors with the most HP. | Bifrost Mark boosts the next hit from any hero by 50%. |

**Kit lab** at level 1, 90 seconds per seed. The two ratios use the ascended
targets of 1.87865 for Legendary and 2.29452 for Mythic. The last two columns
show the measured wave indices.

| Fighter | Three dummies, 8 seeds | Waves from 10, 96 seeds | Base index | Ascended index |
|---|---:|---:|---:|---:|
| Claw Mutant | 0.663 | 0.781 | 1.104 | 1.468 |
| Spider Hero | 0.754 | 0.644 | 1.100 | 1.209 |
| Star Hero | 0.841 | 0.696 | 1.113 | 1.307 |
| Panther Hero | 0.564 | 0.719 | 1.213 | 1.350 |
| Rowg | 0.875 | 0.756 | 1.323 | 1.421 |
| Dr Squid | 0.714 | 0.868 | 1.104 | 1.630 |
| Magika | 0.991 | 0.801 | 1.078 | 1.506 |
| Ring Hero | 0.820 | 0.776 | 1.443 | 1.781 |
| Thunder Hero | 0.887 | 0.786 | 1.561 | 1.804 |

All nine improved over their base wave scores. Only Dr Squid reached the 0.85 to
1.15 band in waves. Rowg, Magika and Thunder Hero reached it on dummies. Keep the
approved A3 numbers for the balance pass. Check short fights first for Panther Hero
and Spider Hero, whose delayed hits can be lost when a wave ends.

Kit Lab prices Panther Hero's immunity as full Guard for the time the suit is active.
In a 96-seed wave trace, he absorbed 2,622 hits over 653 casts. Only 215 releases
landed, with 419 charges interrupted by combat transitions and 19 still pending at
the time limit. Charges clear on a new wave.

Studio loaded all 601 ascended images and played each scene against one, three and
five dummies. Run `tools/kits/verify_final_fighters.luau` on a Studio playtest server
to check these nine kits, including each ally's individual shield limit, the source
of Slow, and the next allied hit consuming Bifrost Mark. The AF1 to AF3 and AT2 to
AT3 tests also passed, including all 162 Mimic sources.

## AR1 and AR2 (2026-12-15) — Rare, Epic and Legendary Range kits

The first 11 Range heroes use 70 new effect pieces from the AA3 sheets. The
individual clips and both reels are in `build/ar12/`.

| Batch | Hero | Ultimate | Added passive |
|---|---|---|---|
| AR1 | Arrow Hero | Ghost Iaido cuts the line and reopens the cuts on surviving targets after one second. | Iaido Draw doubles his first attack each wave and inflicts Wither. |
| AR1 | Galaxy Lord | Nova Outlaw fires six bolts at the front and finishes with a nova across the line. | Jet Dodge avoids the first special that targets him each wave, including further hits and debuffs from that cast. |
| AR1 | Rocket Vermin | Missile Swarm sends nine armor-breaking missiles to random enemies. | Locked and Loaded triggers Big Guns on the first shot each wave, even if it is already the fourth shot. |
| AR1 | Red Skeleton | Tesseract Cage locks and breaks the armor of the highest-HP enemy before two beams. Allies gain Might. | Tesseract Pulse restores 3 energy every 10 seconds. |
| AR1 | Cowseye | Trick Shot bounces six times, gaining 0.21x per bounce and doubling below 30% HP. | Target Lock gives critical hits 5% Armor Break for two seconds. |
| AR1 | Zapper | Resonance slows the line. For four seconds hits echo 10% of damage to the adjacent enemy on each side. Echoes cannot chain. | Aftershock adds 15% to shots against Slowed enemies. |
| AR2 | Battle Machine | Warforge sweeps three times and fires a salvo at the strongest survivor. | Covering Fire launches a missile when another hero uses an ultimate. |
| AR2 | Gamble | All In fires five cards. A single server roll sets the hand on screen and the line blast, ranging from High Card to Royal Flush. | Card Trick bursts near an enemy he hit when it falls. |
| AR2 | Winged Hero | Shield Dive stuns the front enemy, slows the rest with a gust and grants Guard. | Sky Cover protects the living hero with the least HP. |
| AR2 | Laser Eye | Crimson Gaze widens through three pulses. The last stuns the front enemy and breaks armor along the line. | Opening Orders grants team Might for the first five seconds of each wave. |
| AR2 | Metal Hero | Nano Arsenal focuses five beams on the largest target, sends blades to the rest and fires a unibeam that can retarget. | Reactor Surge refunds 12 energy per ultimate kill. |

**Kit lab** at level 1, 90 seconds per seed. The ratios use ascended targets of
1.18447 for Rare, 1.41758 for Epic and 1.87865 for Legendary. The last two columns
show wave scores on the same scale.

| Hero | Three dummies, 8 seeds | Waves from 10, 96 seeds | Base index | Ascended index |
|---|---:|---:|---:|---:|
| Arrow Hero | 0.988 | 0.873 | 0.841 | 1.034 |
| Galaxy Lord | 0.793 | 1.115 | 1.151 | 1.321 |
| Rocket Vermin | 0.972 | 0.960 | 0.801 | 1.137 |
| Red Skeleton | 0.927 | 0.887 | 1.003 | 1.050 |
| Cowseye | 1.122 | 0.927 | 0.968 | 1.098 |
| Zapper | 0.929 | 0.779 | 0.788 | 0.922 |
| Battle Machine | 1.039 | 0.804 | 0.952 | 1.139 |
| Gamble | 1.147 | 0.978 | 0.983 | 1.386 |
| Winged Hero | 0.883 | 0.761 | 0.820 | 1.079 |
| Laser Eye | 0.906 | 0.790 | 1.093 | 1.485 |
| Metal Hero | 0.784 | 0.874 | 1.176 | 1.643 |

All eleven beat their base wave scores. Zapper, Battle Machine, Winged Hero and
Laser Eye fell below 0.85 in waves. Galaxy Lord and Metal Hero fell below 0.85
against dummies. Keep the approved A2 and A3 values for the combined balance pass.

Studio loaded all 671 ascended images and played each scene against one, three and
five dummies. Run `tools/kits/verify_range.luau` on a Studio playtest server for
the eleven kits. AT2, AT3 and AF1 through AF5 also passed, including Mimic copying
all 162 base and ascended forms.

## AR3 to AR5 · Final Range kits

The twelve remaining Range kits use the approved A3 moves. A turned enemy stays
in the wave and can take damage. A shade stays outside the roster, so its attacks
can earn a kill but its expiry cannot earn another one or hold the wave open.
Temporal Echo records direct HP lost after shields. It skips damage over time
and its own replays. Fields give late arrivals only their remaining duration.

| Batch | Hero | Ultimate | Extra passive |
|---|---|---|---|
| AR3 | Ebony Mao | Void Whisper turns the highest-HP enemy for three seconds. Bosses get Despair. A boulder ends the effect. | Debris Ring can inflict Despair on an attacker. |
| AR3 | Electric Hero | Sovereign Storm slows the line and adds up to five bolts from Static Charge. | Last Spark stuns the line on death. |
| AR3 | Flame Hero | Firestorm burns on three touches before the tornadoes merge. | Wildfire spreads one place every six seconds. |
| AR3 | Green Imp | Hallow Overlord drops fifteen bombs and leaves a four-second poison field. | Glider Swoop hits the weakest enemy. |
| AR4 | Conqueror | Temporal Echo stops time and replays four seconds of hits at 35%. | Time Slip stops the strongest enemy. |
| AR4 | Hellene | Army of Hel raises fallen enemies as shades and finishes with a sword strike. A shade is a green copy of the enemy that fell, drawn from its own sheet: it crouches, dashes in (or shoots, if it's ranged), hits as the damage number lands, and glides home (`FallenShades`, 2026-12-25; it used to be one still picture). In a duel no hero rises: the rule only covers enemies. | Thorn Crown applies Moonless below half HP. |
| AR4 | Mad Robot | Legion of Ultron fires twelve drone rays and one concentrated blast. | Learning Machine empowers one shot after an ally casts. |
| AR4 | Storm Mutant | Tempest strikes eleven times in five seconds, slows enemies and grants Haste. | Storm Front strikes once per second for the first five seconds of each wave. |
| AR4 | Metal Surfer | Comet Run dives three times before a board crosses the screen twice. | Mark for Galactus breaks armor on the strongest survivor. |
| AR5 | Senti Robot | Containment Grid Seals enemies and breaks armor for four seconds during two beam sweeps. | Mutant Hunter increases damage against Sealed enemies. |
| AR5 | Skull Rider | Hellfire Judgment binds the screen and fires ten shots with bonus damage against Burning targets. | Spirit of Vengeance grants Might when an ally falls. |
| AR5 | Mind Professor | Overmind inflicts Despair and grants the team dodge. | Foresight delays the next enemy special. |

**Kit lab** at level 1, 90 seconds per seed. The first two columns of results
are ratios to the ascended target of 1.87865 for Legendary and 2.29452 for Mythic.

| Hero | Three dummies, 8 seeds | Waves from 10, 96 seeds | Base index | Ascended index |
|---|---:|---:|---:|---:|
| Ebony Mao | 0.637 | 0.603 | 1.180 | 1.134 |
| Electric Hero | 0.993 | 0.627 | 1.136 | 1.179 |
| Flame Hero | 0.800 | 0.566 | 1.133 | 1.064 |
| Green Imp | 1.014 | 0.750 | 1.079 | 1.408 |
| Conqueror | 0.877 | 0.635 | 1.214 | 1.457 |
| Hellene | 0.783 | 1.309 | 2.660 | 3.004 |
| Mad Robot | 1.279 | 0.836 | 1.219 | 1.919 |
| Storm Mutant | 0.861 | 0.824 | 1.571 | 1.890 |
| Metal Surfer | 0.832 | 0.895 | 1.699 | 2.053 |
| Senti Robot | 1.042 | 0.790 | 1.455 | 1.814 |
| Skull Rider | 0.935 | 0.982 | 1.847 | 2.253 |
| Mind Professor | 0.625 | 0.592 | 1.214 | 1.357 |

Metal Surfer and Skull Rider landed inside the wave band. Hellene was above
it, and nine fell below. Ebony Mao and Flame Hero also scored below their
base forms in waves. Keep these results for the combined balance pass.

Run `tools/kits/verify_final_range.luau` on a Studio playtest server. All twelve
scenes played against one, three and five dummies. The local reels in
`build/ar345/AR3.mp4`, `AR4.mp4` and `AR5.mp4` show the 83 new pieces loaded
in memory for the five-dummy preview. All 83 pieces now have registered image
IDs in SpriteSheets and the temporary Range aliases have been removed.

## AS1 and AS2 · Ascended Supports

All nine Supports use their AA1 sheets and 72 new effect images. Their base forms retain their original kits.

| Batch | Hero | Ultimate | Extra passive |
|---|---|---|---|
| AS1 | Nicholas Furios | Director's Strike marks the highest-HP enemy before three drone hits. Allies gain 12 energy. | Eyes Everywhere applies Armor Break every 15 seconds. |
| AS1 | Wung | Sling Ring Sanctuary shelters the most injured hero for two seconds and heals them. The team gets a cleanse, heal and Guard. | Mandala clears one debuff per hero every eight seconds. |
| AS1 | Empathy Alien | Eden Lullaby holds the line and heals the team over time. | Gentle Waking weakens Soothe's target when the stun ends. |
| AS1 | Enigma | Illusion Dome confuses enemies for four seconds and fires four drone beams. Confused attacks can hit a neighbor. | Smoke Screen gives the first hero below 30% HP each wave a dodge boost. |
| AS1 | Shukri | Spirit of Bast hits the line, grants Might and charges allies. | Bast's Blessing saves one hero per battle at 20% HP. |
| AS2 | Deceptive God | Yggdrasil grants Might and Regen and slows the screen. The green copies illustrate Might. | Mirage Guard intercepts the next hit on the most injured hero. |
| AS2 | Stretchy Hero | Boundless Dome heals, guards and reflects damage before snapping back after five seconds. | Bounce Back cancels the team's first Stun or Freeze each wave. |
| AS2 | Sorcerer Hero | Dread Pact trades 15% max HP for team Might, lifesteal and energy. It weakens enemies and holds the front one. | Mirror Sigil returns half the first enemy special hit each wave. |
| AS2 | Jean Gravy | Phoenix Force Eternal cleanses the team, heals survivors and revives every fallen ally before diving into the enemy line. | Ashes heals the team when Jean's own Rebirth fires. |

**Kit lab** at level 1, 90 seconds per seed. The first two results are ratios
to the ascended target for the hero's rarity. The last two are wave scores.

| Hero | Three dummies, 8 seeds | Waves from 10, 96 seeds | Base index | Ascended index |
|---|---:|---:|---:|---:|
| Nicholas Furios | 1.087 | 0.784 | 0.633 | 0.929 |
| Wung | 0.818 | 1.094 | 1.150 | 1.296 |
| Empathy Alien | 0.923 | 1.071 | 1.450 | 1.518 |
| Enigma | 0.947 | 0.892 | 1.007 | 1.265 |
| Shukri | 0.904 | 0.827 | 1.091 | 1.173 |
| Deceptive God | 0.808 | 0.723 | 1.100 | 1.358 |
| Stretchy Hero | 0.678 | 1.046 | 1.678 | 1.965 |
| Sorcerer Hero | 0.775 | 0.709 | 2.176 | 1.627 |
| Jean Gravy | 0.814 | 1.034 | 1.989 | 2.373 |

Nicholas Furios, Shukri, Deceptive God and Sorcerer Hero scored below 0.85 in
waves. Sorcerer Hero was the only one below his own base wave score. Keep the
approved A2 and A3 values for the combined balance pass. The dummy checks give
limited information about passives that depend on incoming hits or deaths.

All nine scenes played against one, three and five TEST LAB dummies. The local
recordings are in `build/as12/AS1.mp4` and `build/as12/AS2.mp4`. Run
`tools/kits/verify_ascended_supports.luau` on a Studio playtest server for
target selection, timing, protection, revival and resource checks.

## The batches

One batch per session, as in `docs/BUILD_PLAN.md`. The system and the design come first: they don't
need the art. **The art before the kits (owner, 2026-12-15:** "Would it not be more efficent to make
the cutouts first for ALL our ascended heroes, and then after that do the abilities?"): after AT1,
the other 68 sheets are cut in three art batches, AA1 to AA3, and the kit batches after them only
add each hero's ultimate pieces, scene, rule and passive line.

| Batch | What |
|---|---|
| A1 | **The system:** the save flag, the `Ascend` request and cost, x1.10, the ASCEND button and the ascending scene, UPGRADE > ASCENSIONS, the TEST LAB switch, the kit lab's `ascended` option. Ascended heroes fight with the 2026-12-12 plan's ascended kits and their base art as stand-ins. Playable from here |
| A2 | **Design, Rare and Epic (40):** 40 ascended ultimates (new moves first; the base move bigger only where nothing new fits, each with the reason) and 40 passive lines, in `tools/kits/`, priced. The owner approves |
| A3 | **Design, Legendary and Mythic (34):** 34 ascended ultimates (new first, as A2) and 34 passive lines. The owner approves |
| AT1 | Tanks, Rare: Beasto, Trunk, Mpaku, Invisible Warrior, Reptile, Rino (art and kits, built before the reorder) |
| AA1 | **Art, Tanks and Supports (21):** the 12 Tanks of AT2 and AT3 and the 9 Supports of AS1 and AS2 |
| AA2 | **Art, Fighters (24):** the heroes of AF1 to AF5 |
| AA3 | **Art, Range (23):** the heroes of AR1 to AR5 |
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

**Each art batch (AA1 to AA3):**
- Each sheet cut as its own sprite set (`<Id>_A`): the poses with their effects (`build.py cut`
  warns about any left out, and an art batch ends with none), the attack and hit effects, the card
  and the icon. They're sized by the head and the feet next to the base form ("The art").
- Uploaded and recorded; then `build/sprites/scene.png` checked next to the base forms, and the
  TEST LAB with ASCEND on (errors only).
- The owner gets one contact sheet per batch (every pose with its effects) to look over once.
- The ultimate pieces wait for the kit batch, since the scene decides which ones it needs. Until
  then an ascended hero fights its stand-in ultimate with its base form's pieces: AA1 makes
  `FighterView.ultimatePieces` fall back to the base set for any piece the ascended set doesn't
  have.

**Each kit batch:** the engine parts it needs; each hero's ultimate pieces cut and uploaded, its
ascended ultimate's rule and scene (Big for a Mythic), its passive line in `HeroDefinitions`; then the kit lab
(within 15% of the ascended ladder), the TEST LAB with the ASCENDED switch (errors only, and one
video per new scene, as the kit batches did), and a status line below.

**Where it goes in the order** (proposal): before the balance pass, as the Origin Boss and World
Boss were, so the pass covers ascended heroes too. Ascended teams are about 10% stronger at the top,
so the pass re-checks the World Boss and Origin Boss with them.

About 21 sessions: 1 system, 2 design, 3 art, 15 kit batches (AT1 included). Kit batches without
their sheets to cut may come out smaller, so two could share a session where both are light
(proposal).

## Open questions

- Settled with A3 (owner, 2026-12-15, "Approve"): all 34 kits as designed, with their three
  choices:
  - **Turned enemies** (Ebony Mao's Void Whisper, Hellene's Army of Hel): an enemy fights for the
    heroes for a few seconds, A3's biggest engine part (AR3). Without it, Ebony Mao's whisper would
    be a strong Despair, and Hellene's move a second blade field.
  - **Symbiote Vigilante's Devour** kills the weakest enemy outright if it's below 25% HP, the only
    ultimate that does (a boss takes 4x attack instead).
  - **The new rules' prices** (Conqueror's time loop, Panther Hero's absorbed hits, the turned
    enemies) are the model's guesses, as Job Master's Mimic was: the kit lab checks each in its
    build batch, within 15% of the ascended ladder.
- Settled with A2 (owner, 2026-12-15, "approve all"): Job Master's Mimic stays (the biggest engine
  part, in AF3), Gamble's All In stays random (2.5x to 12x, 3.7x on average), and Cross Skeleton's
  Dead Man's Switch costs him 15% of his max HP.

## Status

| Batch | Status |
|---|---|
| Plan | written 2026-12-15 (this file); the same day the owner answered its four questions, sent the 74 sheets at full size, set the sizing by the head and the feet, and settled the cost (10,000 gems), the name (the ascended name only) and kept the two names |
| A1 | done 2026-12-15: the system ("What A1 built"), playable on stand-in kits. Not committed |
| A2 | designed 2026-12-15 ("A2: the Rare and Epic kits"): 40 kits, 34 new and 6 bigger, all within 15%, in `tools/kits/ascended_rare_epic.py` and `KIT_PLAN.md`. Approved by the owner the same day ("approve all"). Not committed |
| A3 | designed 2026-12-15 ("A3: the Legendary and Mythic kits"): 34 kits, 28 new and 6 bigger, all within 15%, in `tools/kits/ascended_legendary_mythic.py` and `KIT_PLAN.md`. Approved by the owner the same day ("Approve"). Not committed |
| AT1 | built 2026-12-15 ("AT1: the Rare Tanks"): six ascended sheets, five engine parts, six scenes; the kit lab now prices ascended heroes a rarity up. Invisible Warrior reads low (0.78 dummies, 0.80 waves; his base kit does too). Not committed |
| Reorder | 2026-12-15 (owner): the art first. AA1 to AA3 cut the other 68 sheets, then AT2 onward add the kits. |
| AA1 | Built 2026-12-15. Tank and Support art, 21 sets and the base ultimate fallback. Review sheet in `build/aa1/AA1.png`. |
| AA2 | Built 2026-12-15. Fighter art, 24 sets. Review sheet in `build/aa2/AA2.png`. |
| AA3 | Built 2026-12-15. Range art, 23 sets. Review sheet in `build/aa3/AA3.png`. |
| AT2 | Built 2026-12-15. Five Epic Tank kits and 34 effect pieces. Cull Obsi reads low in waves (0.81). |
| AT3 | Built 2026-12-15. Seven Legendary and Mythic Tank kits and 50 effect pieces. Four outside the wave band. |
| AF1 | Built 2026-12-15. Six Rare Fighter kits and 36 effect pieces. Agent Hero, Dare Demon and Stinger read low in waves. |
| AF2 | Built 2026-12-15. Five Epic Fighter kits and 30 effect pieces. Cold Soldier, Death Monger and Mister Positive read low in waves. |
| AF3 | Built 2026-12-15. Four Epic Fighter kits and 24 effect pieces. America Maria reads high in waves and Proxima Night high against dummies. |
| AF4 | Built 2026-12-15. Five Legendary Fighters and 30 effects. All five read low in waves. |
| AF5 | Built 2026-12-15. Four Legendary and Mythic Fighters and 29 effects. Magika, Ring Hero and Thunder Hero read low in waves. |
| AR1 | Built 2026-12-15. Six Rare Range heroes and 36 effects. Zapper reads low in waves. |
| AR2 | Built 2026-12-15. Five Epic and Legendary Range heroes and 34 effects. Battle Machine, Winged Hero and Laser Eye read low in waves. |
| AR3 | 2026-12-15. Four Legendary Range kits tested. 27 effects uploaded. |
| AR4 | 2026-12-15. Five Mythic Range kits tested. 35 effects uploaded. |
| AR5 | 2026-12-15. Three Mythic Range kits tested. 21 effects uploaded. |
| AS1 | 2026-12-15. Five Rare and Epic Support kits tested. 38 effects uploaded. |
| AS2 | 2026-12-15. Four Legendary and Mythic Support kits tested. 34 effects uploaded. All 826 ascended images loaded. |
