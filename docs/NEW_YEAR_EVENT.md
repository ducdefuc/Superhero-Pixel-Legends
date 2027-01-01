# The New Year event

A clicker over a city at night: the player shoots FIREWORKS into the sky and each one pays something, now and then a Mythic
hero, almost never one of the LIMITED skins. The second tab sells those skins, the third the event's own hero, Happy Homan. It
has its own button on the right side of the battle screen, NEW YEAR. Built 2026-12-31. The skins themselves (art, sheets,
colors) are in `docs/SKINS.md`, "The New Year skins"; Happy Homan's kit is in `docs/NEW_SECRETS.md`.

## What the owner decided (2026-12-31)

- "It should be new years event, where its like a clicker where u shoot fireworks up in the air. So we need a nice animation
  for it. Shooting fireworks shall give rewards."
- **Every Mythic hero is a reward,** and the skins too. Who doesn't hit one gets what they picked: gems, ore or emblems.
- **Fireworks:** 30 on the first visit ("when u first enter u get 30"; it was 50 for an hour), then one every 10 seconds, and
  more for Robux. Only while online ("it should not give offline").
- **The odds:** "Make it so its nearly impossible to get the skins from fireworks. And mythic hereos should still be very
  lucky."
- **The skins are items** ("make sure that the skins are items"): won or bought, one is a sealed copy in the BAG, to use, trade
  or auction.
- **The shop:** all 21 Mythic heroes' skins, R$ 299 each, and each as a gift. One product per skin and one per gift.
- **A limited hero with a skin:** "a new limited hero + skin (secret level strength for this event). Hero and skin drop is
  supposed to be items." A third tab for him, LIMITED HERO; a bundle with both and gems, ore and emblems for R$ 999; his skin
  among the LIMITED SKINS for R$ 499, with a gift; and "Make it 1 in 2000000 for both the skin and the hero".
- **His names:** Happy Homan, and his skin is Happy New Homan. (They were Happy Hogan and Midnight Snack for a few hours, so his
  ids are `HappyHogan` and `HappyHoganNewYear`. Ids are in saves: they stay.)
- **LIMITED, not Secret** ("hes not secret, hes limited"): every screen says LIMITED, with the skins' rainbow border. His
  strength is a Secret's.
- **What he does:** a Support, Skill origin, who feeds the team. His ultimate is only thrown burgers, and in his skin he throws
  fireworks and crackers ("skip the big last burger", "Not the giant clock").
- **No champagne:** the bottle and the glasses on his skin's sheet aren't used anywhere.
- **The firework packs:** yes to all four, at the prices below.
- **PRIZES:** "make sure that in the prizes tab, things are clickable."
- "Make it real nice and fancy, put it on the right side as a menu."
- **NEW YEAR has FREE HERO's place,** under ROUTINES ("switch places between that and free hero"). FREE HERO stands left of
  LIMITED EVENT! meanwhile, and goes back by itself when the event ends.
- **It ends on 7 January 2027.**

## How it works

The numbers are in `Features/Events/NewYearConfig.luau`, the dates in `Features/Events/LimitedEvents.luau` (`NewYear`: 31
December 2026 to 8 January 2027, both 00:00 UTC, so all of the 7th). What isn't in the list above is Claude's proposal.

- **One free firework every 10 seconds in the game,** none while away, up to 360 waiting (an hour's). The last ones are
  counted as the player leaves, and joining starts the clock again (`NewYearService`). Bought ones come on top, have no limit and
  are only used once the free ones are gone.
- **1, 10 or 50 go up with one tap,** on SHOOT or anywhere in the sky; holding SHOOT keeps going. With fewer left than that,
  all that's left goes up.
- **What each firework pays:**

| Reward | Chance | Gems | Ore | Emblem tokens |
|---|---|---|---|---|
| Happy Homan | 1 in 2,000,000 | | | |
| His skin, Happy New Homan | 1 in 2,000,000 | | | |
| A LIMITED skin, any of the other 21 | 1 in 1,000,000 | | | |
| A Mythic hero, any of them | 1 in 10,000 | | | |
| GIANT | 3% | 500 | 20 | 10 |
| BIG | 17% | 150 | 6 | 3 |
| NORMAL | the rest, about 80% | 50 | 2 | 1 |

- **How lucky that is:** 360 an hour, online day and night for the whole event, is about 69,000 fireworks: some seven Mythics, and a
  skin for one in fifteen such players; Happy Homan for one in thirty, and his skin as well. Somebody who shoots an hour's worth
  every day has about one chance in four of a Mythic, and one in 350 of a skin.
- **Next to the farms:** an hour's fireworks pay about 29,000 gems, 1,160 ore or 580 emblem tokens, a good deal less than the
  best farm of each, on top of it. The screen can stay open while the battle goes on.
- **A Mythic** joins like one from a recruit: a new hero, or a grade. A hero at +5 isn't rolled; once all
  of them are, any one comes and pays its mythic token and gems, like in recruits.
- **Happy Homan and every skin are items:** a sealed copy in the BAG, to use, trade or auction. More copies of him raise his
  grade.
- **PRIZES:** a tap on Happy Homan or his skin opens him with his skills, LIMITED SKIN and MYTHIC HERO open the list of what it
  can be (each of those opens too), and a size shows what it pays of all three rewards, to pick one there.
- **The server rolls and gives everything.** The client only says how many it shoots and which reward it wants.
- **When it ends:** the button and the window go. Bought fireworks that are left turn into 1 Infinity Gem each at the next visit,
  and a pack paid for too late into 11 Infinity Gems for each Robux (like the Doom Tokens').

## The shop

- **LIMITED SKINS:** Happy New Homan first (R$ 499), then the other 21 (R$ 299), on a stage in front of the great clock, with the
  price always on the button, GIFT beside it and the time left. +25% HP and attack each, like every skin.
- **LIMITED HERO:** Happy Homan and his skin side by side, SEE HIS SKILLS, and the **HAPPY HOMAN BUNDLE** for R$ 999: both of
  them, 150,000 gems, 30,000 ore and 500 emblem tokens (those three amounts are Claude's: the other bundles', without their
  Infinity Gems). It has no gift. Bought again it gives everything again.
- **GET SKIN** on a Mythic hero's SKINS window opens this tab on that skin, while the event runs. The SHOP itself doesn't sell
  them.
- **MORE FIREWORKS** (GET MORE beside the count): four packs, on Roblox since 2026-12-31 (Claude's proposal, the owner's yes).

| Pack | Fireworks | Price |
|---|---|---|
| `Fireworks100` | 100 | R$ 19 |
| `Fireworks500` | 500 | R$ 79 |
| `Fireworks1500` | 1,500 | R$ 199 |
| `Fireworks5000` | 5,000 | R$ 499 |

- **A pack is a paid random item to Roblox:** it isn't sold where those are restricted (`ShopService.restricted`), and the odds
  are on the packs' card and under PRIZES. The free fireworks are for everyone. The skins aren't random, so they're sold
  everywhere.

## The look

- **The window** (`Client/NewYear/NewYearMenu`): three tabs, FIREWORKS, LIMITED SKINS and LIMITED HERO, over pictures of its own.
- **FIREWORKS** (`FireworksPage`, `FireworkSky`): a pixel city with a clock tower, a Ferris wheel, a bridge and a barge the rockets
  leave from. Six kinds of bursts of 16 pictures each (peony, willow, ring, star, crown, and the year for a GIANT), tinted, with a
  mirror image in the water, a flash on the sky and smoke that drifts away. A lucky rocket flies up in gold first.
- **LIMITED as a look:** `HeroDefinitions` gives every hero a `look`: its rarity, or `Limited` for one with `limited = true`.
  Screens draw with `look`; rules (strength, prices, what may be traded) go by `rarity`.
- **A won skin or hero** (`Moments`, and the recruit's own reveal for the hero) takes the whole screen; several at once come
  one after another.
- **The button** (`NewYearButton`), under ROUTINES in the right-hand column: fireworks over the words NEW YEAR and the time left.
  It tells `LoyaltyReward.setBeside` when it's there, which moves FREE HERO. A red tag says 30 FREE FIREWORKS! before
  the first visit, and a red dot shows once 360 wait. The egg that pops up after boss waves moved left so it doesn't cover it.
- **The art:** `tools/ui/make_new_year_art.py` draws all of it into `src/assets/UI/NewYear/`; the ids are in `UiIcons.NewYear`.

## The code

| What | Where |
|---|---|
| Rules on a save | `Server/Events/NewYearProgress.luau` |
| The remote (`Remotes.NewYear`), rolling, sending | `Server/Events/NewYearService.luau` |
| A random Mythic | `Summoning.luckyMythic` |
| Packs: asking, receipts | `ShopService` (`BuyFireworks`, `grantFireworks`) |
| The skins' offers and the bundle | `EventOffers` (`NEW_YEAR`, `HappyHoganBundle`) |
| The LIMITED HERO tab, the PRIZES card | `Client/NewYear/LimitedHeroPage.luau`, `EventPanels.luau` |
| Happy Homan's kit and scenes | `docs/NEW_SECRETS.md` |
| Giving fireworks or packs from the admin panel | `GrantCatalog`, `Grants` (`Fireworks`) |

## Bringing it back

1. New dates for `NewYear` in `LimitedEvents`, and `NewYearConfig.RUN` one higher: everyone gets their first 30 again.
2. The burst with the year in it (`burst_year.png`, `spark_year.png`) says 2027: draw and upload the new one.
3. The skins' offers and the bundle come back by themselves with the event, on the same products.
4. Another hero of the event: `NewYearConfig.HERO` and `HERO_SKIN`, a bundle in `EventOffers`, and `limited = true` on the hero.

## On Roblox

49 products, made 2026-12-31 with the owner's yes, all on sale. They can't be deleted.

| Product | Id | Price |
|---|---|---|
| Happy Homan Bundle | 3757183058 | R$ 999 |
| Happy New Homan Skin | 3757183085 | R$ 499 |
| Gift: Happy New Homan Skin | 3757183110 | R$ 499 |
| 100 Fireworks | 3757183140 | R$ 19 |
| 500 Fireworks | 3757183169 | R$ 79 |
| 1,500 Fireworks | 3757183190 | R$ 199 |
| 5,000 Fireworks | 3757183218 | R$ 499 |

The other 42 are the Mythic heroes' skins, R$ 299 each. The gift of each is a product of its own.
Their icons: `tools/events/make_new_year_product_icons.py`. New products start Unlisted; keep them so (`docs/SKINS.md`, "On
Roblox").

| Skin | Skin's product | Gift |
|---|---|---|
| Midnight Smash | 3757139081 | 3757140799 |
| Golden Phoenix | 3757139425 | 3757140831 |
| Countdown Machine | 3757139454 | 3757140855 |
| Golden Comet | 3757139487 | 3757140889 |
| Midnight Thunder | 3757139510 | 3757140921 |
| Twelfth Hour | 3757139541 | 3757140952 |
| Burning Midnight | 3757139579 | 3757140977 |
| First Light | 3757139609 | 3757141022 |
| Firework Storm | 3757139649 | 3757141051 |
| Golden Mind | 3757139670 | 3757141086 |
| Midnight Queen | 3757139687 | 3757141118 |
| Golden Gala | 3757140036 | 3757141484 |
| Last Second | 3757140069 | 3757141512 |
| Black Tie Unit | 3757140109 | 3757141537 |
| Ring It In | 3757140144 | 3757141582 |
| Golden Hour | 3757140184 | 3757141614 |
| Party Crasher | 3757140224 | 3757141673 |
| Big Bash | 3757140259 | 3757141710 |
| Short Fuse | 3757140293 | 3757141740 |
| Grand Toast | 3757140317 | 3757141773 |
| Crystal Countdown | 3757140336 | 3757141804 |

When it's published, old servers don't know the new skins: shut them down, so that nobody carries one there.

## Checks

In a playtest, on the Server: `tools/events/verify_new_year.luau` (dates, the first 30 and one per 10 seconds, bad input,
rewards, the odds over 1.2 million fireworks, packs, leftovers, the 22 skins' offers, the bundle, skins and Happy Homan as
items), `tools/kits/verify_new_secrets.luau` (his kit), `tools/events/verify_emperor_god_receipts.luau` (the packs', the skins'
and the bundle's receipts, late and twice) and `tools/shop/verify_skins.luau` (the art). To see a lucky one, change the chances in Studio's own copy of `NewYearConfig` for one
playtest and put them back.

## Status

| What | State |
|---|---|
| The event, both tabs, the button | Built 2026-12-31 and tested in Studio the same day: `verify_new_year` (622 checks), `verify_skins` (3,065), the receipts (432), the event menus (448) and the admin, HERO PASS, auction, trade, summoning, VIP and routines tests pass. Seen on screen, at desktop size and on the smallest phone: single shots, 10 and 50 at once (61 fps), holding SHOOT until none are left, all three rewards, PRIZES, the packs, all 21 skins, GIFT, GET SKIN from HEROES. With raised chances: a won Mythic, won skins, 13 wins in a row. The swap with FREE HERO: seen at both sizes, both buttons open their windows, and FREE HERO goes back once the event is over |
| The skins in the game | All 21 seen on the stage and in Infinite waves with AUTO on, no errors; all 42 ultimates, normal and ascended, filmed and looked at with the final pictures; four given, in the BAG as tradeable copies |
| The 42 products | On Roblox since 2026-12-31. Name, price and on sale compared with the game: all the same. Roblox's buy window opens |
| The firework packs | On Roblox since 2026-12-31, at the prices the owner said yes to |
| Happy Homan, his skin, the bundle, LIMITED HERO, PRIZES to tap | Built 2026-12-31 and tested in Studio the same day: `verify_new_year` (845 checks), `verify_new_secrets`, `verify_skins` (3,070), the receipts (444), the event menus (451), the pass upgrades (1,256) and the admin, HERO PASS, auction, trade, summoning, VIP, routines, arena, leaderboard and guild tests pass. Seen on screen: the three tabs, his skills, PRIZES and what opens from it, and the BAG, at desktop size and on the smallest phone; HEROES, INDEX, the admin panel and the raid party's picker at desktop size. With raised chances: him and his skin won and in the BAG. Both looks' ultimates filmed, against five enemies and (the skin's) against one |
| All 49 products | Name, price and on sale compared with the game (2026-12-31): all the same |
| The whole update before publishing | 2026-12-31: all 34 `_Test` scripts (460 tests) and all 53 `verify` scripts pass, but for `verify_rarity`'s 23 misses, none from this update: 15 old ones with Storm Mutant (`docs/ACT3_HEROES.md`), and 8 with Dark Bolt, who came the day before (gone since: his attack went from 110 to 115 the same day, `docs/NEW_SECRETS.md`). 57 broken requests to the running server were refused |
| Not tested | A purchase with real Robux, and a gift between two players on screen |
| No fireworks while away | Built 2026-12-31, after the publish: **not live yet**, version 1645 still gives them offline. Tested in Studio: two hours away gave none, play and leaving counted right; `verify_new_year` 852 checks |
| Published | 2026-12-31, 17:21 UTC, by the owner: version 1645. Ten minutes later the live error report had nothing that began with it |
