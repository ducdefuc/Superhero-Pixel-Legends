# The playtime streak

The owner's request (2026-12-28), first as one daily bar (8 hours paid 500,000 gems), changed the same day to a **7-day
streak that scales**: 8 hours a day, 150,000 gems on day 1 up to 1,000,000 on day 7, with a PRESS ME! tag on the bar that
opens a window players understand at a glance. All time in the game counts, AFK too (the owner's pick).

## How it works

- **The day** is the quests' day: it starts over at 00:00 UTC for everyone, full or not. Visits in one day add up.
  Whoever starts after 16:00 UTC can't fill that day's bar.
- **What counts:** every second in the game with the save loaded, in any mode, paused or AFK. An AFK player is rejoined
  every 17 minutes or so (`docs/IDLE_REJOIN.md`); the seconds of loading in between don't count, so a night of AFK
  needs a few minutes more than 8 hours.
- **The streak:** a full bar pays its day's gems, and tomorrow is the next day.

  | Day | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
  | --- | --- | --- | --- | --- | --- | --- | --- |
  | Gems | 150,000 | 250,000 | 350,000 | 450,000 | 600,000 | 800,000 | 1,000,000 |

  Days 1 and 7 are the owner's, the ones between Claude's proposal. A perfect week pays 3,600,000 (the first bar: 3,500,000).
- **A missed day** drops the streak back one day, and one more for each further day missed, never under day 1 (the
  owner's pick over "back to day 1" and "nothing is lost").
- **After day 7** a new round starts at day 1 (the owner's pick over staying at 1,000,000 a day).
- **The reward** is claimed with a tap. Unclaimed, it waits through the next days (Claude's choice, so nobody who earned
  it loses it at midnight), and the streak goes on without it. 2x Gems, friends and VIP don't multiply it, the same as
  the quests.
- **The 2x Playtime Streak pass** (owner, 2026-12-28: "add a gamepass to 2x these rewards. 499 robux") doubles every
  day: 300,000 on day 1 up to 2,000,000 on day 7, 7,200,000 for a perfect week. It counts at the claim, so gems that
  wait when it's bought are doubled too (Claude's choice).

## The bar

- **Where:** under the level box while Infinite runs. In the other modes the LEAVE row has that place, so it hides; also
  until a new player's first mission is done.
- **A tap** opens the window, also on the tag and on the line under the bar. The tag hops beside the bar, or from its
  lower corner where PAUSE is too close (phones).
- **Look** (owner, 2026-12-28: "it has to stick out more, maybe give it rainbow theme and like animation"): the LIMITED
  rainbow (`Client/UI/Rainbow`) flows through its frame, fill and words, with a breathing light, a shine every 3 seconds
  and a gem that hops. Full, it's a pulsing green CLAIM that opens the window and claims there. Claimed, it's plain
  green and still, without the tag, until the next day.

## The window (PLAYTIME STREAK)

Seven steps that climb with what they pay, each with a bigger pile of gems: claimed days have a green check, today's is in
the rainbow with a TODAY tag, day 7 is gold. Under them today's bar, or CLAIM when gems wait, or what tomorrow pays once
claimed. Along the bottom the three rules: play 8 hours, come back daily, a missed day is one back. Over the low steps
a green 2X GEMS button with the price sells the pass; with it, it says 2X GEMS ON! and every number, on the bar too, is
the doubled one.

## Files

- The numbers: `RewardsConfig.PLAYTIME_GOAL` and `PLAYTIME_GEMS`, and the pass's `ShopConfig.PLAYTIME_TIMES`.
- The pass: `ShopConfig.PASSES.DoublePlaytime`, counted by `Passes.playtimeGems` (the claim and the numbers on screen; the
  save keeps the plain ones). See `docs/MONETIZATION.md`, "On Roblox".
- The rules: `Server/Rewards/RewardsProgress` (`streakOn`, `played`, `claimPlaytime`), fed by `PlayerDataService`'s
  playtime count, the one behind the PLAYTIME leaderboard. The claim is the Rewards remote's "ClaimPlaytime".
- The bar: `Client/Battle/PlaytimeBar`, placed by `BattleLayout.underLevel`. The window: `Client/Battle/PlaytimeMenu`.
- The test: `tools/tests/Playtime_Test.luau`.

## If it doesn't help

Only players who are on for 8 hours in one day get anything from it, so check the retention numbers before and after.
Claude's proposal if few players get past day 1: fewer hours a day (2 or 3) with the same steps.

## Status

Built 2026-12-28 and played in Studio the same day, on PC and the smallest phone: `Playtime_Test` (12 of 12), the bar
filling by itself, the window opened from the bar and from its tag, a claim paid once (a double tap too), a second claim
refused, two days' gems paid in one claim, day 7 leading to day 1, and the bar hidden in Story and back after. Not tested:
a real 8 hours, midnight passing on a live server, and the time kept over an idle rejoin.

The 2x Playtime Streak pass: built 2026-12-28 and played in Studio the same day, on PC and the smallest phone:
`Playtime_Test` (13 of 13, one of them for the pass), its card in the SHOP, 2X GEMS in the window giving the pass (the
owner's account has it as its maker, so no Robux were spent), every amount doubled at once, 450,000 waiting gems paid as
900,000 once, and a second claim refused. Not tested: Roblox's own purchase window and the GIFT. The pass and its gift
are on Roblox but off sale: put both on sale once the update is published.
