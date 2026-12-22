# O10 · Boss pacing and Origin rewards

> **Changed 2026-12-22 (`CONTENT_REBALANCE.md`).** Origin now asks 60,000, 250,000 and 750,000, Celestial Rush
> 1,000,000 to 1,500,000. The scaling is the same; the timings and wins below are from the first numbers.

14 December 2026 · Studio server · Rojo 34784 · Synthetic saves

## Findings

Across 900 Origin fights the median fell from **76.1 to 12.7 seconds** at 1x.
The old curve left 239 fights unfinished at the 120 second observation limit.
Every new fight finished, with a maximum of 44.3 seconds. The limit belongs to the test.
In-game Fury still starts at 75 combat seconds. The 900 fights include deliberate mismatches,
so the overall median describes this test mix.

| Squad | Normal | Hard | Nightmare |
|---|---|---|---|
| Pair | 115.0 → 25.4 (8/60) | 59.9 → 11.5 (0/60) | 31.3 → 5.7 (0/60) |
| Middle | 120.0 → 27.2 (58/60) | 78.7 → 14.7 (0/60) | 39.8 → 6.6 (0/60) |
| Strong | 28.4 → 6.6 (60/60) | 75.8 → 13.7 (60/60) | 120.0 → 23.1 (44/60) |
| Veteran | 63.8 → 14.5 (60/60) | 120.0 → 28.1 (47/60) | 95.7 → 13.2 (0/60) |
| Endgame | 20.6 → 4.2 (60/60) | 56.2 → 9.4 (60/60) | 120.0 → 15.8 (60/60) |

Each cell shows median seconds before → after, with new wins in parentheses. A baseline time of
120 means at least half the sample reached the limit. The strong squads won all 60 Hard fights
in both versions. The middle squads lost all 60 Hard fights in both. Both outcomes sped up.

## Scaling decisions

The old solo bosses inherited Story's 8% HP growth each level and a further 50% HP bonus.
The strength behind recommended power grows by 5.6% per level. HP pulled further ahead at
higher levels. The old 5% attack growth also made a clearly stronger boss slow to finish a fight.

`BossScaling.forPower` multiplies each mode's reference HP and attack by
`(recommendedPower / 30000) ^ (1 / HeroStats.POWER_CURVE)`. This reverses the nonlinear part
of the displayed power formula. The reference is a fixed encounter value. Upgrading a hero
never increases the boss's stats. Power remains an estimate because defenses, targeting, control,
origin matchups, passives and ultimates change outcomes.

- **Origin.** HP is 30 times base at 30k. Attack starts at 105 times base, with 135 for
  Nightmare to account for defensive gear. Xu Wenxu's volley overwhelmed the middle team in
  the first trials. His attack now gets a 0.8 multiplier. Mister Wicked and Elevated Evolusionary
  took longer to defeat weaker squads and get 1.3 and 1.15 respectively. Final HP fell about
  86% on Normal, 91% on Hard and 93% on Nightmare. The strongest teams can skip a special.
- **Story.** The last round of a boss stage uses 24 and 89 at 30k. All 129 stage and
  difficulty combinations were checked. Only 30 solo boss rounds have overrides. The
  follow-up below adjusts the other rounds. Star requirements and rewards are unchanged.
- **Celestial Rush.** HP and attack use 30 and 85 at 30k. This allows for ten consecutive
  bosses with 30% healing between fights and no automatic revival. Recommendations remain
  350k to 450k. Half-HP transformations, Fury, breaks and bank rules are unchanged.
- **Infinite.** Hero boss HP drops from 4 to 2.2 times base, and attack rises from 0.8 to 1.
  The existing wave curve still applies. Escorts keep their old stats. Individual seeds can
  change outcome near a checkpoint. These are fresh wave starts, not leaderboard projections.

## Cross-mode checks

Each sample uses ten seeds. Story and Celestial rows isolate the named boss with fresh heroes.
Infinite includes the rest of the wave. Times are medians at 1x, including cut-ins.

| Encounter | Team power | Seconds before → after | Wins before → after |
|---|---:|---:|---:|
| Green Imp, Normal | 40,240 | 22.1 → 6.1 | 10 → 10 |
| Green Imp, Nightmare | 268,843 | 57.8 → 9.0 | 10 → 10 |
| Teflan | 40,240 | 52.2 → 15.1 | 0 → 0 |
| Teflan | 473,078 | 106.9 → 13.6 | 10 → 10 |
| Arish | 473,078 | ≥120 → 17.0 | unfinished → 10 |
| Infinite 90 | 40,240 | 23.6 → 16.6 | 2 → 2 |
| Infinite 120 | 473,078 | 22.2 → 17.6 | 10 → 9 |

In full Celestial Rush the 268,843 team cleared 0/10 runs and the 473,078 team cleared
7/10. The latter's median run took 202 s including the breaks. All ten rounds have a single
boss. There are no regular enemies to adjust. The nine cash-out windows accounted for
90.9 s of each completed simulation, including tick rounding. The windows are unchanged.

## Story wave follow-up

The O10 boss changes left a bottleneck in the two waves before the boss. On Nightmare
1-9-7 the 121,638 squad spent an average of 104.2 s on those waves. After tuning it spent
18.6 s. Median time for the complete stage fell from 116.9 to 34.7 s for this squad and
from 44.7 to 19.2 s for the 268,843 squad.

Goons and elites keep the original curve through effective level 13, covering Normal chapters
1–3. Later levels grow HP and attack by 5.6% per level, matching recommended strength. An
additional attack multiplier rises linearly from 1 at level 13 to 3.2 at level 65, then stays
there. This shortens losses as well as wins. Hard and Nightmare use their existing level
bonuses. No boss stats changed. Shorter waves change the health and energy heroes bring
into the boss fight.

Run the `story` group of [balance.luau](../tools/origin_boss/balance.luau) on a Studio
playtest server. It checks all 43 stages on each difficulty using the nearest available
power among eight fixed teams. Mean full-stage times at 1x were 37.0 → 26.7 s on Normal,
46.0 → 26.9 s on Hard and 53.0 → 22.9 s on Nightmare. Both sweeps saw 128 wins in 129
attempts. This checks coverage with one seed per stage, not expected player win rates.

The second check uses ten identical seeds per matchup before and after the wave change.
The first two waves and full-stage columns give **mean seconds at 1x**, including losses
and cut-ins. Stage totals include intermissions. Wins are out of ten. The two Rare teams
use Trunk, Dare Demon, Galaxy Lord and Wung. Other teams use the best unrestricted four.
The weaker squad on Hard 1-8-4 lost four more attempts, a tradeoff of the higher attack.

| Stage | Team power | Waves 1 + 2 | Full stage | Wins |
|---|---:|---:|---:|---:|
| 1-1-1 Normal | 1,721 | 3.6 → 3.6 | 9.3 → 9.3 | 10 → 10 |
| 1-1-3 Normal | 1,721 | 6.9 → 6.9 | 16.1 → 16.1 | 10 → 10 |
| 1-4-3 Normal | 1,721 | 15.6 → 15.6 | 30.5 → 29.0 | 10 → 10 |
| 1-6-4 Normal | 1,721 | 38.4 → 27.0 | 69.5 → 47.3 | 10 → 10 |
| 1-8-3 Normal | 5,370 | 31.2 → 15.2 | 58.5 → 31.9 | 10 → 10 |
| 1-9-3 Normal | 5,370 | 48.2 → 22.5 | 91.1 → 47.5 | 10 → 8 |
| 1-9-6 Normal | 11,244 | 25.3 → 13.7 | 46.5 → 24.2 | 10 → 10 |
| 1-9-7 Normal | 11,244 | 29.2 → 15.1 | 41.1 → 26.8 | 10 → 10 |
| 1-8-4 Hard | 11,244 | 46.5 → 18.8 | 95.8 → 37.6 | 10 → 6 |
| 1-9-3 Hard | 40,240 | 24.5 → 10.0 | 41.0 → 18.7 | 10 → 10 |
| 1-9-6 Hard | 40,240 | 39.0 → 14.7 | 73.8 → 27.2 | 10 → 10 |
| 1-9-7 Hard | 40,240 | 44.4 → 16.0 | 58.7 → 30.8 | 10 → 10 |
| 1-9-3 Nightmare | 40,240 | 82.3 → 12.7 | 83.8 → 13.1 | 0 → 0 |
| 1-9-6 Nightmare | 121,638 | 80.2 → 15.9 | 162.3 → 32.2 | 9 → 8 |
| 1-9-7 Nightmare | 121,638 | 104.2 → 18.6 | 120.1 → 34.8 | 7 → 8 |
| 1-9-3 Nightmare | 268,843 | 21.8 → 6.7 | 36.5 → 11.7 | 10 → 10 |
| 1-9-6 Nightmare | 268,843 | 32.1 → 8.4 | 58.2 → 17.7 | 10 → 10 |
| 1-9-7 Nightmare | 268,843 | 36.1 → 9.2 | 44.1 → 18.7 | 10 → 10 |
| 1-9-7 Nightmare | 473,078 | 27.9 → 6.2 | 35.1 → 14.5 | 10 → 10 |

## Original O10 tier economy

These figures describe the pre-event tests. The [hourly event rewards](ORIGIN_BOSS.md#event-rewards) replace them. The original Normal tier is now called Easy.

| Tier | Power | Gems | Ore | Sigils | Legendary | Mythic | Secret | Any piece |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Normal | 30,000 | 50 | 20 | 1 | 24% | 0% | 0% | 24% |
| Hard | 95,000 | 100 | 45 | 2 | 30% | 5% | 0% | 35% |
| Nightmare | 225,000 | 150 | 90 | 3 | 36% | 10% | 1.5% | 47.5% |

Power targets follow the middle, veteran and geared squads. Ore increases by 5 on Hard
and 10 on Nightmare to pay for upgrades. The Legendary pools split evenly into three
pieces at 8%, 10% and 12% per item. One roll awards at most one piece. A check at 1,000
evenly spaced roll values per tier returned exactly 240, 350 and 475 drops.

Three Nightmare wins give 9 sigils per boss per day, so crafting a Mythic still takes
7 days and a Secret 23 days from zero. Raising the Secret roll from 1% to 1.5% gives about
a 63% chance of finding one in 66 wins before that craft. Gems, first clears, daily limits,
unlock conditions and crafting costs are unchanged. Eighteen Nightmare wins pay 2,700
base gems and 1,620 ore each day, up from 1,440 ore. These are design choices for playtesting.
They have not been tested against live player inventories or retention.

## Results by boss

Each tier cell gives **wins out of 10 / median seconds**. The squad power shown is the
sum of the actual hero powers with their equipment and pet bonuses.

| Boss | Squad | Power | Normal | Hard | Nightmare |
|---|---|---:|---:|---:|---:|
| Dormama | Pair | 20,218 | 0 / 21.0 | 0 / 8.1 | 0 / 4.4 |
| Dormama | Middle | 28,691 | 9 / 24.9 | 0 / 10.8 | 0 / 6.6 |
| Dormama | Veteran | 86,729 | 10 / 10.7 | 7 / 24.8 | 0 / 9.5 |
| Dormama | Strong | 187,878 | 10 / 4.2 | 10 / 11.8 | 8 / 19.5 |
| Dormama | Endgame | 329,697 | 10 / 3.1 | 10 / 8.7 | 10 / 14.1 |
| Xu Wenxu | Pair | 28,174 | 0 / 21.2 | 0 / 6.6 | 0 / 5.0 |
| Xu Wenxu | Middle | 32,373 | 9 / 26.9 | 0 / 12.1 | 0 / 6.6 |
| Xu Wenxu | Veteran | 97,858 | 10 / 13.5 | 5 / 28.3 | 0 / 12.5 |
| Xu Wenxu | Strong | 224,069 | 10 / 6.0 | 10 / 11.8 | 5 / 23.1 |
| Xu Wenxu | Endgame | 391,231 | 10 / 4.4 | 10 / 9.4 | 10 / 14.2 |
| The Creator | Pair | 25,606 | 7 / 21.6 | 0 / 12.0 | 0 / 5.7 |
| The Creator | Middle | 29,881 | 10 / 23.3 | 0 / 14.9 | 0 / 7.6 |
| The Creator | Veteran | 90,324 | 10 / 11.3 | 9 / 28.1 | 0 / 12.9 |
| The Creator | Strong | 204,959 | 10 / 5.3 | 10 / 7.2 | 10 / 19.0 |
| The Creator | Endgame | 358,764 | 10 / 4.0 | 10 / 8.7 | 10 / 10.2 |
| Odin | Pair | 30,159 | 0 / 34.5 | 0 / 12.8 | 0 / 7.6 |
| Odin | Middle | 36,535 | 10 / 28.6 | 0 / 15.0 | 0 / 7.6 |
| Odin | Veteran | 110,441 | 10 / 16.2 | 10 / 29.6 | 0 / 13.2 |
| Odin | Strong | 240,672 | 10 / 8.9 | 10 / 16.6 | 8 / 25.6 |
| Odin | Endgame | 426,518 | 10 / 9.7 | 10 / 12.7 | 10 / 22.3 |
| Mister Wicked | Pair | 23,159 | 1 / 31.5 | 0 / 13.5 | 0 / 6.6 |
| Mister Wicked | Middle | 30,806 | 10 / 22.8 | 0 / 16.7 | 0 / 6.6 |
| Mister Wicked | Veteran | 93,120 | 10 / 14.7 | 10 / 24.2 | 0 / 14.7 |
| Mister Wicked | Strong | 202,844 | 10 / 6.8 | 10 / 14.4 | 8 / 22.6 |
| Mister Wicked | Endgame | 357,991 | 10 / 4.2 | 10 / 9.3 | 10 / 16.3 |
| Elevated Evolusionary | Pair | 21,078 | 0 / 30.5 | 0 / 12.6 | 0 / 6.0 |
| Elevated Evolusionary | Middle | 30,677 | 10 / 34.3 | 0 / 16.5 | 0 / 6.6 |
| Elevated Evolusionary | Veteran | 92,732 | 10 / 14.8 | 6 / 38.1 | 0 / 17.3 |
| Elevated Evolusionary | Strong | 195,774 | 10 / 7.5 | 10 / 15.5 | 5 / 30.0 |
| Elevated Evolusionary | Endgame | 352,746 | 10 / 4.6 | 10 / 12.4 | 10 / 20.6 |

## Reproduction

Run [balance.luau](../tools/origin_boss/balance.luau) on the Studio server in Play. The
`origin` group returns rows in Pair, Middle, Strong, Veteran, Endgame order. Each squad row
starts with power and continues with Normal, Hard and Nightmare. Each tier reports wins,
median time, maximum time, half-HP transitions and boss casts. The `modes` group checks
isolated bosses and waves. The `runs` group checks complete Story stages and Celestial runs.
[verify.luau](../tools/origin_boss/verify.luau) separately tests mechanics and rewards.

- AUTO is on. The simulation uses the server tick rate of 10 Hz. Each fresh Origin fight
  uses seed `91 * bossIndex + tierIndex + 719 * trial`, with trials 1 through 10.
  The baseline uses the previous tier powers and scaling from `2b55ad8`. The first three
  seeds on every matchup were also run before editing. The reconstructed baseline matched
  all 270 readings. An unfinished fight contributes 120 s and no win.
- Pair takes two eligible heroes at level 80. Middle takes four at 55. Both start at grade 0
  and Bond 1. Veteran uses four at 100, grade 5, Bond 10. Strong adds ten S-quality Mythics
  at +10, with two slots deliberately empty on the fourth hero to match the original save.
  Endgame adds Avengers emblems and a five-star Allyoth. The script selects the roster with
  `Progress.bestTeam` for the relevant origin. Cross-mode tests remove the origin restriction.
- The sample covers one selected lineup per profile. It does not predict every manual strategy,
  every roster or the precise Infinite wall. All tests ran on local saves.
