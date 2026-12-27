# Arena

PvP against other players' saved teams, with tickets, ranks and seasons (owner, 2026-12-27: "ok u can
build it all"). Read this first for any arena work. The numbers are in
`src/ReplicatedStorage/Features/Arena/ArenaConfig.luau`.

## The owner's decisions

- 2026-12-27: an arena with seasons, tickets (limited fights that come back over time) and ranks.
- 2026-12-27: **no preseasons.** Season 1 counts from its first day.
- 2026-12-27: a season lasts 28 days, so its skin is for a **Secret** hero. The owner sent seven and had Claude choose
  one for the arena: **Slayer of Gods**, for God Killer. It isn't sold (`docs/SKINS.md`).
- 2026-12-27: **no level needed.** Everyone gets in from the start (Claude had put it at player level 15). Only the
  steps of the first mission before Infinite come first.
- 2026-12-27: "build it all", said about the plan page. Its open questions had Claude's picks marked, and
  those count as chosen: attackers play on AUTO or tap their own ultimates; one Mythic of the player's
  choice per season in the token shop; skins' extra HP and attack are off in arena fights; no tickets
  or points for Robux. (Changed for tickets the same day: next line.)
- 2026-12-27: **Arena Tickets in the DOOMSDAY event,** in its TOKEN SHOP and Doom Crystals.
- 2026-12-27: **Tickets for Robux,** "monetize that as well, when people run out" ("Tickets for Robux" below). Points
  still can't be bought.
- 2026-12-27: **PvP only, no filler squads.** Every rival is another player's team. The villain squads that filled
  empty places are gone.

Every other number and name here is Claude's proposal.

## How it plays

- **Fights are against saved teams.** You attack another player's DEFENSE team, whether they're online
  or not. It fights on AUTO. The live CHALLENGE (`DuelSession`) is a different thing and pays nothing.
- **Tickets:** a fight costs one. You hold 5, and one comes back every 2 hours.
- **Arena Tickets, bought or from the event** (`docs/EMPEROR_GOD.md`, "Doom Tokens"), are a BAG item on top of those,
  with no limit to how many you hold. They're used by themselves once your own are gone, and the count shows them as
  "0/5" with "+3" under it. They're
  `arenaTickets` in the save, outside the arena's part, so they keep until the arena opens and a new season leaves them
  alone. Until it opens, the TOKEN SHOP and the BAG say OPENS SOON.
- **Three rivals** to pick from, all of them players, a new list after every fight. The team's power against yours
  decides what a rival is worth:

  | Rival | Win | Loss |
  | --- | --- | --- |
  | SAFE | +20 points, 20 tokens | -10 points, 10 tokens |
  | EVEN | +30 points, 30 tokens | -10 points, 10 tokens |
  | RISKY | +45 points, 40 tokens | -10 points, 10 tokens |

  After two losses in a row SAFE gets easier. NEW RIVALS swaps the list every 10 minutes.
- **Your best team counts.** Power is measured on the strongest team the save can field, so putting a weak
  team in doesn't make rivals easier. What a rival is worth is worked out again when the fight starts.
- **Attack and defense teams** are picked in the arena and are apart from the main team. Both use the
  equipped pet and the gear the heroes wear. The defense team on the servers is refreshed as the heroes grow.
- **Origin counters are on** (2x and 0.5x): the way to beat a stronger team is a team that counters it.
- **Losing on defense costs nothing.** Holding an attack pays 5 tokens, up to 10 times a day. The LOG shows
  who attacked, and one REVENGE a day is free.
- **Who can be attacked:** everyone who has done the first mission. Their team is stored when they leave the game,
  even if they never opened the arena (the main team until they pick a DEFENSE team). That already happens **while the
  arena is closed**, so season 1 opens with players to fight, if this build is published some days before.
- **AUTO or not:** with AUTO off a charged hero waits for a tap on its card. Gear abilities always fire by
  themselves: the fight's screen has no squares for them.
- **How rivals are found:** by the power of their DEFENSE team, whatever their rank. For each of SAFE, EVEN and RISKY
  the players in that range of power are looked up, and of a few of them the one nearest in points comes. With nobody in
  a range the nearest player in power stands in and is worth what their real power says, so a list can hold two EVEN
  rivals. Nobody more than 1.6 times as strong is ever listed. Players fought lately come last.
- **With too few players** the list is shorter: the gate stays down and says NO RIVAL YET, CHECK BACK SOON. It's looked
  for again each time the arena opens. The arena never shows a made-up player.

## Ranks and seasons

- BRONZE 0, SILVER 200, GOLD 500, DIAMOND 900, MASTER 1,400, CHALLENGER 2,000 points (the owner's names,
  2026-12-27). A rank reached can't be lost during the season. **Everyone starts every season on BRONZE with 0 points**
  (owner, 2026-12-27: "make everyone go back to 0"), new players too: before, a strong one began on SILVER or GOLD and
  a season's end cost one rank.
- Each rank reached has a reward to claim. CHALLENGER's is the season skin, as a sealed copy (like Emperor God's:
  it can be used, traded or auctioned).
- The LADDER tab shows the season's 100 players with the most points, with the team each defends with. Someone is on it
  from their first fight of the season.
- A season is 4 weeks and starts on a Monday at 00:00 UTC. The next one begins at once. Everyone starts it at
  0, and the title of the rank they reached stays on their player card until the next season ends.
- **Weekly rule:** each week changes one thing for both teams (`ArenaWeeks`). Seasons take turns with the two
  sets of four.
- **Monday chest:** five fights in a week earn that week's chest, better at a higher rank.
- **Token shop:** ANY MYTHIC (10 mythic tokens, for CRAFT MYTHIC in the BAG) once a season for
  3,500, and small things that come back every week. Tokens stay between seasons.
- **Lucky Recruits** (owner, 2026-12-27; the numbers are proposals): two a week in the shop for 150 each, and with a
  rank's reward 1 on GOLD, 2 on DIAMOND, 3 on MASTER and 5 on CHALLENGER.
- Points, rewards and rules only change between seasons.

### Tickets for Robux

| Pack | Tickets | Price | A ticket | Product |
| --- | --- | --- | --- | --- |
| Tickets5 | 5 | R$ 49 | 9.8 | 3753849536 |
| Tickets15 (POPULAR) | 15 | R$ 129 | 8.6 | 3753849560 |
| Tickets40 (BEST VALUE) | 40 | R$ 299 | 7.5 | 3753849582 |

The owner said yes to these sizes and prices on 2026-12-27. R$ 49 is what SUPER LUCK's refill costs. There's no limit
to how many a player buys (Claude's proposal).

- **Where:** the ARENA TICKETS window (`TicketsWindow.luau`). With no tickets left, FIGHT on every rival turns into
  GET MORE and opens it. The + beside the tickets opens it at any time. It says when the next free one comes.
- **When:** only once the arena is open (`ShopService`, "BuyTickets"). Before that only testers can.
- **Not a paid random item:** a fight pays fixed points and tokens. The price is VIP XP, like everything else for Robux.
- **What it does to the LADDER:** more fights are more points, so whoever buys climbs faster. The ranks' rewards still
  come once a season each, and the token shop keeps its weekly limits.
- **The products** were made 2026-12-27 through Open Cloud, on sale (`ArenaConfig.TICKET_PACKS`). They can't be deleted.
  A new price is changed in both places. Keep them Unlisted (`docs/SKINS.md`, "On Roblox"). Their icons:
  `tools/ui/make_ticket_product_icons.py`, `src/assets/Arena/product_icons/`.
- **Checks:** part 12 of `tools/events/verify_emperor_god_receipts.luau`.

## The look

The owner, 2026-12-27: the arena's UI was "very bland", the map should be a colosseum, and the ranks should have new
icons. The design is Claude's.

- **The window** is a stone gate: a sandstone border with gold corners and a lion, a red title sign between two
  wreaths, two torches, and the colosseum behind the page. Your standard hangs on the left in your rank's color, with
  its crest, points, tickets and tokens. The week's rule is on a tablet over the stone tabs.
- **FIGHT:** three gates with the rival's heroes standing in the tunnel; the portcullis is down while rivals are looked
  for. **TEAMS:** the team stands on the arena's floor as it does in a fight. **LOG:** a whole shield for an attack held,
  a broken one for a loss. **RANKS:** six pillars that rise with the rank, the season skin on a pedestal, the
  Monday chest. **SHOP:** market stalls, violet cloth for the season's Mythic. **LADDER:** gold, silver and bronze
  wreaths for the first three.
- **The crests:** each in its own material. BRONZE a round buckler, SILVER a shield over two swords, GOLD a helmet in a
  wreath, DIAMOND a cut gem between crystals, MASTER a violet winged shield with a mask, CHALLENGER a crowned golden
  lion with blue flames. They're also on the result, the ladder and the player card.
- **A new rank** has its own scene after the fight (`ArenaRankUp`): the old crest shakes and shatters, the new one slams
  down, then its name and reward. Each rank has more to it: SILVER sparks and a ring, GOLD torches on pillars that rise
  from the floor, DIAMOND and MASTER a golden wreath and falling bits in their colors, CHALLENGER three rings, six
  torches and gold rain. It goes on at a tap, or by
  itself after 9 seconds.
- **The fight** is on the `ArenaColosseum` map with stone plates; a win drops petals. The challenge's stage takes both
  from `DuelMenu.Look` (`map`, `plates`), so the live CHALLENGE keeps its own.
- **Colors:** unchosen tabs and filters are the stone button (`BUTTONS.Stone`). FIGHT, CLAIM, BUY and the rest keep the
  game's button colors.
- **The art:** `src/assets/UI/Arena/source_*.png` are the generated sheets, `tools/ui/make_arena_art.py` cuts and draws the
  pictures from them. The map is `src/assets/Maps/arena_colosseum.png`. The ids are in `UiIcons.Arena` and
  `SpriteSheets.backgrounds`.
- The map's line in `SpriteSheets.luau` was added by hand: main's local `build/sprites/manifest.json` lacks the 28 newer
  heroes, so `build.py luau` run on main would drop them. Copy the newer manifest from the `ui` worktree first.

## Opening it

The arena is **closed to players** until the owner sets `ArenaConfig.SEASON_ONE` to a Monday 00:00 UTC. Until
then only admins (`AdminConfig.USER_IDS`) and Studio can use it. They play a **test season** on ladders of its
own, and what they earned there (points, tokens, rank) is thrown away when season 1 starts.

1. The owner publishes with the arena closed. Two admin accounts on two servers attack each other: the
   defender gets the attack in the LOG, also when they were offline.
2. The season skin: in since 2026-12-27 (below).
3. Set `SEASON_ONE` to the next Monday (the comment above it says how) and publish. 2027-01-04 is 1799020800, each
   later Monday 604800 more.

### The season skin

`ArenaConfig.SKINS` has each season's, by its id in `SkinDefinitions`. Season 1's is `GodKillerSecret`, Slayer of Gods:
RANKS shows it on a pedestal, and CHALLENGER's reward gives it as a sealed copy.

- **Later seasons:** the skin itself as in `docs/SKINS.md`, "Adding a skin" (without the shop's line and products), and
  its id as the next one in `ArenaConfig.SKINS`. Season 2 has none yet, so its RANKS would say COMING SOON.
- **A placeholder:** an id that isn't in `SkinDefinitions` yet shows a covered statue, and CHALLENGER's reward waits
  unclaimed. If the season ends first, the skin is owed and arrives by itself once it's in the game.
- `from` and `found` in `SkinDefinitions` say where it comes from. Season 1's says ARENA, COMING SOON until `SEASON_ONE`
  is set.

## How it works

| File | What it does |
| --- | --- |
| `Features/Arena/ArenaConfig` | Every number, and the season clock's start |
| `Features/Arena/ArenaWeeks` | The weekly rules |
| `Features/Arena/ArenaRules` | Seasons, ranks, tickets and what a rival is worth, on plain data |
| `Features/Arena/ArenaTeams` | A team as stored data: from a save, cleaned, its power, ready to fight |
| `Server/Arena/ArenaClock` | The arena's time (Studio can move it on) |
| `Server/Arena/ArenaProgress` | The save's arena part: tickets, points, claims, the shop, the season's end |
| `Server/Arena/ArenaStore` | The ladder (an OrderedDataStore a season), everyone's power (one more, `Arena_v1_Power`), the defense cards, attacks on players who are away |
| `Server/Arena/ArenaMatch` | Picks the rivals |
| `Server/Arena/ArenaSamples` | Studio only: 160 test players (TEST 1 to TEST 160) in the stand-in store, so a playtest has rivals |
| `Server/Arena/ArenaSession` | One fight, on `BattleSim.duel` |
| `Server/Arena/ArenaService` | The Arena remote, and everything above put together |
| `Client/Arena/ArenaTheme` | The colosseum look: stone cards, torches, wreaths, the standard, the window's frame |
| `Client/Arena/ArenaMenu` | The window: your standard, the week, the tabs, prizes, the season's end |
| `Client/Arena/ArenaFight` | A fight on the challenge's stage (`Client/Players/DuelMenu`), and its result |
| `Client/Arena/ArenaRankUp` | The scene of a new rank |
| `Client/Arena/*Page`, `ArenaKit` | One module a tab (FIGHT, TEAMS, LOG, RANKS, SHOP, LADDER), and what they share |
| `tools/ui/make_arena_icons.py`, `make_arena_art.py` | The token and the ticket; every other arena picture |

- A fight parks the player's own run, as a challenge does. Leaving the game or the fight counts as a loss.
  The ticket comes back if the server went down during the fight.
- A defender on the same server hears about an attack at once. For everyone else it waits in the store
  `Arena_v1_Attacks` (the newest 20 per player) until their server looks: when they join, when they open the arena,
  and every 5 minutes. It doesn't use the messages to a save (`PlayerDataService.message`): those hold 1,000 and
  drop the oldest, so many attacks on a player who's away would push out gifts and auction results.
- Many players have about the same power. Rivals are read from a random place in the crowd, up to 100 at a time, so the
  attacks don't all go to the same few. The read is kept for a while for everyone of that power on the server.
- Roblox lets a server read a sorted list only 5 times a minute and 2 more for each player. The arena raises that at the
  server's start (`LISTS_A_MINUTE`, `LISTS_PER_PLAYER`).
- Admin mode's throwaway save never reaches the ladder, the cards or another player's log.
- Studio always uses the stand-in store, in the server's memory, with the test players in it.
- While the arena is closed an admin's test fight against a real player isn't sent to that player's LOG.

## Checks

- `tools/tests/Arena_Test.luau`: the rules, a season on a test clock, the stores, rivals and whole fights.
  Run it like the other `*_Test.luau` files, on a playtest server.
- `tools/arena/balance.luau`: how often the attacker wins by tier and power, and how long fights last.
- The ADMIN panel's third page (the button beside its title) fills tickets, adds points and tokens, attacks your own
  defense, and in Studio moves the arena a week on.

## Status

PVP1 to PVP4 were run in Studio on 2026-12-27 on a test save, on desktop and phone size.

| Batch | What | State |
| --- | --- | --- |
| PVP1 | Origins, weekly rules, skins off and manual ultimates in the duel engine; balance test | done |
| PVP2 | Server: save, tickets, points, ranks, defense cards, rivals (players only since the owner's change), log, revenge | done; a REVENGE fight from the LOG needs two accounts |
| PVP3 | Screens: ARENA card, rivals, teams, fight, log | done, with the colosseum look and the rank up scene |
| PVP4 | Weekly rules, Monday chest, token shop, ladder, season end, admin tools | done; the ladder's screen was seen with sample rows, the ADMIN panel's arena page used for a season's end |
| PVP5 | The owner publishes, two-account test, season 1 opens on a Monday | needs the owner |

The event's tickets, 2026-12-27: `Arena_Test` 29 of 29, and in Studio a won fight paid with one, with none of its own
left. Tickets for Robux, the same day: 203 receipt checks, and the window, GET MORE, the + and FIGHT coming back with a
free ticket seen at desktop size and on the smallest phone. With the real products: names and prices match Roblox, and
their receipts in the running game gave 5, 15 and 40 tickets, the same one twice only once. **Not seen:** Roblox's own Buy
window. It didn't open in Studio that evening for any product, also not for a skin that had opened it hours before.

What was checked: `Arena_Test` 28 of 28 (2026-12-27, players only), `Duel_Test`, `Leaderboard_Test` and
`ModeAnalytics_Test` all passed before that change, bad messages to the Arena remote are refused, and the live
CHALLENGE's stage still draws in its own look. After it, in Studio: full lists, a list of one, an empty one, wins and a
loss, a real rank up to CHALLENGER, every rank's scene, the season's end, desktop and phone size. The start at 0: `Arena_Test` 28 of 28, and in Studio a
maxed team on BRONZE, a fight, and a season's end from DIAMOND back to BRONZE with 0 points.

Attacker's wins in `tools/arena/balance.luau` (random teams as players have them, 40 fights each, both sides on AUTO,
fights of 9 to 13 seconds):

| Power | SAFE after two losses | SAFE | EVEN | RISKY |
| --- | --- | --- | --- | --- |
| 6K | 95% | 85% | 55% | 28% |
| 17K | 88% | 83% | 53% | 25% |
| 47K | 93% | 75% | 55% | 43% |
| 93K | 88% | 78% | 57% | 33% |
| 116K | 98% | 83% | 55% | 36% |
