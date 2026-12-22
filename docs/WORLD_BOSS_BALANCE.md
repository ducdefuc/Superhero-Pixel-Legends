# W11 · World Boss balance

> **Changed 2026-12-22 (`CONTENT_REBALANCE.md`, CB1 and CB7).** His damage now grows 50% every 5 s, his attack is
> 15x at 30,000 power, and the bags come at 1M, 20M, 75M, 225M and 650M. The tables below are from the first numbers.

14 December 2026 · Studio server · Rojo 34872 · Synthetic saves · `tools/world_boss/balance.luau`

Each boss fought six teams, from a new player's free Rares to a maxed team with Allyoth.
Each pairing ran 8 fights, 144 in all. The server's settings were used: AUTO on, no UNKILLABLE,
and a pool too big to fall. The owner's numbers are reported here and were not changed: 25
billion HP, the bag steps and the top 10's extras.

## Findings

- **Every fight ends with the team down.** No fight reached the 180 s cap.
  - Teams without gear (Middle, Veteran) last 66 to 79 fight seconds. That is W1's planned 60
    to 90.
  - A new player's Rares last longer, 92 to 117 s, because the boss's attack scales with their
    low power.
  - Teams with level-10 Mythics last 86 to 97 s. Maxed teams with a pet last 133 to 153 s.
    Their gear abilities, pet and emblems make them tougher than their power says.
  - The owner kept these lengths (2026-12-14): building a stronger team should pay off.
- **Damage per hour is even across the three bosses.** From New to Strong they are within 1 to 6%
  of each other. Maxed, Galaxus is 7 to 10% behind: his Hunger drains energy, and a maxed team
  lives on its ultimates. Per fight, Galaxus gets less damage from new teams (43 s of a full
  team's damage, against 55 to 60). His fights are shorter, so per hour it evens out.
- **The twists now use the team's own damage (owner, 2026-12-14).** Before, the Star Twin's HP
  and the JUDGEMENT bar came from the average damage a team of that power deals. A new player's
  Rares deal about half of that, so they never broke a JUDGEMENT (0 of 16). Now both use the
  team's own damage per second over the fight's first 40 s (`BattleSim`, `tickWorld`).
  - New teams now break 15 of 20 JUDGEMENTs and Veteran teams 5 of 8.
  - Strong and maxed teams barely change (14 of 16 and 23 of 26).
  - A team that falls apart after 40 s still misses the JUDGEMENT, as the boss's tip warns.
  - `TEAM_DPS_AT_30K` stays only as the fallback for a team that dealt nothing by 40 s.
- **25 billion HP is far beyond one player.** A maxed player at 3x needs about 43 hours of
  fighting, and his window is 4 hours. So when one player fights alone, he always escapes and
  the bags are halved. The tables below give the numbers for scaling it.
- **Two of W2's gear guesses were measured,** and the two pieces were repriced (owner,
  2026-12-14). See "The gear guesses" at the end.

## The fights

| Team | Power | Boss | Fight s (range) | Real s at 1x / 3x | Damage a fight | In s of a full team's |
|---|---|---|---|---|---|---|
| New | 1,721 | Galaxus | 94 (92 to 100) | 125 / 90 | 100K | 43 |
| | 1,721 | Infinity | 116 (107 to 121) | 161 / 126 | 138K | 59 |
| | 1,721 | The Above All | 108 (97 to 113) | 148 / 116 | 128K | 55 |
| Early | 5,370 | Galaxus | 92 (87 to 97) | 122 / 87 | 237K | 42 |
| | 5,370 | Infinity | 117 (111 to 121) | 163 / 128 | 334K | 60 |
| | 5,370 | The Above All | 106 (94 to 108) | 145 / 113 | 287K | 51 |
| Middle | 40,240 | Galaxus | 75 (70 to 76) | 97 / 69 | 1.3M | 50 |
| | 40,240 | Infinity | 69 (64 to 77) | 95 / 73 | 1.4M | 55 |
| | 40,240 | The Above All | 68 (60 to 77) | 96 / 73 | 1.4M | 55 |
| Veteran | 121,638 | Galaxus | 79 (67 to 90) | 105 / 76 | 3.4M | 55 |
| | 121,638 | Infinity | 70 (64 to 77) | 98 / 75 | 3.6M | 58 |
| | 121,638 | The Above All | 66 (54 to 70) | 90 / 70 | 3.3M | 53 |
| Strong | 268,843 | Galaxus | 97 (90 to 110) | 141 / 112 | 12.6M | 111 |
| | 268,843 | Infinity | 86 (81 to 96) | 128 / 105 | 12.2M | 108 |
| | 268,843 | The Above All | 96 (78 to 106) | 140 / 116 | 13.9M | 122 |
| Endgame | 473,078 | Galaxus | 153 (116 to 156) | 219 / 189 | 30.4M | 174 |
| | 473,078 | Infinity | 144 (115 to 157) | 213 / 188 | 33.6M | 192 |
| | 473,078 | The Above All | 133 (111 to 152) | 202 / 178 | 30.7M | 176 |

The teams, all from `Progress`, as in the other balance scripts:

- **New:** the four free Rares at level 1.
- **Early:** the four free Rares at level 15.
- **Middle:** the best four at level 55.
- **Veteran:** the best four at level 100, grade 5, bond 10.
- **Strong:** Veteran plus the ten benchmark Mythics at level 10.
- **Endgame:** Strong, everything maxed, Avengers emblems, Allyoth at 5 stars.

How to read the table:

- **Fight seconds** don't count cut-ins. The median and range are over the 8 fights.
- **Real seconds** add the cut-ins and ultimate scenes, which ran at 1x at every speed until
  2026-12-16. They now run at the battle's speed (`docs/CODEX_TALK.md`, Problem 1): a fight's
  real length at 3x is its 1x figure divided by 3, and damage per hour at 3x rises by about 90 to
  145% (with the 10 s between fights). Damage per fight is unchanged.
- **"In s of a full team's"** is the damage in seconds of an average team's damage at that power
  (W1's model planned 54 to 56). Geared teams deal far more than power's average, which is why
  the twists now use the team's own damage.

## Damage per hour and the bags

An hour assumes 10 s between fights for the result, FIGHT AGAIN and the walk in (a proposal).

| Team | Galaxus, an hour at 3x (1x) | Infinity | The Above All | Spread | Bags from one fight | Damage bags from an hour at 3x |
|---|---|---|---|---|---|---|
| New | 3.6M (2.7M) | 3.6M (2.9M) | 3.6M (2.9M) | 1% | 0 | 1 |
| Early | 8.8M (6.4M) | 8.7M (6.9M) | 8.4M (6.7M) | 4% | 0 | 2 |
| Middle | 60.1M (44.2M) | 62.5M (49.3M) | 62.9M (49.4M) | 4% | 1 | 3 |
| Veteran | 141M (106M) | 150M (119M) | 148M (119M) | 6% | 1 | 4 |
| Strong | 372M (301M) | 380M (318M) | 396M (333M) | 6% | 2 | 5 |
| Endgame | 549M (477M) | 612M (541M) | 590M (523M) | 11% | 3 | 5 |

Fighting time at 3x to reach each bag step (damage bags only, in one window):

| Team | 500K (1 bag) | 5M (2) | 25M (3) | 100M (4) | 250M (5) |
|---|---|---|---|---|---|
| New | 8 min | 1.4 h | 6.9 h | 27.5 h | 68.9 h |
| Early | 3 min | 35 min | 2.9 h | 11.6 h | 29.0 h |
| Middle | 1 fight | 5 min | 24 min | 1.6 h | 4.0 h |
| Veteran | 1 fight | 2 min | 10 min | 41 min | 1.7 h |
| Strong | 1 fight | 1 fight | 4 min | 16 min | 39 min |
| Endgame | 1 fight | 1 fight | 1 fight | 10 min | 26 min |

A window is 4 hours, so a new player reaches 2 bags at most and a Middle team about 4. Strong
and maxed teams reach the top step within the hour.

**One player alone.** Whoever is alone on the leaderboard is #1, worth 5 extra bags. He always
escapes, so the bags are halved and rounded up:

- one fight of any damage pays 3 bags;
- 5M damage pays 4;
- 100M pays 5, the most one player alone gets from a window.

With six windows a day, that is 18 to 30 bags a day for a player who plays every window. If he
fell, the same player would get his damage bags plus 5, up to 10.

## What 25 billion HP means

| Team | Damage an hour at 3x | Share of 25B in an hour | Hours alone to fell him | Players fighting all 4 hours to fell him in his window |
|---|---|---|---|---|
| New | 3.6M | 0.015% | 6,887 | 1,722 |
| Early | 8.6M | 0.035% | 2,898 | 725 |
| Middle | 61.8M | 0.25% | 404 | 102 |
| Veteran | 146M | 0.59% | 171 | 43 |
| Strong | 383M | 1.5% | 65 | 17 |
| Endgame | 584M | 2.3% | 43 | 11 |

Hours of fighting at 3x for one player to fell him, at other HP (for scaling it by hand):

| HP | New | Early | Middle | Veteran | Strong | Endgame |
|---|---|---|---|---|---|---|
| 25B (now) | 6,887 h | 2,898 h | 404 h | 171 h | 65 h | 43 h |
| 5B | 1,377 h | 580 h | 81 h | 34 h | 13 h | 8.6 h |
| 1B | 275 h | 116 h | 16 h | 6.8 h | 2.6 h | 1.7 h |
| 500M | 138 h | 58 h | 8.1 h | 3.4 h | 1.3 h | 0.9 h |
| 250M | 69 h | 29 h | 4.0 h | 1.7 h | 0.7 h | 0.4 h |

Damage per hour grows about 160 times from a new team to a maxed one. One fixed HP can't suit
every stage of a player's growth:

- an HP a maxed player fells in an hour (about 500M) takes a Middle player 8 hours;
- an HP a Middle player fells in his window (about 250M) falls to a maxed player in 26 minutes.

**For the owner (proposals, nothing changed):**

- **Keep 25B** if the boss is meant to be a shared goal that seldom falls. When one player plays
  alone, he gets 3 to 5 bags a window and the bar hardly moves (2.3% an hour at most).
- **Lower it to 1B to 5B** if a maxed player alone should be able to fell him on a long day of
  play. Each fall pays his damage bags plus 5 instead of half.
- **To match the player's progress,** the HP would have to follow the players' power. That is
  a rule change, not a number change, so it isn't in W11. `Open for the owner` in
  `WORLD_BOSS.md` already proposes an admin command to set the next boss's HP without a publish.

## The twists, before and after

| Team | Star Twin falls a fight, before → after | JUDGEMENTs broken / missed, before → after |
|---|---|---|
| New | 2.0 → 3.0 | 0 / 16 → 15 / 5 |
| Early | 2.0 → 3.0 | 0 / 16 → 13 / 6 |
| Middle | 1.0 → 1.0 | 6 / 2 → 7 / 1 |
| Veteran | 1.0 → 1.0 | 2 / 6 → 5 / 3 |
| Strong | 2.0 → 1.8 | 15 / 1 → 14 / 2 |
| Endgame | 4.3 → 4.1 | 24 / 2 → 23 / 3 |

The JUDGEMENT asks for 6 s of the team's damage in 8 s. A team that keeps three-quarters of its
pace breaks it. A team with heroes down misses it.

## The gear guesses

The script also counted every hero's damage in five modes. It measured how much of the damage
landed on enemies with more max HP than the hero (`BIGGER`). It also measured how much of the
Ring of Absolute Infinity's Unhit bonus each hero would have kept (`UNHIT`: seconds since last
hurt, up to 10).

| Mode | Battles | Damage on bigger enemies (places 1 to 4) | Unhit kept (places 1 to 4) |
|---|---|---|---|
| Story, every 6th stage, Normal and Hard | 16 | 0.47 (0.29, 0.47, 0.53, 0.59) | 0.36 (0.14, 0.22, 0.62, 0.48) |
| Infinite, waves 5 to 145 | 15 | 0.83 (0.68, 0.89, 0.90, 0.83) | 0.27 (0.24, 0.20, 0.33, 0.35) |
| Origin Boss, Normal | 6 | 0.97 (0.95, 0.97, 0.98, 1.00) | 0.21 (0.14, 0.23, 0.32, 0.19) |
| Celestial Rush, a whole run | 1 | 1.00 | 0.80 (0.71, 0.73, 0.95, 0.82) |
| World Boss | 9 | 1.00 | 0.55 (0.42, 0.58, 0.59, 0.60) |

- **`BIGGER` 0.45 → 0.75.**
  - At +25%, the Planetbreaker Gauntlet was 1.7x its budget.
  - It now gives **+15% damage to bigger enemies** (1.02x).
- **`UNHIT` 0.6 → 0.45.**
  - At 2.5% a second up to 25%, the Ring of Absolute Infinity was 0.8x its budget.
  - It now gives **3.5% a second, up to 35%** (1.04x).
- **`REVIVE` stays a guess.** In the World Boss every hero falls in every fight, so the Armor of
  Omnipotence's revive always fires there. How much the extra seconds are worth depends on the
  wearer, so its price (2.0) stays.

`gear_plan.py`, `GEAR_PLAN.md`, `GearDefinitions` and `verify_w6.luau` carry the new values. The
18 pieces' passives are still 0.95 to 1.07 of their budgets.

## Checks

- `balance.luau`: every fight ended, all of them as Defeated.
- `verify_w5.luau`: all 32 checks pass.
  - The forced missed JUDGEMENT now raises the bar once it opens, since the bar is set from the
    team's own damage.
  - The measured average is still 20,954.
- W6's checks pass for the two repriced pieces (+15% against a bigger enemy, 1.175 at 5 s
  unhit, capped at 1.35, reset by a hit). Their in-game texts say the new numbers.
- No script errors in the playtest. Selene and StyLua are clean.
