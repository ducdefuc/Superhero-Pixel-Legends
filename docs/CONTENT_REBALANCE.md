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
boss modes for items.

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
  a team's damage (`TEAM_DPS_AT_30K`) from 22,123 to 10,993, measured.
- **On screen:** seven-digit powers fit everywhere they were tried (battle, Play, Story, Heroes, hero
  detail, Origin, Rush). The text gets small in the battle HUD and the Story stage card (about 12 pixels).

## The new numbers

**Approved by the owner, 2026-12-22.** Tested, not in the game files yet: batches CB3 to CB7 put them in.

| Mode | Setting | Today | New |
|---|---|---|---|
| Story act 1 | Normal | 2K to 40K | 2K to 60K |
| | Hard | 40K to 100K | 60K to 140K |
| | Nightmare | 100K to 200K | 140K to 250K |
| Story acts 2 to 5 | (not built) | see "Story over five acts" | |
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

**The same rule as Story: no big jumps.** Each raid is about a third harder than the one before it, from the
first Normal to the last Nightmare, and Celestial Rush starts where the raids end. Raids keep their unlocks:
a win opens both the next boss and the same boss's next difficulty. Origin Boss has only three tiers, so
they sit on Story's steps: Easy at the end of act 1 Normal, Hard at the end of act 1 Nightmare, and
Nightmare in act 3 Hard. Infinite's waves need no change: it has no end and grows a little every wave.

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

- **The last two Divine squads** had Symbiote Father in Gauntlet Titan's place for the World Boss and
  Infinite, because of the Snap bug.
- **Squads matter in raids.** Four Legendaries beat Dr Demise at half his number, and maxed Epics or a
  Mythic squad with two snipers (929K) won none of 10. His Retort strikes back at every ultimate.
- **The World Boss columns were measured before his damage grew faster** (50% every 5 s, owner). The newer
  figures, with about 10% less damage in an hour, are in "World Boss, Infinite and what else uses power".
- **The start of the game is nearly the same.** With Rares at level 1, 5, 10 and 15, Story Normal is won up
  to the same stage as today. At level 25 it's stage 1-6-3 instead of 1-7-4.
- **Hard and Nightmare get harder for Rare to Legendary players than today.** Someone who clears act 1's
  Nightmare now with +3 Legendaries would stop in its last chapter. That is rule 2, but players will notice
  it, in Raids and Origin Boss most of all.
- **New Divines do a little worse than new Secrets** in Rush. When they win they're faster, but they
  fall more often. Probably that squad's mix of heroes; CB3 looks at it.
- **One squad per row.** Other heroes of the same rarity will do somewhat better or worse.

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

## Story over five acts

Story will have five acts, and it's **one climb that never drops back** (owner, 2026-12-22): all three
difficulties of an act, then the next act carries on from there. Each step starts where the last one ended.

| Act | Normal | Hard | Nightmare |
|---|---|---|---|
| 1 Street Legends | 2K to 60K | 60K to 140K | 140K to 250K |
| 2 Technological Warfare | 250K to 320K | 320K to 400K | 400K to 500K |
| 3 Age of Evolution | 500K to 620K | 620K to 780K | 780K to 1.0M |
| 4 Beyond Earth | 1.0M to 1.25M | 1.25M to 1.5M | 1.5M to 1.9M |
| 5 Cosmic Ascension | 1.9M to 2.4M | 2.4M to 2.9M | 2.9M to 3.5M |

- **The unlock rule changes with it.** Today the next act opens with this act's Normal (owner,
  2026-12-15). In this order it opens with this act's Nightmare, or players would go from 60K straight to
  250K (`StoryRules.unlocked`, and the comment on `StoryConfig.DIFFICULTIES`). Nobody notices until act 2.
- **It replaces the owner's older climbs for acts 2 to 5** (3K to 300K up to 6K to 600K, 2026-12-16).
- **The cost (told to the owner):** acts 4 and 5 need teams of 1M and more, so few players will see them
  with today's heroes and gear.

How far each team gets: the last step whose final boss it beats in at least 3 of 5 fights. Acts 2 to 5
were tested on act 1's stages and bosses at these powers, as their enemies don't exist yet, so each act
needs a check of its own when it's built.

| Team | Power | Gets through |
|---|---|---|
| Rares +2, level 75, basic Legendary gear | 55K | Act 1 Normal |
| Rares, max, basic Legendary gear | 116K | Act 1 Normal |
| Legendaries, new, basic Legendary gear | 106K | Act 1 Hard |
| Legendaries +3, basic Mythic gear | 190K | Act 1 Hard |
| Epics, max, good Legendary gear | 213K | Act 1 Hard |
| Legendaries, max, good Mythic gear | 337K | Act 2 Normal |
| Mythics, new, good Mythic gear | 410K | Act 3 Normal |
| Legendaries, max, best Mythic gear | 614K | Act 3 Hard |
| Mythics, max, best Mythic gear | 1.02M | Act 4 Nightmare |
| Legendaries, max, best Divine gear | 1.10M | Act 4 Normal |
| Secrets, new, best Mythic gear | 1.40M | Act 5 Hard (one of two squads also beat Nightmare) |
| Divines, new, best Mythic gear | 1.82M | Act 5 Hard |
| Mythics, Secrets or Divines, max, best Divine gear | 1.80M to 3.65M | Everything |

Basic is +5 and B grade, good is +10, A grade and a pet, best is +10, S grade, Bond 10, an emblem and a
5-star pet.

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
| CB2 | not started |
| CB3 to CB7 | numbers tested and approved by the owner 2026-12-22, not in the game files. So are the World Boss's faster damage, Infinite's gems, REACH WAVE 150 and WIN A RAID |
| CB8 | not started |
