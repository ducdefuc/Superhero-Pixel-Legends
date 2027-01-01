# Analytics

What the game tells Roblox about how it's played, where to read it, and the weekly round that turns it into the next
improvement. Built 2027-01-01, when the owner asked to "go through our analytics and stats, set up funnels so we can gain
valuable insights on how we can improve the game constantly". The design is Claude's.

Everything is on the Creator Hub under the game's Analytics:
`https://create.roblox.com/dashboard/creations/experiences/10782365548/analytics/...`. Roblox only counts published servers,
charts run up to 24 hours behind, and events are kept for 90 days.

## The funnels

A funnel shows how many players get from each step to the next. Roblox allows Onboarding and 9
named ones; 7 of the 9 are used.

| Funnel | One session is | Steps | Break down by |
| --- | --- | --- | --- |
| **Onboarding** (one time) | A new player | The 15 below | 1: the published version |
| **InfiniteClimb** | A new player, for good | Their best wave: 5, 10, 15, 20, 25, 30, 40, 50, 75, 100, 150, 200, 300, 500 | 1: the version they started on |
| **StoryClimb** | A new player, for good | Menus Open, Map Opened, First Stage Won, each chapter of act 1, then each act's other difficulties | 1: the version they started on |
| **GameModes** | One fight | Started, Finished, Won | 1: mode; 2: which fight (`Act 1 Chapter 2 Hard`, `Mad Robot Nightmare`); 3: team power against the fight's |
| **ModeHabit** | A player and a mode, for good | Tried, Played Again, Played on 2 Days, on 3 Days, on 7 Days | 1: mode; 2: new player or older |
| **ModeStay** | A new player and a mode of their first day, for good | Played on Day 1, Came Back, Back After a Week | 1: mode, or All New Players to compare with |
| **ShopVisit** | One visit to the SHOP | Opened, Buy Window, Bought | 1: the first tab; 2: paid before or never; 3: first or later visit |
| **Purchase** | One Robux window | Buy Window, Bought | 1: product; 2: the screen it was opened from; 3: paid before or never |

The Onboarding steps, in order:

| # | Step | The player |
| --- | --- | --- |
| 1 | Joined | is on the server with a loaded save |
| 2 | Game Shown | sees the game: the loading screen is gone |
| 3 | Lets Go | closed the welcome |
| 4 | Recruited | called the ten free heroes |
| 5 | Choosing Team | tapped through the ten reveals |
| 6 | Team Chosen | picked four heroes |
| 7 | Boss Fight | watched or skipped Dr Demise's entrance |
| 8 | Ultimate Ready | reached UNLEASH YOUR ULTIMATE |
| 9 | Boss Beaten | used it (it goes off by itself after a while) |
| 10 | Gear On | equipped the boss's gear |
| 11 to 13 | Wave 1, Wave 3, Wave 5 | got that far in Infinite |
| 14 | Next Step Chosen | picked Story, Recruit or Infinite |
| 15 | First Story Win | beat stage 1-1 |

- **Only new players are in Onboarding and the two climbs.** Anyone who started before this was published would send all
  their steps at once.
- Roblox counts skipped steps as done, and takes a funnel's breakdown from its **first** step only.

## The events

On the Explore page, metric "Custom events".

| Event | Value | Fields |
| --- | --- | --- |
| **FirstSeconds** | Seconds after joining | 1: the Onboarding step reached. First visits only |
| **LoadSeconds** | Seconds until the save was ready | 1: first or later visit |
| **FirstScreenReady** | Percent of the pictures on the first screen that were there as the loading screen lifted | 1: first or later visit; 2: Under a Quarter to Over Three Quarters, or All Pictures In |
| **FirstScreenWhole** | Seconds after joining until they all were, and on a first visit every hero card too, or the game stopped waiting for them (20 seconds each) | 1: first or later visit; 2: All Pictures In or Some Missing |
| **FightWait** | Seconds a fight stood still at its start for its pictures. Only waits of a second or more | 1: the mode; 2: All Pictures In, or Started Without |
| **ScreenOpened** | Minutes into the visit | 1: the screen; 2: first or later visit; 3: paid before or never. Once a visit per screen, so its unique users are who found that menu |
| **VisitEnded** | Minutes the visit took | 1: where they were (a screen, a mode, Loading Screen); 2: first or later visit, and how long; 3: Just Won, Just Lost, No Fight Just Ended, Idle Rejoin |
| **ModeMinutes** | Minutes played | 1: the mode; 2: Hands On, or Hands Off after 2 minutes without a touch: it was left running |
| **ModeSitting** | Minutes with one mode before doing something else | 1: the mode; 2: how many fights; 3: how the last one ended (Won, Lost, Finished, Quit) |
| **NextMode** | The same minutes | 1: the mode; 2: what they went to, or Left the Game; 3: how the last fight ended |
| **RushEnded** | Celestials beaten | 1: the same, as text; 2: Cleared, Banked or Defeated |

## Do they like it?

Nobody has to be asked: what players do with a mode says it. For each mode, in this order:

1. **ModeHabit, by session, filtered by mode.** The share from Tried to Played on 2 Days is the best single number for "is it fun".
   Compare the modes with each other, new players apart from older ones.
2. **ModeSitting, field 3.** A mode people stop after a loss is too hard or pays too little for trying; one they quit in the middle
   is too slow.
3. **NextMode, filtered by mode.** Left the Game after Lost is the worst line there is: that fight sends players away.
4. **ModeMinutes, field 2.** Story, Raids, the World Boss and Infinite go on by themselves (AUTO). Many Hands Off minutes mean it's
   used as a farm, not played.
5. **ModeStay, by session.** Which first-day modes go with coming back. Players who try more modes were keener to begin with, so this
   is a hint about what to show new players first, not proof.

Only what a player starts themselves counts as a play. In Infinite, which runs behind everything, a play is 3 minutes at the screen.
The World Boss, the guild boss and Celestial Rush say Finished where others say Lost.

Players' own words: `feedback` on the dashboard (two comments by 1 January). The community's discussions are off.

## The gems

On the Economy page: Gems and Infinity Gems, what comes in and what goes out, by place. They go out once a minute, added up.
A change nobody named shows as **Other**: if Other grows, a new feature is missing its `GemFlow.note`.

## The weekly round

Same day every week, and two days after every big update. It takes one change at a time from data to decision:

1. **Size.** Overview: daily players, new against returning, and the three numbers Roblox compares with other RPGs (D1, playtime,
   payer conversion). Write them in the table under "Readings". If D1 moved, look at it by source (the address is below) before
   crediting a change: ads, search and friends bring very different players.
2. **Home signals.** Acquisition > Home Recommendations > First play bounce rate. Both halves should be inside the grey band.
   Roblox says high rates lower how often Home shows the game, so this goes before everything else.
3. **Onboarding.** Find the step with the biggest loss. Compare by version (field 1) and by platform. FirstSeconds says whether
   it's slow or confusing: a long wait is slow, a short one is a choice to leave.
4. **Where they left.** VisitEnded with field 2 = `First Visit 1 to 3 min`: which screen was open?
5. **Modes.** "Do they like it?" above, then GameModes by fight: a fight many start and few win needs a look. Field 3 says why: mostly
   "Under 50 percent" means the game lets weak teams in; losing at "80 to 120 percent" means the fight is too hard.
6. **Shop.** ShopVisit from Opened to Buy Window is the page's job; Purchase from Buy Window to Bought is the price's.
7. **Errors.** Error report, last day, sorted by count.
8. **Pick one thing,** write down what number should move and by how much, build it, and read that number again a week later.

With about 700 new players a day, one full day is enough to read Onboarding. Wait for a week on anything about payers: there
are only 15 to 33 a day.

Handy addresses (after `.../analytics/`):

- `funnels` with `?filter_CustomField1=Story` for one mode, and `&filter_IsNewUser=New` for first days. **Always press "By session":**
  "By user" counts a player under one mode only, so its rates for a mode are wrong (it said 30% for Raids, which are won 98%).
- Two breakdowns at once: `&breakdown=CustomField1&breakdown=IsNewUser` (also `PayerStatus`, `AgeGroup`, `Platform`).
- `explore?metric=CustomEventsV2&filter_CustomEventName=VisitEnded&filter_AggregationType=CountUser&breakdown=CustomField1&granularity=Cumulative&rangeType=Last7Days&chartType=Table`:
  change the event's name, and `CountUser` to `Sum` for totals.
- `explore?metric=ForwardD1Retention&granularity=Daily&breakdown=Platform&rangeType=Last7Days&chartType=Table` (or
  `breakdown=FirstPlayAcquisitionSource`). A source with two players also shows a percentage, so read it beside
  `explore?metric=UniqueUsersWithPlaySessions&granularity=Daily&breakdown=SessionAcquisitionSource&filter_IsNewUser=New&rangeType=Last7Days&chartType=Table`.
- `explore?metric=TotalSessionsEndedInBucket&granularity=Cumulative&chartType=duration_spline`: how long first sessions last.
- `acquisition?tab=homeRecommendations&rangeType=Last28Days`: its charts only load once they're scrolled to.
- `errors`: "See More" on a row.

## Readings

| | 1 Jan 2027 (before these funnels) |
| --- | --- |
| New / returning players a day | 729 / 235 (30 Dec) |
| D1 | 8.0%, 55th percentile of RPGs (the best tenth: 14.1%) |
| D7 | 1.2%, 43rd percentile |
| Playtime a day | 64 min, 80th percentile; players away in Infinite count |
| Home: left in under 60 s | 24.4%; the grey band ends near 17% |
| Home: left in 61 to 180 s | 26.8%; the grey band ends near 17% |
| Home: play-through rate | 1.7%, inside the band |
| Payer conversion | 2.2%, 74th percentile |
| Robux a day | 3,500 to 14,100 (26 to 30 Dec) |

What stood out that day:

- **The first three minutes are the problem.** Still playing after 30 s: 92%; 60 s: 75%; 90 s: 60%; 2 min: 50%; 3 min: 41%. Half
  of the players Home sends are gone within three minutes, above Roblox's band on every recent day.
- **Phones and tablets lose more:** after 3 min 51% of computers are still there, 40% of phones, 35% of tablets.
- **Those who stay, stay long,** and they pay: playtime and conversion are both above most RPGs.
- **Story is catching on.** Of a day's Infinite players, 9% also fought in Story on 24 December, 39% on the 28th, 56% on the 31st.
- **Where players come from decides how many return.** Back the next day, days weighed by their players: friends 15.6% (366
  players), Home 10.7% (1,914), search 6.4% (1,565), all 24 to 29 December; Sponsored Ads 4.0% (3,871, 18 to 24 December, when
  they ran). D1 rose on 25 December because the ads had ended, so never read it across an ad campaign without the sources.
- **Errors:** two sound sheets (buttons and fights, `SfxUi` and `SfxCombat`) are refused on some clients, in bursts. All five
  sheets belong to the game's group and show the same settings, so the cause isn't known yet; the World
  Boss's shared HP is written by every server at once and clashes (the damage goes with the next send, but a fight's last
  batch can be lost).

## The first minute, 1 January

Of 100 new players 8 leave in the first 30 seconds, 17 more by 60, 15 more by 90 and 10 more by 2 minutes. So few leave at the first
look: they leave while they wait for the game to start.

The same opening in Studio, tapped through as fast as a machine can (a person is slower at every step):

| Step | Seconds after joining | Takes |
| --- | --- | --- |
| Game shown | 4.8 | |
| LET'S GO! on the welcome | 7.2 | 2.4 |
| RECRUIT tapped | 9.1 | 1.9 |
| Ten heroes revealed, a tap each | 19.9 | 10.8 |
| Four picked | 23.5 | 3.6 |
| Dr Demise's entrance, can't be skipped | 30.3 | 6.8 |
| First ultimate to tap | 35.3 | 5.0 |

Nobody can be in a fight before 30 seconds, and the live losses are biggest right after that. Which step loses them is a guess until
Onboarding has a day of live numbers.

Claude's proposal, not built: **fight first.** A new player lands in the Dr Demise fight with four lent heroes, unleashes an ultimate,
wins, and the ten recruits are the prize. The reveals stay one by one (owner, 2026-12-22). The smaller version keeps the order: no
welcome, reveals that go on by themselves, a team already picked, and an entrance a tap can skip.

## Loading, 1 January

- **Every join downloads every picture:** 5,983 of them, 479 MB as uploaded (without the menu pictures), against 2,877 and 223 MB on
  21 December. On a PC they arrive at their full size; what phones get isn't known.
- **On the owner's PC, everything already cached, that takes 32 seconds.** Worked out from the loader's rules: 3 minutes at 25 Mbit/s,
  7 at 10, 14 at 5.
- **The loading screen lifts after 4.55 seconds, ready or not.** Worked out the same way, the welcome and the hero cards are whole
  after 6 seconds at 25 Mbit/s, 14 at 10 and 26 at 5. LoadSeconds can't show it: it only says when the screen lifted.
- **A new player also gets the Emperor film first** (20 pictures, 9.5 MB), which they don't see on their first visit, and Dr Demise's
  fight (5 MB) only when the team is picked. Story, raids and bosses ask for their pictures as the fight starts, and don't wait.
- **Memory and crashes are fine:** phones 1.1 GB (19%), 0.1 to 0.3% of phone sessions crash, tablets 0.5%, computers 1%.

**The fix, built the same day** (owner: "Load only whats needed soon"). The five points above are how it was before.

- **Nothing asks for every picture any more.** Loaded ahead are the menu icons and hero cards, the team, the enemies still to come, the
  next story stage, the boss whose page is open, and last what the menus show. Any other picture loads as it's first shown.
- **New players first, one step after the other:** what's on the screen, then the hero cards, then Dr Demise's fight, his entrance and
  the first gear, while the ten heroes are revealed. Each hero they pick loads for the fight as it lands on its spot. No Emperor film:
  only who is about to see it gets it.
- **The menus wait:** nothing new loads for them while anything urgent is on its way. Without that, the next wave's enemies shared a
  slow line with 64 menu pictures and came seconds late.
- **A fight waits for its pictures:** it stands still until the player's device has them, 4 seconds at most (6 on the server, if the
  device says nothing, and 20 for the fight they join into, because the device builds every menu first). If that takes a moment a dark
  cover says GETTING READY. Duels, the arena and raid parties wait the same way, for everyone in them.
- **A scene that shows a piece of another fighter's sheet needs its line in `BattleArt`** (`BORROWED` for a boss's scenes, `SHARED` for
  a piece any fight can show). Without it the piece comes up late the first time.

Measured in Studio on a made-up 10 Mbit/s line (the loader slowed down; Studio takes 4 to 5 seconds to get going, which is left out):

- **New player:** the first screen whole 1.3 seconds after it's drawn, the hero cards after 7, Dr Demise's fight after 11. They reach
  it after about 20. TO BATTLE waited 1.3 seconds, tapped 1.2 seconds after QUICK PICK.
- **Returning player:** the fight they join into stood still for the full 4 seconds (5 MB for a strong team). After it, 4 enemies in
  the first 25 seconds came up a moment late, in waves of 3 seconds each.
- **Every hero's ultimate, ascended or not,** and the fights of every solo mode: no picture came up that wasn't loaded ahead.

To see if it worked, a few days after publishing: FirstScreenReady's share of All Pictures In for first visits, FirstScreenWhole's
average, and how many FightWaits there are by mode, and how many of them Started Without.

## The modes, 26 December to 1 January

Fights are counted by session. "First day" is a new player's first day, "returning" anyone after it. The shares are of 31 December's
Infinite players (3,421 on their first day, 292 returning).

| Mode | Players | Share of all minutes | First day: play it / win | Returning: play it / win | Returning: minutes and fights a day |
| --- | --- | --- | --- | --- | --- |
| Infinite | 6,593 | 73.6% | all | all | 111 min |
| Raids | 2,220 | 17.8% | 37% / 95% | 61% / 99% | 63 min, 342 fights |
| Story | 3,042 | 4.6% | 56% / 95% | 51% / 98% | 7 min, 47 fights |
| World Boss | 1,195 | 2.4% | 16% / - | 32% / - | 18 min, 28 fights |
| Secret Boss (from the 30th) | 1,480 | 1.0% | 33% / 66% | 48% / 86% | 3 min, 6 fights |
| Origin Boss | 659 | 0.2% | 10% / 16% | 30% / 55% | 1.3 min, 8 fights |
| Arena (from the 28th) | 585 | 0.2% | 9% / 69% | 31% / 72% | 1.7 min, 5 fights |
| Celestial Rush | 554 | 0.1% | 9% / 0% | 27% / 4% | 0.8 min, 1.4 runs |
| Guild Boss (from the 30th) | 278 | 0.1% | 5% / - | 19% / - | 2.2 min, about 3 fights |
| Duel | 101 | under 0.1% | 1% / 50% | 6% / 50% | 1.5 min |

What it says:

- **Raids are what returning players do,** and payers most of all: 70% of them raid. At 342 fights a day much of it must be AUTO RAID,
  so whether it's fun or a farm waits for Hands Off.
- **The World Boss holds the players who pay:** 6% of its players are payers and play 31% of its minutes.
- **Arena and the guild boss look held back by their limits, not disliked.** A day's player has about 5 arena fights, as many as the
  tickets they hold (one comes back every 2 hours), and about 3 guild boss fights of 3.
- **Celestial Rush beats new players at once.** 869 runs, 16 cleared, none of the 447 on a first day, and those lasted about 9 seconds
  each (returning players' 31). Its first boss is made for 1,000,000 power (on purpose: it starts where the raids end), the menu only
  says HIGH DANGER, and a lost run pays nothing. A CASH OUT isn't a win here and locks the mode until the next day, so 1.4 runs a day
  says little by itself; RushEnded will tell the cash-outs from the losses.
- **Origin Boss is too hard for new players too:** 16% won on the first day. EASY is made for 60,000 power and takes one origin's
  heroes only.
- **The Secret Boss works:** in its first three days it reached more players than the World Boss.
- **Duels are hardly found:** 101 players.

Claude's proposals, none built: 1. Celestial Rush opens once a team is near its power, or after the last raid. 2. Origin Boss the
same, or a clear warning. 3. More arena fights, or free practice (tickets are also sold for Robux). 4. Open the community's
discussions, and ask players in the game.

**Decided by the owner on 1 January 2027: no mode is changed until the new tracking has about a week of numbers,** counted from the
publish. Then go through "Do they like it?" mode by mode, compare with the table above, and propose changes again.

## Changing it

- **Never renumber or rename a published step.** Roblox matches steps by number. Add new ones at the end, or start a new funnel.
- **A new window** needs a line in `AnalyticsConfig.WINDOWS` (or `PAGES`, with its tab in the attribute `Page`). Without one it
  counts as the window under it, or as Battle.
- **A new way to earn or spend gems** needs `GemFlow.note` beside it and a line in `AnalyticsConfig.FLOWS`.
- **A new fight** passes its name and power to `modes.started`. A mode nobody can lose goes in `AnalyticsConfig.NO_LOSS`.
- Limits: 9 named funnels, 100 event names, 3 fields an event, 8,000 combinations of their values, 20 kinds of gem changes, and 120 +
  20 a player events a minute for a server.
- No player names or ids go into a field.

| File | What |
| --- | --- |
| `Features/Analytics/AnalyticsConfig.luau` | Steps, windows, bands, gem places; `STUDIO_PRINT` |
| `Server/Analytics/PlayerAnalytics.luau` | The tracker: a visit from joining to leaving |
| `Server/Analytics/ModeHabits.luau` | ModeHabit, ModeStay, ModeSitting, NextMode |
| `Server/Analytics/Milestones.luau` | How far a save is in each one-time funnel |
| `Server/Analytics/GemFlow.luau` | The minute's gems by place |
| `Server/Analytics/PlayerAnalyticsService.luau` | Runs it in the game |
| `Server/Battle/ModeAnalytics.luau` | GameModes, ModeMinutes, RushEnded and FightWait |
| `Client/Analytics/ScreenReport.luau` | Which window is open, whether the player is at the screen, and how much of the first screen was there |
| `Client/UI/AssetLoader.luau`, `Client/Battle/BattleArt.luau` | What loads, in which order; which pictures a fight needs |
| `Client/Battle/FightCover.luau`, `BattleConfig.LOAD_WAIT`, `LOAD_HOLD` and `LOAD_JOIN` | The cover while a fight waits, and how long it may |

**Testing:** `tools/tests/PlayerAnalytics_Test.luau`, `ModeHabits_Test.luau` and `ModeAnalytics_Test.luau`. To see the events themselves, set
`STUDIO_PRINT` to true in Studio's copy of AnalyticsConfig and play; with `PlayerDataConfig.STUDIO_NEW_PLAYER` as a new
player.

## Status

| Part | Status |
| --- | --- |
| Onboarding, FirstSeconds, LoadSeconds | Built; all 15 steps came in order in a new player's playtest (2027-01-01) |
| InfiniteClimb, StoryClimb | Built; to wave 40 and the first stage in the same playtest, the rest in the tests |
| ShopVisit, Purchase | Built; opened and closed a Buy window without buying in Studio; Bought only in the tests |
| ScreenOpened, VisitEnded | Built; 24 screens and a leave seen in Studio; the idle rejoin only in the tests (Studio can't teleport) |
| GameModes' fight and power | Built; Story, Raids, Origin Boss, Celestial Rush and World Boss seen in Studio; party raids, Guild Boss and Arena not fought |
| Gems by place | Built; Infinite, milestones, Bond, first mission, Story and sold gear seen in Studio, the rest from the code |
| ModeHabit, ModeSitting, NextMode, hands on or off, RushEnded | Built; seen in Studio for Raids, Celestial Rush and Origin Boss; later days only in the tests |
| ModeStay | Built; only in the tests (it needs a new player on two days) |
| Loading only what's needed soon, a fight's wait | Built; a new and a returning player on a slow line, every solo mode and every hero's ultimate played in Studio; party raids, duels and the arena only in the tests; no real phone |
| FirstScreenReady, FirstScreenWhole, FightWait | Built; all three seen in Studio |
| Live | The funnels and events since version 1657 (1 January 2027, 05:10 UTC). The two loading rows above wait for the owner to publish |
