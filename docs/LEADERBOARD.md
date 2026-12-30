# Leaderboard: the plan

Seven all-time boards shared by every server, opened from MORE > LEADERBOARD. This file is the plan: what's decided, Claude's proposals (marked), how it works
and the batches. The Status table is at the end.

## Decided (owner, 2026-12-22)

1. **Six boards:** highest team power, highest player level, highest Infinite wave, most summons,
   strongest individual heroes, highest playtime. **A seventh for VIP** since 2026-12-27 (the owner: "can you
   add a leaderboard for VIP").
2. **Power is the power right now,** on both power boards. A rank goes down as well as up when a
   player changes team or gear. For a player who's away, it's their power when they were last here.
3. **Strongest heroes is one board for every hero in the game** (changed by the owner, 2026-12-27; it
   was each player's single strongest). Every player's every hero is ranked, on the team or not, so one
   player can hold several places. There are no boards per hero.
4. **No rewards.** The boards are just the list: no gems, badges or titles.

## The seven boards

Every number is already in the save, so players start with what they've earned.

| Tab | Ranked by | Where it comes from | A tie |
|---|---|---|---|
| POWER | Team power, as the battle screen shows it | `HeroStats.teamPower` with gear, emblems, Bond, pet and team-ups | Shares the rank |
| LEVEL | Player level | `data.level` | More XP toward the next level is higher |
| WAVE | Best Infinite wave cleared | `data.bestWave` | Whoever got there first is higher |
| HERO | Each hero's power, over every hero of every player | `HeroStats.power` of every owned hero, as the Heroes menu shows it | Shares the rank |
| SUMMONS | Heroes summoned | `data.rewards.stats.summons` | Shares the rank |
| PLAYTIME | Time played | `data.playtime` | Shares the rank |
| VIP | VIP level (`VipRules.level`) | VIP XP, with the VIP pass only | More VIP XP is higher; the same XP shares the rank |

- **Summons** count one per hero (a 10-pull is 10), on every banner. The free recruits, traded heroes
  and auction wins don't count. The counter dates from 2026-12-13, so earlier summons aren't in it.
- **Playtime** counts all time in the game, idle time too, as the player card does.
- **VIP** shows the level with its crown, color and name, and never the XP: VIP XP is the Robux a player has
  spent, so it only decides the order and the server sends nobody the number (Claude's choice). Players
  without the pass aren't on it, whatever they spent; their own row says GET THE VIP PASS TO JOIN. Neither are
  players with HIDE MY VIP on (`docs/MONETIZATION.md`, "Hiding it"): only admins get their rows, marked HIDDEN, and
  their own row says HIDDEN FROM OTHERS IN SETTINGS.
- **"Whoever got there first"** needs one new saved field, `bestWaveAt`: when the best wave last went
  up. Older saves get the time of their first visit after the update.

## Proposals (Claude's)

- **Top 100** on each board, with your own rank and number always pinned at the bottom.
- **Outside the top 100** the pinned row says TOP 100 STARTS AT and the last place's number. Roblox's
  sorted store can't say "you're #4,312" without reading every place above it.
- **No limit on how many places one player can hold** on the HERO board. A player with 100 maxed heroes
  could fill it; a limit per player would be a small change in `LeaderboardRules.addHeroes`.
- **All-time only.** Weekly boards would need every number counted again from zero each week.
- **Players who stop playing stay on the boards.**
- **Tapping a row** opens that player's card (team, gear, pet) as it was when they were last here,
  even if they're offline. On the HERO board it opens that hero.

## The page

`Client/More/LeaderboardPage.luau`, inside the MORE window, in the same arcade style.

- **Left:** the seven boards as a column of buttons with icons. Seven tabs across the top would be too
  narrow on a phone.
- **Right, top:** the top 3 on a podium, each on a gold, silver or bronze step with a bigger picture.
  Players who share a rank share its metal.
- **Right, middle:** places 4 to 100 in a scrolling list: rank, picture, name, number. The picture is
  the player's own, with the VIP border and crown they picked (`UI/PlayerPortrait`). On the HERO board it's the hero, with its name, rarity frame and
  grade.
- **The HERO board shows the hero's whole build** (the owner, 2026-12-25: "show everything that that
  hero has as unique, item, emblem bond level etc"): its level, Bond level, three gear slots and
  emblem (`UI/ItemTile`, the player card's tile), on the podium, the rows and your own row. A slot
  with nothing in it is a dim tile. Tapping the hero shows the same under its picture
  (`Players/PlayerInspect`), and tapping a tile there opens that piece or emblem; BACK returns to the
  hero. The rows get it from the stored card (`LeaderboardRules.RowHero`), so it's from the player's
  last visit.
- **Bottom:** your own row, always in view. Your row in the list is highlighted too.
- **States:** LOADING, an empty board (BE THE FIRST!), and COULDN'T LOAD with TRY AGAIN. If a board
  that's already showing can't be read again, the old rows stay and a line says so.
- **Putting the rows together** is `Features/Leaderboard/LeaderboardList.luau`, tested on plain data.
  Each ask starts at the last row already shown; if that isn't the same player anymore, ranks moved in
  between and the board is read again from the top. Rows still without a name are asked for again every
  10 seconds, three times.
- The tile turns live, its lock goes, and its subtitle becomes THE TOP PLAYERS OF EVERY SERVER.
- **The card** opens without CHALLENGE and TRADE, and says when the player was last here. A guild's MEMBERS opens the same card
  (`GUILDS.md`): the server also answers "Card" for members of the player's guild, on a board or not
  (`LeaderboardService.letSee`).

## How it works

### The stores

- **One `OrderedDataStore` per board** (`Leaderboard_v1_Power` and so on): the user id as the key, the
  score as the value. It lasts for good. The World Boss board uses MemoryStore, which expires, so it
  doesn't fit an all-time board.
- **One more, `Leaderboard_v1_HiddenVip`:** the VIP scores of players with HIDE MY VIP on. No page can ask for it.
  For admins its rows are put on the VIP board (`LeaderboardStore.vipRows`). Switching it sends the player's card and
  scores at once (at most every 10 seconds); another server shows the change once it reads the board (2 minutes) or the
  card (10 minutes) again.
- **One normal DataStore, `Leaderboard_v1_Cards`:** a small record per player with their name, icon,
  VIP level, last visit, the card's team and pet, and their heroes (the strongest 100) with their
  power and gear. Sorted
  stores hold whole numbers only, so names and pictures need a place of their own. (Roblox's name
  lookup gives 250 names a minute, too few for seven boards of 100.)
- **A stand-in** in the server's memory, as `WorldBossStore` has. **Studio always uses it**, so a
  playtest's all-heroes save never reaches the real boards.

### Scores are one whole number

Two boards pack their tie-break into the score. Both stay exact in a Luau number. VIP's score is the VIP XP plus
1 (a pass that was a gift comes without any XP), and the level is worked out from it.

- **LEVEL:** `level × 1,000,000,000 + xp`. Exact up to level 9,128, where a level first takes a
  billion XP.
- **WAVE:** `wave × 10,000,000,000 + (10,000,000,000 − bestWaveAt)`, so an earlier time scores higher.
  Exact up to about wave 900,000.

### Sending scores

- A player's scores are sent when their save loads, every 5 minutes, when they leave, and when they
  open the page (at most once a minute). Only scores that changed are sent, and a 0 never is.
- A score that has become 0 takes the player's row off the board, if this server knows of one: a refunded
  VIP pass, or a team with nobody in it.
- They always come from **the player's own save** (`PlayerDataService.ownSave`), never admin mode's
  throwaway one. The server works every number out itself; the client sends none.
- On leaving, the numbers are read before the save is let go, and sent without holding the save up.
  If a server shuts down before they go out, the next visit sends them again.

### Reading boards

- A server reads a board when someone opens it, keeps it for 2 minutes and shares it with everyone
  there.
- Players in this server are put in with their latest numbers, so you see your own new score at once.
- Rows come 20 at a time as the list scrolls. Their cards are kept for 10 minutes.
- **The HERO board** needs no store of its own. `Leaderboard_v1_Hero` has each player's strongest hero,
  and a hero in the game's top 100 always belongs to a player in that top 100. So the server goes down
  those players, reads their cards and puts their heroes together, and stops once nobody further down
  can have one that gets in (`LeaderboardStore.heroRows`). At most 100 cards, kept for 10 minutes. A
  card saved before 2026-12-27 has only the strongest hero: that player's others join at their next
  visit.
- Card reads hold back when the server's DataStore allowance runs low, so they never slow down
  saving. A row whose card isn't in yet shows its rank and number first.

### The limits (Roblox's docs, read 2026-12-22)

Per server, each minute, with `n` players in it:

| Request | Allowed | Alone in a server | What we need |
|---|---|---|---|
| Sorted store writes | 30 + 5n | 35 | At most 7 per player every 5 minutes, and 7 on leaving |
| Sorted store lists | 5 + 2n | 7 | At most 7 every 2 minutes |
| Normal store reads | 60 + 40n | 100 | 20 for each new screen of rows, fewer once cards are kept; up to 100 for the HERO board every 10 minutes |

A full server closing can go over the writes. Those scores wait for the next visit, as above.

### Removing a player

`LeaderboardStore.forget(userId)` takes a player off every board and deletes their card, for a cheater
or for one of Roblox's data deletion requests.

## Files

- **New:** `Features/Leaderboard/LeaderboardConfig.luau` (the boards, store names, timings),
  `Features/Leaderboard/LeaderboardRules.luau` (packing, ranks, putting in this server's players,
  number text), `Features/Leaderboard/LeaderboardList.luau` (the page's rows), `Server/Leaderboard/LeaderboardProgress.luau` (a save's numbers),
  `Server/Leaderboard/LeaderboardStore.luau`, `Server/Leaderboard/LeaderboardService.luau`,
  `Remotes/Leaderboard.model.json`, `Client/More/LeaderboardPage.luau`,
  `tools/tests/Leaderboard_Test.luau`.
- **Changed:**
  - `PlayerDataTypes`, `Progress`: `bestWaveAt`.
  - `PlayerDataService`: a hook that runs before a leaving player's save is let go.
  - `PlayersService`: shares its card builder (`cardOf`).
  - `PlayerCard`: a view without CHALLENGE and TRADE, with the last visit.
  - `MoreMenu`: the tile and the page.
  - `UiIcons`: the LEVEL, WAVE and PLAYTIME icons (`tools/ui/make_leaderboard_icons.py`).
  - `init.server.luau`: starts the service.

## Batches

| Batch | What | Done when |
|---|---|---|
| LB1 | **The boards, server side:** config, rules, `bestWaveAt`, the store and its stand-in, sending and reading scores, the remote | `Leaderboard_Test` passes: packing and ties, two stand-in servers sharing a board, power going down, admin mode's save kept out, leaving, `forget`, a failing store |
| LB2 | **The page:** the six boards, podium, list, your row, the player card and hero view, loading and error states, the icons | All six boards checked in Studio with made-up players, on desktop and phone sizes |
| LB3 | **Live check (owner):** publish, then two accounts in two servers | Both see each other on all seven boards (VIP only with the pass), and an offline player's card opens |

LB1 also adds this file to `CLAUDE.md`'s list.

## Status

| Batch | Status |
|---|---|
| Design | 2026-12-22: the owner's three answers are in; the parts marked as proposals wait for the owner's yes |
| LB1 | done 2026-12-22: the server side. `Leaderboard_Test` passes (19 tests) on a playtest server. Also checked there: the remote with good, bad and too many requests, admin mode kept out, leaving, a closing server (simulated), and Roblox's own stores under test-only names, cleaned up after. Not checked: two real servers and a real shutdown (LB3) |
| LB2 | done 2026-12-22: the page, the live tile, the card without CHALLENGE and TRADE, the hero view and three new icons. `Leaderboard_Test` passes (28 tests). Checked in Studio with 130 made-up players: all six boards, scrolling to place 100, a tie for first, a player's card, your own card, the hero view, loading, empty, one player only, COULDN'T LOAD and TRY AGAIN, a failed refresh, and names that come late. Phone size (693x390): POWER, LEVEL, HERO, PLAYTIME and the card. Not checked: a real phone or touch, and two real servers (LB3) |
| HERO board | 2026-12-27: ranks every hero in the game, several per player. `Leaderboard_Test` passes (33 tests). Checked in Studio with one player: all 100 places scroll in without repeats, and a tapped row opens its own hero. Not checked: two real servers (LB3) |
| VIP board | 2026-12-27: the seventh board. `Leaderboard_Test` passes (36 tests). Checked in Studio with 120 made-up players: the podium, the list, your row with a pass, without one and outside the top 100, a tapped card, and the other boards after it; also at iPhone 14 size. Not checked: two real servers (LB3) |
| LB3 | not started |
