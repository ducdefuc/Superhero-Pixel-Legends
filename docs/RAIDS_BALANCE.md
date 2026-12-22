# RD11 · Raid balance

> **Changed 2026-12-22 (`CONTENT_REBALANCE.md`, CB4).** The recommended powers are now 40,000 to 1,000,000, the
> attack curve climbs from 60 at 120k to 95 at 500k, and Mad Robot (HP 56, attack 0.78) and Dr Demise (58, 0.90)
> have new scales. The tables below, gems and pieces an hour included, are the old measurements. What raids pay an
> hour now, next to the other modes, is in `CONTENT_REBALANCE.md`, "Pay and drops an hour".

> **Changed 2026-12-16 (`docs/CODEX_TALK.md`, Problem 1).** Ultimates now play at the battle's
> speed, and the four bosses' HP multipliers were cut so a raid at its recommended power takes
> about 15 to 17.5 real seconds at 2x (longest 20.2 s in 144 fights, all won): Deceptive God
> Hard and Nightmare 74 -> 60, Mad Robot 76 -> 67, Gauntlet Titan 58 -> 46, Dr Demise 77 -> 64.
> The entry raid (52) and every attack factor are unchanged. The tables below are the RD11
> measurements on the old settings.

Local measurements · 15 December 2026

**The first raid is more forgiving.** At 30,101 power with no gear, the entry squad beat Deceptive God on Normal in 10 of 12 attempts, up from 2 of 12 on the original settings. The 25,929-power squad won once. The introductory fight has its own scale.

**The other eleven encounters averaged 44.4 seconds at 1×** across the three geared solo benchmarks, up from 33.5 seconds on the same seeds. All three saw the half-HP mechanic in all 432 attempts across the full ladder. The maxed Divine squad averaged 7.1 to 21.8 seconds per encounter. No minimum fight length, player-dependent scaling or changes to the owner's 12 recommended powers were introduced.

**Rewards reflect repeat speed.** At 2×, the matched squad earned an estimated 101,453 gems/hour on Deceptive God Nightmare before tuning. It now earns 27,554. The four Nightmare raids pay about 27,600 to 43,800 gems/hour on that benchmark. A faster squad can earn substantially more. Infinite remains the stronger sustained gem source in the tested endgame comparisons.

## Fight length

Mean seconds at 1× include cut-ins. The first two time columns compare the same ten-piece Mythic squad on the original and revised settings. The remaining columns use the revised settings. Casts count the boss's Ultimate events per matched fight. The three geared benchmarks fit each recommendation by varying level, subject to the level cap.

| Encounter | Target | Matched power | Before | Matched | MidKit | RareKit | Max | Casts |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Deceptive God Normal | 30,000 | 28,990 | 29.6 | 31.7 | 31.6 | 37.2 | 7.1 | 1.1 |
| Deceptive God Hard | 60,000 | 60,660 | 29.4 | 43.1 | 43.4 | 49.3 | 9.1 | 1.9 |
| Deceptive God Nightmare | 120,000 | 120,916 | 28.6 | 42.6 | 43.4 | 47.7 | 14.6 | 2.0 |
| Mad Robot Normal | 50,000 | 50,362 | 28.7 | 40.6 | 43.5 | 48.0 | 7.2 | 1.2 |
| Mad Robot Hard | 100,000 | 99,801 | 29.3 | 40.2 | 43.1 | 49.3 | 9.6 | 1.0 |
| Mad Robot Nightmare | 140,000 | 139,724 | 29.8 | 41.1 | 44.5 | 49.5 | 13.2 | 1.2 |
| Gauntlet Titan Normal | 70,000 | 68,659 | 37.8 | 43.8 | 42.6 | 47.1 | 10.4 | 1.9 |
| Gauntlet Titan Hard | 140,000 | 139,724 | 38.4 | 42.0 | 43.0 | 47.3 | 14.8 | 1.8 |
| Gauntlet Titan Nightmare | 180,000 | 179,122 | 37.6 | 41.9 | 44.2 | 49.0 | 18.3 | 1.8 |
| Dr Demise Normal | 90,000 | 91,047 | 29.3 | 41.7 | 43.0 | 45.8 | 10.0 | 2.6 |
| Dr Demise Hard | 180,000 | 179,122 | 29.9 | 41.7 | 42.6 | 45.1 | 17.7 | 2.1 |
| Dr Demise Nightmare | 240,000 | 238,500 | 30.1 | 41.3 | 44.2 | 49.4 | 21.8 | 1.9 |

Ultimate animations consume real time. A 45-second fight usually fits one or two boss casts on this team. Extending fights until every boss can cast three or four times would overshoot the pacing target.

The common attack curve rises from 60 at 95k power to 77 at 225k, clamped outside that range. Each boss multiplies that curve by its attack factor. HP uses the multipliers below at 30k. Both scale with the encounter's recommended power through `BossScaling`. The Snap reduces active team damage, so Titan needs a smaller HP increase.

| Encounter | HP multiplier | Attack factor |
| --- | ---: | ---: |
| Original, all | 48 | 1.00 |
| Deceptive God Normal | 52 | 0.77 |
| Deceptive God Hard and Nightmare | 60 (74 before 2026-12-16) | 0.76 |
| Mad Robot | 67 (76) | 0.81 |
| Gauntlet Titan | 46 (58) | 0.90 |
| Dr Demise | 64 (77) | 0.79 |

## Progression and parties

Each cell gives wins out of 12 in Normal / Hard / Nightmare order. All fights use four hero slots. Power ranges show independently fitted levels. The roster labels below match `tools/raids/balance.luau`.

| Squad | Owners | Power | Deceptive God | Mad Robot | Gauntlet Titan | Dr Demise |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| New | 1 | 1,698 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |
| Growing | 1 | 25,929 | 1 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |
| Entry | 1 | 30,101–42,898 | 10 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |
| MidKit | 1 | 30,545–218,428 | 12 / 12 / 12 | 12 / 12 / 12 | 12 / 12 / 12 | 12 / 12 / 12 |
| RareKit | 1 | 29,266–221,190 | 12 / 12 / 12 | 12 / 12 / 12 | 12 / 12 / 12 | 12 / 12 / 12 |
| Trained | 1 | 64,898 | 12 / 8 / 0 | 12 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |
| Bare | 1 | 94,464 | 12 / 12 / 12 | 12 / 12 / 12 | 12 / 12 / 0 | 12 / 0 / 0 |
| Matched | 1 | 28,990–238,500 | 12 / 12 / 12 | 12 / 12 / 12 | 12 / 12 / 12 | 12 / 12 / 12 |
| Duo | 2 | 28,990–238,500 | 12 / 12 / 12 | 12 / 12 / 12 | 12 / 12 / 12 | 12 / 12 / 12 |
| Trio | 3 | 30,060–239,768 | 12 / 12 / 12 | 12 / 12 / 12 | 12 / 12 / 12 | 12 / 12 / 12 |
| Party | 4 | 28,990–238,500 | 12 / 12 / 12 | 12 / 12 / 12 | 12 / 12 / 12 | 12 / 12 / 12 |
| Equipped | 1 | 367,369 | 12 / 12 / 12 | 12 / 12 / 12 | 12 / 12 / 12 | 12 / 12 / 12 |
| Max | 1 | 635,264 | 12 / 12 / 12 | 12 / 12 / 12 | 12 / 12 / 12 | 12 / 12 / 12 |
| Carry | 4 | 173,388 | 12 / 12 / 0 | 12 / 12 / 12 | 12 / 12 / 12 | 10 / 0 / 0 |
| MaxParty | 4 | 635,264 | 12 / 12 / 12 | 12 / 12 / 12 | 12 / 12 / 12 | 12 / 12 / 12 |

- **New, Growing, Entry, Trained and RareKit** use Mpaku, Agent Hero, Arrow Hero and Nicholas Furios. New starts at level 1. Growing is level 65, grade 2, Bond 4. Entry uses the same grade and Bond and reaches its ceiling at 42,898 power. Trained is ascended at level 100, grade 5, Bond 10. Only RareKit wears the benchmark gear.
- **Bare, MidKit, Matched and Equipped** use Angry Hero, Thunder Hero, Storm Mutant and Jean Gravy. Bare is ascended at level 100, grade 5, Bond 10 with no gear or pet. MidKit uses grade 3, Bond 6, ten +5 Mythics and no pet. Its last recommendation exceeds its level cap, so it fights Dr Demise Nightmare at 218,428. Matched uses the RD4 benchmark. Equipped adds level 100 and ascension.
- **Matched, RareKit and Equipped** use grade 5, Bond 10, ten +10 Mythics and five-star Allyoth. **Max** uses four level-100 Divine heroes, twelve +10 Divine pieces, grade 5, Bond 10 and the same pet. Geared heroes wear Avengers emblems and the test pieces have maximum quality. These are controlled examples, not estimates of what most players own.
- **Duo, Trio and Party** split Matched across separate synthetic owners with AUTO on and one shared pet. Trio varies the four slots by +6, 0, −6 and 0 levels before fitting. MaxParty splits Max four ways. Duo and Party reproduced Matched's combat results exactly, as did MaxParty for Max. The party countdown costs two extra seconds per win.
- **Carry** gives one owner the maxed Gauntlet Titan and each guest one unequipped level-1 hero. It cleared Titan Nightmare every time but never cleared Deceptive God Nightmare. Composition and the ability to hit the fakes matter even above the power recommendation.

## AUTO RAID throughput

Wins per hour at each speed use mean cycle time. The solo and four-owner party use the same fitted roster. Each party member gets the full payout. The two right columns give gems per hour per member at 2× before selling gear.

| Encounter | Solo 1× | Solo 2× | Solo 3× | Party 1× | Party 2× | Party 3× | Solo gems | Party gems |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Deceptive God Normal | 103.7 | 114.4 | 118.5 | 98.1 | 107.6 | 111.1 | 6,864 | 6,454 |
| Deceptive God Hard | 78.2 | 85.3 | 88.0 | 74.9 | 81.5 | 83.9 | 11,945 | 11,405 |
| Deceptive God Nightmare | 78.9 | 86.1 | 88.8 | 75.6 | 82.2 | 84.6 | 27,554 | 26,296 |
| Mad Robot Normal | 82.5 | 91.3 | 94.6 | 78.9 | 86.9 | 89.9 | 6,299 | 5,995 |
| Mad Robot Hard | 83.2 | 92.7 | 96.3 | 79.6 | 88.1 | 91.4 | 14,922 | 14,191 |
| Mad Robot Nightmare | 81.6 | 90.0 | 93.3 | 78.1 | 85.8 | 88.7 | 33,137 | 31,559 |
| Gauntlet Titan Normal | 76.9 | 87.3 | 91.4 | 73.8 | 83.3 | 87.0 | 6,809 | 6,494 |
| Gauntlet Titan Hard | 80.1 | 91.3 | 95.7 | 76.7 | 86.9 | 90.9 | 16,612 | 15,810 |
| Gauntlet Titan Nightmare | 80.3 | 91.2 | 95.5 | 76.8 | 86.8 | 90.7 | 37,922 | 36,094 |
| Dr Demise Normal | 80.5 | 89.8 | 93.4 | 77.0 | 85.5 | 88.8 | 8,080 | 7,696 |
| Dr Demise Hard | 80.5 | 90.1 | 93.9 | 77.0 | 85.8 | 89.2 | 18,926 | 18,023 |
| Dr Demise Nightmare | 81.3 | 91.2 | 95.0 | 77.8 | 86.8 | 90.3 | 43,779 | 41,668 |

A loss stops AUTO RAID. The hourly projections use only squads that won all 12 trials on that encounter and assume available bag space, immediate repeats and no disconnects. They are throughput estimates, not guaranteed hour-long streaks. A full bag or a party member leaving stops repeats.

## Rewards and pieces per hour

Gems, ore and gear odds are 40% of the original base values. The game retains the 1×, 1.15×, 1.3× and 1.5× ladder factors for gems and ore. Normal now pays one Medium scroll, Hard one Large and Nightmare two Large. Every clear still gives one emblem token, the minimum whole reward. That leaves Normal and Hard tokens unchanged and halves Nightmare tokens.

The first two columns after each encounter are **per win**. The four rarity columns are **expected pieces per hour** at 2× for Matched, before AUTO SELL. The game makes one independent roll per member per win, splits a rarity equally among its pieces, and skips absent rarities. The last column is the party expectation per member across all rarities.

| Encounter | Gems | Ore | Legendary/h | Mythic/h | Secret/h | Divine/h | Party total/h |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Deceptive God Normal | 60 | 6 | 2.74576 | 0.02288 | 0.00229 | — | 2.60534 |
| Deceptive God Hard | 140 | 14 | 4.09560 | 0.04096 | 0.00341 | — | 3.95260 |
| Deceptive God Nightmare | 320 | 28 | 6.88858 | 0.08611 | 0.00689 | — | 6.66284 |
| Mad Robot Normal | 69 | 7 | 2.19081 | 0.01826 | 0.00183 | — | 2.10418 |
| Mad Robot Hard | 161 | 16 | 4.44883 | 0.04449 | 0.00371 | — | 4.27681 |
| Mad Robot Nightmare | 368 | 32 | 7.20375 | 0.09005 | 0.00720 | — | 6.95316 |
| Gauntlet Titan Normal | 78 | 8 | — | 0.01746 | 0.00175 | — | 0.01832 |
| Gauntlet Titan Hard | 182 | 18 | — | 0.04381 | 0.00365 | — | 0.04517 |
| Gauntlet Titan Nightmare | 416 | 36 | — | 0.09116 | 0.00729 | — | 0.09371 |
| Dr Demise Normal | 90 | 9 | — | 0.01796 | 0.00180 | 0.00036 | 0.01915 |
| Dr Demise Hard | 210 | 21 | — | 0.04326 | 0.00360 | 0.00072 | 0.04532 |
| Dr Demise Nightmare | 480 | 42 | — | 0.09121 | 0.00730 | 0.00146 | 0.09514 |

The Mask drops only from Dr Demise. At 0.0016% on Nightmare its mean wait is 62,500 wins, about **685 hours** at matched solo speed. The chance within that many wins is about 63%. No pity is assumed. The original 625-hour target would require 100 wins/hour at these revised odds. At matched solo speed on Nightmare, expect a Mythic every 11–12 hours and a Secret every 137–145 hours. Selling every Legendary adds at most 3.2 expected gems per Nightmare clear on the first two bosses.

## Other modes

Infinite uses the actual wave gem formula, boss bonuses and replay from wave 1. The table shows gems per hour at 2× without first-time milestones. The raid columns use the same squads on Nightmare. A dash means the squad failed at least one test run and no sustained rate is quoted. Infinite wave rewards provide no gear rolls.

| Squad | Infinite 1–50 | Infinite 1–95 | Deceptive God | Mad Robot | Gauntlet Titan | Dr Demise |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Trained | 95,865 | — | — | — | — | — |
| Bare | 115,771 | 123,443 | 20,651 | 21,641 | — | — |
| Equipped | 107,310 | 166,241 | 53,344 | 58,426 | 53,114 | 53,644 |
| Max | 127,144 | 202,667 | 78,702 | 102,831 | 86,234 | 83,344 |

Mad Robot is the fastest Nightmare gem farm for Max, while Dr Demise pays the most on Matched. Even the fastest tested maxed raid remains below both tested Infinite loops. The stronger teams make the old 34k and 65–80k Infinite estimates unsuitable for this comparison.

Origin Boss has a separate hourly limit for each of the six bosses, shared across tiers. Clearing all six once gives the following repeat rewards per hour, excluding first-clear bonuses. Gems and ore are fixed. The gear columns give expected pieces, conditional on six wins.

| Tier | Gems | Ore | Legendary | Mythic | Secret | Divine |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Easy | 300 | 120 | 0.9 | 0.0015 | 0.0006 | — |
| Hard | 600 | 270 | 1.98 | 0.006 | 0.0015 | — |
| Nightmare | 900 | 540 | 3 | 0.06 | 0.006 | — |

## Reproducing the measurements

Run [the Luau benchmark](../tools/raids/balance.luau) with synthetic saves. Set `group` to a profile name to limit the run, or `economy` for Infinite and drop tables. The default runs 15 profiles × 12 encounters × 12 seeds, plus four Infinite runs per squad and wave limit. Use `before` to reproduce the five original pacing profiles with the same seeds and `clock` for the server timing cross-check.

The local run executed the project’s Luau simulation, roster, gear, reward and power modules in an isolated runtime with stand-ins for Roblox services. A deterministic test stream gives paired comparisons. Live RNG sequences, client performance, real player choices and network delays can differ. The party trials exercised owner-specific AUTO in one shared battle. The separate party regression covered settlement and repeat behavior with stand-ins. Live multiplayer verification is still open.

For each `raid` row the tab-separated fields are profile, boss index, tier index, target, power, first slot level, wins, attempts, total ticks, fixed-speed ticks, twists, boss casts, owners, countdown and seconds per tick. The benchmark counts the cut-in and ultimate gap at 1×, then divides the remaining ticks by the selected speed. Add three seconds for solo or five for party. Divide 3,600 by the mean cycle duration. Across 72 comparisons with `BattleSim.advance` at 60 frames per second, the largest difference was one frame.

Rarity expectations come from the sum of `RaidsRules.dropChances` for eligible pieces multiplied by the measured wins/hour. The sample is too small to estimate rare drops by counting observed items. The raid tests also checked roll boundaries, individual awards, full bags, the four boss kits, gear and party behavior.
