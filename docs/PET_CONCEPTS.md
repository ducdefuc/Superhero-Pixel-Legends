<!-- Codex's full answer to build/codex-pets-brief.md (2026-12-10, GPT-6.2-Sol, high reasoning), kept here because build/ is not saved in git. docs/PETS.md is the plan; this is the detail for each pet's look. Owner's and plan's decisions win where they differ. -->

# Superhero Pixel Legends pet creative direction

## Part A · How pets look in game

**Battle position.** The equipped pet faces right at **x = 6.5**, just behind the rear hero at x = 14. Plant its feet or wheels on the battle line and draw it behind the rear hero wherever their silhouettes overlap. Use **0.45 hero heights** for most pets, about 81 grid pixels. Give Toofs, the rams and the larger creatures up to **0.58 hero heights**, with a **1.05 hero-height width cap** on the idle silhouette. Alternate the two idle poses on a roughly 2-second loop, holding the first longer. Keep paw and wheel contact steady. Fliers hover about 0.12 hero heights above a small ground shadow. Use Jeffy’s first two poses for idle and his fourth for the leap.

> **Changed by the owner (2026-12-10):** every pet is as tall as a hero (1 hero height, the
> bigger ones too, a 1.5 width cap) and stand in the formation's fifth spot, x = 6 in the front row, in front of
> the rear hero. `docs/PETS.md` (How pets look) has the current numbers; the rest of this paragraph
> stands.

**Skill presentation.** Each cast gets a **1.0–2.0-second** field animation with four beats: a body tell, a release, a contact cue on each recipient and a quick finish. Play it on the existing ground and effect layers while heroes and enemies keep acting. Use one localized comic word at the strongest beat. Keep the camera and lighting steady. Timed effects leave a small, readable marker until they expire.

**HUD.** Put a compact pet tile immediately left of the four hero cards, about two-thirds the width of a hero card. Show its portrait, grade and name, with rarity on the trim. Put a filling cooldown strip and seconds remaining under the portrait. At zero, show **READY** while the pet waits for a valid cast, then pulse the rim once on release. The tile is a readout. Pets fire automatically in both hero AUTO and MANUAL.

**Eggs.** Use **one inventory egg and six rarity shells for the hatch reveal**. On a boss clear, a neutral paw-print egg hops once beside **WAVE CLEARED**, then tucks into the reward row as **+1 Egg**. Give a first-time milestone its own reward line, including on a clear that grants both. In Pets, the egg settles on a small comic-halftone pedestal, rocks twice, cracks from the paw mark and reveals the pet in its second idle pose. Use the six shells and matching effects from `src/assets/Pets/eggs.png`. Rare gets blue crystal chips, Epic gets purple shards, Legendary gets a gold crown flash, Mythic gets glowing shell seams, Secret gets an orbit that breaks into squares, and Divine gets wings opening around a galaxy swirl. Stamp the rarity at the crack, including **SECRET!!!** and **DIVINE!!!!**, then show the grade beside the pet’s name.

## Part B · The 25 pets at grade S

| Pet | Rarity | Role | Team passive | Skill | Effect at S | Cooldown |
|---|---|---|---|---|---|---:|
| Pizza Dog | Rare | Support | +4% attack speed | Slice Service | Heal 12% max HP and give 7.5 energy to each living hero | 15 s |
| Ant Tony | Rare | Attack | +3% attack, +1 pp crit chance | Buzz Brigade | Three 0.5A stings per enemy in reach | 15 s |
| Lila | Rare | Support | +5% energy gain | Heart Sync | Heal 4% max HP and give 22.5 energy to each living hero | 15 s |
| Toofs | Rare | Defense | +5% max HP | Spare Wheels | Shield each living hero for 10% max HP for 6 s | 15 s |
| Ground | Rare | Attack | +5% attack | Feedback Bark | 0.5A and 1.5 s stun per enemy in reach | 15 s |
| Morris | Epic | Attack | +4.8% attack speed, +1 pp crit chance | Quill Drop | Three 1.95A quills aimed at the back enemy in reach | 15 s |
| Batty | Epic | Defense | −4.8% damage taken | Ghost Step | 26% team dodge against normal hits for 6 s | 15 s |
| Invincible Dog | Epic | Defense | +6% max HP, −1.2% damage taken | Hold the Line | Team takes 0.74× damage for 4 s | 10 s |
| Toothlasher | Epic | Attack | +6% attack, +1 pp crit chance | Ram Check | 4.68A to the front enemy in reach | 12 s |
| Toothhustler | Epic | Support | +4% energy gain, +3.2% attack speed | Rainbow Relay | Team attacks 1.39× as fast for 5 s | 15 s |
| Jeffy | Legendary | Attack | +9% attack, +1.5 pp crit chance | Snack Attack | Bite lowest-HP enemy in reach for 5.10A, then repick for a 2.55A bite | 15 s |
| Alliloki | Legendary | Support | +9% energy gain, +2.4% attack speed | Look Over There | Give each living hero 25.5 energy and 17% dodge against normal hits for 6 s | 15 s |
| Baby Trunk | Legendary | Defense | +12% max HP | Branch Brace | Each living hero gets an 8.5% max-HP shield and takes 0.83× damage for 6 s | 15 s |
| Locked | Legendary | Attack | +8% attack, +3.2% attack speed | Bellows Breath | Two breaths hit each enemy in reach for 0.85A and 1.70A | 15 s |
| Locky | Legendary | Support | +12% energy gain | Pocket Outlet | Give each living hero 40.8 energy | 12 s |
| Cosmoze | Legendary | Defense | +8% max HP, −2.4% damage taken | Orbit Reserve | 6 s shield pool worth 17% of living team max HP, weighted toward wounded heroes | 15 s |
| Geese | Mythic | Attack | +12% attack, +2 pp crit chance | Grab Bag | 8.30A and 0.6 s stun to the highest-HP enemy in reach | 15 s |
| Throggy | Mythic | Support | +13% energy gain, +2.4% attack speed | Hammer Battery | Give each living hero 33 energy in two pulses and 1.33× attack speed for 5 s | 15 s |
| Fenris | Mythic | Attack | +14% attack, +1.6% attack speed | Two-Wolf Hunt | 4.95A to the front and 4.95A to the back enemy in reach. Both can hit one target | 15 s |
| Hell Dino | Mythic | Attack | +16% attack | Furnace Roar | 2.64A per visible enemy, including arrivals | 15 s |
| Behemoth | Mythic | Defense | +10% max HP, −3.6% damage taken | Spare Plating | Two 11% max-HP shield plates per living hero, 3 s apart, each lasting 6 s | 15 s |
| Grand Protector | Secret | Defense | +12% max HP, −4.8% damage taken | Breakwater | Team takes 0.52× damage for 3 s, then 0.70× for 6 s | 15 s |
| Fon Fong Fan | Secret | Attack | +16% attack, +3.2% attack speed | Jade Lattice | 2.70A per enemy in reach, plus 8.10A to the highest-HP enemy | 20 s |
| Allyoth | Divine | Attack | +20% attack, +2.5 pp crit chance | Stormmouth | 2.40A per visible enemy, then 5.85A to the weakest survivor of the sweep | 15 s |
| Phoenix | Divine | Support | +20% energy gain, +4% attack speed | Second Sunrise | Heal 26.4% and give 49.5 energy to each living hero, or give 17.6% and 33 energy and revive one hero at 8.8% HP per survivor | 15 s |

### Shared rules for the handoff

- **Numbers.** `A` is the equipped team’s mean attack from battle stats before pet bonuses, including slots whose heroes later fall. Pet hits use the listed multiplier without a crit roll. `pp` means percentage points. Healing and shields use the recipient’s max HP after the passive. Direct energy grants are flat and cap at 100. Hero AUTO/MANUAL behavior still governs what happens at full energy.
- **Targets and timing.** *In reach* means living enemies that have joined the fight. *Visible* also includes living arrivals on screen. Front and back use line order. Highest and lowest HP mean current absolute HP unless a skill specifies HP percentage. Break ties front to back. Use half the listed stun duration on bosses. Start the pet on a full cooldown, carry charge across waves, and count combat time while enemies are on screen. Hold a ready cast through a hero ultimate and until it has a valid recipient. The pet yields to hero cut-ins. Resolve contacts on server-authored beats and show damage, healing or protection as each contact lands. Cancel unresolved contacts when their wave ends.
- **Budget conventions.** The skill sum is in Rare skill units. I priced heal and energy as equal halves of the mixed Support baseline, normal-hit dodge at equal expected mitigation with the Defense baseline, and arrival coverage at a **25% premium** over ordinary area damage. Phoenix spends part of its heal-and-energy package on the revive. The table gives S values. Claude can fit lower grades to their intended share of S throughput, accounting for strength and duration together when both scale.
- **Art notation.** `H` is one hero height. Sizes are heights unless marked as widths. `R1` is the first effect row below the poses, and rows count down from there. **Ground** means under the fighters and **effect** means over them. Keep hero and pet buff timers independent so an expiring effect cannot clear a separate active one.

### 1. Pizza Dog · Slice Service · **ORDER UP!**

**Passive.** +4% team attack speed.  
**Skill.** Every living hero gets 12% max-HP healing and 7.5 energy every 15 s.  
**Budget.** Passive `5 × 0.8 = 4%`. Skill `0.5 × (8%, 15) + 0.5 × (16%, 0) = (12%, 7.5)`.

**Look.** At 0–0.28 s, the dog sits with its slice, then jumps in the action pose. At 0.30 s, the R2 center whole pizza (0.55H, effect) flips from its muzzle and fans into R2 left-hand slices (0.35H) that arc to each living hero. Each catch at 0.65–0.95 s pops a gold R1 sparkle over the hero. R3’s far-right paw print stamps the ground under the dog as it lands at 1.25 s. The food handoff makes the healing read as a delivery.

### 2. Ant Tony · Buzz Brigade · **BZZZ-ZIP!**

**Passive.** +3% team attack and +1 pp crit chance.  
**Skill.** Every enemy in reach takes three 0.5A stings as a swarm passes, every 15 s.  
**Budget.** Passive `3 + 2 = 5`. Skill `3 × 0.5A = 1.5A` per enemy.

**Look.** At 0–0.30 s, Tony opens his wings and tips into the rightmost flying pose. R2’s gold ant silhouettes (0.30–0.38H, effect) peel from behind his wing roots and overtake him. From 0.50–1.10 s, they bank around each enemy’s shoulder in three quick contacts, each marked by the R1 gold sparkle left of center (0.28H). A flattened R1 amber oval (0.60H wide, ground) skims beneath the swarm. At 1.40 s the ants scatter and Tony levels out. The moving cluster reads as a little squadron working together.

### 3. Lila · Heart Sync · **BEEP-BEAT!**

**Passive.** +5% team energy gain.  
**Skill.** Every living hero heals 4% max HP and gains 22.5 energy every 15 s.  
**Budget.** Passive `5 × 1 = 5%`. Skill `0.5 × (8%, 15) + 0.5 × (0%, 30) = (4%, 22.5)`.

**Look.** At 0–0.28 s, Lila lifts her tech arm into the lit-palms action pose. R1’s bright cyan disk near center (0.40H, effect) blinks twice at her wrist. At 0.33 s, R2’s small hearts left of center (0.32H, effect) hop palm-to-hero, arriving at 0.58–0.92 s. Each arrival opens R1’s long cyan oval right of center (0.65H wide, ground). The last heartbeat snaps the wrist disk shut by 1.25 s. The ECG-like double beat gives the energy-heavy heal a medical-tech identity.

### 4. Toofs · Spare Wheels · **HUB-LOCK!**

**Passive.** +5% team max HP.  
**Skill.** Each living hero gets a 10% max-HP shield for 6 s, every 15 s.  
**Budget.** Passive `5 × 1 = 5%`. Skill `1 × 10%` shield for 6 s.

**Look.** At 0–0.30 s, Toofs leans into the lit-wheel pose. The R3 cyan hub near the right flashes inside his wheel (0.28H, effect). From 0.35–0.85 s, R3’s four-spoke wheels on the left (0.48H) roll along the ground layer to hero feet, tip upright and lock into R2’s segmented blue disk left of center (0.52H, effect). Keep a small disk at the hero’s front hip while the shield holds. Toofs brakes on the R1 far-right dust puff at 1.30 s. The shields arrive as spare hardware rolling off his axle.

### 5. Ground · Feedback Bark · **KRRR-EEP!**

**Passive.** +5% team attack.  
**Skill.** Deal 0.5A and stun for 1.5 s per enemy in reach, every 15 s.  
**Budget.** Passive `5 × 1 = 5%`. Skill `1 × (0.5A + 1.5 s stun)`.

**Look.** At 0–0.28 s, Ground splays its spider legs and lowers its ears into the action pose. The blue waveform at R1 far left (0.40H wide, effect) jitters at its muzzle. At 0.33 s, the adjacent cyan parentheses expand into a moving sound front (0.70H tall, effect), clearing the heroes overhead before dipping through the enemies at 0.60–1.05 s. Each contact puts a small cyan waveform above the enemy for the stun and a flattened R3 cyan oval below it (0.55H wide, ground). At 1.35 s Ground’s ears spring upright. The final squeal reads as feedback from the rabbit’s own speaker.

### 6. Morris · Quill Drop · **FUFF-THUNK!**

**Passive.** +4.8% team attack speed and +1 pp crit chance.  
**Skill.** Fire three 1.95A quills at the back enemy in reach every 15 s. Each quill picks the rearmost living target when it drops.  
**Budget.** Passive `6 + 2 = 8`. Skill `1.3 × 4.5A = 3 × 1.95A`.

**Look.** At 0–0.30 s, Morris lifts its wings. The rightmost action pose opens them fully and lofts the R1 right-side tan quills and R2 left-of-center blue quill (0.38H, effect). They briefly hang tip-down, with R2’s rightmost gold oval (0.55H wide, ground) marking the landing spot. The quills drop steeply at 0.70, 0.87 and 1.04 s, each kicking out the R2 gold diamond glint (0.42H, effect). One loose feather flutters down as Morris lands at 1.40 s. The overhead hang makes the backline pick readable.

### 7. Batty · Ghost Step · **FOOOF!**

**Passive.** −4.8% team damage taken.  
**Skill.** Give the team a 26% dodge chance against normal hits for 6 s, every 15 s.  
**Budget.** Passive `8 × 0.6 = 4.8%`. Skill `26% × 6 s = 1.3 × (20% × 6 s)` in expected mitigation against eligible hits.

**Look.** At 0–0.25 s, Batty raises its paw. At 0.30 s it swims through the line in the stretched airborne pose, laying R3’s left-side pale mist puffs (0.65H wide, ground). From 0.50–0.90 s, the R2 small ghost just left of center (0.36H, effect) peeks out at each hero’s shoulder. Once the buff is active, each dodge briefly replays the peek beside **MISS**. Batty turns its nose out of the last puff and floats home by 1.35 s. Its protection reads as the team briefly sharing its ghost trick.

### 8. Invincible Dog · Hold the Line · **STAY BACK!**

**Passive.** +6% team max HP and −1.2% damage taken.  
**Skill.** The team takes 0.74× damage for 4 s, every 10 s.  
**Budget.** Passive `6 + 2 = 8`. Skill `26% × 4 s = 1.3 × (10/15) × (20% × 6 s)`.

**Look.** At 0–0.25 s, the dog drops into its crouch. At 0.27 s it vaults over the team in the flying pose and plants at x = 46. R3’s center-left gray oval and nearby dust (0.80H wide, ground) mark the landing at 0.65 s. R2’s gold sound brackets right of center (0.70H, effect) jump from its muzzle with the bark, and R4’s white glint (0.30H) ticks at each hero as the reduction begins. Keep a slim ground mark at x = 46 through the buff. Dog springs home by 1.40 s. The hero line gets a tiny sentry out front.

### 9. Toothlasher · Ram Check · **KLOK!**

**Passive.** +6% team attack and +1 pp crit chance.  
**Skill.** Hit the front enemy in reach for 4.68A every 12 s.  
**Budget.** Passive `6 + 2 = 8`. Skill `4.5A × 1.3 × 12/15 = 4.68A`.

**Look.** At 0–0.30 s, the white ram scrapes a hoof over the gray dust at the center-right of the bottom row (0.52H wide, ground). It takes a low arc over its teammates, lowering its horns in the third pose as it descends. At 0.72 s, R1’s blue-white starburst left of center (0.73H, effect) snaps directly between horn and target. R2’s silver crescent near the left gives the contact a short skid. The ram kicks back off its front hooves and gets home at 1.30 s. The whole move builds to one horn-to-chest collision.

### 10. Toothhustler · Rainbow Relay · **GO-GO-GO!**

**Passive.** +4% team energy gain and +3.2% attack speed.  
**Skill.** The team attacks 1.39× as fast for 5 s, every 15 s.  
**Budget.** Passive `4 + 4 = 8`. Skill `39% × 5 s = 1.3 × (30% × 5 s)`.

**Look.** At 0–0.30 s, the dark ram rears, catching the R1 far-right rainbow star (0.34H, effect) between its horns. It leaps at 0.35 s and pulls the R1 far-left rainbow into a 1.65H-wide arc from the horn tips. From 0.55–0.95 s, the bright end touches down in order across the team, leaving R4’s blue oval near center (0.60H wide, ground) and one R2 rainbow fan left of center (0.45H, effect) at each handoff. The ram lands at 1.30 s. The rainbow behaves like a relay baton passed along the line.

### 11. Jeffy · Snack Attack · **CHOMP-CHOMP!**

**Passive.** +9% team attack and +1.5 pp crit chance.  
**Skill.** Every 15 s, bite the lowest-current-HP enemy in reach for 5.10A, then pick the lowest-current-HP enemy again for a 2.55A bite. Both bites can reach the same enemy.  
**Budget.** Passive `9 + 3 = 12`. Skill `1.7 × 4.5A = 5.10A + 2.55A`.

**Look.** Jeffy crouches at 0–0.28 s, then leaps in the fourth top pose. At 0.65 s the first bite opens R2’s far-left blue splash (0.78H, effect), with its adjacent blue oval underfoot (0.55H wide, ground). Jeffy takes a short second hop and bites at 1.02 s, using the smaller R4 center splash (0.53H). He belly-slides home by 1.55 s. The second hop visibly perks up toward the next snack when the first target falls.

### 12. Alliloki · Look Over There · **PSST!**

**Passive.** +9% team energy gain and +2.4% attack speed.  
**Skill.** Give each living hero 25.5 energy and 17% dodge against normal hits for 6 s, every 15 s.  
**Budget.** Passive `9 + 3 = 12`. Skill `0.85 × 30 energy = 25.5` and `0.85 × 20% = 17%` dodge for 6 s.

**Look.** At 0–0.28 s the real gator crouches. At 0.30 s he leaps forward, shaking R2’s far-left green copy (0.55H, effect) out from his horns. It stays at x = 46 on R2’s center green oval (0.70H wide, ground). The real Alliloki lands facing the team and flicks R2’s gold-green star near the left (0.34H, effect) to each hero by 0.95 s. He settles at 1.35 s. One conspicuous decoy stays out front and winks on misses while the real gator hands out charge.

### 13. Baby Trunk · Branch Brace · **TWIG-LOCK!**

**Passive.** +12% team max HP.  
**Skill.** Every 15 s, each living hero gets an 8.5% max-HP shield and takes 0.83× damage for 6 s.  
**Budget.** Passive `12 × 1 = 12%`. Skill `0.85 × 10% = 8.5%` shield and `0.85 × 20% = 17%` reduction, both for 6 s.

**Look.** At 0–0.30 s, Baby Trunk raises one foot, then plants it over the R3 root fan right of center (0.55H wide, ground). At 0.35 s his action-pose arms extend as R1 curved branches knit into a **0.90H-high** trellis at x = 46 (effect). At 0.78 s, R2’s right-side leaf pairs (0.32H) float back to each hero, applying protection on contact. His arms recoil by 1.40 s, leaving the low trellis through the buff. The barrier visibly grows from his hands, twig by twig.

### 14. Locked · Bellows Breath · **FUFF–FWOOSH!**

**Passive.** +8% team attack and +3.2% attack speed.  
**Skill.** Two breaths hit each enemy in reach for 0.85A and 1.70A, every 15 s.  
**Budget.** Passive `8 + 4 = 12`. Skill `1.7 × 1.5A = 0.85A + 1.70A` per enemy.

**Look.** At 0–0.32 s, Locked inhales and flaps to x = 46 in the open-mouth pose. R1’s narrow orange streak near the right (0.75H wide, effect) coughs out and scores the first contacts at 0.55–0.80 s. Locked recoils, then the broad flame at R1 far left (1.45H wide, effect) leaves his jaws for the heavier contacts at 0.88–1.18 s. Use R2’s orange oval (0.60H wide, ground) under struck enemies and a violet R3 crescent by Locked’s wings on the return at 1.55 s. It reads as a small test puff followed by a full exhale.

### 15. Locky · Pocket Outlet · **PLUG IN!**

**Passive.** +12% team energy gain.  
**Skill.** Every 12 s, give each living hero 40.8 energy.  
**Budget.** Passive `12 × 1 = 12%`. Skill `30 × 1.7 × 12/15 = 40.8 energy`.

**Look.** At 0–0.30 s, Locky lifts into the action pose and lights his forehead clasp. The small R1 blue spiral near the left (0.52H, effect) turns directly in front of it. From 0.38–0.90 s, paired R2 blue ovals on the left (0.62H wide, ground) open from Locky outward, each passing a R1 blue-white star (0.34H, effect) up to its hero on contact. Each outlet zips shut behind its star. The clasp dims after the last delivery at 1.25 s. Four little floor outlets make the portal trick feel like a charging station.

### 16. Cosmoze · Orbit Reserve · **PSI-CLICK!**

**Passive.** +8% team max HP and −2.4% damage taken.  
**Skill.** Every 15 s, give each living hero a 6 s shield worth 10% of their max HP. Allocate an extra pool equal to 7% of combined living max HP, lowest current HP percentage first, capping each total shield at 25% of that hero’s max HP.  
**Budget.** Passive `8 + 4 = 12`. Skill `10% + 7% = 17%` of living team max HP.

**Look.** At 0–0.30 s Cosmoze lifts in the glowing-eye pose. R2’s left-side pebbles (0.29H, effect) orbit the helmet, then follow R2’s center lavender ovals (0.60H wide, ground) out to the team. At 0.65–1.00 s the stones settle around R1’s violet concentric disk (0.50H, effect). Show more stones on heroes receiving reserve. Cosmoze lands at 1.40 s. The visibly uneven orbits tell the player where the extra protection went.

### 17. Geese · Grab Bag · **YOINK-SNAP!**

**Passive.** +12% team attack and +2 pp crit chance.  
**Skill.** Every 15 s, deal 8.30A to the highest-current-HP enemy in reach and stun it for 0.6 s.  
**Budget.** Passive `12 + 4 = 16`. Skill `1.8 × 4.5A + 0.4 × 0.5A = 8.30A` and `0.4 × 1.5 s = 0.6 s`. The stun is priced at the area rate.

**Look.** At 0–0.28 s Geese sits innocently, then bounds to x = 46 and opens its mouth in the third pose. At 0.45 s, the R1 straight pink tentacle at left unspools from the mouth, following the target with R3’s center hooked tip (0.65H, effect). It cinches once at 0.85 s with the R2 pink star near center (0.44H) over a flattened purple ground ring. The cord reels directly into the cat’s mouth by 1.45 s. The visible mouth-to-target tether sells one precise grab.

### 18. Throggy · Hammer Battery · **KA-CHARGE!**

**Passive.** +13% team energy gain and +2.4% attack speed.  
**Skill.** Every 15 s, give each living hero 12 energy on the first beat and 21 on the second. Start 1.33× attack speed for 5 s on the second beat.  
**Budget.** Passive `13 + 3 = 16`. Skill `1.1 × 30 = 33 energy` and `1.1 × 30% = 33%` attack speed for 5 s.

**Look.** At 0–0.30 s, Throggy jumps hammer-first. The R3 left-side charged hammer art echoes the hammer head (0.43H, effect). At 0.55 s, he plants it on the R4 cyan oval left of center (0.72H wide, ground). Two pulses from the hammer use the R2 left oval along the floor and R2’s small blue-white star above each hero (0.34H), first around 0.70 s, then around 1.05 s. The frog pulls the hammer free by 1.45 s. A quiet primer and a strong second contact make the hammer read as a battery.

### 19. Fenris · Two-Wolf Hunt · **GRR-RAAH!**

**Passive.** +14% team attack and +1.6% attack speed.  
**Skill.** Every 15 s, Fenris hits the front enemy for 4.95A and the spirit hits the back enemy for 4.95A. A sole target takes both hits for 9.90A.  
**Budget.** Passive `14 + 2 = 16`. Skill `2.2 × 4.5A = 2 × 4.95A`.

**Look.** At 0–0.28 s, Fenris crouches and the R2 full green wolf at left (0.72H, effect) rises out of his shoulders. At 0.33 s, the black wolf leaps in his action pose while the spirit takes the high route. The black wolf lands at the front at 0.70 s on an R1 green ground oval (0.60H wide). The R2 right-hand spirit head (0.80H, effect) closes its jaws at the back at 0.93 s. Both contacts get a green R1 burst. The spirit folds back into Fenris by 1.55 s. Two distinct silhouettes make the pincer readable even against one boss.

### 20. Hell Dino · Furnace Roar · **BRAAARR!**

**Passive.** +16% team attack.  
**Skill.** Hit every visible enemy, including arrivals, for 2.64A every 15 s.  
**Budget.** Passive `16 × 1 = 16%`. Skill `1.5A × 2.2 ÷ 1.25 = 2.64A` per visible enemy.

**Look.** At 0–0.33 s, Hell Dino ducks its snout, braces at the front edge of the team and rears into the roaring pose. The R1 far-left nested orange crescents grow out of its jaws into one advancing pressure front (1.05H tall, effect), hitting visible enemies in travel order from 0.55–1.15 s. At each contact, flash the R1 small gold star right of center (0.36H), and kick R2’s center rubble along the ground. The last crescent thins to a hot line as the dino shuts its jaws at 1.45 s. The roar has one expanding silhouette and one hit per enemy.

### 21. Behemoth · Spare Plating · **KLIK-KLANK!**

**Passive.** +10% team max HP and −3.6% damage taken.  
**Skill.** Every 15 s, fit each living hero with an 11% max-HP plate for 6 s. Three seconds later, add a second 11% plate to surviving recipients, with its own 6 s expiry. Both can absorb the same hit, oldest first.  
**Budget.** Passive `10 + 6 = 16`. Skill `2.2 × 10% = 11% + 11%`, each plate lasting 6 s.

**Look.** At 0–0.30 s Behemoth bunches its shell, then lunges. R5’s broad left shell plates (0.45H, effect) peel off its back, with R3’s blue ovals on the ground tracing their path. At 0.65–0.95 s each plate seats beside a hero. Leave one R2 gold chevron near the right as a reserve marker. At the second application it clicks into a plate without a new cast scene. Behemoth settles by 1.40 s. The two mechanical clicks sell protection arriving in installments.

### 22. Grand Protector · Breakwater · **HUSH-WHOOM!**

**Passive.** +12% team max HP and −4.8% damage taken.  
**Skill.** Every 15 s, the team takes 0.52× damage for 3 s, then 0.70× for 6 s.  
**Budget.** Passive `12 + 8 = 20`. Skill `48% × 3 + 30% × 6 = 3.24` reduction-seconds, equal to `2.7 × 20% × 6`.

**Look.** At 0–0.33 s the dragon coils up into the third pose. R1’s far-left blue spiral (0.62H, effect) gathers at its muzzle. At 0.38 s it blows the R2 cresting waves right of center along the ground toward x = 46. They fold at 0.80 s into R2’s center-left patterned dome (1.10H, effect), a translucent breakwater just ahead of the team. The dragon uncoils by 1.50 s. At the protection step-down the dome sinks into R2’s shallow ground ripples. One shared tide line makes both strengths visible.

### 23. Fon Fong Fan · Jade Lattice · **KRAK-SPLIT!**

**Passive.** +16% team attack and +3.2% attack speed.  
**Skill.** Every 20 s, hit the highest-current-HP enemy in reach for 8.10A, then hit every enemy in reach for 2.70A, including that target if it still lives.  
**Budget.** Passive `16 + 4 = 20`. Skill `2.7 × 20/15 = 3.6`; `1.8 × 4.5A = 8.10A` focused, `1.8 × 1.5A = 2.70A` per enemy.

**Look.** At 0–0.32 s Fon Fong Fan gathers R1’s green orb near left-center at his jaws and lifts into the flying pose. The large R1 far-left green shot (1.25H wide, effect) strikes the focus at 0.75 s. R2’s diamond lattice just right of center (0.85H, effect) cracks there, sending R1 green crescents both ways through the line at 0.82–1.25 s. R2’s pale oval (0.62H wide, ground) marks each contact. He folds his wings by 1.60 s. The struck enemy becomes the origin of the secondary pattern.

### 24. Allyoth · Stormmouth · **GULP-BOOM!**

**Passive.** +20% team attack and +2.5 pp crit chance.  
**Skill.** Every 15 s, sweep visible enemies for 2.40A each, including arrivals. Then deal one 5.85A gulp to the lowest-current-HP survivor tagged by that sweep, if any. Swallow the silhouette only on a kill from the gulp.  
**Budget.** Passive `20 + 5 = 25`. Skill `2.0 × 1.5A ÷ 1.25 = 2.40A` per visible enemy, plus `1.3 × 4.5A = 5.85A` once.

**Look.** At 0–0.32 s Allyoth bunches into the open-mouth pose. R1’s low storm bank at left (1.30H wide, effect) rolls out from its jaw, clipping the visible line at 0.55–1.02 s. Use R2’s violet ellipse (0.65H wide, ground) under contacts. At 1.13 s Allyoth’s open-mouth pose overtakes the marked survivor, with R2’s white-purple star (0.55H) at the bite. The cloud closes and drifts home by 1.70 s. The moving cloud body delivers the finisher itself.

### 25. Phoenix · Second Sunrise · **RISE UP!**

**Passive.** +20% team energy gain and +4% attack speed.  
**Skill.** Every 15 s, heal each living hero by 26.4% max HP and give 49.5 energy. If a hero is down and the wave’s revive is unused, living heroes instead receive 17.6% and 33 energy. Revive the most recently fallen at home with **8.8% max HP per living teammate** before the revive, up to 26.4%, and zero energy. Once per wave.  
**Budget.** Passive `20 + 5 = 25`. Skill `3.3 × (8%, 15)` normally, or `2.2 × (8%, 15)` plus `1.1` for the revive. Each survivor trades 8.8% healing and 16.5 energy toward it.

**Look.** At 0–0.32 s Phoenix dives in its rightmost pose. A R1 gold star near the right (0.42H, effect) falls from its breast to the R2 far-left gold oval (0.85H wide, ground). At 0.80 s the oval opens beneath the fallen slot on a revive, or beneath Phoenix otherwise. The bottom-row wing emblem (0.75H, effect) opens as a gold silhouette, and stars reach surviving teammates by 1.20 s. Phoenix rises and folds its wings by 1.60 s. The grounded wingprint marks the exact spot where a hero gets back up.

### Verification and status effects

The 25 passive and skill sums were checked against the S budgets. Dodge equivalence, the arrival premium and Phoenix’s revive valuation are design assumptions for Claude’s balance pass. This was a read-only design pass, with Studio testing left to the build.

**New planned status effects required:** None. Ground and Geese reuse stun. The other skills use existing damage, shield, damage reduction, dodge, haste, heal, revive and energy behavior, with pet-specific targeting and timing.

## Part C · Step 4 follow-up: sizes, poses and eggs

<!-- Codex's answer to build/codex-pets-art-brief.md (2026-12-10, GPT-6.2-Sol, high reasoning). Claude drew the plain egg to this look as a stand-in: src/assets/Pets/egg_plain.png (tools/sprites/plain_egg.py). -->

### Pets

The 0.58 H entries are the larger pets. Heights are targets before the idle width cap.

- Pizza Dog: 0.45 H, flier no, idle 1+2, action 3, extras none
- Ant Tony: 0.45 H, flier no, idle 1+2, action 3, extras none
- Lila: 0.45 H, flier no, idle 1+2, action 3, extras none
- Toofs: 0.58 H, flier no, idle 1+2, action 3, extras none
- Ground: 0.45 H, flier no, idle 1+2, action 3, extras none
- Morris: 0.45 H, flier no, idle 1+2, action 3, extras none
- Batty: 0.45 H, flier no, idle 1+2, action 3, extras none
- Invincible Dog: 0.45 H, flier no, idle 1+2, action 3, extras none
- Toothlasher: 0.58 H, flier no, idle 1+2, action 3, extras none
- Toothhustler: 0.58 H, flier no, idle 1+2, action 3, extras none
- Jeffy: 0.45 H, flier no, idle 1+2, action 4, belly-slide = 6
- Alliloki: 0.45 H, flier no, idle 1+2, action 3, extras none
- Baby Trunk: 0.45 H, flier no, idle 1+2, action 3, extras none
- Locked: 0.45 H, flier no, idle 1+2, action 3, extras none
- Locky: 0.45 H, flier no, idle 1+2, action 3, extras none
- Cosmoze: 0.45 H, flier no, idle 1+2, action 3, extras none
- Geese: 0.45 H, flier no, idle 1+2, action 3, extras none
- Throggy: 0.45 H, flier no, idle 1+2, action 3, extras none
- Fenris: 0.58 H, flier no, idle 1+2, action 3, extras none
- Hell Dino: 0.58 H, flier no, idle 1+2, action 3, extras none
- Behemoth: 0.58 H, flier yes, idle 1+2, action 3, extras none
- Grand Protector: 0.58 H, flier yes, idle 1+2, action 3, extras none
- Fon Fong Fan: 0.58 H, flier no, idle 1+2, action 3, extras none
- Allyoth: 0.58 H, flier yes, idle 2+4, action 5, extras none
- Phoenix: 0.45 H, flier yes, idle 1+2, action 3, extras none

### Eggs

Sizes are display heights relative to each egg. Bracketed parts merge at their sheet positions. Cut at native resolution.

- **Rare** · Egg = 2. `glow = 10`, lights the pedestal, 0.18 egg heights. `shards = [32, 33, 34]`, blue chips burst from the crack, 0.19.
- **Epic** · Egg = 3. `glow = 11`, lights the pedestal, 0.17. `shards = [35, 36, 37]`, purple shards fan out at the crack, 0.16.
- **Legendary** · Egg = 4. `glow = 12`, lights the pedestal, 0.15. `flash = 38`, flares at the crown jewel on the crack, 0.22.
- **Mythic** · Egg = 5. `glow = 13`, lights the pedestal, 0.17. `flame = 29`, flares behind the shell as its orange seams brighten at the crack, 0.28.
- **Secret** · Egg = [1, 6, 7], with both loose crystals included. `glow = 14`, lights the pedestal, 0.18. `orbit = 30`, spins around the shell, 0.27. `squares = [47, 48, 49, 50, 51, 52, 53]`, replace the orbit and scatter at the crack, 0.23.
- **Divine** · Egg = 8. `glow = 15`, lights the pedestal, 0.13. `galaxy = 54`, spins open from the shell center, 0.32. `left wing = 70` and `right wing = 71`, swing outward on either side of the galaxy, 0.22 each.
- **Plain egg** · Use the Rare egg’s rounded shell shape with warm ivory, pale cream shading, and a muted taupe paw print. Give it a smooth shell and a bare, rounded base.
