# Pets playbook

How the 25 pets get built, from the save to the battle. When the owner asks for pet work, follow
this file. The owner shouldn't have to explain the why or the standard again.

> **Changed 2026-12-12:** the owner took the pets off Codex. Claude designs every pet's passive and
> skill, in `docs/PET_PLAN.md` (numbers in `tools/pets/pet_plan.py`), priced with the same list as the
> hero kits and the gear. It's built (2026-12-12), so it replaces "The strength budget" and the
> numbers in "The 25 pets" below. Codex's looks (`docs/PET_CONCEPTS.md`) stay the look for the skill scenes, and
> Claude decides anything they leave open. Don't brief Codex for pets.

## What the owner decided (2026-12-10)

- **The pets:** 25, drawn by the owner, each with a rarity from Rare to Divine. The owner left their
  roles to Claude: each is Attack, Defense or Support (table in `docs/PLAN.md`, "Pets: the owner's
  25", and `src/ReplicatedStorage/Features/Pets/PetDefinitions.luau`).
- **One pet is equipped.** It stands with the team in battle.
- **Every pet is unique.** The owner: "each pet should have a unique ability (stats), a unique
  ability." So each pet has:
  - **a passive:** a team stat that lasts all battle;
  - **a skill:** its own move, which it fires by itself every 15 seconds or so. The player doesn't
    tap it, and it doesn't stop the battle the way a hero's ultimate does.
- **Grades D to S.** Each pet rolls a grade when it hatches, and the grade scales all its numbers.
  Two copies of the same pet can differ.
- **Eggs only drop.** An egg comes from boss waves and from first-time wave milestones. There's no gem
  price. Until 2026-12-22 every boss wave gave one; now each has a 5% chance ("Egg rate" below).

## Proposals (mine; the owner decides)

These fill in what the owner's answers left open. They're starting values for the balance pass.

- **Grades:** each hatch rolls a quality from 0 to 100%. Its grade is the band it lands in, the same
  bands as gear: S 90% or more, A 70%, B 45%, C 20%, D under 20%. So the chances are S 10%, A 20%,
  B 25%, C 25%, D 20%. A pet's numbers go from half its S numbers (0%) to all of them (100%).
- **Egg odds:** eggs are few ("Egg rate" below), so the hero summon's odds would almost never
  give a Mythic. Eggs roll Rare 55%, Epic 28%, Legendary 13%, Mythic 3.5%, Secret 0.4%, Divine 0.1%,
  then a pet of that rarity, each equally likely. There's no pity.
- **Egg rate (owner, 2026-12-22: "right now you basically gain infinite pets"):** a cleared boss wave
  drops an egg 5% of the time (`PetConfig.BOSS_EGG_CHANCE`). It was every time, set when bosses came
  every 10 waves and waves were 3 to 4 times slower. Measured headless on AUTO at 2x, an hour of
  Infinite clears about 250 boss waves, whatever the team (241 for four Rares at level 1, 256 for a
  maxed squad), because a defeat goes back to the quick early waves. So 250 eggs an hour became about
  12: from bosses alone, a Mythic pet about every 2 hours, a Secret every 20, a Divine every 80. Bond
  6 and 9 give 1 and 2 eggs (were 3 and 5), about 3 an hour while farming instead of 8. If wave
  speed or `BOSS_EVERY` changes, work the chance out again. `tools/tests/Eggs_Test.luau` checks it.
- **Milestone eggs:** one egg on top of the gems at the waves that already give milestone gems (10,
  25, 50 and 100), the first time each is cleared.
- **Copies:** each hatch is its own pet with its own grade, so a second Jeffy isn't merged into the
  first. Storage holds 100 pets. When it's full, eggs wait unhatched; none are lost.
- **Unlocked pets (owner, 2026-12-22):** a pet the player has ever had stays lit, ticked and counted in
  the HATCHERY after it's sold, fused, traded or auctioned away (`SaveData.unlockedPets`). Saves from
  before that get back what they own and what's in the pet log (the last 200 hatches and sales).
- **Selling:** SELL turns pets into gems: Rare 10, Epic 20, Legendary 40, Mythic 100, Secret 250,
  Divine 500, whatever the grade. The equipped pet can't be sold, traded or listed in the Auction
  House (owner, 2026-12-23). Fusing copies into stars (the trailer has it) comes later.
  In MY PETS, the bar above the grid has SELL (the pet shown) and MULTI SELL (tick pets, then SELL
  sells them all), both free (owner, 2026-12-31; MULTI SELL was a pass before), and AUTO SELL (below);
  one ROLE button turns through all, attack, defense and support (owner, 2026-12-22). SELL asks "SURE?" first either way. During MULTI SELL a
  row of rarity buttons ticks every pet of that rarity at once (in the role showing, never the
  equipped pet or a locked one), and a second tap unticks them (owner, 2026-12-22).
- **AUTO SELL (owner, 2026-12-31: "Add autosell to pets (this is now the paid feature), make
  multiselling pets free. Same with gear"):** the same as gear's, and free for everyone since
  2027-01-01 (owner; it was the R$ 39 Auto Sell Pets pass for a day, `docs/MONETIZATION.md`). Its window has a box for each rarity (Rare to Legendary) and grade: a pet
  that hatches in a ticked box is sold at once for its SELL gems. Mythic and rarer are always kept, and so
  is the first pet, which is equipped straight away. It never touches pets already owned. A sold pet
  counts as unlocked and takes no room, but full storage still stops hatching. The reveal marks it SOLD
  with its gems, and the pet log has the hatch and the sale. The rule is `PetAutoSell`, the boxes
  `SaveData.petAutoSell`, set by `Hatching.setAutoSell` (Pets remote, "AutoSell"). The window is
  `Client/Gear/AutoSellGrid`, shared with the BAG. `tools/tests/PetSell_Test.luau` checks it.
- **Locking pets (owner, 2026-12-31: "Lock/unlock pets like in gear"):** the same as the gear lock
  (`docs/GEAR_PLAN.md`, "Locking gear"). LOCK / UNLOCK is between EQUIP and FUSE in MY PETS, and a
  locked pet has a padlock on its tile and picture. It can't be sold, ticked by MULTI SELL, used up by
  a fuse, traded or listed in the Auction House until it's unlocked. It can still be equipped and gain
  stars from other copies, and stays locked. The server decides: `PetSave.locked` (true or nothing, so
  older saves load unlocked), set by `Hatching.setLocked` (Pets remote, "Lock"). `PetStats.canPart` is
  the one rule (not equipped, not locked): any new way for a pet to leave a save must check it.
  `tools/tests/PetLock_Test.luau` checks it.
- **In battle:** the pet can't be hit and isn't a fighter. Its skill timer runs only while enemies
  are on the screen, waits while a hero's ultimate plays, and carries over from wave to wave. A
  skill fires only if it has something to do (an Attack skill needs an enemy in reach).
- **The first pet is equipped by itself:** a player's first hatched pet goes straight on, so a new
  player doesn't need the menu to get its help.
- **Studio test save:** owns all 25 pets at grade S and starts with 20 eggs. A batch's test equips
  the batch's pet.

## Ask only what's really open

- **Don't ask** about anything this file, `docs/PET_PLAN.md` or Codex's looks settle. Build it.
- **Do ask** when the owner's message changes a rule but leaves the details open (a different
  cooldown, a pet that should work another way). One AskUserQuestion, one question per pet (at most
  four), 2 to 4 concrete options with the numbers, recommendation first and marked "(Recommended)".
- **Don't ask the owner** about the look. Codex's looks settle it, and Claude decides what they leave open.
- Mark any idea beyond the owner's words as a proposal in the report. Claude names new
  skills; say the owner can rename them.

## Codex's concepts (2026-12-10)

Codex designed the first version of the pets. Its whole answer is in `docs/PET_CONCEPTS.md`, copied
out of `build/` so git keeps it; the brief is `build/codex-pets-brief.md`. The summary is under "How
pets look" and "The 25 pets" below. Its looks still hold; `docs/PET_PLAN.md` has the passives and
skills.

## The strength budget

Replaced by `docs/PET_PLAN.md`, "The rules" (2026-12-12): skills are priced with the kit plan's price
list, and passives can give every stat. What follows is the old budget, kept for the record: the
game runs the plan's numbers since 2026-12-12.

Every pet's numbers are given at grade S and checked against its rarity.

**Passive** (a team-wide %):

| Rarity | Rare | Epic | Legendary | Mythic | Secret | Divine |
|---|---|---|---|---|---|---|
| Budget | 5 | 8 | 12 | 16 | 20 | 25 |

A point of budget buys +1% attack, +1% max HP, +1% energy gain, +0.8% attack speed, -0.6% damage
taken, +0.5 points of crit chance or +2% crit damage. A pet can split it across two stats.

**Skill,** for a 15-second cooldown. A Rare pet's skill is worth about one of these:

| Role | Skill worth |
|---|---|
| Attack | 1.5x the team's average attack on every enemy in reach; or 4.5x on one enemy; or a 1.5 s stun on every enemy in reach and a 0.5x hit |
| Defense | A shield on every hero worth 10% of their max HP for 6 s; or the team takes 0.8x damage for 6 s |
| Support | Every hero heals 8% of max HP and gets 15 energy; or the team attacks 1.3x as fast for 5 s |

Times by rarity: Rare 1, Epic 1.3, Legendary 1.7, Mythic 2.2, Secret 2.7, Divine 3.3. A longer
cooldown buys a bigger skill in proportion (30 s for twice as much).

## The look standard

"The standard" in `docs/ULTIMATE_REWORK.md` applies at a smaller scale: the pet acts the skill out
from its own body, the skill has a shape (charge, release, an impact on each enemy as the effect
reaches it, a close), pieces are big enough to read, it's layered, effects on teammates are always
friendly, and it uses the pet's own art. A pet's skill takes 1 to 2 seconds and doesn't pause the
battle. Codex's look for pets in general is under "How pets look".

## How pets look

Codex's design (2026-12-10). The full text is in `docs/PET_CONCEPTS.md`, Part A.

- **In battle** (the spot and sizes are the owner's, 2026-12-10: "same size as our characters", in
  the open fifth spot; Codex had x = 6.5 behind the back hero, at 0.45 hero heights):
  - The pet faces right in the formation's fifth spot: x = 6 in the front row, where a fifth hero
    would stand (the heroes are at 38, 30, 22 and 14, front and back rows in turn). It's drawn
    with the front row, so it stands in front of the back hero (x = 14) where they overlap. One too
    wide for the spot moves right until its left edge is 0.5 from the screen's.
  - Every pet is as tall as a hero: 1 hero height (180 grid pixels), the bigger ones too (owner,
    2026-12-10). No idle pose is wider than 1.5 hero heights (the widest heroes are 1.41), so the
    widest pets come out shorter: the three big fliers most (0.7 to 0.85), and Alliloki, Locked
    and Ant Tony a little.
  - It switches between its two idle poses on a loop of about 2 seconds, holding the first longer.
    Fliers (Behemoth, Grand Protector, Allyoth, Phoenix) hover 0.12 hero heights over a small
    shadow. Jeffy idles with poses 1 and 2, leaps with pose 4 and belly-slides home with pose 6.
  - The fliers and the poses are from Codex's step 4 follow-up (`docs/PET_CONCEPTS.md`, Part C).
    Its bigger pets (Toofs, both rams, Fenris, Hell Dino, Fon Fong Fan and the big fliers) are no
    longer bigger.
  - Skill pieces stay sized in hero heights, as Codex gave them, and the spots on a pet (a muzzle,
    a wrist, a wheel) are shares of its size, so the scenes grew with the pets unchanged.
- **Its skill:**
  - 1 to 2 seconds in four beats: a tell from the pet's body, the release, a contact on each one it
    reaches, and a quick finish.
  - It plays on the ground and effect layers while the fight goes on. The camera stays still (no
    zoom or shake). One comic word at the strongest beat.
  - Timed effects leave a small marker until they end.
- **The HUD:**
  - A pet tile just left of the four hero cards, about two-thirds of a card wide. It shows the
    portrait, grade and name, with the rarity on its trim.
  - Under the portrait, a cooldown strip that fills, with the seconds left. At zero it says READY
    while the pet waits for something to do, and its rim pulses once when the skill fires.
  - It's only a readout: pets fire by themselves in AUTO and in MANUAL.
- **Eggs** (the owner's `src/assets/Pets/eggs.png` has six eggs, one per rarity, each with its own
  effects):
  - A drop: on a boss clear, a paw-print egg hops once beside WAVE CLEARED, then tucks into the
    rewards as +1 Egg. A first-time milestone gets its own reward line.
  - Hatching (in the Pets menu): the egg sits on a small halftone pedestal, rocks twice and cracks
    from the paw mark. The shell and effects are the rarity's egg from the sheet: Rare blue crystal
    chips, Epic purple shards, Legendary a gold crown flash, Mythic glowing seams, Secret an orbit
    breaking into squares, Divine wings opening round a galaxy. The rarity is stamped at the crack
    (SECRET!!!, DIVINE!!!!), the pet appears in its second idle pose, and its grade shows beside its
    name.
  - **The plain egg** (drops and the bag): the sheet has none, since its six eggs are the rarities.
    Codex's look (Part C): the Rare egg's rounded shape in warm ivory with cream shading, a muted
    taupe paw, a smooth shell and a bare base. Claude drew a stand-in to that look,
    `src/assets/Pets/egg_plain.png` (`tools/sprites/plain_egg.py`). If the owner draws one, saving
    it over that file and cutting again replaces it.
  - Each rarity's hatch pieces (Part C): a glow under the egg, then Rare and Epic shards, a
    Legendary flash, a Mythic flame, Secret's orbit and squares, and Divine's galaxy and wings.

**Shared rules Codex added** (proposals, from its design):
- **A** in the skills below is the team's average attack before the pet's passive, counting heroes
  who have fallen. Pet hits never crit.
- Heals and shields use max HP after the passive. Energy stops at 100.
- **In reach** means enemies that have walked to their place; **every visible** enemy also counts
  ones still walking in. Ties go front to back. Bosses get half of a pet's stun.
- The pet starts each battle on a full cooldown.
- A pet's team effects have their own timers, apart from the heroes' ultimates, so one ending can't
  end the other.

**How a grade scales a pet** (proposal): the grade scales strengths (damage, stuns, heals, shields,
energy, dodge chance, damage taken, attack speed, the passive), not how long shields and buffs last,
the number of hits, Cosmoze's 25% cap or the cooldown. A stun's length is its strength, so it
scales. A D Toofs at 0% quality gives 5% shields for 6 s; Invincible Dog's 0.74x damage taken
becomes 0.87x, and Toothhustler's 1.39x speed 1.195x.

## The 25 pets

Codex's concepts at grade S (2026-12-10), kept for the record. `docs/PET_PLAN.md` replaced their
passives and skills (built 2026-12-12). Every pet's sums were checked against the old budget; all 25
fit. Each pet's look (beats, timings, sheet pieces, sizes) is in `docs/PET_CONCEPTS.md`, Part B.
No pet needs a status effect from the planned system: Ground and Geese use stuns, the rest use
damage, shields, damage taken, dodge, haste, heals, revives and energy.

| Pet | Rarity | Role | Passive (team) | Skill and word | What the skill does | Every |
|---|---|---|---|---|---|---|
| Pizza Dog | Rare | Support | +4% attack speed | Slice Service, ORDER UP! | Every hero heals 12% max HP and gets 7.5 energy | 15 s |
| Ant Tony | Rare | Attack | +3% attack, +1 crit chance | Buzz Brigade, BZZZ-ZIP! | Three 0.4A stings on every enemy in reach, and Poison for 6 s | 15 s |
| Lila | Rare | Support | +5% energy gain | Heart Sync, BEEP-BEAT! | Every hero heals 4% max HP and gets 22.5 energy | 15 s |
| Toofs | Rare | Defense | +5% max HP | Spare Wheels, HUB-LOCK! | A shield of 10% max HP on every hero for 6 s | 15 s |
| Ground | Rare | Attack | +5% attack | Feedback Bark, KRRR-EEP! | 0.5A and a 1.5 s stun on every enemy in reach | 15 s |
| Morris | Epic | Attack | +4.8% attack speed, +1 crit chance | Quill Drop, FUFF-THUNK! | Three 1.8A quills on the back enemy in reach, each with Bleed for 4 s | 15 s |
| Batty | Epic | Defense | -4.8% damage taken | Ghost Step, FOOOF! | Blind 26% on every visible enemy for 6 s | 15 s |
| Invincible Dog | Epic | Defense | +6% max HP, -1.2% damage taken | Hold the Line, STAY BACK! | The team takes 0.74x damage for 4 s | 10 s |
| Toothlasher | Epic | Attack | +6% attack, +1 crit chance | Ram Check, KLOK! | 4.2A on the front enemy in reach, and Armor break 20% for 5 s | 12 s |
| Toothhustler | Epic | Support | +4% energy gain, +3.2% attack speed | Rainbow Relay, GO-GO-GO! | The team attacks 1.39x as fast for 5 s | 15 s |
| Jeffy | Legendary | Attack | +9% attack, +1.5 crit chance | Snack Attack, CHOMP-CHOMP! | A 5.1A bite on the enemy in reach with the least HP, then a 2.55A bite on the one with the least HP then | 15 s |
| Alliloki | Legendary | Support | +9% energy gain, +2.4% attack speed | Look Over There, PSST! | Every hero gets 25.5 energy, and Blind 17% on every visible enemy for 6 s | 15 s |
| Baby Trunk | Legendary | Defense | +12% max HP | Branch Brace, TWIG-LOCK! | A shield of 8.5% max HP on every hero, and the team takes 0.83x damage, for 6 s | 15 s |
| Locked | Legendary | Attack | +8% attack, +3.2% attack speed | Bellows Breath, FUFF-FWOOSH! | Two breaths on every enemy in reach: 0.75A, then 1.5A and Burn for 5 s | 15 s |
| Locky | Legendary | Support | +12% energy gain | Pocket Outlet, PLUG IN! | Every hero gets 40.8 energy | 12 s |
| Cosmoze | Legendary | Defense | +8% max HP, -2.4% damage taken | Orbit Reserve, PSI-CLICK! | A shield of 10% max HP on every hero for 6 s, and 7% of the team's max HP more, shared out to the most hurt first (at most 25% on one hero) | 15 s |
| Geese | Mythic | Attack | +12% attack, +2 crit chance | Grab Bag, YOINK-SNAP! | 8.3A and Weaken 25% for 5 s on the enemy in reach with the most HP | 15 s |
| Throggy | Mythic | Support | +13% energy gain, +2.4% attack speed | Hammer Battery, KA-CHARGE! | Every hero gets 12 energy, then 21 more, and the team attacks 1.33x as fast for 5 s | 15 s |
| Fenris | Mythic | Attack | +14% attack, +1.6% attack speed | Two-Wolf Hunt, GRR-RAAH! | 4.6A on the front enemy in reach and 4.6A on the back one (one enemy alone takes both), each with Bleed for 4 s | 15 s |
| Hell Dino | Mythic | Attack | +16% attack | Furnace Roar, BRAAARR! | 2.4A on every visible enemy, and Burn for 5 s | 15 s |
| Behemoth | Mythic | Defense | +10% max HP, -3.6% damage taken | Spare Plating, KLIK-KLANK! | A plate of 11% max HP on every hero for 6 s, and a second one 3 s later, each lasting 6 s | 15 s |
| Grand Protector | Secret | Defense | +12% max HP, -4.8% damage taken | Breakwater, HUSH-WHOOM! | The team takes 0.52x damage for 3 s, then 0.7x for 6 s | 15 s |
| Fon Fong Fan | Secret | Attack | +16% attack, +3.2% attack speed | Jade Lattice, KRAK-SPLIT! | 7.5A and Armor break 20% for 5 s on the enemy in reach with the most HP, then 2.7A on every enemy in reach | 20 s |
| Allyoth | Divine | Attack | +20% attack, +2.5 crit chance | Stormmouth, GULP-BOOM! | 2.4A on every visible enemy, then a 5.85A gulp on the one it hit with the least HP left | 15 s |
| Phoenix | Divine | Support | +20% energy gain, +4% attack speed | Second Sunrise, RISE UP! | Every hero heals 26.4% max HP and gets 49.5 energy. If a hero is down (once a wave): the fallen hero comes back with 8.8% max HP per hero still standing (up to 26.4%), and the others heal 17.6% and get 33 energy | 15 s |

Crit chance is in points (+1 crit chance: 15% becomes 16%). Codex's names and words are proposals;
the owner can rename any of them.

## Build steps

Each step ends with lint (`stylua`, `selene src`), a Studio test, and a write-up in `docs/PLAN.md`
under "Build order" (`### Pets: <step> (<date>)`). Steps 1 to 3 are the server and can be tested
without art. The first pets show in battle after step 5's first batch (on the test save, once a pet
is equipped); players can hatch and equip their own once step 6 is done.

**Order** (owner, 2026-12-10): step 6 came right after step 5's Rare batch, so pets can be hatched
and equipped from the menu. Step 5's other batches (Epic, Legendary, Mythic, then Secret and Divine)
follow it.

1. **Data and rules.**
   - `Pets/PetDefinitions`: each pet's passive and skill (a `kind`, its numbers at S, its cooldown),
     from Codex's concepts.
   - `Pets/PetConfig` (new): grade bands and chances, egg odds, milestone eggs, storage size, sell
     prices.
   - `Pets/PetStats` (new): a pet's numbers at its quality; the descriptions the menus show.
2. **Save, eggs and hatching (server).**
   - The save (`PlayerDataTypes`, `PlayerDataConfig`, `Progress`): `eggs` (a count), `pets` (a list of
     owned pets: a unique id, the pet id and its quality) and `equippedPet`. Old saves get none.
   - `Progress`: an egg for each boss wave cleared and for each first-time milestone, shown in
     `WaveRewards` (WAVE 10 CLEARED! +1 egg).
   - `Server/Pets/PetService` and `Hatching` (new, like `SummonService` and `Summoning`): hatch 1 or
     10 (all, if fewer), equip, sell. Every hatch is rolled on the server and logged in the save.
   - `PlayerView` tells the client its eggs and pets.
   - Test on a made-up save: eggs on boss waves and milestones only, odds over 1,000,000 hatches,
     grade chances, storage full, selling, equipping.
3. **Pets in battle (server).**
   - `BattleSim.new` takes the equipped pet and its quality. Its passive raises the heroes' stats
     when they spawn (attack, max HP, crit, attack speed, energy gain, damage taken).
   - The skill timer and each skill's rule in `BattleSim`, with a `PetSkill` event, then a
     `PetStep` event (the step and its targets) before each step's `Hit`, `Stun`, `Heal`, `Energy`,
     `PetShield` and `PetEffect` events. (Built with the pet's own `PetEffect` and `PetShield`
     events in place of `TeamShield` and the others, so the client never mixes the pet's effects
     up with a hero's ultimate.)
   - What `BattleSim` doesn't do yet, from Codex's shared rules and the 25 skills:
     - the pet's team effects on timers of their own, apart from the heroes' (a damage-taken
       multiplier, dodge and haste can come from a hero and the pet at once);
     - shields that stack on one hero, oldest used first (Behemoth's two plates, Cosmoze's extra
       share on top of its shield);
     - skills in two beats (Throggy's two pulses, Behemoth's second plate 3 s later, Grand
       Protector's 0.52x stepping down to 0.7x);
     - targets by least HP, most HP and back of the line for pets, and half stuns on bosses;
     - Phoenix's revive, once a wave;
     - pet hits without crits, from the team's average attack before the passive.
   - Test headless: each skill's rule, its numbers at S and D, and its cooldown.
4. **Pet art (tools).**
   - `tools/sprites`: a `pets` group in `heroes.json` (two idle poses, the action pose, and the skill
     pieces), cut onto the same pixel grid at Codex's size. `build.py` learns pets (no attack or
     death pose needed), and `SpriteSheets` gets a `pets` table.
   - The eggs: the six eggs on `src/assets/Pets/eggs.png` and their hatch effects, and the plain egg
     for drops and the bag (see "Open" under "How pets look").
   - Cut, check and upload the poses of all 25 and the eggs (the upload steps are in
     `docs/ULTIMATE_REWORK.md`, step 7).
5. **Pet skills on screen (client), in batches.** Like the ultimates, four to six pets at a time:
   - Number each pet's sheet parts (`find_parts.py`) and pick the parts for the pieces described
     in `docs/PET_CONCEPTS.md`. Check them with `crop_parts.py`, set them in `heroes.json`, cut and upload. They go under the pet's
     `skillEffects` (name to part numbers), sized by `skillEffectHeights` or `skillEffectWidths` in
     hero heights, the H that Codex's sizes use. They come out as `SpriteSheets.pets.<id>.skillEffects`.
   - `Client/Battle/Pets/<Skill>.luau`, one scene module per skill, built from the `FighterScene`
     helpers, with the pet as the one acting.
   - The first batch also builds `PetView` (the pet standing with the team, idling, acting out its
     skill) and the HUD's pet card with its cooldown.
   - The events to show (step 3, `BattleTypes`): `PetSkill`, `PetStep` with its targets, `Hit`
     with `pet = true` (source 0), `PetEffect` on and off, `PetShield` (up, soaked with a source,
     blocked, run out) and the snapshot's `pet` (cooldown and timer). Today's client shows pet hits
     as plain damage numbers and ignores the rest. When a force bubble and a pet's shield soak one
     hit, `Barrier` comes first and both say whether the hit was stopped whole.
   - Batches: Rare (5), Epic (5), Legendary (6), Mythic (5), Secret and Divine (4).
6. **The Pets menu and hatching (client).**
   - A PETS button with the other menu buttons, with a red dot while eggs wait.
   - The Pets menu: eggs, HATCH 1 and HATCH 10, the pets (rarity, grade, role), a pet's details
     (passive and skill with its numbers at its grade), EQUIP and SELL, and "pets 37/100".
   - The hatch reveal in Codex's look.
7. **Write-up:** the "Pets" sections in `docs/PLAN.md` say what was built, and "Batches done" below
   lists each batch.

## Testing in Studio

Everything in "Testing in Studio" in `docs/ULTIMATE_REWORK.md` applies: check whether the owner is
playing first, make sure Rojo synced, use the test save, record and look at the frames. For pets:

- Equip the batch's pet on the test save (it's a throwaway save, so no need to ask).
- Log the `PetSkill` events with their targets and numbers, and check the cooldown between them.
- Check the passive in the fighters' stats from the battle's `Snapshot`.
- Check that the battle doesn't pause for a pet's skill, and that the pet never hides a hero.

## Steps and batches done

- **2026-12-10, step 1 (data and rules):** every pet's passive and skill in `PetDefinitions`,
  `PetConfig` and `PetStats`. Write-up: "Pets: step 1, data and rules" in `docs/PLAN.md`.
- **2026-12-10, step 2 (save, eggs and hatching):** eggs, pets, the equipped pet and a pet log in
  the save; eggs from boss waves and first-time milestones; `Server/Pets/Hatching` and
  `PetService` with the `Pets` remote (Hatch, Equip, Sell). Write-up: "Pets: step 2, save, eggs and
  hatching" in `docs/PLAN.md`.
- **2026-12-10, step 3 (pets in battle, server):** the equipped pet in `BattleSim`: its passive on
  the heroes, its skill timer and all 25 skills' rules, its own effects and shields, Phoenix's
  revive; equipping a pet restarts the wave with it. Write-up: "Pets: step 3, pets in battle" in
  `docs/PLAN.md`.
- **2026-12-10, step 4 (the pet art):** the 25 pets' poses on the battle's pixel grid, their
  portraits and pictures, the six eggs with their hatch pieces and a stand-in plain egg, uploaded
  and in `SpriteSheets.pets` and `SpriteSheets.eggs`. Codex's follow-up for sizes, fliers, poses and
  egg pieces is Part C of `docs/PET_CONCEPTS.md`. Write-up: "Pets: step 4, the pet art" in
  `docs/PLAN.md`.
- **2026-12-10, step 5, Rare batch:** Pizza Dog (`SliceService`), Ant Tony (`BuzzBrigade`), Lila
  (`HeartSync`), Toofs (`SpareWheels`) and Ground (`FeedbackBark`), plus `PetView`, `PetScene`,
  `PetMarkers` and the HUD's pet tile. Codex's part numbers: `build/codex-pets-rare-brief.md`,
  `build/codex-pets-rare.md`. Write-up: "Pets: step 5, the Rare batch" in `docs/PLAN.md`.
- **2026-12-10, step 6 (the Pets menu and hatching):** the PETS tile with its egg dot, the egg drop
  into it, `Client/Pets/PetsMenu` (eggs, HATCH x1 and x10, the grid, the details, EQUIP and SELL)
  and `Client/Pets/PetHatchReveal` in Codex's look. Write-up: "Pets: step 6, the Pets menu and
  hatching" in `docs/PLAN.md`.
- **2026-12-10, hero-sized pets (owner):** every pet is as tall as a hero (a 1.5 width cap) and
  stands in the formation's fifth spot, x = 6 in the front row. All 25 battle sheets cut again and
  uploaded. Write-up: "Pets: hero-sized, in the fifth spot" in `docs/PLAN.md`.
- **2026-12-11, redrawn bodies (owner):** 18 pets redrawn in one style ("the style was not
  consistent"); their poses come from the new sheets, and their skill pieces still from the old
  ones, kept in `src/assets/Pets/old_effects/` (`effectsSheet` in `heroes.json`). So the part
  numbers in Codex's concepts (`docs/PET_CONCEPTS.md`) and the Rare batch still point at the old
  sheets: number a batch's pieces on its `old_effects` sheet. Alliloki, Batty, Cosmoze, Geese, Jeffy,
  Locky and Throggy keep their sheets. Admin mode's TEST LAB shows any pet's skill against dummies.
  Write-up: "Pets: the owner's redrawn bodies, with the old skill pieces" in `docs/PLAN.md`.
- **2026-12-13, step 5, Epic batch (P1, Claude):** Morris (`QuillDrop`), Batty (`GhostStep`),
  Invincible Dog (`HoldTheLine`), Toothlasher (`RamCheck`) and Toothhustler (`RainbowRelay`), plus
  `PetView.move` (a pet can cross the field and come back). Write-up: "Pets: step 5, the Epic
  batch" in `docs/PLAN.md`.
- **2026-12-13, step 5, Legendary batch (P2, Claude):** Jeffy (`SnackAttack`), Alliloki
  (`LookOverThere`), Baby Trunk (`RootWall`), Locked (`BellowsBreath`), Locky (`PocketOutlet`) and
  Cosmoze (`PsiPush`). Write-up: "Pets: step 5, the Legendary batch" in `docs/PLAN.md`.
- **2026-12-13, step 5, Mythic batch (P3, Claude):** Geese (`GrabBag`), Throggy (`ThunderCroak`),
  Fenris (`TwoWolfHunt`), Hell Dino (`FurnaceRoar`) and Behemoth (`SpikedPlating`, with a `step`
  for its delayed spikes). Write-up: "Pets: step 5, the Mythic batch" in `docs/PLAN.md`.
- **2026-12-13, step 5, Secret and Divine batch (P4, Claude):** Grand Protector (`Breakwater`, with
  a `step` for its delayed Guard), Fon Fong Fan (`JadeLattice`), Allyoth (`Stormmouth`) and Phoenix
  (`SecondSunrise`). A scene's contacts now say which hero a step brought back (`revived`). Every
  pet's skill has its scene: step 5 is done. Write-up: "Pets: step 5, the Secret and Divine batch"
  in `docs/PLAN.md`.
- **2026-12-22, fewer eggs (owner):** boss waves drop an egg 5% of the time instead of always, and a
  hero's Bond gives 3 eggs instead of 8. Numbers and why: "Egg rate" above.
