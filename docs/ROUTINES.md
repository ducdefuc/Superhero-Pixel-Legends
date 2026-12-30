# ROUTINES

A day's path through every mode of the game, done in order, with a big sum of gems at the end. It opens from its own button
on the right of the battle, and the HERO PASS is its second tab. Built 2026-12-30.

## What the owner decided (2026-12-30)

- "Routines is basically, daily quests but its suposed to be meaningful and you have to complete the tasks in correct order,
  right now we have so much content in the game but alot of it is skipped. This basically ensures that the players plays
  through everything daily." The step in front of the player has to be done to open the next one.
- **The steps and their goals** are the owner's (the table below). The guild's step and the World Boss's are optional and
  come after the path, for more gems. Guild bosses fought earlier in the day count by themselves.
- **150,000 gems for the path, 175,000 with one extra step, 200,000 with both** ("change it to 150k-200k gems"; the first
  idea was 200,000 to 250,000).
- **It's an addition.** "Remove our current daily tab" was the first idea, then: "wait honestly keep both daily and weekly.
  This is an addition". MORE > REWARDS stays as it is.
- **Its button is under the LIMITED EVENT! one,** and an animated label reminds players to do their routine.
- **Masteros's pass is a tab of the same window,** and "Playing routines gives pass xp".

## The steps

The numbers are in `Features/Routines/RoutinesConfig.luau`.

| Step | What | Counts from before it came up |
| --- | --- | --- |
| 1 | Play 10 Story stages | No |
| 2 | Play 10 raid battles | No |
| 3 | Play 6 origin battles | No |
| 4 | Attempt the Celestial Rush | Yes |
| 5 | Fight 5 arena battles | Yes |
| 6 | Recruit 50 heroes | No |
| 7 | Open 10 pet eggs | No; it brings 10 eggs |
| 8 | Play 20 minutes of Infinite | No |
| Extra | Fight 3 guild bosses (for those in a guild) | Yes |
| Extra | Fight 10 World Boss battles | Yes |

- A fight counts when it's over, **won or lost**. Leaving one doesn't count, and a skipped stage doesn't either.
- It starts over at 00:00 UTC, with the daily quests. Gems that weren't claimed stay until they are.
- The extra steps can be done in any order once the path is done.

These are Claude's proposals:

- **What counts early:** the modes whose tries are limited (a Rush that's cleared, arena tickets, guild fights a day, the
  World Boss's hours). Someone who used them up before their step came up would be stuck for the day.
- **The 10 eggs of step 7:** Infinite drops about 12 an hour, so most players wouldn't have ten.
- **30 HERO PASS points a step,** the extra ones too. A tier is 240 points now (it was 120), so a day's path is one tier: the
  pass takes 30 days of the routine alone, or 19 with every daily and weekly quest as well.
- The whole look, and the reminder's times.

## The look

A street through a whole day, from dawn on the left to night on the right, with a stop for each step and the city behind it.
`RoutinesPage.luau` measures everything in the art's own pixels (340 by 186).

- **The stops** light up green with a check once their step is done, gold for the one in front, and stay dark for the ones
  after it. The two extra stops at the end of the street have six gold sides and "+25K" over them.
- **The player's lead hero** walks the street, in the skin they wear, as far as the player got. The arrows on the road run
  on behind them. The first time the page opens, and after each step, they walk to the next stop.
- **The billboard** has the step in front: what to do, how far it is, who's waiting there and GO, which opens the mode.
  A tap on another stop shows that step instead.
- **The gold billboard** has the day's gems and CLAIM, and the time until the next routine.
- **The button** glows until the day's gems are taken, and has the red dot while they wait.
- **The reminder** is a tag that jumps out beside the button for 7 seconds: soon after joining, every 8 minutes until the
  path is done and its gems are taken, and when a step is done, with what's next. It waits until no window covers the
  battle. A tap on it opens the window.

The art is `tools/ui/make_routines_art.py` (with a preview in `build/routines/preview.png`); its ids are in
`UiIcons.Routines`.

## Where it is

| What | File |
| --- | --- |
| The steps, goals, gems and the reminder's times | `Features/Routines/RoutinesConfig.luau` |
| The save's shape, the step to do next | `Features/Routines/RoutinesRules.luau` |
| Counting, the next step, the claim | `Server/Routines/RoutinesProgress.luau` |
| What's counted | `RewardsProgress.track`, called as each mode's fight ends |
| The claim's remote | `Server/Rewards/RewardsService.luau` (`ClaimRoutine`) |
| The window and its two tabs | `Client/Routines/RoutinesMenu.luau`, wired in `BattleView.luau` (`onGo` is where GO leads) |
| The street | `Client/Routines/RoutinesPage.luau` |
| The pass's tab | `Client/Shop/HeroPassMenu.luau` (`HERO_PASS.md`) |
| The button and the reminder | `Client/Battle/RoutinesButton.luau` |
| The checks | `tools/tests/Routines_Test.luau` |

To try it in a playtest: admin mode, then the Admin remote with `"Routine"`, which finishes the step in front.

## Status

| Step | Status |
| --- | --- |
| Steps, counting, gems, pass points, the save | Built; `Routines_Test` 12/12, and every step counted in a real fight, recruit or hatch in Studio; a raid, a Rush and a World Boss fight that were left didn't count (2026-12-30) |
| The window, the button and the reminder | Built; every GO button opened its mode in Studio on a computer; the button, the reminder and both tabs looked at on a small phone too (2026-12-30) |
| Live | Not published; it opens for everybody when the owner publishes |
