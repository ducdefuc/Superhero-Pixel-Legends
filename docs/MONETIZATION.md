# Monetization: the Robux shop and Infinity Gems

The owner's request (2026-12-16): fix the Robux monetization. A separate, rainbow-themed currency
called **Infinity Gems**, and Claude decides which ideas are gamepasses and which are developer
products. This reverses the plan's earlier rule that nothing is bought with Robux (`PLAN.md`,
"Rules for the whole project" and the prototype table), which was set while the game was private.

The owner's screen recording (2026-12-16) is the reference game's shop (PAID GEMS, GAMEPASSES,
BUNDLES, SKINS tabs). Ours is built from scratch with our own look, names, prices and rules.

Everything marked **proposal** is Claude's and can change; prices and numbers live in
`src/ReplicatedStorage/Features/Shop/ShopConfig.luau`.

## The owner's answers (2026-12-16)

1. **A "floor" is a Story stage.** Skip Fight and Beat Floor work on Story stages.
2. **Infinity Gems pay for everything repeatable:** the Infinity x10 recruit, revives and Beat Floor.
   Robux buys only Infinity Gem packs and the gamepasses.
3. **Revives work in every mode except World Boss** (Infinite, Story, Boss Rush, Origin Boss, solo
   and party Raids). The offer never opens over another menu (owner, 2026-12-22): it waits until the
   menus are closed, and runs out quietly if they stay open.
4. **Gamepasses get a GIFT button**: buy a pass for another player in the same server.
5. **Gamepasses are items** (2026-12-31): "gamepasses becomes game items (upgrades doesnt, only if its 1st buy, not upgrades)".
   See "Passes are items" below.

## The split

The rule used: a thing you buy **once and keep forever** is a gamepass; a thing you **use up** is
paid in Infinity Gems, and Infinity Gems are the only developer products (plus the gift products,
which Roblox needs because a gamepass can't be bought for someone else). Two exceptions, the owner's:
the Auction House's "+1 Auction Slot" (2026-12-17) is a developer product for R$ 50, bought again for
each slot, and six of the passes have upgrades (2026-12-27), developer products bought up to 10 times
each ("Pass upgrades" below).

### Gamepasses (one-time, permanent)

In the order the shop shows them (owner, 2026-12-27; `ShopConfig.PASS_ORDER`).

| Pass | What it does (proposal where not the owner's) | Price (owner, 2026-12-18) |
|---|---|---|
| VIP | Unlocks the 15 VIP levels ("VIP levels" below): +25% to +50% gems from fights and offline loot, more ore and XP, bigger bags, auction slots, a daily gift, Infinity Gems for each level reached, and a crown others can see | R$ 199 |
| 2x Gems | Doubles the gems fights pay: waves, offline loot, Story, Boss Rush, Origin Boss, Raids, World Boss. Stacks with VIP (x2.5 with both at VIP 1, x3 at VIP 15) and its upgrades (3x; 6x until 2027-01-01) | R$ 249 |
| 2x Recruit Luck | On every recruit (gem tiers and Infinity), the chances of Legendary, Mythic, Secret and Divine are doubled; Rare gives up the difference. Pity is unchanged. The odds pages show the lucky odds while it's owned. Not sold where paid random items are restricted. Upgrades to 3x | R$ 199 |
| 2x Gear & Boss Drops | Doubles every gear drop chance (Story enemies, Boss Rush, Origin Boss, Raids; capped at 100%) and the World Boss's loot bags. Upgrades to 3x | R$ 199 |
| 3x Speed | The speed button's 3x. 1x and 2x stay free | R$ 49 |
| Skip Recruit Animation | The recruit reveal goes straight to the results (a switch on the Summon menu, so it can be turned off). During a recruit SKIP ROLL shows top-right for everyone (owner, 2026-12-22): without the pass it has a lock, and a tap opens the purchase over the reveal; bought there, it skips that roll too. A new player's 10 free recruits always play one by one, with no SKIP, even with the pass (owner, 2026-12-22). It also has HIDE AUTO on the results screen (owner, 2026-12-27), with the same lock: AUTO RECRUIT goes on behind the game, see "Hidden AUTO RECRUIT" in `docs/PLAN.md` | R$ 49 |
| Skip Fight | SKIP on any Story stage already cleared on that difficulty: an instant win at the stage's best stars, with a normal win's pay and drops (no first-clear bonus again) but no player XP (owner, 2026-12-23: `PLAN.md`, "Story pays player XP at Infinite's rate"). At most 20 a day (UTC; owner, 2026-12-23, it had no limit before) | R$ 99 |
| Instant Emblem Roll | The emblem menu's INSTANT tab: spend many emblem tokens at once and keep the best roll (it still spends tokens) | R$ 69 |
| Auto Equip Best | EQUIP BEST in the Heroes menu fills the team shown with the player's 4 strongest heroes by power (with gear, emblems and pet), not gear (owner, 2026-12-18). A hero already on the team keeps its place; the others take the open places front first, tanks before ranged heroes (proposal, as the team picked for new players). The menu saves it with its other teams on close. BEST in the arena's team editor needs it too (owner, 2026-12-28) | R$ 49 |
| 2x Hero XP | Doubles the hero XP heroes earn by fighting (`HERO_XP_SHARE`). Upgrades to 4x | R$ 29 |
| Bigger Bag | +200 gear slots (100 to 300). Upgrades to 500 | R$ 39 |
| Bigger Pet Bag | +100 pet slots (100 to 200). Upgrades to 400 | R$ 39 |
| 2x Playtime Streak | Doubles the gems of the playtime streak's seven days (`docs/PLAYTIME.md`): 300,000 up to 2,000,000 a day. Also sold in the PLAYTIME STREAK window. The other gem boosts don't count there, and this one counts nowhere else | R$ 399 (owner, 2027-01-01; was 499) |

**AUTO SELL is free for everyone since 2027-01-01** (owner: "Can we actually remove the auto sell gamepasses and give that functionallity to everyone now").
The BAG's GEAR tab and MY PETS open it without a pass, and every mode sells what's ticked. Auto Sell Gear (`AutoSell`) and Auto Sell Pets
(`MultiSell`, Multi Sell Pets until 2026-12-31), R$ 39 each, left `ShopConfig.PASS_ORDER`, so the shop, the GIFT button and the admin's GIVE don't have them.
They stay in `ShopConfig.PASSES` with `free = true`: saves and VIP's XP still know them, and a receipt that was still on its way is kept.

- **Who bought one** keeps the VIP XP it gave. A sealed copy stays in the BAG and says AUTO SELL is free now: it can't be used, traded, listed or bid on.
  What buyers get back, if anything, is the owner's call (open since 2027-01-01).
- **Old ticks:** boxes ticked before 2026-12-24 did nothing without the pass. `Progress.normalize` clears them once (`autoSellFree`) for who doesn't have
  the pass, so nothing is sold by a tick from weeks ago. A pass owner's ticks stay.
- **When this is published:** take both game passes and both products off sale on Roblox (ids under "On Roblox"). Not before: the live game still needs them.

Every pass also has a **developer product** at the same price (`productId`). It began as the gift product; since
2026-12-31 the game's own shop sells every pass through it, for yourself too.

### Passes are items (owner, 2026-12-31)

"Make so gamepasses becomes game items (upgrades doesnt, only if its 1st buy, not upgrades). We also need to give the
user feedback to check their bag when purchasing stuff"

- **Buying a pass, or getting one as a gift, puts one sealed copy in BAG > MISC** (Legendary, a proposal). USE turns the
  pass on for good and the copy is gone. A sealed copy can be traded and auctioned (`AUCTION_HOUSE.md`); a used one can't.
- **Upgrades are never items.** They need the pass on, and go straight on it.
- **Why a product:** Roblox ties a gamepass to the account that bought it, so it can't change hands. Its docs say to sell
  tradeable things as developer products.
- **One at a time in the shop:** BUY is refused while the pass is on or a copy waits in the BAG (the button is USE IN BAG
  then), and so is a gift to someone like that. Trading can give a player more copies.
- **The gamepass on Roblox's own page still works.** It's on at once and isn't an item. If the pass was on from a used
  copy, that copy comes back to the BAG.
- **Players who had a pass before this keep it on.** Those can't be traded.
- 2x Recruit Luck can't be used where paid random items are restricted, also not from a traded copy.
- VIP XP goes to whoever pays, when they pay; USE and trading give none.

**CHECK YOUR BAG!** (`Client/Bag/ItemWindow.luau`) opens after every purchase that lands in the BAG: a pass, a skin, a
bundle (with what came along), Dr Demise and the HERO PASS's hero (after their reveal). OPEN BAG goes to the item, LATER
closes it. A gift is only a message, since it may come in the middle of a fight. The BAG tile has a red dot until the
new thing has been looked at. Packs, tickets and upgrades aren't in the BAG and keep their own message.

### Developer products: Infinity Gem packs

Prices: the owner's (2026-12-18). Amounts: Claude's proposal for those prices, chosen by the owner
(2026-12-18) so each bigger pack gives more gems per Robux.

| Pack | Infinity Gems | First buy | Price | Gems per Robux |
|---|---|---|---|---|
| Infinity Pouch | 200 | 400 | R$ 19 | 10.5 |
| Infinity Handful | 1,100 | 2,200 | R$ 99 | 11.1 |
| Infinity Stack (POPULAR) | 2,400 | 4,800 | R$ 199 | 12.1 |
| Infinity Chest | 5,200 | 10,400 | R$ 399 | 13.0 |
| Infinity Vault (BEST VALUE) | 10,000 | 20,000 | R$ 699 | 14.3 |

The first buy of each pack is doubled, once per pack per player.

### Developer products: other

| Product | What it does | Price |
|---|---|---|
| +1 Auction Slot | One more Auction House listing slot, kept for good; bought again for each slot, up to 10 slots in all (1 free; the cap is a proposal). See `docs/AUCTION_HOUSE.md`, "Extra slots" | R$ 50 (owner, 2026-12-17) |
| Pass upgrades | One product per upgradeable pass, bought up to 10 times: see "Pass upgrades" below | R$ 199, 149 or 19 (owner, 2026-12-27) |
| +3 SUPER LUCK fights | Emperor God's SUPER LUCK, 3 more wins at 50x the chance of Dr Demise and, since 2026-12-28, Nightmare's gear odds (`EventOffers.REFILL`). A paid random item: not sold where those are restricted. On sale since 2026-12-26 | R$ 49 (owner) |
| Doom Token packs | 500, 3,000, 6,500 or 15,000 of the Emperor God event's own currency (`DoomTokens.PACKS`), while it runs. On sale since 2026-12-26. See `docs/EMPEROR_GOD.md`, "Doom Tokens" | R$ 49, 249, 499, 999 (owner) |
| Arena Tickets | 5, 15 or 40 more arena fights (`ArenaConfig.TICKET_PACKS`), sold in the arena when they run out, once it's open. On Roblox since 2026-12-27. See `docs/ARENA.md`, "Tickets for Robux" | R$ 49, 129, 299 |
| Boss tickets | 5, 15 or 40 more guild boss fights (`GuildConfig.TICKET_PACKS`, owner, 2026-12-30: "like arena tickets"), sold in the guild's WAR ROOM once the guilds' season is open. On Roblox since 2026-12-30. See `docs/GUILDS.md`, "Boss tickets" | R$ 49, 129, 299 |
| Guild Pass ELITE | The second row of the guild pass for the season going on, and 20% more VALOR on it (`GuildConfig.ELITE_PRODUCT`), sold in the GUILD PASS to who is in a guild; the SHOP's GAMEPASSES lead there too. Nothing random in it. On Roblox since 2026-12-30. See `docs/GUILDS.md` | R$ 599 (owner, 2026-12-30) |
| The HERO PASS | Masteros at once, then 30 tiers from the day's routine and the daily and weekly quests, up to his skin (`HeroPassConfig.luau`), in ROUTINES and the SHOP's GAMEPASSES. It also puts Masteros in the buyer's recruits, at the odds shown there. No free row and no end date. Nothing random in it. On Roblox since 2026-12-30. See `docs/HERO_PASS.md` | R$ 999 (owner, 2026-12-30) |
| HERO PASS SKIP TIER | The next tier of the HERO PASS at once, for who has the pass, as often as they like up to the last one (`HeroPassConfig.SKIP_PRODUCT`). Nothing random in it. On Roblox since 2026-12-31. See `docs/HERO_PASS.md` | R$ 29 (owner, 2026-12-31) |
| Emperor God skin, its gift, the bundle, and Dr Demise | A limited event's offers, in the SHOP's LIMITED tab while it runs (`EventOffers.luau`). On sale since 2026-12-26. All of them can be bought as often as a player likes, and the skin and Dr Demise are sealed BAG items that can be traded (owner, 2026-12-27 and 2026-12-28). See `docs/EMPEROR_GOD.md` | R$ 699 (proposal), R$ 1,499 and R$ 3,999 (owner) |
| Six Secret heroes' skins and their gifts | Always on sale, in the SHOP's SKINS tab. On Roblox since 2026-12-27. See `docs/SKINS.md` | R$ 499 (owner, 2026-12-27) |
| The New Year skins and their gifts | 21 skins, in the New Year event's own window while it runs (`EventOffers.NEW_YEAR`). Not random, so sold everywhere. On Roblox since 2026-12-31, ids in `docs/NEW_YEAR_EVENT.md` | R$ 299 (owner, 2026-12-31) |
| Happy Homan's bundle, his skin and its gift | The New Year event's LIMITED hero with his skin, 150,000 gems, 30,000 ore and 500 emblem tokens, or the skin alone, in the event's window while it runs. Nothing random. On Roblox since 2026-12-31. See `docs/NEW_YEAR_EVENT.md` | R$ 999 and R$ 499 (owner, 2026-12-31) |
| Firework packs | 100, 500, 1,500 or 5,000 fireworks for the New Year event (`NewYearConfig.PACKS`). A paid random item: not sold where those are restricted, odds shown. On Roblox since 2026-12-31. See `docs/NEW_YEAR_EVENT.md` | R$ 19, 79, 199, 499 (the owner's yes, 2026-12-31) |
| The weekly skin bundle | In LIMITED: one of those skins, a new one every week, with the same extras as the Emperor God bundle. One product per skin. On Roblox since 2026-12-27. See `docs/SKINS.md` | R$ 1,199 (owner, 2026-12-27) |

### Pass upgrades (2026-12-27)

The owner first asked for a repeatable gems multiplier (1.2x, up to 10 times, R$ 199; +20% each, not 1.2x on 1.2x),
then for every pass that can take it to be upgradeable the same way, with the total shown. The owner picked these
from Claude's options:

| Pass | Alone | Each upgrade | With all 10 | Price each |
|---|---|---|---|---|
| 2x Gems (owner, 2027-01-01) | 2x | +0.1x | 3x | R$ 199 |
| 2x Recruit Luck | 2x | +0.1x | 3x | R$ 149 |
| 2x Gear & Boss Drops | 2x | +0.1x | 3x | R$ 149 |
| 2x Hero XP | 2x | +0.2x | 4x | R$ 19 |
| Bigger Bag | 300 slots | +20 | 500 | R$ 19 |
| Bigger Pet Bag | 200 slots | +20 | 400 | R$ 19 |

- **Why these tops.** Luck can't pass about 3.08x: the Infinity banner has no more Rare to give up (1.7% is left at
  3x). Past about 2x an Origin Boss on Nightmare drops a piece every win, so more only makes the piece better. Hero XP
  stops at level 100 anyway. The whole gear bag is sent to the player on every update: 600 pieces (VIP 15 too) are
  about 85 KB.
- **Gems went from 6x to 3x (owner, 2027-01-01: "lower to 3x i think, let old buyers keep what they have though").** At 6x,
  with 3x luck, a maxed player got about 18 times the Secrets from the same fights. Each upgrade adds 0.1x now, and the ones
  bought before keep their 0.4x (`oldStep`): the save's `gemUpgradesOld` is how many those are, counted the first time a
  save is loaded after the change. So 5 from before and 5 from after are 4.5x, and 10 from before stay 6x. An upgrade bought
  on a server still running the old version after that first load counts as a new one, so close the old servers with that
  publish.
- **Stacking.** VIP's and the friends' boosts multiply the total: 5.625x gems at most (11.25x with 10 old upgrades), 6.4x
  hero XP, 600 gear and 460 pet slots. Not boosted, by the pass either: VIP's daily gift, selling gear, gems from bundles or the auction, and the
  5,000 gems in a World Boss loot bag.
- **The numbers** are `ShopConfig.UPGRADES`; `Passes.totalOf` works out what a player has. The save's `passUpgrades`
  is how many of each were bought, by pass id.
- **The card** (GAMEPASSES tab): "UPGRADES TO 3X" before the pass is owned; then TOTAL, NEXT, the total with VIP if it
  adds to it, a light for each upgrade, and UPGRADE in BUY's place. At 10 it says MAXED.
- **Buying** needs the pass (bought or gifted). One paid for past the 10th (two purchase windows open at once) gives
  Infinity Gems for its price instead. Upgrades count as VIP XP and can't be gifted (proposal). Luck's isn't sold where
  paid random items are restricted.
- **Without the pass** upgrades still count, for as much of what the player has then: +5% gems on 1x (+20% for one from before
  2027-01-01), and so on. That is for a refunded pass and for the first version of this: the Gem Multiplier, sold on its own without 2x Gems. The game
  was published after its product was made (2026-12-27, 04:09 UTC), so some may have been bought; `Progress.normalize`
  carries the old save field `gemBoosts` over into 2x Gems' upgrades.
- **World Boss bags** come whole: what a 2.1x leaves over (0.1 of a bag) is kept in the save (`worldBoss.part`) and
  counts toward the next pay.
- **Drop chances in the menus** count that the roll goes rarest first (`Passes.dropChance`), so a boosted table never
  shows more than 100% in all.
- Checks: `tools/shop/verify_pass_upgrades.luau` on a playtest server.
- **To try the shop from zero in Studio**, set `PlayerDataConfig.STUDIO_NO_PASSES` to true (it is, since 2026-12-27) and
  press Play: the test save starts with no passes, no VIP and no upgrades. BUY gives a pass the account owns on Roblox
  at once, as Roblox doesn't sell it twice; upgrades go through Roblox's test purchase window. Set it to false to
  playtest with the account's own passes again. The live game never uses it.

### What Infinity Gems buy (proposal for the numbers)

| Use | Cost | Rules |
|---|---|---|
| Infinity x10 recruit | 100 per hero (1,000 per x10) | A fourth tier on every recruit pool (next to NORMAL, GOLD, DIAMOND), x10 only. Odds: Rare 43.889%, Epic 35%, Legendary 20%, Mythic 1%, Secret 0.1%, Divine 0.011%. Each pull adds 100 to pity. Hidden where paid random items are restricted |
| Revive | 15, then 30, then 60 | When the whole team falls, the battle stands still for 8 seconds (`REVIVE_WAIT`) on a REVIVE offer: paying brings every hero back at full HP where they stand and the fight goes on; GIVE UP, closing the panel or the clock running out is the normal defeat. At most 3 a run: a Story stage, Raid, Boss Rush or Origin Boss fight, or an Infinite run (Infinite's count starts again when a defeat starts the run over). Not in World Boss or the TEST LAB. In a party Raid any member can pay from their own gems and the whole team gets back up; the offer ends early only once every player in the party has given up. Heroes a raid boss's Snap took still come back with his fall, not with a revive |
| Beat Floor | 25 | BEAT on a Story stage: an instant win with 1 star (a plain clear), with the first-clear bonus if it's the first win. At most 10 a day (UTC) |

### Lucky Recruits (owner, 2026-12-27)

"Create a new misc item that is a lucky recruit, it should work as infinity gem recruit but it's an item instead." A
rainbow clover in BAG > MISC (Legendary, not tradeable: Claude's proposals). One pays for one hero on the INFINITY
tier, on LIMITED or STANDARD: the same odds, 100 pity a recruit, luck passes, AUTO RECRUIT, reveal and log.

- **Using it:** USE in the BAG opens RECRUIT with the INFINITY card pulsing, because the player still picks the banner.
  Its x1 and x10 take Lucky Recruits first ("1 OF 25") while the player has enough for the whole button, and Infinity
  Gems otherwise. An x10 is never part one, part the other. AUTO RECRUIT started with Lucky Recruits stops when they
  run out; it never goes on with Infinity Gems.
- **Where players get them** (owner, 2026-12-27; the numbers are proposals):

  | Where | How many |
  |---|---|
  | The login calendar (`RewardsConfig.DAILY`; owner, 2026-12-28) | 1 on day 4, 2 on day 6 |
  | Claiming every weekly quest (`RewardsConfig.WEEKLY_BONUS`) | 1 a week |
  | The DOOMSDAY event's TOKEN SHOP, 250 Doom Tokens each | 10 in the event |
  | Doom Crystals | 1 (8%) or 3 (2%) |
  | The arena's shop, 150 arena tokens each | 2 a week |
  | The arena's ranks, once a season | GOLD 1, DIAMOND 2, MASTER 3, CHALLENGER 5 |

  A code can give them too (`luckyRecruits` in its reward). `BagItems`' `found` names the arena.
- **Where paid random items are restricted:** they aren't sold for Robux or Infinity Gems, but Doom Tokens are, so the
  event's shop and crystals don't give them there (`DoomTokens.paidRandom`, `DoomService`). The ones from the
  calendar, quests and the arena work there: the INFINITY card shows while the player has any. Put them in anything else that Robux can buy, and
  the server has to refuse that there too.
- **In the code:** `luckyRecruits` in the save; `Summoning.summon`'s `lucky`, the Summon remote's last argument;
  `SummonMenu`'s `priceOf`. Admin mode has 100, Studio's test save 25. The icon is `tools/ui/make_lucky_icon.py`.
- **Checked** 2026-12-27: `Summoning_Test` (35 of 35, five of them for these), and in Studio the whole way from the BAG
  to the reveal, x1, x10, AUTO to the last one with 10,000 Infinity Gems in hand (none spent), an Infinity Gem x1, a
  restricted player's menu, the smallest phone and seven requests the server refuses. The sources: `Summoning_Test` (36),
  `Arena_Test` (28) and `verify_doom_tokens` (781 checks) pass, and in Studio a purchase, ten crystals, GOLD's claim and a
  player the server counts as restricted: the event refuses them, and one they already had still recruits.

## Roblox's rules this follows

- **Paid random items** (Roblox best practices, 2026-12-15): the Infinity x10 recruit and the 2x
  Recruit Luck pass count, because they're random outcomes bought with Robux or with a currency
  bought with Robux. The server asks `PolicyService:GetPolicyInfoForPlayerAsync` for each player;
  where `ArePaidRandomItemsRestricted` is true, the Infinity tier and the luck pass aren't shown or
  sold (the server refuses too), and Infinity Gems still buy revives and Beat Floor. Every recruit
  shows each rarity's % odds before buying, with the luck pass counted. The owner declares paid
  random items in the experience questionnaire and tests with Studio's Player Emulator.
  **Doom Crystals** count too (2026-12-25): they open for Doom Tokens, which are sold for Robux. Their odds are
  always on the screen, and they stay closed where the rule above is true.
- **Receipts**: `ProcessReceipt` follows ProfileStore's pattern: the purchase id goes into the save
  with what it gave, and `PurchaseGranted` is returned only after a save that holds it, so a crash
  can neither lose nor repeat a purchase.
- **Gifts** reach the receiver through `ProfileStore:MessageAsync`, so they arrive even if the
  receiver leaves before the purchase finishes.
- Products can't be deleted on Roblox, so they're created only with the owner's yes.

## VIP levels (2026-12-22)

The owner asked for "a vip system for spenders", with a recording of another game's VIP page. Two
answers are the owner's:

1. **Who gets it: owners of the VIP pass.** Everyone's spending is counted and saved up, and the pass
   opens the levels. Buying it later (or getting it as a gift) opens every level already reached.
2. **VIP 15 takes R$ 50,000.**

Everything else here (the names, the steps in between, the rewards and the boosts) was Claude's
proposal, and the owner approved it the same day ("yes keep them"), then had the one-time Infinity
Gems cut ("The one-time Infinity Gems follow the packs" below). The numbers are in
`Features/Shop/VipConfig.luau`.

- **1 Robux spent = 1 VIP XP**, at the list price: packs, gamepasses, gifts and auction slots. A gift
  counts for the player who paid, not the one who gets it. A pass that's refunded stops counting.
- **Purchases from before the levels are counted once**, as far as the save still knows them
  (`shopLog`, `packsBought`, the bought auction slots and passes).
- **Each level gives its Infinity Gems once** (CLAIM in the shop's VIP tab; 35,450 in all) and its
  boosts while it's the player's level. The boosts don't add up from level to level.
- **The one-time Infinity Gems follow the packs** (owner, 2026-12-22: the first numbers, 173,500 in
  all, were far too many; "scale it based off the infinity gems Robux tab"). Claude's rule: a level
  gives at most 5% (`GEMS_BACK`) of what the Robux from the level before would buy at the best pack's
  rate (the Vault's 14.3 per Robux; VIP 1 counts the pass's R$ 199). If the packs change, `Vip_Test`
  says which levels no longer fit. The daily gifts were cut too, and the owner put them back the same
  day (5 to 50 a day).
- Buying everything there is once (about R$ 2,700) lands on VIP 5; the pass alone gives VIP 1.

| Level | VIP XP | Infinity Gems, once | Gems | Ore | Hero XP | Player XP | Gear / pet bag | Auction slots | Daily gift (gems + Infinity Gems) |
|---|---|---|---|---|---|---|---|---|---|
| 1 ROOKIE | 0 | 100 | 25% | 5% | 5% | 2% | 10 / 5 | 1 | 2,000 + 5 |
| 2 SIDEKICK | 400 | 200 | 26% | 6% | 8% | 3% | 10 / 5 | 1 | 2,500 + 6 |
| 3 VIGILANTE | 800 | 250 | 27% | 7% | 11% | 4% | 15 / 10 | 1 | 3,000 + 7 |
| 4 DEFENDER | 1,400 | 400 | 28% | 8% | 14% | 5% | 15 / 10 | 2 | 3,500 + 8 |
| 5 CHAMPION | 2,200 | 550 | 30% | 10% | 17% | 6% | 20 / 15 | 2 | 4,000 + 10 |
| 6 GUARDIAN | 3,500 | 900 | 32% | 12% | 20% | 8% | 25 / 15 | 2 | 4,500 + 12 |
| 7 SENTINEL | 5,000 | 1,050 | 34% | 14% | 24% | 10% | 30 / 20 | 3 | 5,000 + 14 |
| 8 TITAN | 7,000 | 1,400 | 36% | 16% | 28% | 12% | 35 / 20 | 3 | 5,500 + 16 |
| 9 PARAGON | 9,500 | 1,750 | 38% | 18% | 32% | 14% | 40 / 25 | 3 | 6,000 + 18 |
| 10 NOVA | 13,000 | 2,500 | 40% | 20% | 36% | 16% | 50 / 30 | 4 | 7,000 + 20 |
| 11 INFERNO | 17,500 | 3,200 | 42% | 23% | 40% | 18% | 60 / 35 | 4 | 8,000 + 25 |
| 12 COSMIC | 23,000 | 3,900 | 44% | 26% | 45% | 20% | 70 / 40 | 4 | 9,000 + 30 |
| 13 CELESTIAL | 30,000 | 5,000 | 46% | 29% | 50% | 22% | 80 / 45 | 5 | 10,000 + 35 |
| 14 OMEGA | 39,000 | 6,400 | 48% | 32% | 55% | 24% | 90 / 50 | 5 | 12,000 + 40 |
| 15 INFINITY | 50,000 | 7,850 | 50% | 35% | 60% | 25% | 100 / 60 | 5 | 15,000 + 50 |

- Ore and player XP boosts round up, so small pays grow too. Hero XP is worked out from the wave's XP
  before the player XP boost, so the two don't multiply.
- The auction slots come on top of the 10-slot cap (`docs/AUCTION_HOUSE.md`, "Extra slots").
- **Seen by others:** the VIP leaderboard (`LEADERBOARD.md`; the level, never the XP), the level's crown and "VIP 5" in the PLAYERS list, the crown and heading on the
  player card, and [VIP 5] in the chat, all in the level's color. VIP 15's title is PIXEL LEGEND. The
  card's picture has a metal border in the level's color. Without VIP it has none: the same plain
  grey with a thin edge for everyone, whatever the hero (owner, 2026-12-22).
- **Picking the look** (owner, 2026-12-22: "so higher vips can also choose different aesthetics"): on
  your own card, CHANGE LOOK opens CHOOSE YOUR LOOK with HERO, BORDER and CROWN tabs and a preview.
  A VIP can wear any border and any crown up to their level, mixed as they like. The heading, "VIP 5"
  in PLAYERS and the chat tag always show the true level. Claude's choices, for the owner to change:
  picking your own level's follows your level as it goes up, higher levels show locked, and without
  the pass every one is locked with a line about the VIP pass.
- **Hiding it** (owner, 2026-12-28: "add so u can hide everything about your VIP level to others (toggle in
  settings). (make so the admins can still see it)"): SETTINGS > GAME > HIDE MY VIP, off at first. While it's on, others
  see a player without VIP: no level, crown or border in PLAYERS, on the card or on any leaderboard, no chat tag, and
  no row on the VIP board. The perks stay. The player still sees their own level, marked HIDDEN, except in the chat,
  which shows what others see. Admins (`AdminConfig.USER_IDS`; in Studio everyone) see every hidden level the same way,
  marked HIDDEN, also in the chat and on the VIP board. The switch says that admins still see it.
- Left out from the recording: guild perks, because the game had no guilds then. Since 2026-12-30 the pass opens the VIP
  patrol in the guilds' CITY PATROL (`GUILDS.md`): 600,000 gems for 8 hours, once a week and once more with the refresh.

How it's built: `Features/Shop/VipRules.luau` (levels, claims, counting; plain functions on the save's
`vip` part), `Passes.luau` (the boosts, so the menus' previews and the pay agree), `ShopService`
(XP lands in the same change as the receipt; the "ClaimVipLevel" action; the player's "VipLevel"
attribute), `Client/Shop/VipPage.luau` (the tab), `Client/UI/VipCrown.luau` and
`Client/Players/VipChat.luau`. The picked look is `vip.border` and `vip.crown` in the save (0 follows
the player's level): `VipRules.setLook` checks each pick, `VipRules.look` says which level's to show,
and `PlayersService` takes the "Border" and "Crown" requests. `Client/UI/PlayerPortrait.luau` draws the
picture on the card and in the window (`Client/Players/HeroIconPicker.luau`). The 15 crowns are one sheet drawn by `tools/ui/make_vip_crowns.py`
(`UiIcons.VipCrowns`). Tests: `tools/tests/Vip_Test.luau`. No new product was needed on Roblox.

HIDE MY VIP is `settings.hideVip`, always the player's own save's, and `Server/Players/VipPrivacy.luau`: the hiding is
done on the server, so other players' games are never sent the level. A player card has 0 for the level, border and
crown, and the real ones in `hiddenVip`; `VipPrivacy.cardFor` puts them back for the player and for admins, and takes
them off for everyone else. **Every new way to send a card to a screen has to go through it.** A server still running a
version from before it knows neither the switch nor `hiddenVip`: it shows a stored card as one without VIP, but a player
who joins it is shown with their VIP again and loses the switch. So restart the servers after publishing.

## How it's built

- `Features/Shop/ShopConfig.luau`: every pass, pack and price, the Roblox ids ("On Roblox" below),
  the Infinity costs and limits. `ShopTypes.luau`: the shop's part of the player view.
- The save (`PlayerDataTypes.SaveData`): `infinityGems`, `passes` (pass id to "Bought", on Roblox itself, or "Gift", from a used copy), `passItems` (pass id to how many sealed copies), `passUpgrades` (pass id to how many upgrades),
  `packsBought` (first-buy doubles used), `receipts` (the last purchase ids), `giftTarget` (who a
  pass or gift being bought is for, the buyer too, kept until its receipt is done), `shopLog` (purchases, for support),
  `beatFloorDay`/`beatFloorUsed`, `skipDay`/`skipsUsed`, `vipGiftDay`, `vip` (VIP XP and claimed levels).
- `Server/Shop/ShopService.luau`: `ProcessReceipt`, gamepass ownership (checked on join and after a
  purchase; Studio's test purchases count for the session), gifts, PolicyService, and the "Shop"
  remote (buy, use a pass, gift, claim the VIP gift). Other code asks `Passes.has(save, "VIP")`
  (`Features/Shop/Passes.luau`) on plain save data, so the rules stay testable.
- The client: the HUD's Infinity Gem counter (rainbow) with a + that opens the shop, and the SHOP
  menu (LIMITED, SKINS, INFINITY GEMS, GAMEPASSES and VIP tabs, GIFT with a player picker).
- Spending Infinity Gems goes through `Server/Shop/InfinitySpend.luau` (checked, and logged in
  `shopLog` as a negative amount). SKIP and BEAT are `Server/Shop/StageSkips.luau` (rules on plain
  save data) and `BattleService.instantStage`; the Story menu's stage details show them as a
  purple button next to FIGHT.
- The INFINITY recruit tier is `SummonConfig`'s fourth banner (`INFINITY_BANNER`), x1 and x10
  (`INFINITY_COUNTS`); `Summoning` charges it and `SummonService` refuses it where paid random items
  are restricted, except in Lucky Recruits ("Lucky Recruits" above). The recruit menu hides it there. Elsewhere its two buttons have their own
  rainbow-edged card beside the gem recruits (since 2026-12-23), and SHOW ODDS has its odds.
- Revives: `BattleSim` has a `ReviveOffer` phase (`reviveCost`, `reviveOffered`, `revive`,
  `declineRevive`; only battles marked `revivable` by `BattleService` and `RaidParty` get one, so
  the kit lab never waits on one). The battle request's "Revive" and "GiveUp" are handled by
  `BattleService.revive` (solo) and `RaidParty`'s input (parties). On the client,
  `Client/Shop/RevivePrompt.luau` shows the offer with its countdown, and holds it back while
  anything but a small notice is open on the menu or reveal layer.

## On Roblox (M6, 2026-12-18)

Created on universe 10782365548 with Open Cloud, all on sale (the experience was still private).
Icons: each pass's badge (its gift product uses the same badge), each pack's gem pile, and a gavel
badge for the Auction Slot, all from `tools/ui/make_shop_icons.py`'s art at 512x512. The Auto Equip
Best badge became a hero with a tick when the pass changed to heroes (re-uploaded for the shop too).
Developer products and game passes can't be deleted; prices, names, descriptions, icons and on-sale
can be changed in Creator Hub or with Open Cloud. Skip Fight's description was
changed on 2026-12-23 with its 20 a day (it had promised full pay and no daily limit).

Every pass's product was made as a gift ("Gift: VIP"), but the shop sells a pass to its buyer with it too. So on 2026-12-31,
with the owner's yes, all 15 got the pass's own name ("VIP") and a description that is true for both: "The VIP pass, as an
item in the BAG: use it to turn the pass on for good, or trade it. As a gift, it goes to the player you pick." A new pass's
product gets the same. Prices, icons and ids didn't change.

**Multi Sell Pets became Auto Sell Pets on 2026-12-31.** Its pass and product on Roblox have the new name and
description since the same day, after the publish (the owner's yes). Their badge is still the old one (it says SELL).

| Pass | Game pass id | Product id |
|---|---|---|
| VIP | 2128964462 | 3747383794 |
| 2x Gems | 2132306345 | 3747383810 |
| 2x Recruit Luck | 2130356460 | 3747383827 |
| 3x Speed | 2130284468 | 3747383923 |
| Skip Recruit Animation | 2132312356 | 3747383946 |
| 2x Hero XP | 2129128467 | 3747383967 |
| 2x Gear & Boss Drops | 2130506446 | 3747384053 |
| Skip Fight | 2132162395 | 3747384067 |
| Auto Equip Best | 2130350454 | 3747384092 |
| Instant Emblem Roll | 2130098482 | 3747384174 |
| Bigger Bag | 2132810268 | 3747384180 |
| Bigger Pet Bag | 2132648285 | 3747384190 |
| Auto Sell Pets (Multi Sell Pets until 2026-12-31; free in the game since 2027-01-01, off sale with that publish) | 2132748113 | 3749742875 |
| Auto Sell Gear (2026-12-24; its icon is the 160x160 badge; the same) | 2129717656 | 3750981051 |
| 2x Playtime Streak (2026-12-28, on sale since the same day) | 2134140167 | 3754563680 |

| Developer product | Id |
|---|---|
| Infinity Pouch | 3747383500 |
| Infinity Handful | 3747383517 |
| Infinity Stack | 3747383537 |
| Infinity Chest | 3747383635 |
| Infinity Vault | 3747383659 |
| +1 Auction Slot | 3747383675 |
| Gems Upgrade (2026-12-27; first called Gem Multiplier) | 3753306590 |
| 2x Recruit Luck Upgrade (2026-12-27) | 3753315187 |
| 2x Gear & Boss Drops Upgrade (2026-12-27) | 3753315200 |
| 2x Hero XP Upgrade (2026-12-27) | 3753315215 |
| Bigger Bag Upgrade (2026-12-27) | 3753315234 |
| Bigger Pet Bag Upgrade (2026-12-27) | 3753315248 |
| Emperor God Skin (2026-12-25; this and the eight below are on sale since 2026-12-26, and stay Unlisted) | 3751783026 |
| Gift: Emperor God Skin | 3751783096 |
| Emperor God Bundle | 3751783099 |
| Dr Demise | 3751783103 |
| +3 Super Luck Fights | 3751783106 |
| Doom Token Pouch | 3751895332 |
| Doom Token Sack | 3751895377 |
| Doom Token Chest | 3751895381 |
| Doom Token Vault | 3751895384 |
| 5 Arena Tickets (2026-12-27; this and the two below) | 3753849536 |
| 15 Arena Tickets | 3753849560 |
| 40 Arena Tickets | 3753849582 |
| 5 Guild Boss Tickets (2026-12-30; this and the two below) | 3756041965 |
| 15 Guild Boss Tickets | 3756042063 |
| 40 Guild Boss Tickets | 3756042078 |
| Guild Pass ELITE (2026-12-30) | 3756077160 |
| Hero Pass: Masteros (2026-12-30) | 3756307205 |
| Hero Pass: Skip a Tier (2026-12-31) | 3756906221 |

## VIP seasons

SEASON REWARDS and TOP SPENDERS in the SHOP's VIP tab (`VipSeasonConfig.luau`, the check is `tools/tests/VipSeason_Test.luau`).
Their seasons are the arena's: four weeks each, season 1 from 2026-12-28 to 2027-01-25.

- **They open with the publish** (owner, 2026-12-30: "elite and vip"), as season 1 (`FIRST = 1`; it was 2, from 2027-01-25).
  Robux count from the publish on, so season 1 is shorter the later it's published, and its prizes are paid when it ends.
- **Shut the old servers down with that publish:** a server still on the old version doesn't know season 1 and drops the
  season points of a player who joins it.
- There are five looks. **A new one is needed before season 6 (2027-05-17).**
- Still the owner's to do: ask Roblox support whether gem prizes for the top spenders are allowed.

## Batches

| Batch | What |
|---|---|
| M1 | The foundation: config, save fields, `ShopService` (receipts, passes, gifts, policy), the HUD counter, the SHOP menu with packs, passes and GIFT, the rainbow gem icon |
| M2 | The simple passes: 3x speed, skip recruit animation, bigger bag, bigger pet bag, 2x gems, 2x hero XP, VIP |
| M3 | The deeper passes: 2x recruit luck (with the odds pages), 2x drops, auto equip best, instant emblem roll, skip fight |
| M4 | Infinity Gem spending: the Infinity x10 recruit tier, Beat Floor |
| M5 | Revives in every mode but World Boss (the battle waits for a REVIVE choice when the team falls) |
| M6 | On Roblox: creating the passes and products (owner's yes; icons for each), the ids in `ShopConfig`, a Studio test of every purchase. The +1 Auction Slot product joins them once the Auction House is built (AH7) |

## Status

| Batch | Status |
|---|---|
| Design | 2026-12-16: the owner's four answers in; the split, prices and costs are proposals |
| M1 | Built 2026-12-16 and tested in Studio the same day: the HUD counter, the SHOP's two tabs (pack art, prices, 2X FIRST BUY!), every pass card (OWNED when owned), BUY refused with "THIS PASS ISN'T ON SALE YET", and GIFT (the picker says nobody else is in the server; the server refuses yourself and players who left). Not seen: a real purchase, a gift reaching another player, restricted regions (all need M6 or a second player) |
| M2 | Built 2026-12-16 and tested in Studio the same day. Without the passes: 3x refused by the server (back to 1x, the shop at the pass), the recruit SKIP locked and pointing at its pass. With them: 3x speed, SKIP on (results with no reveal), the gear bag at 300 and pets at 200, every Infinite wave paying 2.5x with VIP and 2x Gems (wave 59: 250, boss wave 60: 510), hero XP doubled (checked on test saves), VIP's daily gift (+2,000 gems and +5 Infinity Gems, a second claim refused) and the [VIP] tag in the player list. Fixed while testing: a button whose icon is cleared now gives its text the full width (the INSTANT CREST ROLL tab and its ROLL button were pushed to the right) |
| M3 | Built 2026-12-16 and tested in Studio the same day. Without the passes the server refuses EQUIP BEST and the instant roll. With them: 2x Luck in the odds (Normal Mythic 0.04%) and in 15,000 Diamond recruits on test saves (Legendary 19% to 38%, paid for by Rare), 2x drops (a Story goon 35% to 70%; 6 drops from BEAT on 1-1, 10 from SKIP), EQUIP BEST (12 pieces on the team), the instant roll of 100 (the best kept and equipped), and SKIP on a cleared Story stage (your best stars, full pay, no Infinity Gems). The menus' reward previews count the passes since 2026-12-16 (VIP and 2x Gems on the gems, 2x Drops on the drop chances and the World Boss bags), as the server pays them; checked in Studio on a save with every pass and on one without: Story 1-1 +15 to +37, first clear +50 to +125, goons R 30% to 60%; Origin Boss Easy 50 to 125 gems, +300 to +750 first clear, Legendary 5% to 10%; Raid I Normal 60 to 150 gems, 1.5% to 3%; Boss Rush boss 1 +200 to +500, the first-clear chip +2,500 to +6,250, SECRET 0.5% to 1%; World Boss rank bags #1 +10 to +20 (the TOP 10 REWARDS popup and the board's rank tags), milestones +1..+5 to +2..+10, the fight screen x11 to x22 at 1M damage (and back to x11 at once when a save without 2x Drops loads), the result page's PROJECTED BAGS 1 + 10 RANK to 2 + 20 RANK; ending that boss paid exactly the 22 bags the menu promised |
| M4 | Built 2026-12-16: SKIP and BEAT on the Story menu (a locked SKIP points at the Skip Fight pass; BEAT asks to confirm, and says when the day's 10 are used or the gems fall short), the INFINITY recruit tier. Tested in Studio the same day: BEAT on 1-1 (confirm, FLOOR BEATEN! at 1 star with the first-clear gems, 25 gems taken), the locked SKIP opening the shop at the pass, the SKIP and BEAT rules on test saves (10 a day, refused on locked or cleared stages, SKIP at the best stars with the pass), and an INFINITY x10 (100 gems, 10 heroes, +100 pity each). Not seen: SKIP with the pass owned in the menu (passes can't be bought before M6), and the tier hidden where paid random items are restricted |
| M5 | Built 2026-12-16 and tested in Studio the same day. Solo, in Infinite: the prompt and its countdown, REVIVE (15 gems, the team back up, the REVIVED! banner), the second offer at 30, the clock running out, GIVE UP, the costs starting again after a defeat, and GET GEMS (the battle held, the shop on its Infinity tab with a hint, the prompt back on RESUME with the time it had left). Party raids, through `RaidParty` with a stand-in adapter: both members get each offer, a member without the gems is refused, the other pays and all four heroes get up, and the offer ends only once both give up. Not seen: a party revive with two real clients. Proposals: the 8-second wait; Infinite gets revives too; closing the panel is GIVE UP; GET GEMS pauses a solo battle while the shop is open, and REVIVE or GIVE UP resumes it; a party's offer ends early only when every player has given up |
| M6 | 2026-12-18, the owner's yes and prices: the 12 game passes and 18 developer products created on Roblox, on sale ("On Roblox" above), their ids in `ShopConfig`; pack amounts set for the new prices; Auto Equip Best changed to the strongest heroes (`Progress.equipBest`; the gear EQUIP BEST is gone). Tested in Studio the same day: the shop shows Roblox's prices; test purchases of the Infinity Pouch (0 to 400, first buy doubled), the +1 Auction Slot (`AuctionSlotsBought` 1) and a gift with nobody picked (2x Hero XP: the buyer has it, so 29 Infinity Gems); EQUIP BEST refilled an open place, swapped a level 1 hero out for the stronger one in the same place, and said "already your strongest team" on a second tap; no errors. A pass purchase can't be tried on the owner's account: Roblox says it owns all 12 (the game's owner), so they show OWNED, which also confirms the 12 pass ids. Not tested: a gift to a second player (needs two players in a server) |
| VIP levels | Built 2026-12-22 and tested in Studio the same day. The rules: `Vip_Test.luau`'s 13 tests pass. In the running game, with receipts sent straight to `processReceipt`: packs count without the pass (level 0), a repeated receipt counts once, the pass then opens VIP 3 at once, each reward pays once, and claims without the pass, too early or twice are refused; crossing 1,400 XP gives VIP 4. Seen on screen: the VIP tab with and without the pass and at VIP 15, a claim and the daily gift, the red dots, the PLAYERS list, the player card, the chat tag, and a phone-sized shop. Picking a border and crown: seen at VIP 3, 9 and 15, without the pass and phone-sized, on the card and in PLAYERS; the server refused higher levels, levels without the pass and broken requests. World Boss bags show 150 ore without VIP and 203 at VIP 15. The smaller one-time Infinity Gems (same day): VIP 1's claim paid 100 in the running game, and VIP 3's daily gift 7. Not tested: a real Robux purchase, a gift between two players, and another player's border, crown and tag as seen from a second screen |
| HIDE MY VIP | Built 2026-12-28 and tested in Studio the same day. `Vip_Test` (14) and `Leaderboard_Test` (37) pass. In the running game with VIP 6: switched on in SETTINGS, the chat tag's attribute, the PLAYERS list, the card, the VIP board and the other boards gave someone who isn't an admin nothing of it, an admin all of it with HIDDEN, and asking for the hidden scores was refused; broken values were refused; admin mode on and off kept it; switched off, everything was back. Seen on screen: the switch (also on the smallest phone), PLAYERS and the VIP board as an admin and as someone else, a hidden player's card. The other players were made-up ones. Not tested: two real players on two screens |
| Passes as items | Built 2026-12-31 and tested in Studio the same day. `verify_emperor_god_receipts.luau` (377 checks: buying, cancelling, repeated receipts, gifts, USE, upgrades, regions, admin mode, the gamepass on Roblox), the menus, upgrades and skins checks, and the trade and auction tests with sealed passes all pass. Seen on screen: CHECK YOUR BAG! for a pass, a bundle and Dr Demise, OPEN BAG, USE, PASS UNLOCKED!, USE IN BAG in the shop and on the VIP page, a gift's message, the trade window's PASSES tab, SELL and HOW TO in the Auction House. Roblox's window opened with the right product and price. Not tested: pressing Buy there, and a trade between two real players |
| Auto Sell Pets | Built 2026-12-31 and tested in Studio the same day: `PetSell_Test` (8), `PetLock_Test` (7) and `GearSell_Test` (5) pass. In the running game: MULTI SELL without a pass, AUTO SELL refused and its purchase opened without the pass, the boxes ticked and saved with it, a hatch of 10 and of 1 with sold pets, gear's AUTO SELL, the shop card, and the smallest phone. Not tested: buying the pass. Its name on Roblox was changed the same day ("On Roblox" above) |
| AUTO SELL free | Built 2027-01-01 and tested in Studio the same day, not published then: `GearSell_Test` (5), `PetSell_Test` (9), `GearLock_Test`, `AdminGive_Test`, `Vip_Test`, `VipSeason_Test`, `Trade_Test` and `Auction_Test` pass, and `verify_emperor_god_receipts` (450 checks: buying and gifting both refused, a late receipt kept), `verify_pass_upgrades`, `origin_boss/verify` and `world_boss/verify_w4`. Seen in the running game without the passes: both windows, ticks saved by the server, a sealed copy in MISC, and the shop's page without them. Not tested: a bid on a copy listed before |
| Pass upgrades | Built 2026-12-27 and tested in Studio the same day: the 1,219 checks of `verify_pass_upgrades.luau` pass (every total and step, what each one changes and leaves alone, broken and older saves, Gem Multipliers carried over, wave and Story pay, luck on every tier and pool, drop chances against the rolls, World Boss bags, 60 purchases with repeated receipts, an 11th of each, refusals, and every other product still going through). In the running game, Studio test purchases of a luck, a gems and a gear bag upgrade went through Roblox's window: 2.1X, 2.4X and 320 SLOTS on the cards, 2.1x in the recruit menu's odds. The cards were also looked at with pretend saves (not owned, part way, maxed, VIP 15). The products are on Roblox, on sale. Not tested: a real Robux purchase, and the other three products' purchase windows. **Gems lowered to 3x on 2027-01-01**, not published: `verify_pass_upgrades.luau` passes with 1,475 checks (every mix of old and new upgrades, loaded again after each), and the card was read in a playtest: 3X for a new player with all 10, 6X with 10 old ones, 4.5X with 5 and 5. Still to do on Roblox before that publish: the Gems Upgrade's description (it promises +20% and 6x) and its icon (`shop_upgrade_DoubleGems_512.png`, drawn again with +0.1X) |
