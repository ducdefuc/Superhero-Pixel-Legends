# Guilds

Guilds of up to 50 players with a banner, a headquarters, a shared boss that changes every week and a guild pass (owner, 2026-12-30: "Hi i
want to open up guilds in the game"). Read this first for any guild work. The numbers are in
`src/ReplicatedStorage/Features/Guild/GuildConfig.luau`.

## The owner's decisions

All of 2026-12-30, with a recording of another game as inspiration for the contents:

- **Creating a guild costs 5,000 gems** (`PLAN.md`'s 3,000 is replaced). The screens say CREATE, never FOUND.
- **The banner is chosen:** its color, its emblem and the emblem's color.
- **30 places, up to 50 with upgrades.** A guild can be looked into before joining it.
- **"The classic guild system":** open, by request or closed.
- **Not the recording's menu.** "Use a unique layout/style that fits the theme of guilds and our game."
- **Four guild bosses that take turns** (it was one): Grandganto, Apilfisk, Dwelleran and Hydra. "The idea is they stay
  for 7 days and rotate out." Dunphy the Duck isn't one of them.
- **The guild pass is a battle pass: its free row ends in the season's Secret hero, its paid row in that hero's skin**
  (first the other way round, then "switch around. so free tier gets the hero itself"). Season 1's hero is Dark Bolt.
- **"Make the jump between 29 and 30 huge (so its not easy to get the secret hero)."** That's about the VALOR it takes:
  tier 30 stands right after 29 on the screen, without a sign or a gap ("It should still be 29-30").
- **Dark Bolt only comes from guilds.** He left the recruit pools, but for players who own him
  (`docs/NEW_SECRETS.md`, "Recruiting").
- **Guild loot bags** with Dark Bolt as their theme, 7 pieces of gear of their own and the owner's exact odds ("The bag"
  below). They come from the pass, some milestones, the guild shop (a few a week) and the guild race.
- **"The boss fights should also be guild accumulations and guilds vs guilds":** one ladder with prizes, where every
  guild races on the same weekly boss ("THE GUILD RACE" below).
- **Heroes can be sent out for rewards** ("Can we add a patrol. Where u send out heroes and get rewards"): it belongs to
  the guild, "it doesnt have to be patrol. Maybe it fits in missions". It's CITY PATROL, a tab in the MISSIONS room.
- **Heroes on patrol stay usable** (2026-12-30): "make so on patrol doesnt make that hero unuseable, its just a fun
  thing to puzzle in a proper team to go".
- **After the first look at it** (2026-12-30): the race's prizes are the owner's own table ("THE GUILD RACE" below); the
  war room shows the coming bosses "darked out" with the dates of their 7 days; no TRAINING HALL in the lab, "so it evens
  out"; both heroes on the GUILD PASS screen stand the same size ("no problem if you cut out some of the wings"); and
  patrols pay far more, "from 100k-600k gems depending on time", with "an exclusive patrol (for VIPS). 8 hours, 1m gems",
  weekly limits and "1 free refresh weekly".
- **Then lower patrol gems** (2026-12-30): "1m gems for vip was a bit much. Do 600, lower the others so its 400 at 8 hours."
- **A tap in MEMBERS opens the leaderboards' player card** (2026-12-30): "we can reuse the screens we already have in
  leaderboard for example when inspecting. No need for a new one."
- **VALOR has to be explained, and ELITE has to show what it gives at once** (2026-12-30): "have somewhere like a ? where
  we explain valor. Right now its not very clear"; "make sure its visible that for example if im at 25, then if i buy the
  pass i get all the rewards up to 25"; "the pass should probally make us valor up faster" (how much is Claude's proposal).
- **More boss fights for Robux** (2026-12-30): "monetize so u can buy more boss fights like arena tickets" ("Boss tickets"
  below).
- **Publishing opens everything** (2026-12-30): "Make everything open as soon as i publish. You dont need to handle timings
  at all" ("Opening the season" below).

Every other number and name here is Claude's proposal.

## The look

- **Without a guild: FIND YOUR GUILD, a city at night.** Every guild is a tower: the higher its level the taller, with
  its banner on the front. A tap looks inside: members, power, leader, how far they got with the boss, and JOIN or ASK.
- **CREATE A GUILD is the BANNER WORKSHOP:** the banner hangs big on the left and changes with every tap.
- **With one: the headquarters,** the tower cut open. Each room is a page: WAR ROOM (the boss), LAB (upgrades and
  boosts), GUILD PASS, MISSIONS, MEMBERS and SHOP. The room itself says the one thing that matters in it, and a red dot
  is on what waits. Members who are online stand in the hall. Signs and window lights take the banner's color.
- **On the roof stands the hero signal.** Each member lights it once a day; it shows the guild's emblem in the sky.
- **The WAR ROOM shows the boss in its own arena,** beside the guild's TOP DAMAGE. Under them stand the four bosses of the
  season in their order: this week's lit, the others in the dark, each with its dates (JAN 4 - 10).
- **FIGHT has a green + beside it,** which opens BOSS TICKETS (`Client/Guild/TicketsWindow`). With nothing left, FIGHT is a
  golden GET MORE that opens it too, and so is FIGHT AGAIN after a fight. The line under it counts the day's fights and
  the tickets. A boss ticket is the arena's in the guilds' violet, with a horned head on it (`ticket` in
  `make_guild_art.py`).
- **MEMBERS:** a tap opens that member's card as on the leaderboards (`Client/Guild/MemberCard`): their team, gear and pet as
  of their last visit. For the leader and officers, MAKE OFFICER, MAKE LEADER and REMOVE are on it.
- **VALOR is a medal, a golden star on a blue ribbon** (`valor` in `make_guild_art.py`); it had POWER's lightning before.
  A "?" beside its bars (GUILD PASS, GUILD LEVEL) and WHAT'S VALOR? on the missions open `Client/Guild/ValorWindow`: the
  two things it fills, and where it comes from with a GO to each. A claim's window shows the VALOR it gave.
- **UNLOCK ELITE opens `Client/Guild/EliteWindow`:** YOURS RIGHT AWAY (its row up to the player's tier, added up), AS YOU
  CLIMB (the rest) and the faster VALOR, over the button that buys it. The line under the button on the pass says how
  many rewards come at once, and those tiers have a purple frame on ELITE's row.
- **A guild token is a golden shield with a white tower on violet** (`token` in `make_guild_art.py`).
- The game's button colors stay as they are (`SuperheroTheme.BUTTONS`).

## How it works

- **Where:** MORE > GUILD, after the first mission. No player level needed.
- **Names:** 3 to 18 letters, through Roblox's text filter, one of each, and they can't be changed. SEARCH wants the
  exact name.
- **Joining:** OPEN (anyone), ASK TO JOIN (the leader or an officer accepts) or INVITE ONLY, each with a least power if
  the leader wants one. An invitation goes past both. A player can ask 5 guilds at once; a request lasts 7 days, an
  invitation 1 day. The same player can be invited again after a minute.
- **Roles:** the leader does everything. Up to 5 officers accept, invite, remove members and spend upgrade points. Only
  the leader changes roles, settings and the banner (free).
- **Leaving:** joining again takes 12 hours, founding doesn't wait. Someone who was removed doesn't wait either. If the
  leader leaves, the highest-ranked member who was here last takes over; also after 21 days away. The last one to leave
  closes the guild for good.
- **VALOR** comes from missions, boss fights and patrols. It fills the guild's level and the member's own pass at once: the
  same amount for both, and with ELITE 20% more on the pass.
- **Levels:** level n takes 400 x n VALOR, 28 at most. Each level gives one upgrade point. Nine levels have a reward,
  once ever per player, after giving that guild 200 VALOR.
- **Missions:** four a day for each member, and four a week that the whole guild fills together. The week's goals grow
  with the guild's size (5 at least), and a member claims after doing a quarter of one member's share.

### CITY PATROL (MISSIONS, second tab)

Heroes go to a place in the city for hours and bring loot home, also while the player is away. The fun is the puzzle:
finding the crew that has everything the place asks for.

- **The map** has eight places. Every Monday at 00:00 UTC five of them have trouble, one of each length and one for VIPs,
  the same for everyone. Each can be patrolled once.
- **REFRESH:** once a week, for free, five new places come in their stead, also the same for everyone. A place that was never
  sent to is lost with it, so the button asks first. Patrols that are out stay out.
- **The crew:** a tap on a hero under the map puts them in, a tap on the crew takes them out, AUTO PICK fills it. It
  meets what the place asks for if it can, and prefers heroes who still level up, then the rarer.
- **What a place asks for:** any crew brings 60% of the loot; each of the two things it asks for adds 20%.

| Hours | Heroes | Asks for | Gems | Tokens | VALOR | XP for each hero |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 2 | a class, an origin | 75,000 | 8 | 15 | 3,500 |
| 2 | 2 | a class, everyone level 20+ | 150,000 | 12 | 25 | 7,000 |
| 4 | 3 | two of an origin, a class | 250,000 | 16 | 40 | 14,000 |
| 8 | 4 | two of an origin, two of a class | 400,000 | 25 | 60 | 28,000 |
| 8, VIP | 4 | three of an origin, everyone level 40+ | 600,000 | 40 | 0 | 35,000 |

- The 400,000 and the VIPs' 600,000 are the owner's; the three shorter ones and the rest are Claude's proposal.
  **In a week that's 875,000 gems, 1,750,000 with the refresh; a VIP's 600,000 and 1,200,000 come on top.**
- **Each place adds its own goods,** more the longer it takes: ore (subway, harbor), guild tokens (bank), pet eggs (park),
  emblem tokens (radio tower, museum) or large scrolls (lab, bridge). VALOR and hero XP are always whole.
- **The VIP patrol** is for the VIP gamepass (`GuildPatrols.isVip`). Everyone sees it on the map, with GET VIP in place of
  SEND THEM. It gives no VALOR: ELITE is the only thing that makes a pass faster, and nothing for sale raises a guild's level.
- **Patrols at once:** 2, a third at guild level 4 and a fourth at level 8; the VIPs' has a place of its own beside them. One
  that's back keeps its place until it's collected; its heroes are free as soon as the time is up.
- **A patrol takes nobody away:** its heroes stay on their teams, fight, level up and can join any team or squad as
  always, and heroes on a team can go. The one limit: a hero is on one patrol at a time.
- **CALL THEM BACK** brings them home without loot, and the place can be patrolled again.
- **Leaving the guild** doesn't stop a patrol: the heroes come home, and the loot waits until the player is in a guild
  again.
- It isn't part of the season: open to every member now. Its VALOR fills the pass only once that's open.

### Upgrades and boosts (LAB)

| Upgrade | Each point | At most |
| --- | --- | --- |
| MORE ROOM | +4 places | 50 places |
| GEM RUSH | +2% gems | +10% |
| ORE FINDER | +3% ore | +15% |
| SCAVENGER | +2% gear drops | +10% |
| BOSS BREAKER | +5% damage to the guild boss | +25% |
| EXTRA FIGHT | +1 boss fight a day | +2 |

They cost 27 points together, what level 28 gives. **Boosts:** any member pays 150,000 of their gems for 15 more
minutes of +25% hero XP, ore or gear drops for the whole guild, up to 24 hours ahead. They work through `Passes`.

### The boss (WAR ROOM)

- **A new boss every Monday, 00:00 UTC** (`GuildConfig.BOSSES`, `GuildBoss.at`): Grandganto, Apilfisk, Dwelleran, Hydra.
  Season 1 starts with Grandganto; a new season goes on with whoever's turn it is. The WAR ROOM shows those that still come
  before the season ends, with their dates;
  ABILITIES (KNOW YOUR ENEMY) says what it does, how to beat it and who comes when.
- One HP shared by the whole guild: 10 million at level 1, 1.4 times more each level. When a boss falls it's back a level
  higher, also in the middle of a fight. **The level and the HP left go on from one boss to the next** (Claude's proposal:
  nobody loses progress on a Monday, and the ladder doesn't jump). They start over at level 1 with each season.
- 3 fights a day for each member, and one more for each boss ticket. A fight is like a World Boss's: the boss's attack goes by the team's power, and it grows
  until the team falls. **Leaving counts:** the damage stays and the fight is used. A fight going on past Monday keeps its
  boss, and still counts. If the server goes down in the middle of one, what it cost comes back (`GuildSave.fighting`).
- **Every fight has both of a boss's stages:** the second starts at 40 s, as the World Bosses' twists do. By the shared HP
  a member would see whichever the guild is at. What a boss does by the HP it loses (Hydra's heads) goes by the team's own
  damage in this fight, so it's the same for a weak team and a strong one (`BossFights.SHARED_BAR`).
- **Damage is never taken back:** where Hydra would heal, it grows a Shield of the same size.
- The bosses are neutral: no origin is Strong or Weak against them. Their kits are in `docs/BOSS_FIGHTS.md`.
- A fight that did damage pays 15 VALOR and 10 tokens. Each level a boss loses leaves a crate for every member who hit it
  this season: 8 tokens and 1,500 gems; every 5th level 25 tokens, 5,000 gems and a loot bag.
- The damage goes to the shared record every 30 seconds and at the end, so two servers fight the same HP.

### Boss tickets

| Pack | Fights | Price | A fight | Product |
| --- | --- | --- | --- | --- |
| BossTickets5 | 5 | R$ 49 | 9.8 | 3756041965 |
| BossTickets15 (POPULAR) | 15 | R$ 129 | 8.6 | 3756042063 |
| BossTickets40 (BEST VALUE) | 40 | R$ 299 | 7.5 | 3756042078 |

Sizes, prices and no limit are the Arena Tickets' (`docs/ARENA.md`, "Tickets for Robux"); the owner said yes to them on 2026-12-30.

- **One ticket is one fight,** used once the day's are gone. A new season or another guild doesn't touch them. They're in
  the BAG (MISC), whose USE opens the WAR ROOM, and can't be traded.
- **Sold** to who has a guild, once the season is open (`ShopService`, "BuyBossTickets").
- **A fight with one is like any other:** 15 VALOR, 10 tokens, its damage. So it also counts for the guild's level and for
  THE GUILD RACE: a guild that buys more fights gets further, as whoever buys Arena Tickets climbs faster there.
- **Not a paid random item:** a fight's pay is fixed. The bag in every 5th level's crate comes from the whole guild's
  damage, not from the purchase.
- **On Roblox** since 2026-12-30, with the owner's yes: "5 / 15 / 40 Guild Boss Tickets", made through Open Cloud, on
  sale (`GuildConfig.TICKET_PACKS`). They can't be deleted. A new price is changed in both places. Keep them Unlisted
  (`docs/SKINS.md`, "On Roblox"). Their icons: `tools/ui/make_ticket_product_icons.py`, `src/assets/Guild/product_icons`.
- **Checks:** `Guild_Test`, and part 13 of `tools/events/verify_emperor_god_receipts.luau` (part 14 is ELITE).

### THE GUILD RACE (WAR ROOM)

Every guild against every other, Monday to Monday 00:00 UTC, on the same boss. A guild's score is the damage all its
members did to that week's boss, so weak teams count too. The WAR ROOM shows the guild's damage and place, and its button
opens the best 25 (GUILDS) and the prizes with the guild's own row marked (REWARDS). It replaced the season's ladder by boss
level. **The amounts are the owner's table** (`GuildConfig.RACE`); its red medallion is read as a Mythic token. **The places are
the owner's too, changed on 2026-12-31:** #1, #2, #3 and #4-10 in place of #1, #2-10 and #11-100. #3 pays what #2-10
did, #4-10 what #11-100 did, and #2 is halfway between #1 and #3 (Claude's amounts; the owner said yes the same day, also to
them counting for the race that was going on).

| Place | Each member gets: bags | Mythic tokens | Gems | Guild tokens |
| --- | --- | --- | --- | --- |
| #1 | 30 | 20 | 1,000,000 | 400 |
| #2 | 28 | 18 | 875,000 | 375 |
| #3 | 25 | 16 | 750,000 | 350 |
| #4-10 | 20 | 12 | 500,000 | 300 |
| TOP 10% | 12 | 6 | 250,000 | 150 |
| TOP 25% | 6 | 3 | 120,000 | 75 |
| TOP 50% | 4 | 2 | 60,000 | 50 |
| ALL | 2 | 1 | 25,000 | 40 |

- **The best row counts.** From #11 on it's the guild's share that pays, also while its place is known: #11 of 40 guilds is TOP 50%.
  The row is looked up when the prize is claimed, so a change here also counts for a race going on and for prizes not claimed yet.
- **How the percents are counted:** only the first 100 places are known one by one. One server at a time reads everyone's
  damage (every 10 minutes, and a last time when the race is over), and saves the damage it took to be in each share
  (`GuildRules.standings`, `GuildStore.standings`). Up to 10,000 guilds are counted (`RACE_PAGES`).
- **Only members who fought 3 times for the guild that week** get it, once. It waits in their save, so it can be claimed
  weeks later or after leaving. Fights for a guild they left don't count for the next one.
- **The places count from 10 minutes after the race's end:** by then every server has sent the last damage. The server
  settles what waits for its players once a minute.
- A fight going on past Monday counts for the new week from then on: its damage goes to the race that's on when it's sent
  (every 30 seconds).

### The bag (Silent King's Bag)

The odds are the owner's, exactly. Everybody sees them before opening one: WHAT'S INSIDE in the shop, and the bag's own window.

| Reward | Odds |
| --- | --- |
| Dark Bolt, sealed | 0.05% |
| The Last Word (Secret weapon) | 0.3% |
| Shoutbreaker, Vow of Silence, The Unspoken (Mythic) | 3% each |
| A Mythic token | 8% |
| King's Tuning Fork, Soundproof Plate, Royal Earpiece (Legendary) | 10% each |
| 100 emblem tokens | 20% |
| 2,000 ore | 32.65% |

- **Where from:** the pass's free row (10 bags), guild levels 5, 10, 20 and 28 (1, 2, 3 and 5), every 5th level the boss
  loses (1), the race, and the shop (150 tokens, 3 a week). How many each gives is Claude's proposal.
- **In the BAG menu,** 1 or 10 at once. With a full gear bag it stops before a piece would be lost, and the bags that are
  left stay.
- **They can be traded and auctioned unopened,** like the World Boss's (the owner's rule: all loot bags).
- **None for Robux, and none in ELITE's row.** ELITE does give tokens, so a bag from the shop can count as a paid random
  item: the shop doesn't sell it where Roblox doesn't allow those (`ShopService.restricted`).
- The seven pieces are in `docs/GEAR_PLAN.md` ("Guilds · Silent King's Bag"), the Mythics' and the Secret's scenes in
  `Client/Battle/Gear`: `WallOfSound`, `SilenceFalls`, `BreakTheSilence`, `AndThatsFinal`.
- **A bag for another season:** a new entry in `GuildConfig.BAGS`, its id in that season's line of `SEASONS`, and its
  pictures in `UiIcons.Guild.Bags` and `SmallBags`. A bag's id never changes: saves count bags by it.

### The guild pass

- A season is 4 weeks, the first a little longer. 29 tiers of 100 VALOR, and **2,200 for the 30th**: 5,100 in all. A member who does everything, the
  patrols' refresh too, earns about 214 a day and is there **on day 24** (owner, 2026-12-30: "lower it to be day 24"; it
  was day 26). Without the refresh it's day 27 or 28. Past it, every 100 VALOR more gives 30 tokens.
- **FREE** ends in the season's Secret hero, **ELITE** in that hero's skin. Both arrive sealed.
- ELITE is a developer product for the season going on, at **R$ 599** (owner, 2026-12-30), on Roblox since that day as
  "Guild Pass ELITE", 3756077160 (`ELITE_PRICE`, `ELITE_PRODUCT`). Its icon: `tools/ui/make_elite_product_icon.py`,
  `src/assets/Guild/product_icons`. Its row holds nothing random and no Infinity Gems. A second receipt gives 599 Infinity
  Gems (`ELITE_REFUND`, one a Robux, as for a gift that's owned already). It counts for the VIP levels like any purchase.
- **ELITE gives 20% more VALOR** (`ELITE_VALOR`, a proposal) from the moment it's bought, on the player's own pass only: a
  guild gets nothing from a member's ELITE. Who does everything is at tier 30 on day 20 or 21.
  The screens show it as its own number: 25 +5.
- What's reached and not claimed when the season ends is paid by itself.
- **It has a card in the SHOP too** (owner, 2026-12-31: "add guild pass to the shop aswell, like the hero pass"): second in
  GAMEPASSES, with the trophy room, ELITE's skin and the medal of VALOR (`Client/Shop/PassLook.luau`). SEE THE PASS opens the
  pass itself, and BACK leads to the shop again. The card and the tab have a red dot while a tier waits; after the last season
  the card is gone.
- **Without a guild** (proposal) the pass can be looked at from there: ELITE's button says JOIN A GUILD FIRST and leads to the
  guilds, since ELITE isn't sold to who has none.

### The shop

Guild tokens come from missions, patrols, fights, crates, the race and the pass. ANY MYTHIC (10 Mythic Tokens) is once a season for 1,800;
the rest are weekly: the season's bag (150, 3 a week), a Lucky Recruit, pet eggs, emblem tokens, scrolls, ore and gems.

## Opening the season

**Publishing opens it** (owner, 2026-12-30: "Make everything open as soon as i publish. You dont need to handle timings at
all"). There's no date to set:

- **The first live server that runs the guilds starts season 1.** It keeps the Monday, 00:00 UTC, of that week in the store
  `Guild_v1_Season`, key `One` (`GuildStore.seasonOne`), and every other server reads it from there, for good. Each server
  puts it in `GuildConfig.SEASON_ONE` and in the workspace's `GuildSeasonOne` for the screens.
- **Season 1 is the rest of that week and four whole weeks,** so everyone has at least 28 days, on whatever day it's
  published.
- **A publish later on changes nothing.** To start season 1 over (say it was published by mistake), shut the servers down and
  remove that key; the next server starts it again. Players' passes and the guilds' bosses don't start over with it.
- **While a server hasn't read it** (a moment at its start, or as long as the stores are down; it asks again every 15 s) the
  boss, the race and the pass say OPENS SOON on it. A season that's going on is left alone meanwhile
  (`GuildRules.startsOver`).
- **Studio** never reaches that store: its season 1 starts in the week of the playtest.

**ELITE is sold from the publish on** too. One product serves every season: it's ELITE for the season going on when it's
bought. With `ELITE_PRODUCT = 0` its button says COMING SOON and nothing is sold.

## When the season ends

**There's no season 2 for now** (owner, 2026-12-30: "Ignore season 2 for now. Just make it say season has ended at the
end"). The last line of `GuildConfig.SEASONS` is the last season: after it `GuildRules.clock` gives `over`, and

- the WAR ROOM, the GUILD PASS, their two rooms in the headquarters, THE GUILD RACE and the VALOR window say SEASON HAS
  ENDED. The war room keeps the level the guild reached, its top damage and the last four bosses with their dates;
- nobody can fight the boss, and ELITE and boss tickets aren't sold. Tickets already bought stay for a later season;
- nobody loses anything: tiers reached but not claimed are paid by themselves, crates and the last race's prize can still be
  claimed;
- the rest goes on: missions, SIGNAL, City Patrol, the lab, the shop, levels and members.

**A later season** needs its own line in `SEASONS`: a name, a hero, a skin and a bag. The clock counts four weeks for each
from season 1's end on, so a line added long after that end would start in the middle or be over already: give it a start of
its own then, that begins with the publish as season 1 does. A hero or skin that isn't in the game yet
shows as a dark shape with a ?, and someone who reaches tier 30 before that doesn't lose it: the reward waits in their
save and arrives by itself. A hero that only comes from guilds gets `elsewhere` in `HeroDefinitions` (what the menus
say about getting them); that also takes them out of every recruit pool.

## The files

| File | What |
| --- | --- |
| `Features/Guild/GuildConfig` | Every number |
| `Features/Guild/GuildBanners` | The 14 colors and 24 emblems |
| `Features/Guild/GuildRules` | What can happen to a guild, on plain data |
| `Features/Guild/GuildClaims` | What waits for a member (the red dots) |
| `Features/Guild/GuildBag` | A bag's odds and its roll |
| `Features/Bag/LootBags` | Every loot bag in the game, the World Boss's and the guilds', for the BAG menu, trading and auctions |
| `Features/Guild/GuildPatrols` | CITY PATROL: the week's places, the refresh, the VIPs' one, what they ask for, the loot, who can go, AUTO PICK |
| `Features/Guild/GuildBoss` | Whose week it is, and a fight's plan. Names, texts and numbers: `Features/Bosses/BossFights` |
| `Server/Guild/GuildProgress` | The player's part, in their save (`data.guild`) |
| `Server/Guild/GuildStore` | The shared stores; Studio always uses a stand-in in memory |
| `Server/Guild/GuildService` | The remote, and who may do what |
| `Server/Guild/GuildBags` | Opening bags |
| `Server/Guild/GuildSamples` | Studio's made-up guilds, to have a city to look at |
| `Client/Guild/PatrolBoard` | CITY PATROL's screen. Its places and roads follow `city_map` in `make_guild_art.py` |
| `Client/Guild/ValorWindow`, `EliteWindow` | what VALOR is and how to earn it; what ELITE gives |
| `Client/Guild/TicketsWindow` | BOSS TICKETS, for Robux |
| `Client/Guild/BossWindow` | KNOW YOUR ENEMY: the boss's abilities and who comes when |
| `Client/Guild/LadderWindow` | THE GUILD RACE: the guilds and the prizes |
| `Client/Guild/BagWindow`, `BagScene` | A bag's odds with OPEN, and what comes out of it |
| `Client/Guild/MemberCard` | A member's card: `Client/Players/PlayerCard` with the leader's buttons. The card comes from the leaderboards' store (`LeaderboardService.letSee`) |
| `Client/Guild/*` | The screens; `GuildTheme` is the look, `GuildKit` the shared parts, `GuildText` the words |
| `Server/Battle/BattleService` | "StartGuildBoss", sending the damage, the result |
| `tools/ui/make_guild_art.py` | Draws every picture in `src/assets/UI/Guild` |
| `tools/tests/Guild_Test.luau` | 63 tests, on stand-in stores |
| `tools/gear/verify_silent_king.luau` | The bag's seven pieces: every passive and ability |
| `tools/gear/ability_stage.luau` | Plays their ability scenes on the battle screen |
| `tools/guild/boss_balance.luau` | How long a team lasts against each boss, and its damage |

**The stores** (`GuildConfig`, `Guild_v1*`): a record per guild, one per name, the list the city picks from, and for
each week's race a ladder and its standings. The guild's record has the last word on who's in it; the save only points at it. **A request to be
forgotten:** Roblox names the user; take them out with `GuildStore.forget` and the guild id from their save.

**Testing in Studio:** the `Admin` remote, in admin mode: `GuildValor` (count), `GuildTokens`, `GuildElite`,
`GuildFights` (the day's fights back), `GuildTickets` (count), `GuildPatrols` (every patrol is home, the week's places are open and the refresh is back),
`GuildBoss` (the boss loses a level), `GuildBags` (count), `GuildRace` (1 to 10: that place's prize; 101 to 104: TOP 10%, 25%, 50%, ALL). They have no buttons in the
ADMIN panel yet. `ArenaSkip` with 7 moves Studio's clock a week on, to the next boss; with 8 also past the race's last 10
minutes.

## Left out for now

From the recording or `PLAN.md`, not built: a guild chat, a message of the day, the guild's name over
players, guild chests, tier skips and gifting ELITE for Robux, and pets only from guilds. From the patrols' recording: a day-long one.

## Status

Run in Studio on 2026-12-30 on a test save, at desktop size and on the smallest phone (705 x 338).

| Part | State |
| --- | --- |
| Rules, save, stores | done; `Guild_Test` 64 of 64 |
| Finding, looking into, joining, asking, creating | done; seen with Studio's made-up guilds |
| Headquarters, missions, levels, lab, shop, pass | done; each claimed or bought once in Studio. The VALOR and ELITE windows, ELITE's 20% on a real claim and its 25 rewards at tier 25 seen there too |
| The pass's card in the SHOP | done 2026-12-31; `Guild_Test` 64 of 64 and the receipts' check (444) pass. Seen in Studio on a computer and the smallest phone, without a guild; with one, on a computer: the red dots, CLAIM ALL and UNLOCK ELITE, BACK to the shop, and BACK to the headquarters when the pass was opened there |
| CITY PATROL | done; the week's places, the refresh (a second one refused) and GET VIP seen in Studio, the VIP patrol refused without the pass, and with it sent beside a normal one and collected. Patrols picked, sent and collected in Studio, two of them heroes of the team, who fought on. CALL THEM BACK was looked at up to its question |
| Members, roles, requests, invitations | rules tested and screens seen, a member's card with MAKE OFFICER and REMOVE too, on made-up members; **two real players in one guild: not tested yet** |
| Bosses | done; all four fought from FIGHT to the result in Studio, both stages seen, a level lost in the middle of a fight, a new week and a new season. Teams from 8,000 to 3.6 million power last 48 to 100 s and all see the second stage; the damage is 0.8 to 1.3 times the four's average. |
| Boss tickets | done; the day's fights used up, GET MORE in the war room and after a fight, a fight paid with a ticket and the BAG's USE seen in Studio; 255 receipt checks, with the real product ids too. Roblox gives the same names and prices, on sale, and its own window opens on the 5 pack with the right name, icon and price. **No purchase was completed, not even a test one** |
| Real stores | **not tested:** Studio never reaches them |
| ELITE | done: on Roblox at R$ 599, on sale, the same price as in the game. Part 14 of the receipt checks buys it with its real id, on a stand-in shop. In Studio the pass and ELITE's window show the price, and the button reaches the server. **Roblox's own Buy window wasn't seen**: Studio opened none that day, not for the oldest gem pack either. No purchase was tried |
| The bag and its seven pieces | done; every way to get one, opening 1 and 10, a full gear bag and Dark Bolt's scene seen in Studio; 200,000 rolls match the odds |
| THE GUILD RACE | done; one race from three real fights to the claimed prize in Studio, against made-up guilds; the owner's prizes, a percent row and its claim too. **Not tested:** the count over many real guilds, and several servers sending damage at once |
| The season's end | done; the last week and the end seen in Studio with its clock moved on: war room, headquarters, pass and race say SEASON HAS ENDED, two crates still opened, the tiers were paid |
| Season 1 | opens by itself with the publish. Seen in Studio as a player who is no tester: the pass and the WAR ROOM open, 32 days left, a fight that counted. **The live store itself wasn't written** (that would start the season); it was read, and has no start yet. ELITE is on sale with it |

36 malformed requests to the guild remote were refused without a server error.
