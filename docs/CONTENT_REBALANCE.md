# Content rebalance: the new power, and every mode harder

On 2026-12-22 the owner made rarer heroes stronger (`KIT_PLAN.md`, "The power ladder") and asked to
change the existing content to match, in batches. This file is the plan, the measurements behind it and
the batches' status. One batch per session, with the `build-batch` skill.

## The owner's rules (2026-12-22)

1. **No new difficulties and no new modes.** Nightmare is "the absolute last". Only numbers change.
2. **Everything gets harder.** "A full legendary team even though maxed should not even be able to beat
   celestial."
3. **Power counts everything a team has built up,** gear included, not just the base stats.
4. **Story is one climb,** from act 1 Normal to act 5 Nightmare, and never drops back ("Story over five acts").
   The other modes follow the same idea: no big jumps.
5. **Power has no ceiling.** The old 1,000,000 mark is gone, and recommended powers go as high as needed.

Unchanged from before: Story is for ore, materials and XP, Infinite for gems, emblems and scrolls, the
boss modes for items. (Since 2026-12-23 Story's player XP is held to about Infinite's rate: `PLAN.md`,
"Story pays player XP at Infinite's rate".)

## The new power (CB1, built)

A hero's power is still `0.38 x strength^1.3`. Its strength was HP and plain attack damage only. It now
also counts, in `HeroStats.strength` and `PowerConfig`:

- the hero's ultimate and passive, by rarity, better when ascended, and more with special and energy gain;
- the passives and abilities of its gear, by grade;
- its quarter share of the pet's skill.

What each is worth comes from the budgets they were designed to (`price.py`, `gear_plan.py`,
`pet_plan.py`); `tools/battle/power_check.py` checks they still match. Team-ups count through their stat
bonus. Their status effects don't count, as they have no design budget.

**Does it fit real fights?** 120 random squads against five bosses each. The number is the strength of
boss the squad beat, divided by its own power, so 1.00 is a perfect match:

| Squad | Old power | New power |
|---|---|---|
| No gear | 1.30 | 1.01 |
| Legendary gear | 1.56 | 1.00 |
| Mythic gear | 1.94 | 0.98 |
| Mythic gear, emblem, Bond 10, pet | 2.23 | 1.05 |
| Divine gear, emblem, Bond 10, pet | 2.33 | 1.03 |

So the old number showed a fully built team at less than half of what it could beat.

**Average power of one hero, level 100, no gear:**

| Rarity | New (+0) | Maxed (+5, ascended if it can) |
|---|---|---|
| Rare | 10.3K | 16.6K |
| Epic | 12.1K | 19.7K |
| Legendary | 16.2K | 23.4K |
| Mythic | 28.8K | 40.9K |
| Secret | 48.9K | 55.3K |
| Divine | 70.5K | 79.9K |

- **Secret and Divine stats went up again,** to x1.75 and x1.85 (from x1.6 and x1.7 earlier the same day).
  With abilities counted, 4 of 25 new Secrets showed less power than a maxed Mythic of their class. Now
  it's 25 of 25, and Mythic over Legendary (72 of 72) and Divine over Secret (13 of 13) hold too.
- **A brand-new team** still shows about 1,800.
- **Bosses are as strong as before at the same recommended power.** Only the World Boss reads the team's
  own power, so his attack number went from 20 to 15 to keep his fights as they were, and the stand-in for
  a team's damage (`TEAM_DPS_AT_30K`) from 22,123 to 10,993, measured (10,684 since CB7's faster growth).
- **On screen:** seven-digit powers fit everywhere they were tried (battle, Play, Story, Heroes, hero
  detail, Origin, Rush). Where there's little room they're short (CB8, `SuperheroTheme.powerText`): 1.02M in the
  battle HUD, and 614K / 250K on the Story stage card, which was 6 to 7 pixels high on a phone and is now 10 to 11.

## The new numbers

**Approved by the owner, 2026-12-22,** and all in the game files (CB3 to CB7).

| Mode | Setting | Today | New |
|---|---|---|---|
| Story act 1 | Normal | 2K to 40K | 2K to 60K |
| | Hard | 40K to 100K | 60K to 140K |
| | Nightmare | 100K to 200K | 140K to 250K |
| Story acts 2 to 5 | (act 2 built 2026-12-24) | see "Story over five acts" | |
| Origin Boss | Easy / Hard / Nightmare | 30K / 95K / 225K | 60K / 250K / 750K |
| Raids, Normal | God / Robot / Titan / Demise | 30K / 50K / 70K / 90K | 40K / 55K / 75K / 100K |
| Raids, Hard | | 60K / 100K / 140K / 180K | 130K / 170K / 230K / 310K |
| Raids, Nightmare | | 120K / 140K / 180K / 240K | 410K / 550K / 750K / 1.0M |
| Raids, attack ramp | low / high / from / to | 60 / 77 / 95K / 225K | 60 / 95 / 120K / 500K |
| Raids, Mad Robot | HP / attack scale | 67 / 0.81 | 56 / 0.78 |
| Raids, Dr Demise | HP / attack scale | 64 / 0.79 | 58 / 0.90 |
| Celestial Rush | boss 1 to boss 10 | 350K to 450K | 1.0M to 1.5M |
| World Boss | his damage grows | 25% every 10 s | 50% every 5 s |
| World Boss | damage for 1 / 2 / 3 / 4 / 5 bags | 0.5M / 5M / 25M / 100M / 250M | 1M / 20M / 75M / 225M / 650M |
| World Boss | extra bags for #1 / #2 / #3 / #4 / #5 to #10 (owner, after CB8) | 10 / 8 / 6 / 4 / 3 | 10 / 8 / 6 / 4 / 2 |

**The same rule as Story: no big jumps.** Each raid is about a third harder than the one before it, from the
first Normal to the last Nightmare, and Celestial Rush starts where the raids end. Raids keep their unlocks:
a win opens both the next boss and the same boss's next difficulty. Origin Boss has only three tiers, so
they sit on Story's steps: Easy at the end of act 1 Normal, Hard at the end of act 1 Nightmare, and
Nightmare at the end of act 2 Nightmare (act 3 Hard, before the ranges of 2026-12-24). Infinite's waves need no change: it has no end and grows a little every wave.

Mad Robot's scale changes because he was harder than Gauntlet Titan, who comes after him, and Dr Demise's
because his long fight made him harder than his number said.

**The levels on screen** come from the powers, by the same rule as today's (it gives today's Raids and Origin
Boss levels exactly). Rush's are only labels, 72 to 90 today; the same rule gives 115 to 121, so that they
don't sit below the raids' (proposal):

| Mode | Today | New |
|---|---|---|
| Origin Boss, Easy / Hard / Nightmare | 65 / 82 / 94 | 75 / 95 / 111 |
| Deceptive God, Normal / Hard / Nightmare | 65 / 75 / 85 | 70 / 86 / 102 |
| Mad Robot | 73 / 82 / 87 | 74 / 90 / 107 |
| Gauntlet Titan | 77 / 87 / 91 | 78 / 94 / 111 |
| Dr Demise | 81 / 91 / 95 | 82 / 98 / 115 |

## Who beats what

Measured 2026-12-22 on a Studio playtest server with `tools/battle/modes.luau`, all on the new power and
hero stats. All are level 100 unless it says so; **max** is +5, and ascended if possible. The Mythic,
Secret and Divine squads and "Legendaries, max" wear +10 best-grade Mythic gear unless it says Divine,
with Bond 10, an emblem and a 5-star Allyoth. "Rares, max", "Epics, max" and "Legendaries, new" wear +5
average-grade Legendary gear and have no pet. "Rares, level 50" wear nothing. Ten fights each, 30 for
Origin.

**Today:**

| Squad | Power | Story, last boss N / H / NM | Origin Nightmare | Raids Nightmare (God, Robot, Titan, Demise) | Celestial Rush |
|---|---|---|---|---|---|
| Rares, level 50 | 20K | 0 / 0 / 0 | 0% | 0, 0, 0, 0 | - |
| Rares, max | 124K | 10 / 10 / 0 | 10% | 3, 0, 0, 0 | - |
| Epics, max | 144K | 10 / 10 / 9 | 3% | 10, 10, 10, 0 | - |
| Legendaries, new | 107K | 10 / 10 / 0 | 7% | 10, 0, 0, 6 | - |
| Legendaries, +3, +5 Mythic gear | 191K | 10 / 10 / 10 | 23% | 10, 9, 10, 10 | 0 of 10 |
| **Legendaries, max** | 614K | 10 / 10 / 10 | 100% | 10, 10, 10, 10 | **9 of 10** |
| Mythics, new | 741K | 10 / 10 / 10 | 100% | all | 10 of 10 |
| Mythics, max | 1.02M | 10 / 10 / 10 | 100% | all | 10 of 10 |
| Secrets and Divines | 1.40M to 3.65M | 10 / 10 / 10 | 100% | all | 10 of 10 |

**With the new numbers** (Story has its own section below; gear words as there), run in Studio's Edit
mode and rerun from clean files before building. Raids and Rush: 8
fights each; Origin: 18, three for each boss. World Boss bags are for one hour of fights at 2x speed:

| Squad | Power | Raids it wins at least half the time | Origin Easy / Hard / Nightmare | Celestial Rush | World Boss, an hour | Bags today -> new | Infinite, last wave |
|---|---|---|---|---|---|---|---|
| Rares, new, level 1 | 1.8K | - | - | - | 3M | 1 -> 1 | 32 |
| Rares +2, level 50, no gear | 20K | - | 0 / 0 / 0% | - | 23M | 2 -> 2 | 72 |
| Rares +2, level 75, basic Legendary gear | 55K | Normal: God, Robot | 22 / 0 / 0% | - | 48M | 3 -> 2 | 89 |
| Rares, max, basic Legendary gear | 116K | all Normal | 83 / 11 / 0% | - | 87M | 3 -> 3 | 101 |
| Legendaries, new, basic Legendary gear | 106K | all Normal; Hard: God | 100 / 0 / 0% | - | 107M | 4 -> 3 | 101 |
| Legendaries +3, basic Mythic gear | 190K | all Hard; Nightmare: God | 100 / 33 / 0% | - | 174M | 4 -> 3 | 115 |
| Epics, max, good Legendary gear | 213K | Hard: all but Demise | 100 / 56 / 0% | - | 149M | 4 -> 3 | 111 |
| Legendaries, max, good Mythic gear | 337K | all Hard; Nightmare: God | 100 / 83 / 0% | 0 bosses | 264M | 5 -> 4 | 119 |
| **Legendaries, max, best Mythic gear** | 614K | all Hard; Nightmare: God, Demise | 100 / 100 / 33% | **0 bosses** | 376M | 5 -> 4 | 127 |
| Mythics, max, best Mythic gear | 1.02M | all | 100 / 100 / 72% | 6 bosses, 0 of 8 clears | 454M | 5 -> 4 | 139 |
| Legendaries, max, best Divine gear | 1.10M | all | 100 / 100 / 78% | 3 bosses, 0 of 8 | - | - | - |
| Secrets, new, best Mythic gear | 1.40M | all | 100% | 4 of 8 clears | 768M | 5 -> 5 | 141 |
| Divines, new, best Mythic gear | 1.82M | all | 100% | 5 of 8 clears | 927M | 5 -> 5 | 140 |
| Divines, max, best Divine gear | 3.65M | all | 100% | 8 of 8 clears | 1,127M | 5 -> 5 | 149 |

- **The Origin columns are wrong** (both tables; found in CB5). They were measured with the mixed squads of the
  first column, but each Origin boss only lets in heroes of his own origin. See "Origin Boss with squads he lets
  in" below.
- **The last two Divine squads** had Symbiote Father in Gauntlet Titan's place for the World Boss and
  Infinite, because of the Snap bug.
- **Squads matter in raids.** Four Legendaries beat Dr Demise at half his number, and maxed Epics or a
  Mythic squad with two snipers (929K) won none of 10. His Retort strikes back at every ultimate.
- **The World Boss columns were measured before his damage grew faster** (50% every 5 s, owner). The newer
  figures, with about 10% less damage in an hour, are in "World Boss, Infinite and what else uses power".
- **The start of the game is nearly the same.** With Rares at level 1, 5, 10 and 15, Story Normal is won up
  to the same stage as today. At level 25 it's stage 1-6-3 instead of 1-7-4.
- **Hard and Nightmare get harder for Rare to Legendary players than today.** That is rule 2, but players will
  notice it, in Raids and Origin Boss most of all. Corrected 2026-12-22, from the game's own files: +3
  Legendaries at 191K still clear act 1's last Nightmare chapter (8 to 10 wins of 10 on each stage).
- **New Divines do a little worse than new Secrets** in Rush. When they win they're faster, but they
  fall more often. It's the mix of heroes (CB3): in 12 more runs each, new Secrets cleared 10, new Divines 8,
  and the Divines with Symbiote Father in Gauntlet Titan's place 2.
- **One squad per row.** Other heroes of the same rarity will do somewhat better or worse.

### Origin Boss with squads he lets in

Measured 2026-12-22 from the game's own files, 20 fights a boss. Each squad is the origin's strongest four up to
that rarity, in the gear named above ("Who beats what"). Power is the average over the six origins; it differs a
lot between them, because some origins have only one or two Rares or Mythics.

| Squad | Power | Easy (60K) | Hard (250K) | Nightmare (750K) | Nightmare wins of 20: Dormama, Xu Wenxu, The Creator, Odin, Mister Wicked, Elevated Evolusionary |
|---|---|---|---|---|---|
| Rares, max | 81K | 50% | 0% | 0% | 0, 0, 0, 0, 0, 0 |
| Epics, max | 130K | 99% | 3% | 0% | 0, 0, 0, 0, 0, 0 |
| Legendaries, new | 108K | 100% | 0% | 0% | 0, 0, 0, 0, 0, 0 |
| Legendaries +3 | 197K | 100% | 15% | 0% | 0, 0, 0, 0, 0, 0 |
| Legendaries, max | 643K | 100% | 100% | 18% | 4, 2, 2, 13, 0, 1 |
| Mythics, new | 662K | 100% | 100% | 18% | 17, 0, 0, 0, 4, 0 |
| Mythics, max | 930K | 100% | 100% | 78% | 20, 7, 19, 13, 20, 15 |
| Secrets, new | 918K | 100% | 100% | 85% | 20, 17, 19, 18, 20, 8 |
| Secrets, max | 1.18M | 100% | 100% | 100% | all |
| Divines, new | 1.33M | 100% | 100% | 100% | all |
| Divines, max | 2.74M | 100% | 100% | 100% | all |

**Four bosses hit softer on Nightmare (approved by the owner 2026-12-22, `OriginBossConfig.NIGHTMARE_ATTACK`):**
Odin x0.6, Xu Wenxu, Mister Wicked and Elevated Evolusionary x0.7. Dormama and The Creator, the powers, HP, Easy
and Hard stay.

- **Why:** without it Nightmare was much harder than the owner had approved from the wrong table: maxed
  Legendaries won 7% (33% approved), maxed Mythics 42% (72%), new Secrets 50% (100%).
- **Odin was the worst.** Of 210 squads of maxed Cosmic heroes, Mythic at most, none beat his Nightmare half the
  time. Xu Wenxu fell to 4 of 210 of his origin's, Elevated Evolusionary to 5, Mister Wicked to 12.
- **The live game hides it.** The Mythic Cosmic squads (913K new, 1.27M maxed) won half their fights when his
  Nightmare asked about 360K and 460K. The live game asks 225K, so they pass; 750K is far past it.

## World Boss, Infinite and what else uses power

Checked 2026-12-22, after the owner asked what wasn't covered. **The owner approved the changes in this section
the same day** and made the World Boss's damage grow faster than proposed, with slightly lower bag steps. Still open: his HP.

**World Boss**

- **The bags are for a whole window.** Each boss is alive for one hour, so "an hour" in the tables is the most
  a player can do.
- **His damage grows 50% of its start every 5 seconds (owner),** was 25% every 10 s: `RAMP_EVERY` 5, `RAMP_STEP`
  0.5. That is x2 at 10 s, x5 at 40 s and x7 at 60 s (was x1.25, x2 and x2.5). Nine fights a squad, his
  starting attack unchanged (`ATTACK_AT_30K` 15):
  - Fights last 47 to 63 s for teams up to 340K power, and 52 to 124 s for the strongest (were 73 to 134 s
    and 131 to 180 s).
  - No fight reaches the 180 s limit any more. Before, most of the strongest teams' did.
  - Every fight still gets to his special move at 40 s; the shortest ended at 41 s.
- **Bag steps: 1M / 20M / 75M / 225M / 650M (approved).** They were to be 1M / 20M / 80M / 250M / 750M. A team deals about 10% less in an hour,
  because more of it goes to the 10 s between fights. That is just enough to cost some teams a bag. These steps
  give every squad the bags approved in "Who beats what":

| Squad | Power | Fight, seconds | An hour now | With +50% every 5 s | Bags, first steps | Bags, final steps |
|---|---|---|---|---|---|---|
| Rares, new, level 1 | 1.8K | 47 | 3M | 3M | 1 | 1 |
| Rares +2, level 50, no gear | 20K | 47 | 23M | 21M | 2 | 2 |
| Rares +2, level 75, basic Legendary gear | 55K | 49 | 48M | 43M | 2 | 2 |
| Rares, max, basic Legendary gear | 116K | 51 | 87M | 79M | **2** | 3 |
| Legendaries, new, basic Legendary gear | 106K | 59 | 107M | 101M | 3 | 3 |
| Legendaries +3, basic Mythic gear | 190K | 63 | 174M | 156M | 3 | 3 |
| Epics, max, good Legendary gear | 213K | 52 | 149M | 137M | 3 | 3 |
| Legendaries, max, good Mythic gear | 337K | 61 | 264M | 237M | **3** | 4 |
| Legendaries, max, best Mythic gear | 614K | 73 | 376M | 343M | 4 | 4 |
| Mythics, max, best Mythic gear | 1.02M | 82 | 454M | 412M | 4 | 4 |
| Secrets, new, best Mythic gear | 1.40M | 124 | 768M | 732M | **4** | 5 |
| Divines, new, best Mythic gear | 1.82M | 79 | 927M | 810M | 5 | 5 |
| Divines, max, best Divine gear | 3.65M | 81 | 1,127M | 998M | 5 | 5 |

- **His HP (the owner's number) needs a look once CB2 is in.** Snap takes a tenth of his HP a cast, so today one
  Gauntlet Titan brings him down almost alone. Without it, 25 billion takes 25 maxed Divine teams, 73 maxed
  Legendary teams or about 320 maxed Rare teams fighting the whole hour. Players get their bags either way,
  but "BE THERE FOR 5 WORLD BOSS KILLS" needs him to fall. Proposal: keep 25 billion at first, read how much
  damage a normal window gets, and set his HP a little under that.

**Infinite**

- **The waves stay as they are.** They climb smoothly and tell teams apart (34 for a new player, 149 for maxed
  Divines). Harder waves would also leave today's records on the BEST WAVE board out of reach.
- **The gems an hour stop growing at about 190K power.** Stronger teams get further, but the last waves are slow.
  Full runs from wave 1 at 2x speed, two a squad:

| Squad | Power | Wave | Minutes | Gems an hour now | With +3% |
|---|---|---|---|---|---|
| Rares, new, level 1 | 1.8K | 34 | 2 | 35K | 35K |
| Rares +2, level 75, basic Legendary gear | 55K | 89 | 6 | 87K | 87K |
| Rares, max, basic Legendary gear | 116K | 104 | 7 | 95K | 95K |
| Legendaries +3, basic Mythic gear | 190K | 114 | 8 | 104K | 110K |
| Legendaries, max, best Mythic gear | 614K | 129 | 10 | 102K | 120K |
| Mythics, max, two squads | 1.02M / 1.30M | 139 / 134 | 14 / 8 | 81K / 142K | 105K / 177K |
| Secrets, new, two squads | 1.40M / 1.42M | 143 / 142 | 18 / 11 | 70K / 113K | 95K / 150K |
| Divines, new | 1.88M | 139 | 9 | 126K | 163K |
| Divines, max, best Divine gear | 3.76M | 149 | 13 | 101K | 144K |

- **+3% gems for each wave past 100 (approved)** (wave 110 pays 1.3 times, wave 149 about 2.5 times). Offline gems
  keep today's formula, because they pay by best wave for up to 48 hours.
- **"REACH WAVE 200" can't be done:** the best team gets to 149, and wave 200's enemies have about 160 times the
  HP of wave 149's. It becomes REACH WAVE 150, same reward (approved).

**The rest**

- **Daily quest "BEAT 3 CELESTIALS IN BOSS RUSH"** comes up about one day in three, and the bonus for all five
  quests needs it. With Rush at 1.0M, no team under about 1M could do it. It becomes "WIN A
  RAID" (approved; the first is 40K). It needs a new counted stat (`RewardsConfig.STATS`).
- **Duels** read the same hero stats. The same team against itself comes out about even (55 to 45 in 100), and
  maxed Mythics beat maxed Legendaries, and new Secrets beat maxed Mythics, 20 of 20. No change.
- **The TEAM POWER and STRONGEST HERO boards** keep a player's old power until they next play. Geared players'
  power went up, so an old score only sits too low, and it fixes itself. No change.
- **Progress stays.** Cleared stages, opened raids and SKIP on cleared stages aren't touched.
- **BEAT** (25 Infinity Gems, 10 a day) still clears any open Story stage, however hard. No change.

## Gear drops: about half, on purpose

Checked 2026-12-22 in a last sweep before building. Harder raids push each team to an easier difficulty, where the
drop chances are lower, so most teams earn about half the Mythic gear they do today. **The owner wants that:
players get too much today. The drop chances stay as they are; don't raise them to make up for it.** Secret and
Divine gear from raids also falls to about half for most of these teams. Best Mythic income an hour in raids, at
2x speed with 15 s between fights:

| Squad | Power | Today | New |
|---|---|---|---|
| Rares +2, level 75, basic Legendary gear | 55K | 0.26 | 0.23 |
| Rares, max, basic Legendary gear | 116K | 0.50 | 0.37 |
| Legendaries, new, basic Legendary gear | 106K | 1.04 | 0.52 |
| Legendaries +3, basic Mythic gear | 190K | 1.24 | 0.59 |
| Epics, max, good Legendary gear | 213K | 1.72 | 0.72 |
| Legendaries, max, good Mythic gear | 337K | 1.56 | 0.94 |
| Legendaries, max, best Mythic gear | 614K | 1.80 | 1.02 |
| Mythics, max, best Mythic gear | 1.02M | 1.93 | 1.17 |

- **Raids are still the best place for Mythic gear.** Story gives 0.18 to 0.57 an hour (0.18 to 0.59 today).
- **Origin Boss, Story and Celestial Rush** keep their chances too.
- **Also checked, no change needed:** the Story stars' time limits (chapter 9's boss falls in 25 to 29 s at about the
  recommended power, the limit is 60), the tutorial's reward, duels, leaderboards and SKIP.

## Pay and drops an hour (CB8)

Measured 2026-12-22 with `tools/battle/farm.luau`, from the game's own files: the 13 squads of `modes.luau` in every
mode, at 2x with AUTO on, 5 s between fights (the win's banner, then AUTO's 3 s), no passes, no first-clear bonuses.
"Before" is the live game's numbers. Each cell is the most an hour of that mode gives of that reward. The table above
used 15 s between fights, so its numbers are lower.

| Squad | Power | Raids: Mythic gear, before | Raids: Mythic gear, new | Story: Mythic gear, new | Infinite: gems, before | Infinite: gems, new | Raids: gems, new | Story: XP, new |
|---|---|---|---|---|---|---|---|---|
| RareMid | 20K | none | none | 0.26 | 70K | 70K | none | 198K |
| RareMax | 124K | 0.68 | 0.52 | 0.41 | 93K | 93K | 5K | 440K |
| EpicMax | 144K | 1.75 | 0.78 | 0.45 | 97K | 99K | 7K | 585K |
| LegendaryNew | 107K | 1.39 | 0.66 | 0.39 | 84K | 85K | 8K | 441K |
| LegendaryBuilt | 191K | 1.80 | 0.85 | 0.51 | 104K | 109K | 10K | 609K |
| LegendaryMax | 614K | 2.50 | 1.34 | 0.76 | 97K | 114K | 18K | 853K |
| LegendaryMaxDivineGear | 1.10M | 2.87 | 1.64 | 0.80 | 81K | 105K | 22K | 988K |
| MythicNew | 741K | 2.73 | 1.16 | 1.05 | 76K | 96K | 15K | 986K |
| MythicMax | 1.02M | 2.75 | 1.43 | 0.95 | 80K | 103K | 18K | 1,244K |
| SecretNew | 1.40M | 5.62 | 2.89 | 1.22 | 82K | 108K | 39K | 1,213K |
| SecretMax | 1.58M | 5.89 | 2.94 | 1.25 | 80K | 106K | 40K | 1,329K |
| DivineNew | 1.82M | 4.38 | 2.21 | 1.03 | 120K | 155K | 34K | 1,192K |
| DivineMax | 3.65M | 6.56 | 2.84 | 1.22 | 119K | 166K | 38K | 1,467K |

- **Raid Mythic gear is 42% to 57% of before** for every squad but maxed Rares (77%), as the owner wants. Secret and
  Divine gear from raids: 45% to 67%, maxed Rares 84%.
- **Raids stay the best place for Mythic gear** for every squad that can win one. New Mythics are the closest: 1.16
  against Story's 1.05.
- **Story leads in ore, materials and XP** for all 13. The one tie is XP for RareMid: 198K against Infinite's 200K.
  Player XP was cut to about Infinite's rate the day after (`PLAN.md`, "Story pays player XP at Infinite's rate"), so
  the table's last column is out of date; Story still leads in the hero XP that fighting gives.
- **Infinite leads in gems and scroll XP** for all 13. Before, raids gave Secret squads more gems than Infinite (86K
  and 90K against 82K and 80K), and Secrets and maxed Divines more scroll XP.
- **Emblem tokens: Story leads, and that stays** (owner, 2026-12-22). It was so before the rebalance too: Story gives
  850 to 1,130 an hour, Infinite 540 to 880, and only RareMid gets more in Infinite. Both roll the same 20% an enemy
  (`EmblemConfig.TOKEN_CHANCE`), and Story's short fights have more enemies an hour.
- **Origin, World Boss and Rush** pay little an hour by design (their limits): at most 0.06 Mythic pieces from an
  hour's six Origin wins, 5 bags from an hour of World Boss, 0.36 Secret or Divine pieces from a day's Rush.

## Story over five acts

Story will have five acts, and it's **one climb that never drops back** (owner, 2026-12-22): all three
difficulties of an act, then the next act carries on from there. Each step starts where the last one ended.

| Act | Normal | Hard | Nightmare |
|---|---|---|---|
| 1 Street Legends | 2K to 60K | 60K to 140K | 140K to 250K |
| 2 Technological Warfare | 250K to 400K | 400K to 575K | 575K to 750K |
| 3 Age of Evolution | 750K to 950K | 950K to 1.2M | 1.2M to 1.45M |
| 4 Beyond Earth | 1.45M to 1.75M | 1.75M to 2.05M | 2.05M to 2.35M |
| 5 Cosmic Ascension | 2.35M to 2.7M | 2.7M to 3.1M | 3.1M to 3.5M |

The ranges of acts 2 to 5 are the owner's of 2026-12-24. They replace the ones of 2026-12-22 (act 2 250K to
500K, act 3 to 1.0M, act 4 to 1.9M, act 5 to 3.5M).

- **The unlock rule changed with it.** An act used to open with the Normal of the one before (owner,
  2026-12-15). It opens with its Nightmare now (`StoryConfig.NEXT_ACT_AFTER`, `StoryRules.unlocked`), or
  players would go from 60K straight to 250K. They see it since act 2 (2026-12-24).
- **It replaces the owner's older climbs for acts 2 to 5** (3K to 300K up to 6K to 600K, 2026-12-16).
- **The cost (told to the owner):** acts 4 and 5 need teams of 1M and more, so few players will see them
  with today's heroes and gear. Since the ranges of 2026-12-24, act 4 starts at 1.45M.

How far each team gets: the last step whose final boss it beats in at least 3 of 5 fights, measured again
2026-12-24 with `tools/battle/story_reach.luau` for the new ranges and act 2's own stages. Acts 3 to 5 (*) are
stood in for by act 1's last boss at these powers, as their enemies don't exist yet, so each act needs a check
of its own when it's built.

| Team | Power | Gets through | Before (2026-12-22) |
|---|---|---|---|
| Rares +2, level 75, basic Legendary gear | 58K | Act 1 Normal | the same |
| Rares, max, basic Legendary gear | 117K | Act 1 Normal | the same |
| Legendaries, new, basic Legendary gear | 112K | Act 1 Hard | the same |
| Legendaries +3, basic Mythic gear | 161K | Act 1 Hard | the same, at 190K |
| Epics, max, good Legendary gear | 223K | Act 1 Nightmare | Act 1 Hard |
| Legendaries, max, good Mythic gear | 333K | Act 2 Normal | the same |
| Mythics, new, good Mythic gear | 404K | Act 2 Hard | Act 3 Normal* |
| Legendaries, max, best Mythic gear | 614K | Act 2 Nightmare | Act 3 Hard* |
| Mythics, max, best Mythic gear | 1.02M | Act 4 Hard* | Act 4 Nightmare* |
| Legendaries, max, best Divine gear | 1.10M | Act 3 Nightmare* | Act 4 Normal* |
| Secrets, new, best Mythic gear | 1.44M | Everything* | Act 5 Hard* |
| Divines, new, best Mythic gear | 1.82M | Act 5 Hard* | the same |
| Mythics, Secrets or Divines, max, best Divine gear | 1.80M to 3.65M | Everything* | the same |

Basic is +5 and B grade, good is +10, A grade and a pet, best is +10, S grade, Bond 10, an emblem and a
5-star pet. Five fights a step, so a team near a line can fall either side of it.

### Act 2, measured (2026-12-24)

Every stage of act 2, twelve fights each by two squads of different heroes at the stage's recommended power, AUTO on
(`tools/battle/story_act.luau`):

- **Normal (250K to 400K):** at least 9 of 12 on every stage but 2-5-5, Phantom's (8). In longer runs he loses 30%
  (84 wins of 120). Next are 2-7-2 (36 of 48), 2-6-5 (41), 2-5-3 (42), 2-4-3 (43) and 2-4-5 (44); chapters 4 to 7's
  other stages won 48 of 48.
- **Hard (400K to 575K):** 12 of 12 everywhere but 2-9-6, Ezzkil Sten's (9). **Nightmare (575K to 750K):** 12 of 12.
- **Act 1's Nightmare,** the same way, for comparison: 12 of 12 but 1-9-3 and 1-9-4 (11).
- Fights take 11 to 28 seconds.
- **Phantom stays as he is.** One of the two squads loses those fights: its Claw Mutant is weak to Tech. Act 1's stages
  put at the same power beat that squad as well (1-7-2 22 of 32, 1-5-5 28 of 32), making Phantom weaker hardly changed
  it, and with 6% more power it wins 48 of 48.
- **Metal Monger from a distance (2-8-6, the same day):** 24 fights up close and 24 from a distance at each of six
  settings, 288 in all. At the recommended power he loses all of them either way, on every difficulty. With 15% less
  power the team wins 22, 24 and 22 of 24 (Normal, Hard, Nightmare) up close and 22, 24 and 21 from a distance. The
  fights last as long, within a second. His stats didn't change.
- **Chapter 9 with six stages (the same day):** Ezzkil Sten moved from 2-9-6 to 2-9-3 and was the act's one spike on
  Hard. The two squads won 43, 37 and 48 of 48 against him (Normal, Hard, Nightmare) before, and 48, 47 and 48 now.
  2-9-2, 2-9-4, 2-9-5 and Canto's new 2-9-6 win 47 or 48 of 48 on every difficulty.
- **Ten chapters (the same day; `PLAN.md`, "Ten chapters an act"):** the numbers above are from before chapter 9 was
  split, so its stages have the old names. Ezzkil Sten is 2-9-4 now, Aldich Kian 2-9-6 and Canto 2-10-4. Eight fights on
  each of the 20 stages in chapters 9 and 10 of both acts, on all three difficulties, at the recommended power with AUTO
  on: all 480 won. The older stages' levels and the acts' powers didn't change.

## The batches

| Batch | What | Done when |
|---|---|---|
| CB1 | **The new power** and the World Boss numbers that follow it | Built 2026-12-22, see Status |
| CB2 | **The Snap bug** (below). Snap deals a World Boss a normal Divine ultimate's damage; the same for heroes who copy it. Check every other effect that uses the target's HP | No hero, gear or pet does damage from the pool's size on any of the three bosses; Snap is unchanged everywhere else |
| CB3 | **Celestial Rush** at 1.0M to 1.5M, in even steps (`BossRushDefinitions`: `power`, `level`), and the daily quest BEAT 3 CELESTIALS becoming WIN A RAID (`RewardsConfig`, a new counted stat) | "Who beats what" comes out the same from the game's own files |
| CB4 | **Raids:** powers, attack ramp, Mad Robot's and Dr Demise's scales, the levels shown (`RaidsConfig`: `POWERS`, `ATTACK_*`, `SCALE`, `LEVELS`). The drop chances (`ODDS`) stay | The same, the first raid (`FIRST_SCALE`) still works without gear, and parties still fit (`RAIDS_BALANCE.md`) |
| CB5 | **Origin Boss:** the three tiers and the levels shown (`OriginBossConfig.TIERS`: `power`, `level`). The drop chances stay | The same, for all six bosses |
| CB6 | **Story act 1,** and the ranges for the planned acts 2 to 5, and the next act opening with this act's Nightmare ("Story over five acts"; `StoryConfig.ACT_POWER`, `StoryRules.unlocked`) | The same, plus the normal and elite stages of every chapter (`balance_story.luau`) |
| CB7 | **World Boss and Infinite:** his damage +50% every 5 s (`RAMP_EVERY`, `RAMP_STEP`), the bag steps (`BAG_STEPS`), +3% gems a wave past 100 (`PlayerDataConfig.waveGems`, not the offline gems) and REACH WAVE 150. His HP is the owner's | The bags in "Who beats what"; the menu and docs show the new steps; his damage strip in the battle HUD reads well with 35 marks (was 17) and up to DMG x18.5; `verify_w5.luau` expects the new growth (it checks x2.5 at 60 s) |
| CB8 | **Whole-game check, before publishing:** pay and drops an hour side by side (raid gear at about half of today's is wanted), every `verify_*` and `_Test` script, the small power text, the docs | Each mode is still the best farm for what it should be; every script passes or its change is explained |

- **Publish CB1 to CB8 together.** CB1 alone would show geared players at two or three times today's recommended
  powers, and CB8 runs the test scripts that haven't been run yet.
- **CB3 to CB6 can be one session** (Claude's proposal): they're mostly number edits, checked by the same script.
- **CB7's bag steps** ("The new numbers") give one more bag for each big step up in teams. Today a
  maxed Legendary team in good Mythic gear already gets all five in an hour.

## The Snap bug

Gauntlet Titan's Snap takes a tenth of a boss's current HP (`hpLoss.boss` in `HeroDefinitions`, applied
in `BattleSim`; `Mimic` copies it). Nothing excepts the World Boss, whose HP is the pool every server
shares. In a test at 25 billion HP, a maxed Divine squad's first Snap dealt 2.5 billion. With no gear the
squad dealt 6.8 billion in one fight, and with Divine gear 20 to 23 billion against each of the three
bosses. Maxed teams without him deal about 25M to 80M. One such player gets every bag step and the top of the
board in one fight. It's older than the rarity scaling, and it's in the live game.

**The fix (CB2, built 2026-12-22).** On a World Boss, Snap is a normal hit of 7x attack (`hpLoss.worldBoss`), like
Antimatter Burst's; it can benefit from Might and Armor break, and it's subject to his origin and Shields. Job
Master's copy gets 4.1x. Everywhere else Snap is unchanged, and the Star Twin, whose HP comes from the team's
damage, still loses half. The other effects that read an enemy's HP were safe already: Poison is capped by the
hero's attack, and Annihilate and the devouring ultimate never take a share of a boss.

`tools/world_boss/verify_pool.luau` checks it: teams covering all 88 heroes (and the ascended forms), all 190 gear
pieces and all 25 pets fight for up to 75 s, against 25 billion HP and 1,000 times that, full and nearly beaten.
Before the fix only the fights with Gauntlet Titan failed. After it, every team deals the same damage at both sizes.

## Not in the plan

- **The Secrets' ultimates and passives.** In fights a new Secret beats a maxed Mythic of its class in 16
  of 25 pairs on waves and 12 of 25 on a boss. Invisible Hero, Professor Magnet and Red Witch still lose
  to some. That's their kits, not their stats. A batch for it is a proposal, if the owner wants it.
- **A new Legendary against a maxed Epic.** The maxed Epic still has more power, as in the live game. The
  owner's list started at Legendary.
- **Duels** have no scaling between rarities.

## Status

| Batch | Status |
|---|---|
| CB1 | built 2026-12-22, not published. Checked: Selene, StyLua and the Rojo build; the design budgets; the fit above; the leaderboard shows the same power as the menus; all 23 team-ups raise power; seven-digit powers on screen. Not run: the full `_Test` and `verify_*` scripts (CB8) |
| CB2 | built 2026-12-22, not published. `verify_pool.luau`: 182 comparisons, 0 failed (18 failures before the fix, in 45 s fights, all with Gauntlet Titan). Snap deals a World Boss 7 to 9 times his attack and still takes exactly a tenth of a raid boss's HP. `check.ps1` OK. Not run: `verify_w5.luau`, which CB7 updates; the look of the scene in a live World Boss fight |
| CB3 | built 2026-12-22, not published. Rush at 1.0M to 1.5M, levels 115 to 121; WIN A RAID counts solo and party raids (`raidWins`). `tools/battle/verify_rebalance.luau`: 9 of 9 settings checks pass (it failed on the old files). Twelve runs a squad: maxed Legendaries beat 0 bosses in the best Mythic gear and 3.5 in Divine gear, 0 clears; maxed Mythics 7.1 and 1 clear; new Secrets 10 clears, new Divines 8, maxed Divines 12. Seen in Studio: the Rush menu (its two power numbers overlapped with seven digits; fixed) and the quest, 1 of 1 with CLAIM. A solo raid fought headless to its end counts once and the claim pays 1,000 gems once. Not run: a party raid with several players |
| CB4 | built 2026-12-22, not published. `verify_rebalance.luau`: 16 of 16 settings checks pass (on the old files 4 of the 6 tried failed); drop chances and pay unchanged. Fights from the game's own files, ten each, match "Who beats what": maxed Legendaries (614K) win all Hard, God's Nightmare 10, Demise's 5, Robot's and Titan's 2; maxed Mythics 10, 10, 8, 8 on Nightmare. At the recommended power 29 of 32 squad and raid pairs win at least 6 of 10; not Legendaries at 161K against Mad Robot Hard (3), and not maxed Legendaries at 557K against his Nightmare (0) or Rares at 100K against Demise Normal (0, but 10 of 10 at 124K). The first raid works without gear: Rares +2 at level 100 (45K) win 10 of 10. The same squad split between 2 or 4 players fights exactly as it does solo. Seen in Studio: the hub and Dr Demise's Nightmare page (LV 115, 1.0M). Not run: a live party with several players; `RAIDS_BALANCE.md`'s tables (gems an hour), which are CB8's |
| CB5 | built 2026-12-22, not published, at the approved powers and levels; the same checks. The plan's Origin table used squads the mode doesn't let in: see "Origin Boss with squads he lets in". Easy and Hard fit. Nightmare was harder than approved, so four bosses' Nightmare attack is lower (owner, the same day): maxed Mythics now win 78% (72% approved), maxed Legendaries 18% (33%). `modes.luau` now uses squads each boss lets in, and its switch for planned numbers is gone. Seen in Studio: Odin's Nightmare page and the PLAY menu's REC. MIN 60K |
| CB6 | built 2026-12-22, not published. Story act 1 at 2K to 250K, the ranges of acts 2 to 5, the next act after Nightmare. Every stage of act 1 on all three difficulties, four fights each by a team at its recommended power (205K at most, so a little under it in the last two Nightmare chapters): all won at least 3 of 4, but for 1-9-5 and 1-9-7 on Normal. 1-9-5 beats that one Rare squad on the old numbers too (0 of 12) and falls to it with one hero swapped (12 of 12). 1-9-7 asks 60K, and Rares at +0 in ordinary gear stop at 50K; at +2 they win 10 to 12 of 12. The unlock was checked with a stand-in act 2, as act 2 isn't in the game |
| CB7 | built 2026-12-22, not published. World Boss: +50% every 5 s, bags at 1M, 20M, 75M, 225M and 650M; `TEAM_DPS_AT_30K` measured again (10,684). Infinite: +3% gems a wave past 100 (110 pays 237, 149 pays 604, a boss twice that), offline gems as before; REACH WAVE 150 (4,000 gems, 10 eggs), refused at 149 and paid once. `verify_rebalance.luau`'s five CB7 checks pass (4 failed on the old files; the fifth guards the offline gems). All 13 squads get the approved bags from the game's own files, nine fights each; no fight reached the 180 s limit. `verify_w5.luau`: 32 of 32 checks; its disconnect check now runs at any time of day (it needed him alive, the first hour of four). Seen in Studio at computer and phone size: the damage strip with 35 marks and DMG x18.5, the menu's steps and the DAMAGE MILESTONES box. Not run: a live World Boss fight on screen; Infinite's runs again (the waves didn't change). **Then, the same day:** the top 10's extra bags halved to 5 / 4 / 3 / 2 / 2 (`TOP_EXTRA`), published that evening, then set to 10 / 8 / 6 / 4 / 2 (owner: the halving was meant for the numbers with the 2x DROPS pass); and a fight from before the update, paid after it, keeps the old bags. Bags are worked out when they're paid, so each new fight in the save carries a mark (`rates`, `WorldBossConfig.BAG_RATES`), and one without it pays `OLD_BAG_STEPS` and `OLD_TOP_EXTRA`. The whole of `verify_w4.luau` passes, 164 checks |
| CB8 | done 2026-12-22, not published. **Scripts:** all 40 pass (29 `verify` scripts and 11 `_Test` scripts with 136 tests), 38 of them as they were. Two were out of date: `verify_w7.luau` still expected the bags from before the owner halved the top 10's (8, now 4), and `verify_w10.luau`'s stand-in boss lacked the `info` every fighter in the game has. **Pay:** "Pay and drops an hour"; each mode leads where it should but for emblem tokens, which Story already led before (the owner leaves it so). **Who beats what** measured once more, ten fights each: maxed Legendaries clear Rush 0 of 10, in Divine gear too; maxed Mythics 1; new Secrets 8, maxed Secrets 10; new Divines 6, maxed Divines 10. **Power text:** shorter in the battle HUD and on the Story card, seen at phone and computer size. Not run: a live World Boss fight on screen, a party raid with several players, a real save from the live game |
