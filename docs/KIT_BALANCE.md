# Combined balance pass, 2026-12-15

## First six heroes

The first screen covered 88 base and 74 ascended forms. We ran 8 seeds on three dummies
and 32 on Infinite waves from 10, all at level 1 for 90 seconds of combat on AUTO.
For the six heroes below we then compared the original and revised numbers on the
same 96 wave seeds. Each value is the ratio to the planned rarity target. A value
of 1.00 meets the target. Both columns use the corrected lab.

| Hero | Change | Base before → after | Ascended before → after |
|---|---|---|---|
| Bosspin | Primary hit from 4× to 6× on Kingpin's Crush and 3× to 6× on Price on Your Head | 0.790 → 0.819 | 0.912 → 0.971 |
| Hellene | Each kill blade from 150% to 105% of attack in both forms. The chain and Moonless remain. | 1.416 → 1.197 | 1.307 → 1.069 |
| Oracle | Radiant Aegis team damage from +30% to +40%. Guard stays at 30%. | 0.593 → 0.701 | — |
| Professor Magnet | Iron Sphere from 3.5× to 4.2× | 0.555 → 0.602 | — |
| Sorcerer Hero | Dread Pact team Might from 25% to 35% | unchanged at 1.158 | 0.709 → 0.722 |
| Spider Hero | Web Barrage from 1.5× to 2.25×. Shatterweb's delayed hit from 2.3× to 3.2×. | 0.776 → 0.710 | 0.714 → 0.789 |

Short waves favor chains. They also cut short buffs, holds and attacks that land
after a delay. A stronger initial hit can leave fewer targets to score a hold
against. The kit budgets still pass the 15% rule for all 88 heroes. The wave
ratios above are a separate check, and some are still outside that range.

For Spider Hero, Trunk, Arrow Hero and Wung we also measured progress at level 60,
grade 2, starting on wave 75 and stopping after 80, a defeat or 90 combat seconds.
Across 32 seeds the base team cleared 104 waves instead of 96, with 25 defeats
in both runs. With ascended Spider Hero, increasing the opening hit from 1× to
1.9× cut clears from 118 to 112. Keeping that hit at 1× and increasing the
shatter kept 118 clears and reduced defeats from 21 to 20.

## Lab corrections

The generated ladder now supplies ascended stat steps and targets by original
rarity. In particular, ascended Legendary has a 1.684 target, between Legendary
and Mythic. Older batch reports used 1.879. The lab now credits Overmind's team
dodge at the plan's rate of 1.5× equivalent Guard. This changes its reading
without changing the move. The updated ascended Mind Professor scored 0.874
against dummies and 0.951 in waves.

## Mixed teams

Run `tools/kits/balance.luau` on a local Studio playtest server after KitLab
finishes. It rotates one hero per role, one piece per slot and one pet. Across
54 teams it uses all 162 forms, 170 items and 25 pets. Items are +0 and pets are
zero stars, both at 75% quality. Each mode repeats the same seeds for 90 combat
seconds. We sum the furthest wave cleared beyond each starting point, ignoring
repeat clears after wipes.

| Level, grade, start | No equipment | Gear only | Pet only | Both |
|---|---|---|---|---|
| 1, 0, wave 10 (lab only) | 1554 → 1552 | 1960 → 1958 | 1588 → 1597 | 2005 → 2005 |
| 60, 2, wave 80 | 190 → 192 | 688 → 690 | 258 → 263 | 729 → 729 |

These totals test progression with real gear passives, abilities and pet skills.
They do not isolate the value of individual items or pets. No gear or pet values changed.

## Story

Run `tools/kits/balance_story.luau` on a playtest server. It returns stage key,
kind, ranged hero, highest team level, wins, three-star wins and mean seconds.
On Normal the team uses Mpaku, Agent Hero, Arrow Hero and Nicholas Furios,
all Rare, grade 0, with no pet. It rotates Rare and Epic drops from earlier
chapters at 50% quality, +0, and takes the first whole level at or above the
recommended power. Each stage starts fresh.

The all-Skill team won 336 of 344 runs, with 320 three-star wins. All eight
losses were on 9-5, Specimen Wing. Gecko is Mutant and counters Skill. In a
32-seed follow-up, Arrow Hero's team lost all 32. Replacing him with Galaxy
Lord, Zapper, Rocket Vermin or Red Skeleton won 32 of 32 for each. All four
are Rare Tech heroes. Keep the matchup. No enemy tuning was needed.

## Energy and Haste, 2026-12-15

Heroes cast at 100 Energy and carry up to 20 extra into the next bar. The HUD
shows the surplus while ready. A drain still removes its full amount, and an
in-combat revive still resets Energy. Seal and Despair still block gains.
AUTO selects the hero who has been ready longest, breaking ties front to back.
Boss priority, manual taps, cut-ins and the interval between casts are unchanged.

The old 100 cap discarded gains while heroes waited. A trial with 30 extra Energy
and front-first AUTO also exposed a queue problem. In the capped lineup the first
three heroes each cast 39 times and the fourth never cast. With the new order
and the 20 reserve, the four averaged 29.25, 29.625, 29.125 and 29 casts.
The 20 cap gave nearly the same damage as 30 with less charge held for later.

| Ultimate | Previous | Current |
|---|---|---|
| Nicholas Furios, Field Orders | 20% Haste for 4s and 10 Energy | 30% for 4s and 16 Energy |
| Nicholas Furios, Director's Strike | 12 Energy | 18 |
| Shield Hero, Shield Charge | 15% Haste for 4s | 25% for 4s |
| Panther Hero, Kinetic Burst | 15 Energy | 22 |
| Panther Hero, Vibranium Absorption | 8 Energy on release | 12 |
| Shukri, Spirit of Bast | 10 Energy | 17 |
| Storm Mutant, Tempest | 15% Haste for 5s | 25% for 5s |
| Sorcerer Hero, Time Loop | 10 Energy | 15 |
| Sorcerer Hero, Dread Pact | 8 Energy | 12 |

These energy amounts go to each other living hero. Haste still speeds up
normal attacks by the displayed percentage. Personal Haste, conditional
refunds, gear and pet values did not change.

### Measurements

Using the original probe sizes in `KitLab.calibrate({seconds=240,seeds=12})`,
26.7 Energy to three allies went from 0.0 to 6.0 BP per cast. The 30% Haste
probe for 4.3s measured 7.4 before and 6.9 after. We used the measured rates
to price team ultimate effects at 0.08 BP per point per ally and 5.5 BP per
second at 100% Haste. Their revised prices are 6.4 and 7.1 BP. At 90 seconds
the two effects measured 5.2 and 7.3 BP. Small samples and unfinished bars
at the end affect results.

Run `tools/kits/verify_energy.luau` and `tools/kits/balance_energy.luau` on
a local playtest server. Level 60, grade 2, three dummies, AUTO, eight seeds,
180 fighting seconds each. Casts and damage are team averages. Fighting time
excludes cut-ins, so these changes do not predict real-time clear speeds.

| Team | Casts before | Casts after | Damage change |
|---|---:|---:|---:|
| Rare squad with Nicholas | 58.6 | 62.4 | +3.9% |
| Shield Hero with ascended Panther, Storm and Shukri | 59.0 | 75.6 | +17.0% |
| Nicholas, Panther, ascended Shukri and ascended Sorcerer | 74.0 | 104.8 | +20.7% |
| Same squad at attack speed and Energy gain caps | 117.0 | 117.0 | +6.7% |

The level 60 mixed-team test with gear and pets went from 729 to 740 waves
cleared and from one to two defeats across 54 teams. The Rare story team still
won 336 of 344 runs, now with 322 three-star wins. All four Tech alternatives
still won every 9-5 check. All 88 kits pass the design budgets.

## Longer fights and remaining low scores, 2026-12-15

Screened all 162 forms at level 60, grade 2 on AUTO for 180 fighting seconds.
KitLab used six seeds on three dummies and ten on Infinite from wave 70.
Then we compared 31 forms in real teams. The lab can miss value from
preventing specials or turning enemies. We used team results to decide.

### Six heroes adjusted

- Professor Magnet's shards on every fourth attack went from 30% to 35%.
  His full 1.5s hold stays. Trading half a second of it for a stronger
  Iron Sphere raised boss cut-ins from 64 to 73 across 16 runs.
- Winged Hero's Wing Storm went from 2.8x to 3.7x. Shield Dive went from
  4.5x to 6.5x on the front enemy and from 2.5x to 3x behind it.
- Claw Mutant's Feral Lunge went from 15x to 17x. Berserker Frenzy went
  from 1.3x to 1.5x per slash and from 4x to 5x on the finisher.
- Ascended Jugg Titan's charge went from 1.5x to 2x and the back hit
  from 3x to 4x. The eruption stays at 1.2x.
- Ascended Ring Hero's three passes went from 1.2x to 1.65x each.
- Ascended Ebony Mao's delayed boulder went from 2x to 4.5x. A boss
  resists turning, so the same hit deals 9x alongside 40% Despair.
  If the boss is alone in place at cast time, the two unused 2.5x
  splash hits go into that boulder for 14x total. It still hits once.
  A lone boss costs 17.04 BP including Despair, below the 20.99 BP
  three-enemy case. The base form still clears the trio faster (60.2s),
  but the ascended team lost fewer heroes there (one versus three)
  and now beats the base team's 62.3s against the boss.

### Reproduce the comparison

Run `tools/kits/balance_long.luau` on a local playtest server. An asterisk
selects ascension. The subject replaces the same role in the Mpaku, Agent
Hero, Arrow Hero and Nicholas Furios team. No gear, pets or origin advantage.
Each long fight uses 16 seeds and a single custom round of three Hobs or
one Green Imp boss. The table shows mean fighting seconds for wins.
Infinite uses 32 seeds from wave 75, stopping at a loss, 90 fighting
seconds or wave 80 cleared. A full run clears all six waves.

| Form | Trio seconds | Boss seconds | Waves cleared | Full runs |
|---|---:|---:|---:|---:|
| Professor Magnet | 53.7 → 53.3 | 62.8 → 62.7 | 137 → 144 | 1 → 3 |
| Winged Hero | 71.7 → 68.3 | 90.0 → 87.1 | 48 → 53 | 0 → 0 |
| Winged Hero ascended | 65.8 → 62.1 | 77.1 → 71.8 | 63 → 72 | 0 → 0 |
| Claw Mutant | 59.8 → 57.4 | 62.1 → 60.7 | 108 → 111 | 1 → 1 |
| Claw Mutant ascended | 57.7 → 54.6 | 61.2 → 59.0 | 151 → 157 | 4 → 9 |
| Jugg Titan ascended | 59.9 → 58.5 | 66.2 → 64.3 | 129 → 134 | 3 → 5 |
| Ring Hero ascended | 59.3 → 56.2 | 70.9 → 68.4 | 127 → 139 | 2 → 6 |
| Ebony Mao ascended | 68.5 → 65.4 | 77.7 → 60.3 | 70 → 102 | 0 → 0 |

Base Winged Hero's team won 5 of 16 boss fights before and 15 after.
All other rows won all 16 in both scenarios. Across 256 Infinite runs,
waves cleared rose from 833 to 912 and full runs from 11 to 24.
The equipped 54-team test from wave 80 cleared 743 waves, up from 740,
with two defeats both times. All 88 kit budgets pass. Some lab ratios
remain low. Ascended Ebony Mao scored 0.788 on dummies and 0.633 on
waves, up from 0.716 and 0.570. Ascended Claw Mutant's wave ratio fell
from 0.849 to 0.815 even as his team completed more runs.

### Left unchanged

Onslay beat Dr Demice on both long fights (46.7s versus 52.4s and
58.8s versus 61.7s) and faced 41 boss cut-ins against 48. Dread Pact
beat ascended Jean Gravy on time (65.0s versus 66.4s and 71.1s versus
75.8s), though her team completed 29 Infinite runs to his eight.
Hellene's ascended team cleared 157 waves against ascended Mad Robot's
158, with slower boss wins (59.1s versus 35.4s). Symbiote Father's
team cleared 167 against Athena's 151. Rock Hero's base team dropped
from 90 to 82 clears in a trial with a stronger opening hit.
