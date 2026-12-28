<!-- Codex's answer to build/codex-gear-brief.md and its follow-up build/codex-gear-fix-brief.md (2026-12-10, GPT-6.2-Sol, high reasoning), kept here because build/ is not saved in git. A design pass for the owner to review: nothing in it is built yet. -->

# Gear passives and Mythic abilities

> **Replaced (2026-12-12).** The owner gave the gear design to Claude. `docs/GEAR_PLAN.md` is the
> plan now: every stat on the pieces, passives at half a piece's points, one ability square per
> Mythic or rarer piece. This page is Codex's earlier design, kept for the record.

Every gear piece's passive, and each Mythic piece's ability, as **Codex** designed them (2026-12-10),
for the owner to review before anything is built. The owner decided that every piece gets a passive
and Mythic pieces (Secret and Divine later) an ability, designed by Codex, the project's creative
director (`CLAUDE.md`). Codex looked at each act's art sheet and wrote every name, rule, number and
reason below.

Claude set the strength budget and the shared rules Codex designed inside (proposals, in "The rules
they follow"), checked every sum, and sent back the pieces that read as copies of each other
(13 were redone in a follow-up). Nothing in the game has changed: the gear picker still says
"PASSIVE: COMING SOON" and "ABILITY: COMING SOON".

- **Read first:** "At a glance" (one line per piece), "New battle mechanics they'd need" and "For
  the owner".
- **The detail:** "Codex's answer", Parts A to E: each piece's exact rule, which numbers scale with
  grade, the budget sum, the blocks it uses, why it fits the piece and what the screen shows when it
  triggers; each ability's beats.
- Codex's names and comic words are proposals; the owner can rename any of them.

## The rules they follow (proposals)

Claude's proposals for the brief, in line with the gear stats and the pets (`docs/PETS.md`). They are
starting values for the balance pass.

- **Numbers are at X** (a perfect roll, quality 1). A piece's grade scales them the way it scales
  its stats: from half at quality 0 to all of them at quality 1 (`0.5 + 0.5 × quality`, so an S
  piece has 95% or more, a D piece 50% to 60%). The grade scales **strengths** (damage, heals,
  shields, energy, a buff's or debuff's size, a stun's length, a dodge chance). It doesn't scale
  **counts** ("every 4th attack", the number of hits), HP thresholds, how long an effect lasts,
  once-a-wave limits or cooldowns. Example: Baseball Bat's "every 4th attack deals +0.4A" is +0.2A
  at quality 0.
- **A** is the wearer's attack, gear included.
- **The passive budget:** a passive is worth as much as the piece's stat points, over a typical wave:
  Rare 10, Epic 15, Legendary 22, Mythic 30, the same exchange rate as the stats and the pets (a point
  is 1% of the wearer's attack damage, 1% max HP once a wave as a shield or heal, 1 energy, 0.8%
  attack speed, 0.5 points of crit chance, 0.6% less damage taken; a stun second on one enemy is
  0.67A; a team effect costs four times). So a piece is about twice as strong as its stats alone. If
  that's too much, the balance pass can scale every passive by one factor without changing a
  design.
- **The typical wave** the sums use: 15 seconds, about 12 attacks by the wearer, one ultimate, and
  about 10 hits taken by the front hero (enemies attack the nearest hero, so "when hit" passives work
  best on a Tank or Fighter in front).
- **The ability budget:** 2.2 Rare pet-skill units (the Mythic pet multiplier) per 20 s of cooldown,
  more in proportion for a longer cooldown (15 to 30 s), with A the wearer's attack. An effect on the
  wearer alone is worth a quarter of the same effect on the team. A unit is any one of these (the
  pets' table, `docs/PETS.md`):

  | Kind | One unit |
  |---|---|
  | Damage | 1.5A on every enemy in reach; or 4.5A on one enemy; or a 1.5 s stun on every enemy in reach and a 0.5A hit |
  | Defense | A shield of 10% max HP on every hero for 6 s; or the team takes 0.8x damage for 6 s |
  | Support | Every hero heals 8% of max HP and gets 15 energy; or the team attacks 1.3x as fast for 5 s |

- **Abilities in battle:** each Mythic piece a hero wears has its own square above the hero's card
  (Codex's proposal; see "For the owner"). In MANUAL the ability waits there until tapped; in AUTO it
  fires by itself when ready and it has something to do (each ability says what). It doesn't pause
  the fight: the wearer plays a 1 to 2 s scene while the battle goes on. Its cooldown starts full
  each battle, runs only while enemies are on screen and no ultimate cut-in plays, carries over from
  wave to wave, and waits while the wearer is down. In AUTO, a hero with two ready abilities fires
  them weapon, armor, then accessory.
- **Stacking:** a hero's three pieces all work. Two heroes can wear copies of the same piece and
  both get their own effects, but a team effect from the same piece counts once (the strongest).
  Passives stack with the pet's and the ultimates' effects. Counters ("every 4th attack"), stacks and
  once-a-wave limits start over each wave.
- **Every passive works for any wearer,** melee or ranged.

## At a glance

One line per piece: the gear picker's text at X (Codex's "Menu" line). "pp" is points of crit chance
(+10 pp: 15% becomes 25%). "(redone)" marks the pieces changed in the follow-up.

**Act 1 · Cowseye**

| Piece | Slot | Rarity | Passive | What it does at X |
|---|---|---|---|---|
| Baseball Bat | Weapon | Rare | Sweet Spot | Every 4th attack deals +0.4A. |
| Brass Knuckles | Weapon | Rare | Double Tap | Every 3rd attack adds two 0.15A hits at the front. |
| Street Fighter Jacket | Armor | Rare | Sleeves Up | First drop below 70% HP each wave gives +20% ATK speed for 8s. |
| Gang Bandana | Accessory | Rare | Street Cred | Normal-attack kills give 8 energy. |
| Reinforced Crowbar | Weapon | Epic | Pry Open | Every 4th attack adds 0.24A and weakens the target by 15% for 4s. |
| Vigilante Vest | Armor | Epic | Plate Catch | Every 4th hit taken gives a 7.5% max HP shield for 6s. |
| Cowseye's Throwing Cards | Weapon | Legendary | Marked Deck | Every 3rd attack throws 0.42A at the back, then 0.24A at lowest HP. |
| Cowseye's Mask | Armor | Legendary | Center the Sight | First crit each wave gives +15 pp crit and 21.6% damage cut for 6s. |
| Cowseye's Adamantium Sai | Weapon | Mythic | Catch and Split | Every 3rd attack adds 0.6A and forks for 0.375A behind. |

**Act 2 · Bosspin**

| Piece | Slot | Rarity | Passive | What it does at X |
|---|---|---|---|---|
| Tommy Gun | Weapon | Rare | Long Burst | Every 6th attack sends a 0.6A hit to the back enemy. |
| Mafia Suit | Armor | Rare | Keep It Buttoned | Above 70% HP, take 8% less damage. |
| Golden Watch | Accessory | Rare | On the Minute | Wave start gives +12% ATK speed for 10s. |
| Bodyguard Vest | Armor | Rare | Under the Jacket | First drop below 75% HP each wave gives a 12.5% shield for 8s. |
| Enforcer's Knuckles | Weapon | Epic | Hard Warning | Every 4th attack adds 0.4A and stuns for 0.3s. |
| Syndicate Signet Ring | Accessory | Epic | Next in Line | Normal kills send a 1.44A hit to the lowest-HP survivor. |
| Bosspin's White Suit | Armor | Legendary | Untouchable Entrance | Wave start gives a 13% shield for 10s and a 10.8% cut for 7.5s. |
| Bosspin's Diamond Ring | Accessory | Legendary | Diamond Due | First ult each wave gives an 11% shield for 8s and hits top HP for 1.32A. |
| Bosspin's Energy Cane | Weapon | Mythic | Collect on Contact | Every 4th attack gives 6 energy and hits the front for 0.48A. |

**Act 3 · Cross Skeleton**

| Piece | Slot | Rarity | Passive | What it does at X |
|---|---|---|---|---|
| Combat Knife | Weapon | Rare | Find the Seam | Normal crits deal +0.6A. |
| Tactical Helmet | Armor | Rare | Comms Check | Every 2nd hit taken gives 2 energy. |
| Riot Shield | Accessory | Rare | Visor Down | Wave start gives a 10% max HP shield for 8s. |
| Combat Medic Pouch | Accessory | Rare | Field Dressing | First drop below 80% HP each wave heals 12.5% max HP. |
| Mercenary Assault Rifle | Weapon | Epic | Suppressing Order (redone) | First normal kill each wave makes enemies in reach deal 30% less for 6s. |
| Reinforced Tactical Armor | Armor | Epic | Overlapping Plates | Every 3rd hit taken cuts damage by 18% for 4s. |
| Cross Skeleton's Skull Mask | Accessory | Legendary | Last Rites | First ult each wave refunds 10 energy and hits the back for 1.44A. |
| Cross Skeleton's Exoskeleton | Armor | Legendary | Load-Bearing Frame | Hits taken build 4.4% damage cut per stack, up to 4 each wave. |
| Cross Skeleton's Power Gauntlets | Weapon | Mythic | Redline Punch | Every 4th attack hits highest HP for 0.8A and stuns for 0.6s. |

**Act 4 · Jobmaster, Cold Soldier**

| Piece | Slot | Rarity | Passive | What it does at X |
|---|---|---|---|---|
| HYDRA Rifle | Weapon | Rare | Tracer Paint (redone) | First attack each wave makes its target take 12% more damage for 4s. |
| HYDRA Combat Helmet | Armor | Rare | Crowd Drill | With 2+ enemies in reach, take 10% less damage. |
| HYDRA Battle Vest | Armor | Rare | Rally Plate | First ult each wave gives a 10% max HP shield for 12s. |
| Officer's Insignia | Accessory | Rare | Opening Order | Wave start gives 10 energy. |
| HYDRA Heavy Cannon | Weapon | Epic | Bore Charge | Every 6th attack deals +0.9A. |
| Jobmaster's Sword | Weapon | Epic | Practice Cut | Every 3rd attack adds a 0.45A cut at the lowest-HP enemy. |
| Jobmaster's Shield | Accessory | Legendary | Count the Blows | Every 4th hit taken gives 6 energy and a 5% shield for 6s. |
| Cold Soldier's Mask | Accessory | Legendary | Measured Breathing | Above 70% HP, +10 pp crit. At 70% or less, +24% ATK speed. |
| Cold Soldier's Bionic Arm | Weapon | Mythic | Servo Breaker (redone) | First drop below 60% HP each wave hits all enemies in reach for 2.4A. |

**Act 5 · Red Skeleton**

| Piece | Slot | Rarity | Passive | What it does at X |
|---|---|---|---|---|
| HYDRA Energy Pistol | Weapon | Rare | Return Current | Every 3rd attack gives 2.5 energy. |
| Scientist's Goggles | Accessory | Rare | Sample Size | With 3+ enemies in reach, gain +12.5 pp crit. |
| Experimental Combat Suit | Armor | Rare | Stress Test | First drop below 60% HP each wave gives 16 energy. |
| Energy Cell | Accessory | Rare | Charge Ramp (redone) | Each attack builds +2% energy gain, up to 8 stacks each wave. |
| Tesseract-Powered Rifle | Weapon | Epic | Overexposed | Every 4th attack shocks highest HP for three 0.24A ticks. |
| Super Soldier Armor | Armor | Epic | Powered Joints (redone) | Hits taken build +4% ATK speed, up to 4 stacks each wave. |
| Super Soldier Serum | Accessory | Legendary | Second Wind Dose | First below 75% HP each wave heals 22.5% and gives +12% ATK speed for 5s. |
| Red Skeleton's Command Coat | Armor | Legendary | Field Directive | First ult each wave gives allies 2.2 energy and +6.6% damage for 7.5s. |
| Tesseract Fragment | Weapon | Mythic | Three Bright Faces (redone) | Each attack builds +12% normal-hit damage, up to 3 stacks each wave. |

**Act 6 · Zapper, Rino**

| Piece | Slot | Rarity | Passive | What it does at X |
|---|---|---|---|---|
| Steel Sledgehammer | Weapon | Rare | Ringing Blow (redone) | Normal crits stun their target for 0.9s. |
| Industrial Helmet | Armor | Rare | Hard-Hat Reflex | First hit taken each wave cuts damage by 20% for 5s. |
| Reinforced Steel Vest | Armor | Rare | Angled Ribs (redone) | Above 75% HP, reflect a third of landed normal-hit damage. |
| Hydraulic Bracers | Accessory | Rare | Pressure Stroke | Every 5th attack sends a 0.6A hit to the highest-HP enemy. |
| Seismic Hammer | Weapon | Epic | Aftershock Step | Every 6th attack adds 0.5A and stuns the next enemy for 0.75s. |
| Zapper's Insulated Suit | Armor | Epic | Ground Fault (redone) | Every 5th hit taken makes its attacker deal 25% less damage for 6s. |
| Zapper's Vibro-Gauntlets | Weapon | Legendary | Counterphase | Every 3rd attack pulses 0.36A at the front and 0.30A at the back. |
| Rino's Horn | Armor | Legendary | Headlong | Every 6th attack hits front for 0.66A and gives +22% ATK speed for 3s. |
| Rino's Armored Exoskeleton | Armor | Mythic | Layered Hide | Reflect 20% of normal hits. Every 3rd hit gives a 6% shield for 8s. |

**Act 7 · Condor, Gravelman, Electric**

| Piece | Slot | Rarity | Passive | What it does at X |
|---|---|---|---|---|
| Shock Baton | Weapon | Rare | Contact Spark | Every 4th attack stuns its target for 0.6s. |
| Insulated Armor | Armor | Rare | Grounded Formation | With 3+ heroes standing, take 7.5% less damage. |
| High-Voltage Capacitor | Accessory | Rare | Peak Charge | First normal crit each wave gives 12.5 energy. |
| Electrical Resistance Boots | Armor | Rare | Rubber Footing | First ult each wave gives 15% normal-hit dodge for 6s. |
| Condor's Flight Helmet | Armor | Epic | First Sighting | Wave start gives +11.25 pp crit for 10s. |
| Gravelman's Sandstone Fist | Weapon | Epic | Grit in the Joint | Every 4th attack adds 0.32A and makes the target take +7% damage for 3s. |
| Condor's Mechanical Wings | Armor | Legendary | Slipstream Roll | Every 4th attack gives +19.2% ATK speed and 12% dodge for 2.5s. |
| Gravelman's Living Sand Core | Accessory | Legendary | Gather the Grains | First below 65% HP each wave heals 20% and gives a 20% shield for 8s. |
| Electric's Lightning Core | Accessory | Mythic | Rolling Blackout (redone) | Normal crits shock all enemies in reach for three 0.24A ticks. |

**Act 8 · Stinger, Enigma, Dr. Squid**

| Piece | Slot | Rarity | Passive | What it does at X |
|---|---|---|---|---|
| Robotic Claw | Weapon | Rare | Grip Check (redone) | First attack each wave slows its target by 25% for 4.5s. |
| Titanium Plating | Armor | Rare | Panel Reset | Every 5th attack gives a 6.25% max HP shield for 8s. |
| Targeting Visor | Accessory | Rare | Tracking Solution | Each attack builds +1 pp crit, up to 8 stacks per wave. |
| Repair Module | Accessory | Rare | Self-Service | Every 4th attack heals 4% max HP. |
| Stinger's Armored Suit | Armor | Epic | Carapace Snap | Every 5th hit taken deals 0.9A back to its attacker in reach. |
| Enigma's Holographic Projector | Accessory | Epic | False Entrance | Wave start gives 22.5% normal-hit dodge for 6s. |
| Stinger's Mechanical Tail | Weapon | Legendary | Nerve Drain (redone) | Crits slow 24% for 6s. Heal 12.5% of normal-hit HP damage to slowed foes. |
| Enigma's Illusion Helmet | Armor | Legendary | Wrong Silhouettes | First ult each wave gives allies 13.2% normal-hit dodge for 3.75s. |
| Dr. Squid's Mechanical Arms | Weapon | Mythic | Four Errands | Every 6th attack sends four 0.45A hits across the enemy line. |

**Act 9 · Hob, Green Imp, Mister Positive, the Symbiote**

| Piece | Slot | Rarity | Passive | What it does at X |
|---|---|---|---|---|
| Oscorp Plasma Rifle | Weapon | Rare | Hot Residue | Every 6th attack burns the front enemy for three 0.24A ticks. |
| Inner Demon Mask | Accessory | Rare | Bared Teeth | At 70% HP or less, gain +12.5 pp crit. |
| Oscorp Experimental Armor | Armor | Rare | Reactive Lining | Every 2nd hit taken heals 2% max HP. |
| Corrupted Energy Crystal | Accessory | Epic | Fault Line | First normal crit each wave hits the highest-HP enemy for 2.25A. |
| Hob's Flaming Sword | Weapon | Epic | Wick Cut | Every 3rd attack burns its target for three 0.18A ticks. |
| Green Imp's Pumpkin Bombs | Weapon | Legendary | Three Mean Grins (redone) | First ult each wave throws three 0.88A bombs at random enemies in reach. |
| Mister Positive's Dark Energy Blade | Weapon | Legendary | Negative Edge | +20 pp normal crit damage. Heal 10% of normal-strike HP damage. |
| Green Imp's Glider | Accessory | Mythic | Pedal Down | First ult each wave refunds 14 energy and gives +32% ATK speed for 6s. |
| Symbiote's Living Armor | Armor | Mythic | Feed and Cling | Heal 15% of normal-strike HP damage. Take 12% less at 60% HP or less. |

**The Mythic abilities**

| Piece | Ability | Word | What it does at X | Cooldown |
|---|---|---|---|---|
| Cowseye's Adamantium Sai | Snap Decision | SHIK–SHIK–SHANK! | Three sai hits at front, lowest HP and back for 2.2A, 3.3A and 4.4A. | 20 s |
| Bosspin's Energy Cane | Protection Racket | TAP—THOOM! | Shield allies for 12% max HP for 6s, then hit enemies in reach for 1.5A. | 20 s |
| Cross Skeleton's Power Gauntlets | Bunker Buster | KRAK-KOOM! | Hit all in reach for 0.5A and stun 1.5s, then hit highest HP for 7.875A. | 25 s |
| Cold Soldier's Bionic Arm | Dead-Stop Piston | CHNK—BAM! | Gain a 15.2% max HP shield for 6s, then hit the front for 7.2A. | 18 s |
| Tesseract Fragment | Blue Room | VZZZ-KLAK! | Hit every visible enemy, including arrivals, for 3.96A. | 30 s |
| Rino's Armored Exoskeleton | Brace for Impact | GRR-CLANK! | Allies take 35% less damage and wearer gains a 40% shield, both for 6s. | 25 s |
| Electric's Lightning Core | Grid Restart | ZIKKA-ZAK! | Allies gain 24 energy and +42% ATK speed for 5s. | 20 s |
| Dr. Squid's Mechanical Arms | Four-Point Lock | CLACK-CLACK! | Four 2.97A claw strikes alternate front and back. | 24 s |
| Green Imp's Glider | Buzzsaw Flyby | VRRREEE! | Glider flyby hits every enemy in reach once for 3.3A. | 20 s |
| Symbiote's Living Armor | Black Graft | SHLORP! | Hit all in reach for 1.8A. Heal self 32% and shield self 20% for 6s. | 20 s |

## New battle mechanics they'd need

What the battle does today (`BattleSim`) covers the effects themselves: extra hits, stuns, heals,
energy, timed shields, team effects. What it can't do yet, by how many pieces need it:

| Mechanic | What it is | Pieces |
|---|---|---|
| **Gear triggers** | Something a piece reacts to: every Nth attack, a crit, a kill, every Nth hit taken, the first drop below a share of HP in a wave, the start of a wave, the wearer's ultimate. Each worn piece keeps its own counter and once-a-wave flags, reset each wave. | 72 |
| **Buffs on one hero** | Attack speed, crit chance, less damage taken or dodge on the wearer for a few seconds. Today's timed buffs are team-wide only. | 13 |
| **Attack add-ons** | More damage on a normal hit, more crit damage, a hit on the enemy behind the target. | 10 |
| **Conditional stats** | A stat while something holds: HP above or below a share, two or three enemies in reach, three heroes standing. | 8 |
| **Enemy debuffs** | Timed on an enemy: it deals less damage (weakened), takes more from every hero (vulnerable) or attacks slower (slowed). | 7 |
| **Wave stacks** | A stat that builds up during a wave (each attack, each hit taken), to a cap, and starts over each wave. | 5 |
| **Damage over time** | Three ticks of burn, shock or poison on an enemy, a half second apart. | 4 |
| **Lifesteal** | The wearer heals a share of the damage its normal hits do. | 3 |
| **Thorns** | A share of the damage the wearer takes goes back at the attacker. | 2 |
| **Ability squares** | A cooldown for each worn Mythic piece, its square above the hero's card, tapping it (a new request to the server), AUTO firing it, and the ten abilities' rules. | 10 |

Also needed, though they aren't new effects:
- **Gear's team effects on timers of their own,** as the pet's are, so a hero's ultimate or the pet
  ending its effect doesn't end the gear's (Red Skeleton's Command Coat, Enigma's Illusion Helmet,
  and Rino's and Electric's abilities).
- **Showing it:** battle events for a passive firing and for an ability's square, scene and markers;
  the gear picker's PASSIVE and ABILITY lines at the piece's grade (Codex's "Menu" lines) in place
  of COMING SOON.
- **Art:** the passive cues and ability scenes describe effect pieces (rings, sparks, tendrils,
  pumpkins in flight). The item sheets only have the nine pieces per act. At build time the pieces
  can come from heroes' and pets' sheets, Claude can draw simple stand-ins (as for the plain egg), or
  the owner can draw them.

## For the owner

**The question: build them, and in what batches?**

Claude's proposal is to build by mechanic rather than by act, because 55 of the 81 passives need only
the first few mechanics:

1. **Passives, part 1:** gear triggers, buffs on one hero, conditional stats, gear's own team
   timers, the battle events and the gear picker's text. That makes **55 passives** work.
2. **Passives, part 2:** attack add-ons, enemy debuffs, damage over time, wave stacks, lifesteal
   and thorns: the **other 26**.
3. **Abilities on the server and the HUD:** the cooldowns, the squares, tapping, AUTO, and the ten
   abilities' rules, tested headless.
4. **Ability scenes on screen,** five at a time (two batches), once their effect art is settled.

Each batch would end like the pets' steps: lint, a Studio test on the test save (it owns every piece
at every grade) and a write-up in `docs/PLAN.md`. Other ways to go: by act (acts 1 to 3 first, as
story mode will drop them; slower to start, since act 1 alone needs most of the mechanics), or the
passives now and the abilities after story mode.

**Also open** (Claude's proposal holds unless the owner says otherwise):
- **One square per Mythic piece** (Codex's proposal), so a hero wearing a Mythic weapon, armor and
  accessory has three squares above its card. The other way: one ability per hero, from its Mythic
  weapon, or the one the player picks.
- **How strong passives are:** as strong as the piece's stats, so a piece is worth about twice its
  stats. The balance pass can scale every passive by one factor.
- **The ability scenes' effect pieces** (see "Art" above).

## Codex's answer

**The follow-up.** The first answer reused a few passives with only the count or the number changed
(Tommy Gun and Mercenary Assault Rifle were both "every Nth attack, 0.6A on the back enemy"), and
three Mythic passives were all "every Nth attack: energy and a hit". Claude sent those back
(`build/codex-gear-fix-brief.md`). The redesigned pieces are swapped in below and marked; Part D is
the follow-up's.

## Part A · Shared rules

- All values are at X. Multiply each scalable amount by `0.5 + 0.5 × quality`. Scale the bonus, reduction, or chance itself. For example, a 20% damage cut becomes 10% at quality 0. `A` is the wearer’s attack, including gear, at the relevant hit or effect application. `pp` means percentage points. Healing and shields use the recipient’s max HP.
- **Targets and triggers.** Enemies *in reach* have joined combat. *Visible* also includes arrivals. Front and back follow line order, and most or least HP means current absolute HP, with ties broken front to back. “Next behind” requires a second living enemy behind the original target in the line. A bonus *on the target* is part of the original contact. Separately listed hits pick at their own contact beats.
- **Proc order.** Count connected normal attacks and landed enemy normal hits, including hits fully absorbed by a shield. Misses count for neither. Hit-taken rewards apply after the triggering hit, and HP thresholds require the wearer to survive the crossing. Normal kills are credited to the normal strike itself. Gear follow-ups, reflected damage and ticks neither grant normal-attack energy nor trigger another gear proc. A crit-triggered bonus on the original contact uses that contact’s crit roll. Separate passive damage has no crit roll. Ability hits roll crit independently.
- **Timers and stacking.** Counters, stacks and once-per-wave flags reset on wave start. Timed effects can carry into the next wave and tick on the combat clock, which pauses through breaks and ultimate cut-ins. Reapplying the same timed buff or debuff from one item refreshes it. Shields and damage-over-time applications retain their own amounts and timers. Same-item team effects or vulnerabilities use the strongest active copy on each recipient. Different sources retain independent timers. Stuns keep the longer remaining duration, with the listed duration halved on bosses.
- **Mythic squares.** One square per equipped Mythic piece above the wearer’s card. Each starts on its full cooldown and follows the proposed combat clock, including the pause while its wearer is down. In MANUAL, a valid tap casts a ready move. In AUTO, a ready move waits for its listed opportunity. A single wearer plays one gear scene at a time. If several are ready in AUTO, use Weapon, Armor, then Accessory order. Server contact beats drive the effects, and unresolved beats are canceled if the wearer falls or the wave ends. Keep the camera and regular battle rhythm steady during the 1–2 s scene.

## Part B · The 81 passives

### Act 1 · Cowseye

#### 1. Baseball Bat · Weapon · Rare
**Sweet Spot.** Every 4th normal attack deals an extra 0.4A to its target.
- **Menu:** Every 4th attack deals +0.4A.
- **Grade:** 0.4A scales. The 4-attack count stays fixed.
- **Budget:** `3 × 0.4A / 0.12A` = **10 of 10**.
- **Blocks:** N1, N7.
- **Fits:** The broad wooden barrel gives Cowseye’s street crew a clean spot to aim for.
- **Cue:** A pale wood-grain star cracks across the hit.

#### 2. Brass Knuckles · Weapon · Rare
**Double Tap.** Every 3rd normal attack sends two 0.15A follow-up hits at the front enemy in reach.
- **Menu:** Every 3rd attack adds two 0.15A hits at the front.
- **Grade:** 0.15A per hit scales. The 3-attack count and two hits stay fixed.
- **Budget:** `4 × 2 × 0.15A / 0.12A` = **10 of 10**.
- **Blocks:** B2, N1.
- **Fits:** The four gold finger rings turn a Cowseye street punch into a quick double knock.
- **Cue:** Two brass crescents land a beat apart.

#### 3. Street Fighter Jacket · Armor · Rare
**Sleeves Up.** The first time each wave the wearer drops below 70% HP, it gains 20% attack speed for 8 s.
- **Menu:** First drop below 70% HP each wave gives +20% ATK speed for 8s.
- **Grade:** 20% haste scales. The 70% threshold, 8 s and wave limit stay fixed.
- **Budget:** `20% × (0.75 × 8/15) / 0.8%` = **10 of 10**, assuming the full window on 75% of front-bruiser waves.
- **Blocks:** N1, N2.
- **Fits:** The brown-trimmed cuffs mark the moment a Cowseye street fighter gets serious.
- **Cue:** Two brown cuff flashes snap up the forearms.

#### 4. Gang Bandana · Accessory · Rare
**Street Cred.** Each normal-attack kill gives the wearer 8 energy.
- **Menu:** Normal-attack kills give 8 energy.
- **Grade:** 8 energy scales. The kill condition stays fixed.
- **Budget:** `1.25 credited kills × 8` = **10 of 10**.
- **Blocks:** B5, N1.
- **Fits:** The conspicuous red knot gives Cowseye’s gang a visible reward for claiming the finish.
- **Cue:** The knot flicks and a red pip jumps to the energy bar.

#### 5. Reinforced Crowbar · Weapon · Epic
**Pry Open.** Every 4th normal attack adds 0.24A to its target and weakens that target’s damage dealt by 15% for 4 s if it survives.
- **Menu:** Every 4th attack adds 0.24A and weakens the target by 15% for 4s.
- **Grade:** 0.24A and 15% weakening scale. The 4-attack count and 4 s stay fixed.
- **Budget:** `3 × 0.24A / 0.12A + 15% × 0.36 / 0.6%` = **15 of 15**. The mark covers 60% of the incoming damage window, and marked foes supply 60% of front-wearer damage in those windows.
- **Blocks:** N1, N3, N7.
- **Fits:** The hooked silver head and red grip give Cowseye’s crew the leverage to spoil a counterpunch.
- **Cue:** A hooked arc pulls a downward chevron off the enemy’s guard.

#### 6. Vigilante Vest · Armor · Epic
**Plate Catch.** Every 4th landed hit taken gives the wearer a shield worth 7.5% max HP for 6 s.
- **Menu:** Every 4th hit taken gives a 7.5% max HP shield for 6s.
- **Grade:** 7.5% shield scales. The 4-hit count and 6 s stay fixed.
- **Budget:** `2 × 7.5` = **15 of 15**, at 10 front-hero hits with both small shields absorbed.
- **Blocks:** B6, N1.
- **Fits:** The black chest plates and red tabs look like Cowseye’s crew can lock a fresh plate into place under fire.
- **Cue:** One chest tile flips up with a red latch flash.

#### 7. Cowseye's Throwing Cards · Weapon · Legendary
**Marked Deck.** Every 3rd normal attack sends a 0.42A card at the back enemy in reach, then a 0.24A card at the enemy in reach with the least HP.
- **Menu:** Every 3rd attack throws 0.42A at the back, then 0.24A at lowest HP.
- **Grade:** Both damage multipliers scale. The 3-attack count, two cards and target order stay fixed.
- **Budget:** `4 × (0.42A + 0.24A) / 0.12A` = **22 of 22**. Both cards can strike the same enemy.
- **Blocks:** B2, N1.
- **Fits:** The bullseye card leads the throw and the suit card follows wherever Cowseye spots a finish.
- **Cue:** The bullseye sails long, then a red diamond skips low.

#### 8. Cowseye's Mask · Armor · Legendary
**Center the Sight.** On the wearer’s first normal crit each wave, it gains 15 pp crit chance and takes 21.6% less damage for 6 s.
- **Menu:** First crit each wave gives +15 pp crit and 21.6% damage cut for 6s.
- **Grade:** 15 pp and 21.6% scale. The first-crit limit and 6 s stay fixed.
- **Budget:** `(15/0.5 + 21.6/0.6) × 5/15` = **22 of 22**, with 5 effective seconds per wave at roughly 20% opening crit chance.
- **Blocks:** N1, N2.
- **Fits:** The white brow ring and narrow eyes show Cowseye settling into aim under pressure.
- **Cue:** The brow ring contracts once and the eye slits light up.

#### 9. Cowseye's Adamantium Sai · Weapon · Mythic
**Catch and Split.** Every 3rd normal attack adds 0.6A to its target and sends a 0.375A side-prong hit to the next enemy behind it.
- **Menu:** Every 3rd attack adds 0.6A and forks for 0.375A behind.
- **Grade:** Both damage multipliers scale. The 3-attack count and one secondary target stay fixed.
- **Budget:** `4 × (0.6A + 0.375A × 0.8) / 0.12A` = **30 of 30**, with a second enemy available on 80% of these strikes.
- **Blocks:** B2, N1, N7.
- **Fits:** The long center blade and hooked side prongs give Cowseye two attack lines in one motion.
- **Cue:** A red bullseye forks into one straight slash and one hooked slash.

### Act 2 · Bosspin

#### 1. Tommy Gun · Weapon · Rare
**Long Burst.** Every 6th normal attack deals a separate 0.6A hit to the back enemy in reach.
- **Menu:** Every 6th attack sends a 0.6A hit to the back enemy.
- **Grade:** 0.6A scales. The 6-attack count stays fixed.
- **Budget:** `2 × 0.6A / 0.12A` = **10 of 10**.
- **Blocks:** B2, N1.
- **Fits:** The drum magazine gives Bosspin’s gunner a burst long enough to reach the rear of the line.
- **Cue:** A string of amber dashes runs to the back.

#### 2. Mafia Suit · Armor · Rare
**Keep It Buttoned.** While above 70% HP, the wearer takes 8% less damage.
- **Menu:** Above 70% HP, take 8% less damage.
- **Grade:** 8% damage cut scales. The 70% threshold stays fixed.
- **Budget:** `8% × 0.75 / 0.6%` = **10 of 10**, with 75% of incoming damage arriving above the threshold.
- **Blocks:** B1, N8.
- **Fits:** The immaculate pinstripes and red tie suit a Bosspin lieutenant who keeps his composure through the opening exchange.
- **Cue:** A tight pinstripe shimmer marks protected hits.

#### 3. Golden Watch · Accessory · Rare
**On the Minute.** At wave start, the wearer gains 12% attack speed for 10 s.
- **Menu:** Wave start gives +12% ATK speed for 10s.
- **Grade:** 12% haste scales. The 10 s and wave-start trigger stay fixed.
- **Budget:** `12% × 10/15 / 0.8%` = **10 of 10**.
- **Blocks:** N1, N2.
- **Fits:** The white dial and gold band let Bosspin’s crew start every job on his clock.
- **Cue:** The gold second hand snaps forward at the opening bell.

#### 4. Bodyguard Vest · Armor · Rare
**Under the Jacket.** The first time each wave the wearer drops below 75% HP, it gains a 12.5% max HP shield for 8 s.
- **Menu:** First drop below 75% HP each wave gives a 12.5% shield for 8s.
- **Grade:** 12.5% shield scales. The 75% threshold, 8 s and wave limit stay fixed.
- **Budget:** `12.5 × 0.8` = **10 of 10**, with 80% effective front-wave activation and absorption.
- **Blocks:** B6, N1.
- **Fits:** The squared panel and shoulder buckles hide Bosspin’s bodyguard’s second line of protection.
- **Cue:** A dark blue panel locks over the wearer’s chest.

#### 5. Enforcer's Knuckles · Weapon · Epic
**Hard Warning.** Every 4th normal attack adds 0.4A to its target and stuns it for 0.3 s if it survives.
- **Menu:** Every 4th attack adds 0.4A and stuns for 0.3s.
- **Grade:** 0.4A and 0.3 s stun scale. The 4-attack count stays fixed.
- **Budget:** `3 × (0.4A + 0.3 × ⅔A) / 0.12A` = **15 of 15** on regular enemies.
- **Blocks:** B3, N1, N7.
- **Fits:** The red grip and heavy gold rim give Bosspin’s enforcer a punch that stops the reply.
- **Cue:** A red knuckle print briefly pins the enemy’s pose.

#### 6. Syndicate Signet Ring · Accessory · Epic
**Next in Line.** After a normal-attack kill, the wearer deals 1.44A to the surviving enemy in reach with the least HP.
- **Menu:** Normal kills send a 1.44A hit to the lowest-HP survivor.
- **Grade:** 1.44A scales. The kill condition and target rule stay fixed.
- **Budget:** `1.25 eligible kills × 1.44A / 0.12A` = **15 of 15**, counting only kills with a survivor in reach.
- **Blocks:** B2, N1.
- **Fits:** The little gold crown makes Bosspin’s next target look like an order stamped by the syndicate.
- **Cue:** A crown seal drops on the next target and cracks.

#### 7. Bosspin's White Suit · Armor · Legendary
**Untouchable Entrance.** At wave start, the wearer gains a 13% max HP shield for 10 s and takes 10.8% less damage for 7.5 s.
- **Menu:** Wave start gives a 13% shield for 10s and a 10.8% cut for 7.5s.
- **Grade:** 13% shield and 10.8% damage cut scale. Both durations and the wave-start trigger stay fixed.
- **Budget:** `13 + 10.8% × 0.5 / 0.6%` = **22 of 22**, with the shield spent and half of incoming damage covered by the cut on the front hero.
- **Blocks:** B6, N1, N2.
- **Fits:** The white lapels and purple waistcoat give Bosspin an opening beat where the room seems to make way for him.
- **Cue:** White lapels flare into a brief purple-edged outline.

#### 8. Bosspin's Diamond Ring · Accessory · Legendary
**Diamond Due.** On the wearer’s first ultimate each wave, it gains an 11% max HP shield for 8 s and deals 1.32A to the enemy in reach with the most HP.
- **Menu:** First ult each wave gives an 11% shield for 8s and hits top HP for 1.32A.
- **Grade:** 11% shield and 1.32A scale. The 8 s and wave limit stay fixed.
- **Budget:** `11 + 1.32A / 0.12A` = **22 of 22**, with one valid ultimate and a spent shield on a pressured wearer.
- **Blocks:** B2, B6, N1.
- **Fits:** The oversized blue-white diamond lets Bosspin put his wealth behind the biggest threat in the room.
- **Cue:** One blue facet guards the wearer as a second flashes on the target.

#### 9. Bosspin's Energy Cane · Weapon · Mythic
**Collect on Contact.** Every 4th normal attack gives the wearer 6 energy and sends a 0.48A hit at the front enemy in reach.
- **Menu:** Every 4th attack gives 6 energy and hits the front for 0.48A.
- **Grade:** 6 energy and 0.48A scale. The 4-attack count stays fixed.
- **Budget:** `3 × 6 + 3 × 0.48A / 0.12A` = **30 of 30**.
- **Blocks:** B2, B5, N1.
- **Fits:** The purple gem on Bosspin’s gold-tipped cane lights as it collects and hands out punishment.
- **Cue:** A gold tap sends a purple pulse forward and a pip back.

### Act 3 · Cross Skeleton

#### 1. Combat Knife · Weapon · Rare
**Find the Seam.** A normal crit deals an extra 0.6A to its target.
- **Menu:** Normal crits deal +0.6A.
- **Grade:** 0.6A scales. The crit trigger stays fixed.
- **Budget:** `2 crits × 0.6A / 0.12A` = **10 of 10**.
- **Blocks:** N1, N7.
- **Fits:** The fine silver point and olive grip fit a Cross Skeleton mercenary slipping a blade into a gap.
- **Cue:** A thin white nick appears through the crit flash.

#### 2. Tactical Helmet · Armor · Rare
**Comms Check.** Every 2nd landed hit taken gives the wearer 2 energy.
- **Menu:** Every 2nd hit taken gives 2 energy.
- **Grade:** 2 energy scales. The 2-hit count stays fixed.
- **Budget:** `5 × 2` = **10 of 10** at 10 front-hero hits.
- **Blocks:** B5, N1.
- **Fits:** The helmet’s side mount reads as a Cross Skeleton comms unit checking in under fire.
- **Cue:** A green square blinks at the temple and feeds the energy bar.

#### 3. Riot Shield · Accessory · Rare
**Visor Down.** At wave start, the wearer gains a 10% max HP shield for 8 s.
- **Menu:** Wave start gives a 10% max HP shield for 8s.
- **Grade:** 10% shield scales. The 8 s and wave-start trigger stay fixed.
- **Budget:** `1 × 10` = **10 of 10**, assuming a front hero spends the opening shield.
- **Blocks:** B6, N1.
- **Fits:** The narrow blue viewport and bolted face make this Cross Skeleton kit an obvious opening brace.
- **Cue:** A blue horizontal slit drops behind a black plate.

#### 4. Combat Medic Pouch · Accessory · Rare
**Field Dressing.** The first time each wave the wearer drops below 80% HP, it heals for 12.5% max HP.
- **Menu:** First drop below 80% HP each wave heals 12.5% max HP.
- **Grade:** 12.5% healing scales. The 80% threshold and wave limit stay fixed.
- **Budget:** `12.5 × 0.8` = **10 of 10**, assuming a qualifying injury on 80% of reference waves.
- **Blocks:** B4, N1.
- **Fits:** The white cross and quick-release buckles make the mercenary pouch read as an immediate patch job.
- **Cue:** The buckle opens and a white cross pops at the waist.

#### 5. Mercenary Assault Rifle · Weapon · Epic
**Replaces:** Covering Fire

**Suppressing Order.** On the wearer’s first normal-attack kill each wave, every enemy in reach deals 30% less damage for 6 s.
- **Menu:** First normal kill each wave makes enemies in reach deal 30% less for 6s.
- **Grade:** The 30% weakening scales. The kill condition, wave limit and 6 s stay fixed.
- **Budget:** `30% × 0.75 × (6/15) / 0.6%` = **15 of 15**, assuming a qualifying kill on 75% of waves and 6 effective seconds of reduced front-hero pressure on those waves.
- **Blocks:** N1, N3.
- **Fits:** The olive handguard and blue optic suit a Cross Skeleton rifleman who pins the line as soon as the first target falls.
- **Cue:** A low fan of tracer lines puts a dim downward chevron on each enemy.
- *Redesigned in the follow-up (see "Codex's answer" above).*

#### 6. Reinforced Tactical Armor · Armor · Epic
**Overlapping Plates.** Every 3rd landed hit taken gives the wearer 18% damage reduction for 4 s.
- **Menu:** Every 3rd hit taken cuts damage by 18% for 4s.
- **Grade:** 18% damage cut scales. The 3-hit count and 4 s stay fixed.
- **Budget:** `18% × 5/10 / 0.6%` = **15 of 15**, assuming the windows cover five subsequent hits on the front hero.
- **Blocks:** N1, N2.
- **Fits:** The olive shoulder plates tuck over the black ribs as Cross Skeleton’s heavy kit braces for another volley.
- **Cue:** The shoulder plates close with two olive ticks.

#### 7. Cross Skeleton's Skull Mask · Accessory · Legendary
**Last Rites.** On the wearer’s first ultimate each wave, it gives itself 10 energy and deals 1.44A to the back enemy in reach.
- **Menu:** First ult each wave refunds 10 energy and hits the back for 1.44A.
- **Grade:** 10 energy and 1.44A scale. The wave limit and target rule stay fixed.
- **Budget:** `10 + 1.44A / 0.12A` = **22 of 22**, with one valid ultimate.
- **Blocks:** B2, B5, N1.
- **Fits:** The stark white jaw gives Cross Skeleton a final warning for anyone hiding at the rear.
- **Cue:** White teeth snap shut at the back as an energy pip returns.

#### 8. Cross Skeleton's Exoskeleton · Armor · Legendary
**Load-Bearing Frame.** Each landed hit taken adds a stack of 4.4% damage reduction for subsequent hits. Up to 4 stacks, reset each wave.
- **Menu:** Hits taken build 4.4% damage cut per stack, up to 4 each wave.
- **Grade:** 4.4% per stack scales. The 4-stack cap and reset stay fixed.
- **Budget:** `4.4% × 3 average prior stacks / 0.6%` = **22 of 22** over 10 front-hero hits.
- **Blocks:** B1, N1, N9.
- **Fits:** The crossbones chest and exposed gold struts look built to lock tighter as Cross Skeleton absorbs punishment.
- **Cue:** A gold strut lights on each build step.

#### 9. Cross Skeleton's Power Gauntlets · Weapon · Mythic
**Redline Punch.** Every 4th normal attack sends a 0.8A hit at the enemy in reach with the most HP and stuns that enemy for 0.6 s if it survives.
- **Menu:** Every 4th attack hits highest HP for 0.8A and stuns for 0.6s.
- **Grade:** 0.8A and 0.6 s stun scale. The 4-attack count stays fixed.
- **Budget:** `3 × (0.8A + 0.6 × ⅔A) / 0.12A` = **30 of 30** on regular enemies.
- **Blocks:** B2, B3, N1.
- **Fits:** The red readouts and broad silver knuckles point Cross Skeleton’s strongest punch at the toughest target.
- **Cue:** The wrist display hits red before a square impact freezes the target.

### Act 4 · Jobmaster, Cold Soldier

#### 1. HYDRA Rifle · Weapon · Rare
**Replaces:** Through-Line

**Tracer Paint.** The wearer’s first connected normal attack each wave marks its target for 4 s. The marked enemy takes 12% more damage from all heroes.
- **Menu:** First attack each wave makes its target take 12% more damage for 4s.
- **Grade:** The 12% vulnerability scales. The first-attack limit and 4 s stay fixed.
- **Budget:** `12% × 10A / 0.12A` = **10 of 10**, assuming 10A of team damage reaches the marked enemy after the opening contact.
- **Blocks:** N1, N3.
- **Fits:** The narrow barrel and yellow vents make the HYDRA rifle’s first shot a visible aiming signal for the squad.
- **Cue:** A yellow tracer leaves a striped reticle on the target.
- *Redesigned in the follow-up (see "Codex's answer" above).*

#### 2. HYDRA Combat Helmet · Armor · Rare
**Crowd Drill.** While at least two enemies are in reach, the wearer takes 10% less damage.
- **Menu:** With 2+ enemies in reach, take 10% less damage.
- **Grade:** 10% damage cut scales. The two-enemy threshold stays fixed.
- **Budget:** `10% × 0.6 / 0.6%` = **10 of 10**, with 60% of incoming damage arriving during multi-enemy pressure.
- **Blocks:** B1, N8.
- **Fits:** The paired yellow eye slits make the helmet feel like HYDRA kit for tracking a crowded engagement.
- **Cue:** Both slits blink together as the second enemy joins.

#### 3. HYDRA Battle Vest · Armor · Rare
**Rally Plate.** On the wearer’s first ultimate each wave, it gains a 10% max HP shield for 12 s.
- **Menu:** First ult each wave gives a 10% max HP shield for 12s.
- **Grade:** 10% shield scales. The 12 s and wave limit stay fixed.
- **Budget:** `1 × 10` = **10 of 10**, with one ultimate and the resulting shield absorbed on the front hero.
- **Blocks:** B6, N1.
- **Fits:** The yellow chest chevron lights when the HYDRA wearer commits to its big move.
- **Cue:** The chest chevron unfolds into a green plate.

#### 4. Officer's Insignia · Accessory · Rare
**Opening Order.** At wave start, the wearer gains 10 energy.
- **Menu:** Wave start gives 10 energy.
- **Grade:** 10 energy scales. The wave-start trigger stays fixed.
- **Budget:** `1 × 10` = **10 of 10** before the energy cap.
- **Blocks:** B5, N1.
- **Fits:** The gold rank tab and HYDRA seal make the opening charge feel like an officer’s signal.
- **Cue:** The insignia stamps gold and sends one pip to the card.

#### 5. HYDRA Heavy Cannon · Weapon · Epic
**Bore Charge.** Every 6th normal attack deals an extra 0.9A to its target.
- **Menu:** Every 6th attack deals +0.9A.
- **Grade:** 0.9A scales. The 6-attack count stays fixed.
- **Budget:** `2 × 0.9A / 0.12A` = **15 of 15**.
- **Blocks:** N1, N7.
- **Fits:** The wide round muzzle and yellow side rails give HYDRA a visibly heavier periodic shot.
- **Cue:** A round yellow muzzle flash kicks back into the wearer’s hands.

#### 6. Jobmaster's Sword · Weapon · Epic
**Practice Cut.** Every 3rd normal attack sends a 0.45A follow-up at the enemy in reach with the least HP.
- **Menu:** Every 3rd attack adds a 0.45A cut at the lowest-HP enemy.
- **Grade:** 0.45A scales. The 3-attack count stays fixed.
- **Budget:** `4 × 0.45A / 0.12A` = **15 of 15**.
- **Blocks:** B2, N1.
- **Fits:** Jobmaster’s straight silver blade and tidy gold guard suit a practiced cut at the first exposed opening.
- **Cue:** A short blue-and-silver diagonal picks out the weakest enemy.

#### 7. Jobmaster's Shield · Accessory · Legendary
**Count the Blows.** Every 4th landed hit taken gives the wearer 6 energy and a 5% max HP shield for 6 s.
- **Menu:** Every 4th hit taken gives 6 energy and a 5% shield for 6s.
- **Grade:** 6 energy and 5% shield scale. The 4-hit count and 6 s stay fixed.
- **Budget:** `2 × (6 + 5)` = **22 of 22**, at 10 front-hero hits with both shields spent.
- **Blocks:** B5, B6, N1.
- **Fits:** The gold-rimmed skull disk lets Jobmaster turn a read on enemy timing into protection and charge.
- **Cue:** A rim stud lights, then a gold ring snaps outward.

#### 8. Cold Soldier's Mask · Accessory · Legendary
**Measured Breathing.** Above 70% HP, the wearer gains 10 pp crit chance. At or below 70% HP, it gains 24% attack speed.
- **Menu:** Above 70% HP, +10 pp crit. At 70% or less, +24% ATK speed.
- **Grade:** 10 pp and 24% haste scale. The 70% breakpoint stays fixed.
- **Budget:** `10 × 0.8 / 0.5 + 24 × 0.2 / 0.8` = **22 of 22**, with an 80/20 split between steady aim and the low-HP window.
- **Blocks:** B1, N8.
- **Fits:** Cold Soldier’s black respirator gives a concrete cue for a shift from patient aim to fast breathing.
- **Cue:** A slow gray breath changes to paired short puffs.

#### 9. Cold Soldier's Bionic Arm · Weapon · Mythic
**Replaces:** Servo Kickback

**Servo Breaker.** The first time each wave the wearer survives dropping below 60% HP, the arm discharges a 2.4A hit into every enemy in reach.
- **Menu:** First drop below 60% HP each wave hits all enemies in reach for 2.4A.
- **Grade:** The 2.4A multiplier scales. The 60% threshold and wave limit stay fixed.
- **Budget:** `0.625 × 2.4 enemies × 2.4A / 0.12A` = **30 of 30**, assuming a surviving crossing on five in eight front-wearer waves and 2.4 targets in reach at discharge.
- **Blocks:** B2, N1.
- **Fits:** Cold Soldier’s silver segments lock under pressure, then kick outward together around the red shoulder star.
- **Cue:** The red star flashes and a silver pressure ring snaps out from the elbow.
- *Redesigned in the follow-up (see "Codex's answer" above).*

### Act 5 · Red Skeleton

#### 1. HYDRA Energy Pistol · Weapon · Rare
**Return Current.** Every 3rd normal attack gives the wearer 2.5 energy.
- **Menu:** Every 3rd attack gives 2.5 energy.
- **Grade:** 2.5 energy scales. The 3-attack count stays fixed.
- **Budget:** `4 × 2.5` = **10 of 10**.
- **Blocks:** B5, N1.
- **Fits:** The three bright cyan cells look like a pistol circuit Red Skeleton’s technicians can feed back into the wearer.
- **Cue:** Three cyan cells blink and a small spark runs back up the arm.

#### 2. Scientist's Goggles · Accessory · Rare
**Sample Size.** While at least three enemies are in reach, the wearer gains 12.5 pp crit chance.
- **Menu:** With 3+ enemies in reach, gain +12.5 pp crit.
- **Grade:** 12.5 pp scales. The three-enemy threshold stays fixed.
- **Budget:** `12.5 × 0.4 / 0.5` = **10 of 10**, assuming 40% of swings meet the threshold.
- **Blocks:** B1, N8.
- **Fits:** The twin blue lenses make Red Skeleton’s scientist look more certain of the weak point once the field fills up.
- **Cue:** Three blue focus dots sharpen into one.

#### 3. Experimental Combat Suit · Armor · Rare
**Stress Test.** The first time each wave the wearer drops below 60% HP, it gains 16 energy.
- **Menu:** First drop below 60% HP each wave gives 16 energy.
- **Grade:** 16 energy scales. The 60% threshold and wave limit stay fixed.
- **Budget:** `16 × 0.625` = **10 of 10**, with a surviving threshold crossing on about five in eight front-hero waves.
- **Blocks:** B5, N1.
- **Fits:** The blue chest node and branching wires let Red Skeleton’s test suit turn a bad hit into data and charge.
- **Cue:** Cyan charge runs inward from both sides of the chest.

#### 4. Energy Cell · Accessory · Rare
**Replaces:** Reserve Cycle

**Charge Ramp.** After each connected normal attack, the Cell gains one stack of +2% energy gain for the wearer, up to 8. The new stack applies after the triggering attack’s energy gain. Stacks reset each wave.
- **Menu:** Each attack builds +2% energy gain, up to 8 stacks each wave.
- **Grade:** The +2% energy gain per stack scales. The 8-stack cap and wave reset stay fixed.
- **Budget:** `2% × 5 average prior stacks × 100 energy` = **10 of 10**, using the 12-attack wave and assuming ordinary energy income is spread through it.
- **Blocks:** B1, N1, N9.
- **Fits:** The cyan column in Red Skeleton’s capped cylinder visibly fills and feeds more power back on later contacts.
- **Cue:** One more cyan segment lights after each attack until the tube is full.
- *Redesigned in the follow-up (see "Codex's answer" above).*

#### 5. Tesseract-Powered Rifle · Weapon · Epic
**Overexposed.** Every 4th normal attack shocks the enemy in reach with the most HP for three 0.24A ticks at 0.5, 1 and 1.5 s.
- **Menu:** Every 4th attack shocks highest HP for three 0.24A ticks.
- **Grade:** 0.24A per tick scales. The 4-attack count, three ticks and timing stay fixed.
- **Budget:** `3 × 3 × 0.24A × ⅚ / 0.12A` = **15 of 15**, with five in six ticks landing.
- **Blocks:** B2, N1, N4.
- **Fits:** The bright rectangular chamber puts Red Skeleton’s cube energy inside the toughest target where it can keep arcing.
- **Cue:** Three square blue sparks snap inside the enemy silhouette.

#### 6. Super Soldier Armor · Armor · Epic
**Replaces:** Chest Reserve

**Powered Joints.** Each landed normal hit taken adds a stack of +4% attack speed, up to 4 stacks. Stacks reset each wave.
- **Menu:** Hits taken build +4% ATK speed, up to 4 stacks each wave.
- **Grade:** The +4% attack speed per stack scales. The 4-stack cap and wave reset stay fixed.
- **Budget:** `4% × 3 average stacks during attacks / 0.8%` = **15 of 15**, assuming 10 incoming hits on a front hero and an average of three active stacks during its attack windows.
- **Blocks:** B1, N1, N9.
- **Fits:** The gold chest yoke and recessed cyan core make Red Skeleton’s heavy prototype look like its powered joints wake up under fire.
- **Cue:** Four small cyan lights come on beneath the gold yoke as the armor takes hits.
- *Redesigned in the follow-up (see "Codex's answer" above).*

#### 7. Super Soldier Serum · Accessory · Legendary
**Second Wind Dose.** The first time each wave the wearer drops below 75% HP, it heals for 22.5% max HP and gains 12% attack speed for 5 s.
- **Menu:** First below 75% HP each wave heals 22.5% and gives +12% ATK speed for 5s.
- **Grade:** 22.5% healing and 12% haste scale. The 75% threshold, 5 s and wave limit stay fixed.
- **Budget:** `0.8 × (22.5 + 12 × 5/15 / 0.8)` = **22 of 22**, with 80% qualifying front waves.
- **Blocks:** B4, N1, N2.
- **Fits:** The labeled blue vial gives Red Skeleton’s wearer a visible dose that restores footing and speeds up the next exchange.
- **Cue:** Blue bubbles rise through the body as the stance snaps upright.

#### 8. Red Skeleton's Command Coat · Armor · Legendary
**Field Directive.** On the wearer’s first ultimate each wave, all living heroes gain 2.2 energy and deal 6.6% more damage for 7.5 s.
- **Menu:** First ult each wave gives allies 2.2 energy and +6.6% damage for 7.5s.
- **Grade:** 2.2 energy and 6.6% damage bonus scale. The 7.5 s and wave limit stay fixed.
- **Budget:** `4 × (2.2 + 6.6 × 7.5/15)` = **22 of 22** with four living heroes.
- **Blocks:** B5, B7, N1.
- **Fits:** The red lapels, medals and gold epaulettes turn Red Skeleton’s own attack into a directive for the line.
- **Cue:** Four small red chevrons snap into formation over the heroes.

#### 9. Tesseract Fragment · Weapon · Mythic
**Replaces:** Opposite Faces

**Three Bright Faces.** Each connected normal attack lights one face of the Fragment, up to 3 per wave. Each lit face adds 12% of the wearer’s attack to subsequent normal strikes.
- **Menu:** Each attack builds +12% normal-hit damage, up to 3 stacks each wave.
- **Grade:** The 12% bonus per face scales. The 3-face cap and wave reset stay fixed.
- **Budget:** `(0 + 1 + 2 + 9 × 3) × 0.12A / 0.12A` = **30 of 30** over 12 attacks. The bonus belongs to the normal strike itself.
- **Blocks:** N1, N7, N9.
- **Fits:** The three visible planes of Red Skeleton’s broken cube light one at a time until the Fragment is fully aligned.
- **Cue:** Three blue faces illuminate in sequence, then flash together on each strike.
- *Redesigned in the follow-up (see "Codex's answer" above).*

### Act 6 · Zapper, Rino

#### 1. Steel Sledgehammer · Weapon · Rare
**Replaces:** Bell Ringer

**Ringing Blow.** A normal crit stuns its target for 0.9 s if the enemy survives the attack.
- **Menu:** Normal crits stun their target for 0.9s.
- **Grade:** The 0.9 s stun scales. The normal-crit trigger and boss duration rule stay fixed.
- **Budget:** `2 crits × 0.9 × ⅔A / 0.12A` = **10 of 10** on regular enemies.
- **Blocks:** B3, N1.
- **Fits:** The blunt rectangular head in Rino’s workshop kit rings hardest when the wearer connects cleanly.
- **Cue:** A square impact leaves a single gray halo on the target.
- *Redesigned in the follow-up (see "Codex's answer" above).*

#### 2. Industrial Helmet · Armor · Rare
**Hard-Hat Reflex.** The first landed hit taken each wave gives the wearer 20% damage reduction for 5 s.
- **Menu:** First hit taken each wave cuts damage by 20% for 5s.
- **Grade:** 20% damage cut scales. The 5 s and wave limit stay fixed.
- **Budget:** `20% × 3/10 / 0.6%` = **10 of 10**, assuming three subsequent front-hero hits in the window.
- **Blocks:** N1, N2.
- **Fits:** The yellow hard hat and chin strap suit a Rino crew member who braces as soon as the first impact lands.
- **Cue:** The strap snaps taut and the yellow brim flashes.

#### 3. Reinforced Steel Vest · Armor · Rare
**Replaces:** Spare Slat

**Angled Ribs.** While above 75% HP before contact, the wearer reflects one-third of landed enemy normal-hit damage back to the attacker, measured after mitigation and before shield absorption.
- **Menu:** Above 75% HP, reflect a third of landed normal-hit damage.
- **Grade:** The one-third reflection fraction scales. The 75% threshold and eligible hit rule stay fixed.
- **Budget:** `⅓ × 9A × 0.4 / 0.12A` = **10 of 10**, assuming 10 front-hero hits totaling 9A before absorption, with 40% of that damage arriving above 75% HP.
- **Blocks:** B2, N6, N8.
- **Fits:** The stacked silver slats on Rino’s workshop vest look like they can kick force back while the plates are still square.
- **Cue:** A bright ricochet runs along a silver rib and snaps back at the attacker.
- *Redesigned in the follow-up (see "Codex's answer" above).*

#### 4. Hydraulic Bracers · Accessory · Rare
**Pressure Stroke.** Every 5th normal attack deals a separate 0.6A hit to the enemy in reach with the most HP.
- **Menu:** Every 5th attack sends a 0.6A hit to the highest-HP enemy.
- **Grade:** 0.6A scales. The 5-attack count stays fixed.
- **Budget:** `2 × 0.6A / 0.12A` = **10 of 10** at 12 attacks with a wave reset.
- **Blocks:** B2, N1.
- **Fits:** The hazard-striped cylinders give Rino’s crew one extra shove when the pistons finish building pressure.
- **Cue:** The two cylinders recoil and a yellow pressure bar empties.

#### 5. Seismic Hammer · Weapon · Epic
**Aftershock Step.** Every 6th normal attack adds 0.5A to its target and stuns the next enemy behind it for 0.75 s.
- **Menu:** Every 6th attack adds 0.5A and stuns the next enemy for 0.75s.
- **Grade:** 0.5A and 0.75 s stun scale. The 6-attack count and one secondary target stay fixed.
- **Budget:** `2 × (0.5A + 0.8 × 0.75 × ⅔A) / 0.12A` = **15 of 15** on regular enemies.
- **Blocks:** B3, N1, N7.
- **Fits:** The orange chamber inside Rino’s heavy hammer carries the shock past the first impact.
- **Cue:** An orange ground crack stops under the next enemy’s feet.

#### 6. Zapper's Insulated Suit · Armor · Epic
**Replaces:** Static Reservoir

**Ground Fault.** Every 5th landed normal hit taken makes its attacker deal 25% less damage for 6 s if it survives.
- **Menu:** Every 5th hit taken makes its attacker deal 25% less damage for 6s.
- **Grade:** The 25% weakening scales. The 5-hit count and 6 s stay fixed.
- **Budget:** `25% × 0.36 / 0.6%` = **15 of 15**, assuming 10 front-hero hits and affected attackers accounting for 36% of the incoming damage during their weakened windows.
- **Blocks:** N1, N3.
- **Fits:** Zapper’s yellow mesh and brown trim ground the wearer and send a short back through the source of the blow.
- **Cue:** The suit’s mesh flashes once and a dark yellow spark shorts out on the attacker.
- *Redesigned in the follow-up (see "Codex's answer" above).*

#### 7. Zapper's Vibro-Gauntlets · Weapon · Legendary
**Counterphase.** Every 3rd normal attack sends a 0.36A pulse at the front enemy in reach, then a 0.30A pulse at the back enemy in reach.
- **Menu:** Every 3rd attack pulses 0.36A at the front and 0.30A at the back.
- **Grade:** Both damage multipliers scale. The 3-attack count, two pulses and target order stay fixed.
- **Budget:** `4 × (0.36A + 0.30A) / 0.12A` = **22 of 22**. A lone enemy can take both.
- **Blocks:** B2, N1.
- **Fits:** Zapper’s two orange emitters can alternate a near vibration and a far one.
- **Cue:** One orange ring is tight and the second opens farther down the line.

#### 8. Rino's Horn · Armor · Legendary
**Headlong.** Every 6th normal attack sends a 0.66A hit at the front enemy in reach and gives the wearer 22% attack speed for 3 s.
- **Menu:** Every 6th attack hits front for 0.66A and gives +22% ATK speed for 3s.
- **Grade:** 0.66A and 22% haste scale. The 6-attack count and 3 s stay fixed.
- **Budget:** `2 × 0.66A / 0.12A + 22 × 6/15 / 0.8` = **22 of 22**.
- **Blocks:** B2, N1, N2.
- **Fits:** The ivory horn and thick forehead plate give Rino’s wearer a forward jolt that carries into its rhythm.
- **Cue:** An ivory gouge flashes at the front as short speed lines trail the wearer.

#### 9. Rino's Armored Exoskeleton · Armor · Mythic
**Layered Hide.** Landed enemy normal hits reflect 20% of their damage after mitigation and before shield absorption. Every 3rd such hit also gives the wearer a 6% max HP shield for 8 s.
- **Menu:** Reflect 20% of normal hits. Every 3rd hit gives a 6% shield for 8s.
- **Grade:** 20% reflection and 6% shield scale. The 3-hit count and 8 s stay fixed.
- **Budget:** `0.2 × 9A / 0.12A + 3 × 6 × ⅚` = **30 of 30**, at 10 front-hero hits totaling 9A before shield absorption.
- **Blocks:** B2, B6, N1, N6.
- **Fits:** Rino’s overlapping stone-gray plates throw force back and keep another layer behind the dent.
- **Cue:** A metal chip flies toward the attacker and a fresh plate seats on every third blow.

### Act 7 · Condor, Gravelman, Electric

#### 1. Shock Baton · Weapon · Rare
**Contact Spark.** Every 4th normal attack stuns its target for 0.6 s if the enemy survives the attack.
- **Menu:** Every 4th attack stuns its target for 0.6s.
- **Grade:** 0.6 s stun scales. The 4-attack count stays fixed.
- **Budget:** `3 × 0.6 × ⅔A / 0.12A` = **10 of 10** on regular enemies.
- **Blocks:** B3, N1.
- **Fits:** Twin yellow contacts and a cyan charge window give Electric’s baton a small, regular lockup.
- **Cue:** A cyan spark bridges the two contacts and holds on the enemy.

#### 2. Insulated Armor · Armor · Rare
**Grounded Formation.** While at least three heroes, including the wearer, are standing, the wearer takes 7.5% less damage.
- **Menu:** With 3+ heroes standing, take 7.5% less damage.
- **Grade:** 7.5% damage cut scales. The three-hero threshold stays fixed.
- **Budget:** `7.5% × 0.8 / 0.6%` = **10 of 10**, with 80% of incoming damage arriving while the formation holds.
- **Blocks:** B1, N8.
- **Fits:** The yellow chest blocks and cyan ground points suit Electric’s crew holding a safe formation around live current.
- **Cue:** Cyan contacts blink low on the armor when it cuts a hit.

#### 3. High-Voltage Capacitor · Accessory · Rare
**Peak Charge.** On the wearer’s first normal crit each wave, it gains 12.5 energy.
- **Menu:** First normal crit each wave gives 12.5 energy.
- **Grade:** 12.5 energy scales. The first-crit limit stays fixed.
- **Budget:** `12.5 × 0.8` = **10 of 10**, assuming a usable first crit on 80% of waves.
- **Blocks:** B5, N1.
- **Fits:** The bright gold cylinder and two exposed pins read as Electric’s stored charge waiting for a spike.
- **Cue:** The pins arc and the whole cylinder dims.

#### 4. Electrical Resistance Boots · Armor · Rare
**Rubber Footing.** On the wearer’s first ultimate each wave, it gains 15% dodge against normal attacks for 6 s.
- **Menu:** First ult each wave gives 15% normal-hit dodge for 6s.
- **Grade:** 15% dodge scales. The 6 s and wave limit stay fixed.
- **Budget:** `15% × 0.4 / 0.6%` = **10 of 10**, assuming the window contains 40% of eligible incoming damage.
- **Blocks:** N1, N2.
- **Fits:** The thick tread and yellow instep give Electric’s crew sure footing for a step clear after a big discharge.
- **Cue:** Two dark sole prints and a yellow skid mark a successful dodge.

#### 5. Condor's Flight Helmet · Armor · Epic
**First Sighting.** At wave start, the wearer gains 11.25 pp crit chance for 10 s.
- **Menu:** Wave start gives +11.25 pp crit for 10s.
- **Grade:** 11.25 pp scales. The 10 s and wave-start trigger stay fixed.
- **Budget:** `11.25 × 10/15 / 0.5` = **15 of 15**.
- **Blocks:** N1, N2.
- **Fits:** Condor’s angular silver beak and bright green lenses read as a pilot lining up the first pass.
- **Cue:** Both lenses scan green, then converge on the first target.

#### 6. Gravelman's Sandstone Fist · Weapon · Epic
**Grit in the Joint.** Every 4th normal attack adds 0.32A to its target. If the target survives, it takes 7% more damage from all heroes for 3 s.
- **Menu:** Every 4th attack adds 0.32A and makes the target take +7% damage for 3s.
- **Grade:** 0.32A and 7% vulnerability scale. The 4-attack count and 3 s stay fixed.
- **Budget:** `(3 × 0.32A + 0.07 × 12A) / 0.12A` = **15 of 15**, assuming 4A of team damage reaches the marked target in each realized window, including misses from deaths or target changes.
- **Blocks:** N1, N3, N7.
- **Fits:** Gravelman’s cracked sandstone knuckles leave grit behind for the whole team to work into the opening.
- **Cue:** Sand sticks in the impact cracks and glints when a hero hits them.

#### 7. Condor's Mechanical Wings · Armor · Legendary
**Slipstream Roll.** Every 4th normal attack gives the wearer 19.2% attack speed and 12% dodge against normal attacks for 2.5 s.
- **Menu:** Every 4th attack gives +19.2% ATK speed and 12% dodge for 2.5s.
- **Grade:** 19.2% haste and 12% dodge scale. The 4-attack count and 2.5 s stay fixed.
- **Budget:** `(19.2/0.8 + 12/0.6) × 7.5/15` = **22 of 22**, assuming 50% effective coverage for both effects.
- **Blocks:** N1, N2.
- **Fits:** Condor’s hinged metal feathers and green pivots sell a quick bank that doubles as an attack reset.
- **Cue:** Green hinges flare and silver feather lines tilt beside the shoulders.

#### 8. Gravelman's Living Sand Core · Accessory · Legendary
**Gather the Grains.** The first time each wave the wearer drops below 65% HP, it heals 20% max HP and gains a 20% max HP shield for 8 s.
- **Menu:** First below 65% HP each wave heals 20% and gives a 20% shield for 8s.
- **Grade:** Both 20% amounts scale. The 65% threshold, 8 s and wave limit stay fixed.
- **Budget:** `0.6 × (20 + 20 × ⅚)` = **22 of 22**, with a qualifying crossing on 60% of front waves and five-sixths shield absorption.
- **Blocks:** B4, B6, N1.
- **Fits:** Gravelman’s amber center pulls loose ribbons of sandstone back into the wearer’s shape.
- **Cue:** Sand streams into the target and leaves an amber crust.

#### 9. Electric's Lightning Core · Accessory · Mythic
**Replaces:** Live Circuit

**Rolling Blackout.** On each normal crit, every living enemy in reach is shocked for three 0.24A ticks at 0.5, 1 and 1.5 s.
- **Menu:** Normal crits shock all enemies in reach for three 0.24A ticks.
- **Grade:** The 0.24A per tick scales. The crit trigger, three ticks and timing stay fixed.
- **Budget:** `2 crits × 3 enemies × 3 ticks × 0.24A × ⅚ / 0.12A` = **30 of 30**, assuming three enemies in reach per proc and five-sixths tick delivery.
- **Blocks:** B2, N1, N4.
- **Fits:** The branching gold bolts around Electric’s white-hot center look like a single spike can overload the whole enemy line.
- **Cue:** One white flash branches across the line and leaves three gold flickers on each target.
- *Redesigned in the follow-up (see "Codex's answer" above).*

### Act 8 · Stinger, Enigma, Dr. Squid

#### 1. Robotic Claw · Weapon · Rare
**Replaces:** Quick Grab

**Grip Check.** On the wearer’s first connected normal attack each wave, the claw cuts its surviving target’s attack speed by 25% for 4.5 s.
- **Menu:** First attack each wave slows its target by 25% for 4.5s.
- **Grade:** The 25% slow scales. The first-attack limit and 4.5 s stay fixed.
- **Budget:** `25% × (4.5/15) × 0.8 / 0.6%` = **10 of 10**, assuming the grabbed target supplies 80% of front-hero pressure during the opening window.
- **Blocks:** N1, N3.
- **Fits:** Dr. Squid’s three hinged silver jaws look made to clamp the opening target and hold up its next swing.
- **Cue:** Three silver tips lock around the target with a gold pivot flash.
- *Redesigned in the follow-up (see "Codex's answer" above).*

#### 2. Titanium Plating · Armor · Rare
**Panel Reset.** Every 5th normal attack gives the wearer a 6.25% max HP shield for 8 s.
- **Menu:** Every 5th attack gives a 6.25% max HP shield for 8s.
- **Grade:** 6.25% shield scales. The 5-attack count and 8 s stay fixed.
- **Budget:** `2 × 6.25 × 0.8` = **10 of 10**, assuming 80% absorption on a front wearer.
- **Blocks:** B6, N1.
- **Fits:** The stepped silver plates on Dr. Squid’s workshop armor look like they can reseat as its wearer works the mechanism.
- **Cue:** A silver belly panel slots upward.

#### 3. Targeting Visor · Accessory · Rare
**Tracking Solution.** After each connected normal attack, the wearer gains 1 pp crit chance for subsequent attacks, up to 8 stacks per wave.
- **Menu:** Each attack builds +1 pp crit, up to 8 stacks per wave.
- **Grade:** 1 pp per stack scales. The 8-stack cap and reset stay fixed.
- **Budget:** `1 pp × 5 average prior stacks / 0.5 pp` = **10 of 10** over 12 attacks.
- **Blocks:** B1, N1, N9.
- **Fits:** The single red visor bar suits Dr. Squid’s gear learning the target line with each contact.
- **Cue:** The red scan bar fills in short segments.

#### 4. Repair Module · Accessory · Rare
**Self-Service.** Every 4th normal attack heals the wearer for 4% max HP.
- **Menu:** Every 4th attack heals 4% max HP.
- **Grade:** 4% healing scales. The 4-attack count stays fixed.
- **Budget:** `3 × 4 × ⅚` = **10 of 10**, allowing one-sixth of the healing to overflow on a pressured wearer.
- **Blocks:** B4, N1.
- **Fits:** The green display and white cross make Dr. Squid’s repair box legible as a periodic self-patch.
- **Cue:** The green bar steps down and the white cross blinks.

#### 5. Stinger's Armored Suit · Armor · Epic
**Carapace Snap.** Every 5th landed hit taken sends a 0.9A counterhit at the attacker, if it is still alive and in reach.
- **Menu:** Every 5th hit taken deals 0.9A back to its attacker in reach.
- **Grade:** 0.9A scales. The 5-hit count and attacker rule stay fixed.
- **Budget:** `2 × 0.9A / 0.12A` = **15 of 15**, with two valid retaliation targets from 10 front-hero hits.
- **Blocks:** B2, N1.
- **Fits:** Stinger’s bright green shoulder edges snap outward like a carapace with teeth.
- **Cue:** A lime shoulder crescent jumps back at the attacker.

#### 6. Enigma's Holographic Projector · Accessory · Epic
**False Entrance.** At wave start, the wearer gains 22.5% dodge against normal attacks for 6 s.
- **Menu:** Wave start gives 22.5% normal-hit dodge for 6s.
- **Grade:** 22.5% dodge scales. The 6 s and wave-start trigger stay fixed.
- **Budget:** `22.5% × 6/15 / 0.6%` = **15 of 15**, assuming 40% of eligible incoming damage in the opening window.
- **Blocks:** N1, N2.
- **Fits:** Enigma’s gold-framed purple lens throws a false silhouette ahead of the real wearer.
- **Cue:** A purple duplicate takes the dodge contact and breaks into triangles.

#### 7. Stinger's Mechanical Tail · Weapon · Legendary
**Replaces:** Venom Meter

**Nerve Drain.** Normal crits cut the surviving target’s attack speed by 24% for 6 s. When the wearer lands a normal strike on an enemy that was already slowed at contact, it heals for 12.5% of the actual enemy HP removed by that strike.
- **Menu:** Crits slow 24% for 6s. Heal 12.5% of normal-hit HP damage to slowed foes.
- **Grade:** The 24% slow and 12.5% lifesteal scale. The 6 s and eligible strike rule stay fixed.
- **Budget:** `24% × 0.4 / 0.6% + 12.5% × 0.4 × 120` = **22 of 22**. Assume 40% of front-hero pressure is covered by the slow and 40% of the effective 1.2 max HP normal-strike damage basis goes into already-slowed targets.
- **Blocks:** B4, N1, N3, N5.
- **Fits:** Stinger’s silver needle numbs the target, and the segmented green tail draws a charge back through later contacts.
- **Cue:** A lime bead hangs on the slowed target, then runs up the tail when the wearer feeds.
- *Redesigned in the follow-up (see "Codex's answer" above).*

#### 8. Enigma's Illusion Helmet · Armor · Legendary
**Wrong Silhouettes.** On the wearer’s first ultimate each wave, all living heroes gain 13.2% dodge against normal attacks for 3.75 s.
- **Menu:** First ult each wave gives allies 13.2% normal-hit dodge for 3.75s.
- **Grade:** 13.2% dodge scales. The 3.75 s and wave limit stay fixed.
- **Budget:** `4 × 13.2% × 3.75/15 / 0.6%` = **22 of 22** under the team pricing rule.
- **Blocks:** B7, N1.
- **Fits:** The lavender orb’s cloudy interior lets Enigma’s illusion spill from one headpiece across the formation.
- **Cue:** Lavender clouds outline each hero and briefly take its place on a dodge.

#### 9. Dr. Squid's Mechanical Arms · Weapon · Mythic
**Four Errands.** Every 6th normal attack sends four 0.45A hits in order to the front, back, most-HP and least-HP enemies in reach.
- **Menu:** Every 6th attack sends four 0.45A hits across the enemy line.
- **Grade:** 0.45A per hit scales. The 6-attack count, four hits and target order stay fixed.
- **Budget:** `2 × 4 × 0.45A / 0.12A` = **30 of 30**. Selectors can converge on one enemy.
- **Blocks:** B2, N1.
- **Fits:** Dr. Squid’s four red-eyed claws around a green hub each have their own job to do.
- **Cue:** Four small claw flashes arrive in a quick, readable sequence.

### Act 9 · Hob, Green Imp, Mister Positive, the Symbiote

#### 1. Oscorp Plasma Rifle · Weapon · Rare
**Hot Residue.** Every 6th normal attack burns the front enemy in reach for three 0.24A ticks at 0.5, 1 and 1.5 s.
- **Menu:** Every 6th attack burns the front enemy for three 0.24A ticks.
- **Grade:** 0.24A per tick scales. The 6-attack count, three ticks and timing stay fixed.
- **Budget:** `2 × 3 × 0.24A × ⅚ / 0.12A` = **10 of 10**.
- **Blocks:** B2, N1, N4.
- **Fits:** The lime chamber and purple vents give Green Imp’s Oscorp rifle a hit that leaves hot plasma behind.
- **Cue:** A lime splat cools through three purple embers.

#### 2. Inner Demon Mask · Accessory · Rare
**Bared Teeth.** At or below 70% HP, the wearer gains 12.5 pp crit chance.
- **Menu:** At 70% HP or less, gain +12.5 pp crit.
- **Grade:** 12.5 pp scales. The 70% threshold stays fixed.
- **Budget:** `12.5 × 0.4 / 0.5` = **10 of 10**, assuming 40% of swings come from a pressured wearer below the breakpoint.
- **Blocks:** B1, N8.
- **Fits:** The white grin and jagged black brows let Mister Positive’s crew look more dangerous when cornered.
- **Cue:** The grin flashes white at the threshold and on low-HP crits.

#### 3. Oscorp Experimental Armor · Armor · Rare
**Reactive Lining.** Every 2nd landed hit taken heals the wearer for 2% max HP.
- **Menu:** Every 2nd hit taken heals 2% max HP.
- **Grade:** 2% healing scales. The 2-hit count stays fixed.
- **Budget:** `5 × 2` = **10 of 10**, at 10 front-hero hits with missing HP for each heal.
- **Blocks:** B4, N1.
- **Fits:** The lime chest displays and purple conduits look like an Oscorp suit feeding damaged sections back online.
- **Cue:** Purple side rails pulse inward and the lower lime display relights.

#### 4. Corrupted Energy Crystal · Accessory · Epic
**Fault Line.** On the wearer’s first normal crit each wave, it sends a 2.25A hit at the enemy in reach with the most HP.
- **Menu:** First normal crit each wave hits the highest-HP enemy for 2.25A.
- **Grade:** 2.25A scales. The wave limit and target rule stay fixed.
- **Budget:** `0.8 × 2.25A / 0.12A` = **15 of 15**, assuming a valid first-crit discharge on 80% of waves.
- **Blocks:** B2, N1.
- **Fits:** The branching white-violet crack gives Mister Positive’s crystal a single jagged discharge when stress peaks.
- **Cue:** The crack jumps in one crooked line to the biggest target.

#### 5. Hob's Flaming Sword · Weapon · Epic
**Wick Cut.** Every 3rd normal attack burns its target for three 0.18A ticks at 0.5, 1 and 1.5 s.
- **Menu:** Every 3rd attack burns its target for three 0.18A ticks.
- **Grade:** 0.18A per tick scales. The 3-attack count, three ticks and timing stay fixed.
- **Budget:** `4 × 3 × 0.18A × ⅚ / 0.12A` = **15 of 15**.
- **Blocks:** B2, N1, N4.
- **Fits:** The black blade and orange flame edge let Hob leave part of the fire inside the cut.
- **Cue:** A curved ember hangs on the target and sheds three sparks.

#### 6. Green Imp's Pumpkin Bombs · Weapon · Legendary
**Replaces:** Short Fuse, Long Fuse

**Three Mean Grins.** On the wearer’s first ultimate each wave, three bombs hit for 0.88A each. Each bomb independently picks a random living enemy in reach at contact, so one enemy can take all three.
- **Menu:** First ult each wave throws three 0.88A bombs at random enemies in reach.
- **Grade:** The 0.88A per bomb scales. The three bombs, random target rule and wave limit stay fixed.
- **Budget:** `3 × 0.88A / 0.12A` = **22 of 22**, assuming one qualifying ultimate and three valid contacts.
- **Blocks:** B2, N1.
- **Fits:** The three orange faces and green caps on Green Imp’s art make the whole cluster read as a single toss with three erratic landings.
- **Cue:** Three grinning pumpkins separate in midair and pop at different spots.
- *Redesigned in the follow-up (see "Codex's answer" above).*

#### 7. Mister Positive's Dark Energy Blade · Weapon · Legendary
**Negative Edge.** The wearer’s normal crit damage gains 20 pp of attack, raising the base crit multiplier from 1.5× to 1.7×. The wearer heals for 10% of actual enemy HP damage dealt by its normal strikes.
- **Menu:** +20 pp normal crit damage. Heal 10% of normal-strike HP damage.
- **Grade:** The +20 pp crit bonus and 10% lifesteal scale. The base 1.5× crit multiplier and eligible strike rule stay fixed.
- **Budget:** `20/2 + 10% × 1.2 max HP` = **22 of 22**, with the lifesteal term worth 12 points after overkill and overheal.
- **Blocks:** B4, N5, N7.
- **Fits:** The white edge inside the black blade gives Mister Positive a two-tone strike with a visible return current.
- **Cue:** A white cut stays on the enemy while a black ribbon flows back to the wearer.

#### 8. Green Imp's Glider · Accessory · Mythic
**Pedal Down.** On the wearer’s first ultimate each wave, it gains 14 energy and 32% attack speed for 6 s.
- **Menu:** First ult each wave refunds 14 energy and gives +32% ATK speed for 6s.
- **Grade:** 14 energy and 32% haste scale. The 6 s and wave limit stay fixed.
- **Budget:** `14 + 32 × 6/15 / 0.8` = **30 of 30**.
- **Blocks:** B5, N1, N2.
- **Fits:** The twin footpads and lime-eyed prow make Green Imp’s ultimate feel like the moment the wearer stomps the throttle.
- **Cue:** The two footpads flash in sequence and purple exhaust streaks forward.

#### 9. Symbiote's Living Armor · Armor · Mythic
**Feed and Cling.** The wearer heals for 15% of actual enemy HP damage dealt by its normal strikes. At or below 60% HP, it takes 12% less damage.
- **Menu:** Heal 15% of normal-strike HP damage. Take 12% less at 60% HP or less.
- **Grade:** 15% lifesteal and 12% damage cut scale. The 60% threshold and eligible strike rule stay fixed.
- **Budget:** `18 + 12% × 0.6 / 0.6%` = **30 of 30**. Lifesteal uses the same 1.2 max HP effective damage basis, with 60% of incoming front damage arriving at or below the threshold.
- **Blocks:** B1, B4, N5, N8.
- **Fits:** The white chest emblem and curling black tendrils make the Symbiote look like it feeds with each strike and grips harder when the host is hurt.
- **Cue:** Black threads recoil into the chest and tighten around the white emblem at low HP.

## Part C · The 10 Mythic abilities

### Cowseye's Adamantium Sai · Snap Decision · **SHIK–SHIK–SHANK!**

*Passive ID `CowseyesAdamantiumSai`*

**Ability.** Three contacts hit the front, least-HP, and back enemies in reach for 2.2A, 3.3A and 4.4A respectively. Cooldown 20 s.
- **Menu:** Three sai hits at front, lowest HP and back for 2.2A, 3.3A and 4.4A.
- **Grade:** All three multipliers scale. Contacts, order and cooldown stay fixed.
- **Budget:** `(2.2A + 3.3A + 4.4A) / 4.5A` = **2.2 of 2.2**.
- **Has something to do when:** At least one enemy is in reach. A lone enemy can take all three.
- **Blocks:** B2, N10.
- **Look:** The wearer crosses its wrists at 0–0.25 s and a red ring glints between the prongs. A straight white nick lands at 0.42 s, then a hooked nick closes on the weakest target at 0.72 s. At 1.02 s, the wearer uncrosses into a long slash that ends behind the line under **SHIK–SHIK–SHANK!**. The prongs fold back into the idle silhouette by 1.35 s.
- **Fits:** Cowseye uses the sai’s center blade and two hooks to place three deliberately different cuts.

### Bosspin's Energy Cane · Protection Racket · **TAP—THOOM!**

*Passive ID `BosspinsEnergyCane`*

**Ability.** All living heroes gain a 12% max HP shield for 6 s, then every enemy in reach takes 1.5A. Cooldown 20 s.
- **Menu:** Shield allies for 12% max HP for 6s, then hit enemies in reach for 1.5A.
- **Grade:** 12% shield and 1.5A scale. Shield duration and cooldown stay fixed.
- **Budget:** `12/10 + 1.5A/1.5A` = **2.2 of 2.2**.
- **Has something to do when:** At least one enemy is in reach.
- **Blocks:** B2, B6, N10.
- **Look:** The wearer rolls the purple gem into view and plants the cane by 0.35 s. Gold rings travel back along the ground, rising at 0.6 s as purple-edged shields around the heroes. At 0.88 s the wrist gives the cane a second tap and the forward ring hits the enemy line under **TAP—THOOM!**. The wearer straightens its sleeve by 1.35 s.
- **Fits:** Bosspin’s gold-tipped cane protects his own side before collecting from the other.

### Cross Skeleton's Power Gauntlets · Bunker Buster · **KRAK-KOOM!**

*Passive ID `CrossSkeletonsPowerGauntlets`*

**Ability.** Every enemy in reach takes 0.5A and surviving targets are stunned for 1.5 s. A second blow deals 7.875A to the enemy in reach with the most HP. Cooldown 25 s.
- **Menu:** Hit all in reach for 0.5A and stun 1.5s, then hit highest HP for 7.875A.
- **Grade:** Both hit multipliers and the stun scale. Contact count, target order and cooldown stay fixed.
- **Budget:** `1 area damage-and-stun unit + 7.875A/4.5A` = **2.75 of 2.75**.
- **Has something to do when:** At least one enemy is in reach.
- **Blocks:** B2, B3, N10.
- **Look:** At 0–0.28 s the wearer brings both fists together and the wrist displays go red. At 0.55 s a flat gray pressure band kicks along the ground, stamping a small white stun square over each survivor. The wearer chambers one fist and drives a single heavy impact into the high-HP target at 0.98 s under **KRAK-KOOM!**. The other gauntlet catches the recoil by 1.45 s.
- **Fits:** Cross Skeleton’s gauntlets have two visibly different jobs, clearing space and delivering the breach.

### Cold Soldier's Bionic Arm · Dead-Stop Piston · **CHNK—BAM!**

*Passive ID `ColdSoldiersBionicArm`*

**Ability.** The wearer gains a 15.2% max HP shield for 6 s, then deals 7.2A to the front enemy in reach. Cooldown 18 s.
- **Menu:** Gain a 15.2% max HP shield for 6s, then hit the front for 7.2A.
- **Grade:** 15.2% shield and 7.2A scale. Shield duration and cooldown stay fixed.
- **Budget:** `15.2/(4 × 10) + 7.2A/4.5A` = **1.98 of 1.98**.
- **Has something to do when:** At least one enemy is in reach.
- **Blocks:** B2, B6, N10.
- **Look:** The wearer raises its bionic shoulder at 0–0.28 s and the red star rotates into view. At 0.42 s the silver forearm plates overlap into a tight guard that stays as the shield marker. The elbow locks and launches one straight piston stroke at 0.82 s under **CHNK—BAM!**. The fist retracts in two distinct clicks by 1.25 s.
- **Fits:** Cold Soldier’s segmented arm reads as a brace and a piston built into the same limb.

### Tesseract Fragment · Blue Room · **VZZZ-KLAK!**

*Passive ID `TesseractFragment`*

**Ability.** Deal 3.96A to every living enemy visible on screen, including enemies still walking in. Cooldown 30 s.
- **Menu:** Hit every visible enemy, including arrivals, for 3.96A.
- **Grade:** 3.96A scales. Eligible targets and cooldown stay fixed.
- **Budget:** `3.96A / 1.5A × 1.25` = **3.3 of 3.3**, using the pets’ 25% arrival-coverage premium.
- **Has something to do when:** At least one living enemy is visible.
- **Blocks:** B2, N10.
- **Look:** The wearer cups a blue fragment between its palms at 0–0.3 s. Four thin cyan corners fly from the hands and outline the full enemy side by 0.65 s. At 0.93 s the corners snap shut under **VZZZ-KLAK!**, leaving one bright blue plane across each visible enemy, including arrivals. The planes break into squares and the wearer closes its palms by 1.45 s.
- **Fits:** Red Skeleton’s fractured cube makes the whole visible enemy field feel like a space the wearer can close.

### Rino's Armored Exoskeleton · Brace for Impact · **GRR-CLANK!**

*Passive ID `RinosArmoredExoskeleton`*

**Ability.** All living heroes take 35% less damage for 6 s. The wearer also gains a 40% max HP shield for 6 s. Cooldown 25 s.
- **Menu:** Allies take 35% less damage and wearer gains a 40% shield, both for 6s.
- **Grade:** 35% damage cut and 40% shield scale. Both durations and cooldown stay fixed.
- **Budget:** `35/20 + 40/(4 × 10)` = **2.75 of 2.75**.
- **Has something to do when:** An enemy in reach has a living hero as its current attack target.
- **Blocks:** B6, B7, N10.
- **Look:** The wearer plants both feet and lowers the big gray shoulder plates at 0–0.3 s. At 0.55 s the layers forge a thick shield over the wearer’s chest under **GRR-CLANK!**. A low row of smaller plates travels back and seats at each ally by 0.9 s, leaving slim armor markers for the cut. The wearer rises into its regular stance at 1.35 s.
- **Fits:** Rino’s exoskeleton visibly gives the wearer the thickest protection while shielding the formation behind it.

### Electric's Lightning Core · Grid Restart · **ZIKKA-ZAK!**

*Passive ID `ElectricsLightningCore`*

**Ability.** All living heroes gain 24 energy and 42% attack speed for 5 s. Cooldown 20 s.
- **Menu:** Allies gain 24 energy and +42% ATK speed for 5s.
- **Grade:** 24 energy and 42% haste scale. The 5 s and cooldown stay fixed.
- **Budget:** `24/30 + 42/30` = **2.2 of 2.2**. A pure-energy unit buys 30 energy per hero.
- **Has something to do when:** At least one enemy is in reach and a living hero can attack it. Missing energy adds value, and haste alone can qualify.
- **Blocks:** B5, B7, N10.
- **Look:** The wearer draws both hands toward the white-hot core at 0–0.28 s. At 0.45 s one gold fork hits the ground and branches under the living heroes. From 0.65–0.95 s, each branch flashes up through its hero under **ZIKKA-ZAK!**, applying charge and leaving a small gold ankle arc for haste. The wearer shakes the last green spark from its hand by 1.35 s.
- **Fits:** Electric’s branching core reads as a live feed wired into four separate bodies.

### Dr. Squid's Mechanical Arms · Four-Point Lock · **CLACK-CLACK!**

*Passive ID `DrSquidsMechanicalArms`*

**Ability.** Four 2.97A strikes alternate between the front and back enemies in reach, starting at the front. Cooldown 24 s.
- **Menu:** Four 2.97A claw strikes alternate front and back.
- **Grade:** 2.97A per strike scales. The four strikes, order and cooldown stay fixed.
- **Budget:** `4 × 2.97A / 4.5A` = **2.64 of 2.64**.
- **Has something to do when:** At least one enemy is in reach. A lone enemy can take all four.
- **Blocks:** B2, N10.
- **Look:** At 0–0.3 s the wearer pitches forward and a green harness lamp opens four red-eyed claws from its back. One low arm punches the front at 0.52 s and a high arm swings over to the back at 0.72 s. The opposite pair repeat at 0.94 and 1.14 s under **CLACK-CLACK!**, repointing the red eyes before each beat. The arms recoil into the harness by 1.55 s.
- **Fits:** Dr. Squid’s four independent mechanical arms put the enemy line between two alternating pairs.

### Green Imp's Glider · Buzzsaw Flyby · **VRRREEE!**

*Passive ID `GreenImpsGlider`*

**Ability.** Sweep through the enemy line, dealing 3.3A once to each enemy in reach as the glider passes. Cooldown 20 s.
- **Menu:** Glider flyby hits every enemy in reach once for 3.3A.
- **Grade:** 3.3A scales. One hit per enemy and cooldown stay fixed.
- **Budget:** `3.3A / 1.5A` = **2.2 of 2.2**.
- **Has something to do when:** At least one enemy is in reach.
- **Blocks:** B2, N10.
- **Look:** A purple exhaust hiccup lifts the green deck under the wearer’s feet by 0.28 s. The wearer bends both knees and banks low from 0.42–0.92 s, with the glider’s silver edge leaving one crescent at each contact. The lime-eyed prow gives **VRRREEE!** as it passes the last enemy. The wearer hops off the deck and settles back into formation by 1.45 s.
- **Fits:** The swept silver edges and visible footpads let Green Imp’s glider do its own cutting.

### Symbiote's Living Armor · Black Graft · **SHLORP!**

*Passive ID `SymbiotesLivingArmor`*

**Ability.** Hit every enemy in reach for 1.8A. Then heal the wearer for 32% max HP and give it a 20% max HP shield for 6 s. Cooldown 20 s.
- **Menu:** Hit all in reach for 1.8A. Heal self 32% and shield self 20% for 6s.
- **Grade:** 1.8A, 32% healing and 20% shield scale. Shield duration and cooldown stay fixed.
- **Budget:** `1.8A/1.5A + 32/(4 × 16) + 20/(4 × 10)` = **2.2 of 2.2**. A pure-healing unit buys 16% max HP per hero.
- **Has something to do when:** At least one enemy is in reach and the wearer is missing at least 16% HP or is an enemy’s current attack target.
- **Blocks:** B2, B4, B6, N10.
- **Look:** The wearer hunches at 0–0.25 s as four black tendrils peel off the chest emblem. At 0.55–0.84 s the tendrils lash across the line and each enemy takes one contact. At 1.02 s the tendrils pull back under **SHLORP!**, the emblem flashes for the heal, and the returning mass wraps the shoulders into the shield. The wearer’s outline settles by 1.5 s, with black seams pulsing while the shield holds.
- **Fits:** The Symbiote’s drawn tendrils visibly take from the enemy line and give the mass back to the host.

## Part D · The blocks (after the follow-up)

Counts are **distinct pieces**. **†** marks ability use, and **\*** marks use in both the passive and ability. Unmarked names use the block in their passive.

### Built blocks

- **B1 · Stats · 11.** Mafia Suit, Cross Skeleton’s Exoskeleton, HYDRA Combat Helmet, Cold Soldier’s Mask, Scientist’s Goggles, Energy Cell, Super Soldier Armor, Insulated Armor, Targeting Visor, Inner Demon Mask, Symbiote’s Living Armor.
- **B2 · Hits · 27.** Brass Knuckles, Cowseye’s Throwing Cards, Cowseye’s Adamantium Sai*, Tommy Gun, Syndicate Signet Ring, Bosspin’s Diamond Ring, Bosspin’s Energy Cane*, Cross Skeleton’s Skull Mask, Cross Skeleton’s Power Gauntlets*, Jobmaster’s Sword, Cold Soldier’s Bionic Arm*, Tesseract-Powered Rifle, Tesseract Fragment†, Reinforced Steel Vest, Hydraulic Bracers, Zapper’s Vibro-Gauntlets, Rino’s Horn, Rino’s Armored Exoskeleton, Electric’s Lightning Core, Stinger’s Armored Suit, Dr. Squid’s Mechanical Arms*, Oscorp Plasma Rifle, Corrupted Energy Crystal, Hob’s Flaming Sword, Green Imp’s Pumpkin Bombs, Green Imp’s Glider†, Symbiote’s Living Armor†.
- **B3 · Stun · 5.** Enforcer’s Knuckles, Cross Skeleton’s Power Gauntlets*, Steel Sledgehammer, Seismic Hammer, Shock Baton.
- **B4 · Heal · 8.** Combat Medic Pouch, Super Soldier Serum, Gravelman’s Living Sand Core, Repair Module, Stinger’s Mechanical Tail, Oscorp Experimental Armor, Mister Positive’s Dark Energy Blade, Symbiote’s Living Armor*.
- **B5 · Energy · 12.** Gang Bandana, Bosspin’s Energy Cane, Tactical Helmet, Cross Skeleton’s Skull Mask, Officer’s Insignia, Jobmaster’s Shield, HYDRA Energy Pistol, Experimental Combat Suit, Red Skeleton’s Command Coat, High-Voltage Capacitor, Electric’s Lightning Core†, Green Imp’s Glider.
- **B6 · Shields · 13.** Vigilante Vest, Bodyguard Vest, Bosspin’s White Suit, Bosspin’s Diamond Ring, Bosspin’s Energy Cane†, Riot Shield, HYDRA Battle Vest, Jobmaster’s Shield, Cold Soldier’s Bionic Arm†, Rino’s Armored Exoskeleton*, Gravelman’s Living Sand Core, Titanium Plating, Symbiote’s Living Armor†.
- **B7 · Team timed effects · 4.** Red Skeleton’s Command Coat, Rino’s Armored Exoskeleton†, Electric’s Lightning Core†, Enigma’s Illusion Helmet.
- **B8 · Revive · 0.**

### New blocks

**N1 · Wearer triggers · 72 pieces.** Dispatch normal strikes, incoming contacts, HP updates, ultimate starts and wave starts with source, target and before/after HP. State lives per equipped piece, with first-event flags and counters resetting at wave start. An ultimate trigger runs after energy is spent, and its offensive contacts resolve after the cut-in if the wave and eligible targets remain.

| Act | Pieces |
|---|---|
| 1 · 9 | Baseball Bat, Brass Knuckles, Street Fighter Jacket, Gang Bandana, Reinforced Crowbar, Vigilante Vest, Cowseye’s Throwing Cards, Cowseye’s Mask, Cowseye’s Adamantium Sai |
| 2 · 8 | Tommy Gun, Golden Watch, Bodyguard Vest, Enforcer’s Knuckles, Syndicate Signet Ring, Bosspin’s White Suit, Bosspin’s Diamond Ring, Bosspin’s Energy Cane |
| 3 · 9 | Combat Knife, Tactical Helmet, Riot Shield, Combat Medic Pouch, Mercenary Assault Rifle, Reinforced Tactical Armor, Cross Skeleton’s Skull Mask, Cross Skeleton’s Exoskeleton, Cross Skeleton’s Power Gauntlets |
| 4 · 7 | HYDRA Rifle, HYDRA Battle Vest, Officer’s Insignia, HYDRA Heavy Cannon, Jobmaster’s Sword, Jobmaster’s Shield, Cold Soldier’s Bionic Arm |
| 5 · 8 | HYDRA Energy Pistol, Experimental Combat Suit, Energy Cell, Tesseract-Powered Rifle, Super Soldier Armor, Super Soldier Serum, Red Skeleton’s Command Coat, Tesseract Fragment |
| 6 · 8 | Steel Sledgehammer, Industrial Helmet, Hydraulic Bracers, Seismic Hammer, Zapper’s Insulated Suit, Zapper’s Vibro-Gauntlets, Rino’s Horn, Rino’s Armored Exoskeleton |
| 7 · 8 | Shock Baton, High-Voltage Capacitor, Electrical Resistance Boots, Condor’s Flight Helmet, Gravelman’s Sandstone Fist, Condor’s Mechanical Wings, Gravelman’s Living Sand Core, Electric’s Lightning Core |
| 8 · 9 | Robotic Claw, Titanium Plating, Targeting Visor, Repair Module, Stinger’s Armored Suit, Enigma’s Holographic Projector, Stinger’s Mechanical Tail, Enigma’s Illusion Helmet, Dr. Squid’s Mechanical Arms |
| 9 · 6 | Oscorp Plasma Rifle, Oscorp Experimental Armor, Corrupted Energy Crystal, Hob’s Flaming Sword, Green Imp’s Pumpkin Bombs, Green Imp’s Glider |

- **N2 · Hero timed buffs · 13.** Street Fighter Jacket, Cowseye’s Mask, Golden Watch, Bosspin’s White Suit, Reinforced Tactical Armor, Super Soldier Serum, Industrial Helmet, Rino’s Horn, Electrical Resistance Boots, Condor’s Flight Helmet, Condor’s Mechanical Wings, Enigma’s Holographic Projector, Green Imp’s Glider. Store stat, amount, source and expiry on the recipient. Compose dodge chances with existing team dodge and keep source timers independent.
- **N3 · Enemy timed debuffs · 7.** Reinforced Crowbar, Mercenary Assault Rifle, HYDRA Rifle, Zapper’s Insulated Suit, Gravelman’s Sandstone Fist, Robotic Claw, Stinger’s Mechanical Tail. Apply weakening to outgoing enemy damage, vulnerability to incoming hero damage, and slows to enemy normal-attack cadence. Store the source and expiry per affected enemy, and expose its active slow to N5.
- **N4 · Damage over time · 4.** Tesseract-Powered Rifle, Electric’s Lightning Core, Oscorp Plasma Rifle, Hob’s Flaming Sword. Schedule three server-side ticks on each selected enemy, using the wearer’s attack at application. Cancel remaining ticks on target death or wave end and use the damage type for the cue.
- **N5 · Lifesteal · 3.** Stinger’s Mechanical Tail, Mister Positive’s Dark Energy Blade, Symbiote’s Living Armor. Feed actual enemy HP removed by the normal strike into the heal resolver, capped by the wearer’s missing HP. The Tail reads the target’s slow state at contact before applying its own new slow.
- **N6 · Thorns · 2.** Reinforced Steel Vest, Rino’s Armored Exoskeleton. Reuse the incoming contact’s attacker ID and the damage value immediately before bubble and shield absorption. Read any HP condition before contact and resolve reflected damage against the living source.
- **N7 · Attack modifiers · 10.** Baseball Bat, Reinforced Crowbar, Cowseye’s Adamantium Sai, Enforcer’s Knuckles, Combat Knife, HYDRA Heavy Cannon, Tesseract Fragment, Seismic Hammer, Gravelman’s Sandstone Fist, Mister Positive’s Dark Energy Blade. Resolve additive normal-strike bonuses, extra crit damage and the next-behind selector at contact. Read the Fragment’s prior stack count as a normal-strike bonus.
- **N8 · Conditional stats · 8.** Mafia Suit, HYDRA Combat Helmet, Cold Soldier’s Mask, Scientist’s Goggles, Reinforced Steel Vest, Insulated Armor, Inner Demon Mask, Symbiote’s Living Armor. Evaluate HP, living allies or enemies in reach when resolving the relevant attack, hit or reflection. Publish state changes for conditions with field cues.
- **N9 · Wave stacks · 5.** Cross Skeleton’s Exoskeleton, Energy Cell, Super Soldier Armor, Tesseract Fragment, Targeting Visor. Store capped stacks per wearer and piece, increment after resolving the triggering contact and its ordinary energy gain, and clear at wave start. The stack value feeds the relevant stat or normal-strike modifier.
- **N10 · Gear abilities · 10.** Cowseye’s Adamantium Sai†, Bosspin’s Energy Cane†, Cross Skeleton’s Power Gauntlets†, Cold Soldier’s Bionic Arm†, Tesseract Fragment†, Rino’s Armored Exoskeleton†, Electric’s Lightning Core†, Dr. Squid’s Mechanical Arms†, Green Imp’s Glider†, Symbiote’s Living Armor†. Keep a server-authoritative timer and cast request per equipped instance, and use battle events for scheduled contacts and HUD readiness. MANUAL and AUTO share eligibility and cooldown checks.

## Part E · Check

*Codex wrote this check before the follow-up. Its check after it: "Only these 13 passives changed. Every changed sum fits its X budget, and all 10 Mythic abilities are unchanged." Since the follow-up, three passives use lifesteal and two use thorns (Part D).*

| Rarity | Pieces | X passive points each | Total |
|---|---:|---:|---:|
| Rare | 35 | 10 | 350 |
| Epic | 18 | 15 | 270 |
| Legendary | 18 | 22 | 396 |
| Mythic | 10 | 30 | 300 |
| **Total** | **81** | | **1,316** |

All **81 passives** reach their X targets under the stated assumptions. All **10 Mythic abilities** match `2.2 × cooldown / 20` at X. The kit uses the supplied blocks through N10. I inspected all nine sheets in grid order, including [Act 8 under its on-disk filename](<C:/Users/ducan/Visual studio code/Superhero-Pixel-Legends/src/assets/Items/Act_8.items.png>).

- **Reference tempo.** Use 12 connected normal strikes, two ordinary crits for repeat-crit estimates, and one ultimate in 15 s. The two-crit estimate represents 15% base crit with a modest gear contribution. Reset attack counters each wave, so every fifth attack pays twice in a 12-attack wave. The direct-damage sums use `0.12A` per point and `⅔A` per second of effective single-target stun.
- **Target availability.** Use 80% availability for a distinct enemy behind the primary target and five-sixths delivery for scheduled ticks. Front/back and HP selectors can converge on one survivor. For kill procs, use 1.25 qualifying wearer kills per wave, with a survivor required for the Signet Ring. The first-crit energy and crystal estimates use an 80% usable first-proc rate.
- **Front-slot economics.** Use 10 landed hits for hit-taken pieces and the individual coverage assumptions in their entries. Rear wearers usually get fewer procs and spend less of their shields. The Rino reflect estimate uses 9A of damage after mitigation and before shields. The two lifesteal pieces use 1.2 wearer max HP of effective normal-strike damage after accounting for overkill and overheal. Those are the first ratios to measure across Tank, Fighter, Range and Support loadouts.
- **Buffs and energy.** The sums use first-order stat prices, four living heroes for team effects, and the listed effective window for each conditional. Grants are budgeted before the 100 cap unless the entry explicitly discounts usability. Measure energy lost to the cap, actual incoming damage during dodge windows, and realized shield absorption. In high-haste builds, extra normal attacks can also generate extra proc opportunities.
- **Bosses and short waves.** Bosses take half the listed stun duration and often remove the next-behind target. Longer fights generate more procs and can give a Mythic piece another cast. Short waves can end before a delayed hit or dot lands. Measure first cast time across a run because Mythic cooldowns carry between waves.
- **Ability pricing decisions.** The Tesseract Fragment uses the pet design’s 25% arrival-coverage premium. The mixed heal-and-energy unit values each half equally, so pure support endpoints are 16% team healing or 30 energy per hero. With three Mythics on one wearer, verify ready-square legibility, cast ordering, and the gap between nominal and landed damage when several moves converge on the same enemy.
