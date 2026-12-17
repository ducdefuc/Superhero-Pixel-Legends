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
   and party Raids).
4. **Gamepasses get a GIFT button**: buy a pass for another player in the same server.

## The split

The rule used: a thing you buy **once and keep forever** is a gamepass; a thing you **use up** is
paid in Infinity Gems, and Infinity Gems are the only developer products (plus the gift products,
which Roblox needs because a gamepass can't be bought for someone else). One exception, the owner's
(2026-12-17): the Auction House's "+1 Auction Slot" is a developer product for R$ 50, bought again
for each slot ("Developer products: other" below).

### Gamepasses (one-time, permanent)

| Pass | What it does (proposal where not the owner's) | Price (proposal) |
|---|---|---|
| VIP | +25% gems from fights and offline loot, a daily VIP gift (2,000 gems and 5 Infinity Gems, claimed in the shop), a gold VIP tag in the PLAYERS list and on the player card | R$ 349 |
| 2x Gems | Doubles the gems fights pay: waves, offline loot, Story, Boss Rush, Origin Boss, Raids, World Boss. Stacks with VIP (x2.5 with both) | R$ 399 |
| 2x Hero XP | Doubles the hero XP heroes earn by fighting (`HERO_XP_SHARE`) | R$ 249 |
| 2x Recruit Luck | On every recruit (gem tiers and Infinity), the chances of Legendary, Mythic, Secret and Divine are doubled; Rare gives up the difference. Pity is unchanged. The odds pages show the lucky odds while it's owned. Not sold where paid random items are restricted | R$ 449 |
| 3x Fight Speed | The speed button's 3x. 1x and 2x stay free | R$ 149 |
| Skip Recruit Animation | The recruit reveal goes straight to the results (a switch on the Summon menu, so it can be turned off) | R$ 99 |
| Auto Equip Best | EQUIP BEST in the Heroes menu: the strongest gear in the bag goes onto every team hero, slot by slot | R$ 149 |
| 2x Gear & Boss Drops | Doubles every gear drop chance (Story enemies, Boss Rush, Origin Boss, Raids; capped at 100%) and the World Boss's loot bags | R$ 399 |
| Skip Fight | SKIP on any Story stage already cleared on that difficulty: an instant win at the stage's best stars, with a normal win's pay and drops (no first-clear bonus again). No daily limit | R$ 299 |
| Bigger Bag | +200 gear slots (100 to 300) | R$ 199 |
| Bigger Pet Bag | +100 pet slots (100 to 200) | R$ 199 |
| Instant Emblem Roll | The emblem menu's INSTANT tab: spend many emblem tokens at once and keep the best roll (it still spends tokens) | R$ 249 |

Every pass also has a **gift product** at the same price (owner: yes to GIFT).

### Developer products: Infinity Gem packs (proposal)

| Pack | Infinity Gems | First buy | Price |
|---|---|---|---|
| Infinity Pouch | 50 | 100 | R$ 49 |
| Infinity Handful | 110 | 220 | R$ 99 |
| Infinity Stack (POPULAR) | 300 | 600 | R$ 249 |
| Infinity Chest | 650 | 1,300 | R$ 499 |
| Infinity Vault (BEST VALUE) | 1,400 | 2,800 | R$ 999 |

The first buy of each pack is doubled, once per pack per player.

### Developer products: other

| Product | What it does | Price |
|---|---|---|
| +1 Auction Slot | One more Auction House listing slot, kept for good; bought again for each slot, up to 10 slots in all (1 free; the cap is a proposal). See `docs/AUCTION_HOUSE.md`, "Extra slots" | R$ 50 (owner, 2026-12-17) |

### What Infinity Gems buy (proposal for the numbers)

| Use | Cost | Rules |
|---|---|---|
| Infinity x10 recruit | 100 per x10 | A fourth tier on every recruit pool (next to NORMAL, GOLD, DIAMOND), x10 only. Odds: Rare 43.889%, Epic 35%, Legendary 20%, Mythic 1%, Secret 0.1%, Divine 0.011%. Each pull adds 100 to pity. Hidden where paid random items are restricted |
| Revive | 15, then 30, then 60 | When the whole team falls, the battle stands still for 8 seconds (`REVIVE_WAIT`) on a REVIVE offer: paying brings every hero back at full HP where they stand and the fight goes on; GIVE UP, closing the panel or the clock running out is the normal defeat. At most 3 a run: a Story stage, Raid, Boss Rush or Origin Boss fight, or an Infinite run (Infinite's count starts again when a defeat starts the run over). Not in World Boss or the TEST LAB. In a party Raid any member can pay from their own gems and the whole team gets back up; the offer ends early only once every player in the party has given up. Heroes a raid boss's Snap took still come back with his fall, not with a revive |
| Beat Floor | 25 | BEAT on a Story stage: an instant win with 1 star (a plain clear), with the first-clear bonus if it's the first win. At most 10 a day (UTC) |

## Roblox's rules this follows

- **Paid random items** (Roblox best practices, 2026-12-15): the Infinity x10 recruit and the 2x
  Recruit Luck pass count, because they're random outcomes bought with Robux or with a currency
  bought with Robux. The server asks `PolicyService:GetPolicyInfoForPlayerAsync` for each player;
  where `ArePaidRandomItemsRestricted` is true, the Infinity tier and the luck pass aren't shown or
  sold (the server refuses too), and Infinity Gems still buy revives and Beat Floor. Every recruit
  shows each rarity's % odds before buying, with the luck pass counted. The owner declares paid
  random items in the experience questionnaire and tests with Studio's Player Emulator.
- **Receipts**: `ProcessReceipt` follows ProfileStore's pattern: the purchase id goes into the save
  with what it gave, and `PurchaseGranted` is returned only after a save that holds it, so a crash
  can neither lose nor repeat a purchase.
- **Gifts** reach the receiver through `ProfileStore:MessageAsync`, so they arrive even if the
  receiver leaves before the purchase finishes.
- Products can't be deleted on Roblox, so they're created only with the owner's yes.

## How it's built

- `Features/Shop/ShopConfig.luau`: every pass, pack and price, the Roblox ids (0 until created),
  the Infinity costs and limits. `ShopTypes.luau`: the shop's part of the player view.
- The save (`PlayerDataTypes.SaveData`): `infinityGems`, `passes` (pass id to "Bought" or "Gift"),
  `packsBought` (first-buy doubles used), `receipts` (the last purchase ids), `giftTarget` (the
  player a gift is for, kept until its receipt is done), `shopLog` (purchases, for support),
  `beatFloorDay`/`beatFloorUsed`, `vipGiftDay`.
- `Server/Shop/ShopService.luau`: `ProcessReceipt`, gamepass ownership (checked on join and after a
  purchase; Studio's test purchases count for the session), gifts, PolicyService, and the "Shop"
  remote (buy, gift, claim the VIP gift). Other code asks `Passes.has(save, "VIP")`
  (`Features/Shop/Passes.luau`) on plain save data, so the rules stay testable.
- The client: the HUD's Infinity Gem counter (rainbow) with a + that opens the shop, and the SHOP
  menu (INFINITY GEMS and GAMEPASSES tabs, GIFT with a player picker).
- Spending Infinity Gems goes through `Server/Shop/InfinitySpend.luau` (checked, and logged in
  `shopLog` as a negative amount). SKIP and BEAT are `Server/Shop/StageSkips.luau` (rules on plain
  save data) and `BattleService.instantStage`; the Story menu's stage details show them as a
  purple button next to FIGHT.
- The INFINITY recruit tier is `SummonConfig`'s fourth banner (`INFINITY_BANNER`), x10 only;
  `Summoning` charges it and `SummonService` refuses it where paid random items are restricted. The
  Summon menu hides the tier there and spreads its x10 button with a rainbow label elsewhere.
- Revives: `BattleSim` has a `ReviveOffer` phase (`reviveCost`, `reviveOffered`, `revive`,
  `declineRevive`; only battles marked `revivable` by `BattleService` and `RaidParty` get one, so
  the kit lab never waits on one). The battle request's "Revive" and "GiveUp" are handled by
  `BattleService.revive` (solo) and `RaidParty`'s input (parties). On the client,
  `Client/Shop/RevivePrompt.luau` shows the offer with its countdown.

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
| M6 | Waiting for the owner's yes to create the passes and products on Roblox |
