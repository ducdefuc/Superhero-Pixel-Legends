# Emperor God: the limited Dr Demise event

The owner's idea (2026-12-24): a two-part limited event around a new skin for Dr Demise, the
**Emperor God**. A recruit banner where he is the only Divine at double the Divine chance, a limited
boss fight against him as the Emperor God with its own gear, and the skin and a bundle in the shop.

Everything marked **proposal** is Claude's and can change. The art (EG1) and the banner (EG3) are done
("Status" below).

## What the owner decided (2026-12-24)

1. **The banner:** double the Divine chance, and Dr Demise is the only Divine in it.
2. **The boss:** the Emperor God, as a limited event. He can drop Dr Demise himself, as a hero item:
   **1 in 999,999 on Normal, 1 in 666,666 on Hard, 1 in 333,333 on Nightmare.**
3. **The skin** is sold for Robux and makes Dr Demise **25% stronger** while he wears it.
4. **The bundle, R$ 1,499:** the skin, 30,000 ore, 500 emblem tokens, 150,000 gems and R$ 999 worth of
   Infinity Gems. **Dr Demise himself isn't in it** (the owner was offered that and left him out).
5. **The gear:** Dr Demise's five raid pieces, recolored and renamed for the Emperor God.
6. **The fight has three parts:** he switches to something else at 50% HP and again at 25% HP, and he uses
   Doom's Judgement in gold. The three parts under "His kit" are approved.
7. **The spelling** is Dr Demise everywhere (it was "Demice" on the hero). Only his id `DrDemice` keeps
   the c, because players' saves, trades and auction lots hold him under it.

**After trying it in Studio (owner, 2026-12-25):**

8. **LIMITED EVENT!** is a button on the battle screen in FREE HERO's place, in rainbow, with the Mask of the
   Emperor God. FREE HERO goes under it while the event runs.
9. **The shop's tab is LIMITED:** one banner fills the page, the others are a scroll down, and all of it moves.
10. **The bundle has 15,000 Infinity Gems** (it was 14,300).
11. **Dr Demise himself is sold** on a third banner, for **R$ 3,999** (R$ 4,999 until 2026-12-25).
12. **The recruit banner shows Dr Demise,** not the Emperor God. The small box on its left advertises the skin.
13. **The event isn't in PLAY.** The LIMITED EVENT! button is the way in.
14. **SUPER LUCK,** a fourth difficulty: 50 times Nightmare's chance at Dr Demise (**1 in 6,667**), Nightmare's gear odds
    (since 2026-12-28), as strong as Normal, open to everyone, **3 fights a day**, solo only. **R$ 49** buys 3 more.
15. **LIMITED shows more clearly that there are more pages:** the bar under a banner is blue, with arrows and 1/3.
16. **A stamp on each banner's picture** says what it is: BUNDLE, SKIN or DIVINE HERO.
17. **The SHOP button glows softly,** all the time, fainter than LIMITED EVENT! and FREE HERO.
18. **The recruit banner shows that he's Divine,** subtly: the word beside the emblem, his name and a light behind
    him in Divine's gold and blue.
19. **RECRUIT's red tag says LIMITED BANNER!** while a limited banner runs (ASGARDIAN RIVALS too). With none it's
    x1! to x10! again.
20. **SUPER LUCK's small refill button says GET MORE,** not "+3 R$ 49"; Roblox's prompt shows the price. With no
    fights left, the big button still says "+3 FIGHTS R$ 49".
21. **LIMITED EVENT! and FREE HERO are 20% smaller than RECRUIT:** both the picture and the letters (the same size
    was too big).
22. **FREE HERO has no 0/2 under it.** Its window still shows it.
23. **The + is beside the Infinity Gems,** not the gems, and the Infinity Gem has the SHOP button's faint glow.

**Doom Tokens (owner, 2026-12-25; built in EG8, "Doom Tokens" below):**

24. **The event has its own currency, Doom Tokens,** and **daily quests** that pay it.
25. **A TOKEN SHOP sells for them:** the skin itself, Mythic tokens, ore, emblem tokens, pet eggs
    and gems (Lucky Recruits and Arena Tickets too since 2026-12-27). **The skin costs so much that a player has to play the whole event and not miss a single day.**
26. **Doom Crystals** open for tokens and hold the same things. **The skin's odds in one are extremely bad.**
27. **Doom Tokens are sold for Robux** too, for **R$ 49, 249, 499 and 999**.
28. **The FIGHT tab has no RECRUIT and SHOP buttons:** INTEL (without its ?) has the row, beside the fights left and
    GET MORE on SUPER LUCK. **QUESTS says EMPEROR GOD SKIN** over how far it is.

The sheet: `src/assets/Limited_Events/emperor_god.webp` (1536x1024, clear background). It cuts cleanly
with `find_parts.py --alpha 128 --dilate 1`: 132 parts, all six poses whole. Divine heroes don't
ascend, so this one sheet covers every form he has.

## Prices and what they buy

| Product | Price | What |
|---|---|---|
| Emperor God skin | **R$ 699** (proposal) | The skin as a sealed BAG item, as often as a player likes (owner, 2026-12-27; "The skin is an item" below) |
| Emperor God bundle | R$ 1,499 (owner) | The skin (a sealed BAG item), 15,000 Infinity Gems, 150,000 gems, 30,000 ore, 500 emblem tokens; as often as a player likes (owner, 2026-12-27) |
| Dr Demise | R$ 3,999 (owner) | The hero as a sealed BAG item, as often as a player likes (owner, 2026-12-28) |
| +3 SUPER LUCK fights | R$ 49 (owner) | 3 more fights, as often as a player likes ("SUPER LUCK" below) |
| Doom Token packs | R$ 49, 249, 499, 999 (owner) | 500, 3,000, 6,500 or 15,000 Doom Tokens, as often as a player likes ("Doom Tokens" below) |

- **Why R$ 699:** the bundle's Infinity Gems are worth about R$ 1,049, which leaves R$ 450 for everything
  else. A skin at R$ 450 or less would make the bundle the worse deal. At R$ 699 the skin and the gems cost
  about R$ 1,748 apart, so the bundle saves about R$ 249 and the ore, tokens and gems come free.
- **Not for a first Vault (seen in EG5, open):** the Vault's first buy is doubled, so R$ 699 gives 20,000
  Infinity Gems once. The skin and that Vault cost R$ 1,398 and give more Infinity Gems than the bundle. So the
  bundle's card says ALL OF THIS IN ONE BUY, not what it saves.
- **15,000 Infinity Gems** is about R$ 1,049 at the shop's best rate (the Vault's 14.3 per Robux).
- **What the rest is worth in play**, from the farm tables in `CONTENT_REBALANCE.md` (2026-12-22) and
  `PLAN.md` (ore, 2026-12-16):

| Part | Worth about |
|---|---|
| 150,000 gems | 1 to 2 hours of Infinite, or 20 DIAMOND recruits |
| 30,000 ore | 4 to 10 hours of Story, or 60 Divine reforges |
| 500 emblem tokens | **half an hour of Story.** 5,000 would feel like a reward (proposal, open) |

**On Roblox (created 2026-12-25, universe 10782365548, on the owner's yes: "Create all, unlisted"):**

| Developer product | Id |
|---|---|
| Emperor God Skin | 3751783026 |
| Gift: Emperor God Skin | 3751783096 |
| Emperor God Bundle | 3751783099 |
| Dr Demise | 3751783103 |
| +3 Super Luck Fights | 3751783106 |
| Doom Token Pouch (this and the three below: the owner's "Create the packs") | 3751895332 |
| Doom Token Sack | 3751895377 |
| Doom Token Chest | 3751895381 |
| Doom Token Vault | 3751895384 |

- **On sale** since 2026-12-26 (the owner's yes), before the update was published.
- **Dr Demise's description** on Roblox says since 2026-12-28 that he comes as an item in the BAG, to use or to trade. It
  said he joins at once, which stopped being true when he became a sealed item.
- **Unlisted:** the switch is only in the Creator Hub (Monetization, Shop, Item catalog); Open Cloud neither sets nor
  shows it. The catalog leaves out off-sale products, so these nine can only be checked there once they're on
  sale. They should start Unlisted: all 20 older products, made the same way, are. Keep them so: a Listed
  product can be bought outside the game, past the event's dates and region checks.
- Open Cloud's `isForSale` (a multipart PATCH) puts them on sale. Their icons (2026-12-25) are the event's own art,
  made by `tools/events/make_product_icons.py` into `src/assets/Limited_Events/product_icons/` and put on them with a
  multipart PATCH (`imageFile`).

**Rules (proposals):**

- They are all **developer products**, not a gamepass. That's an exception to "bought once and kept forever is
  a gamepass" (`MONETIZATION.md`): the bundle also gives the skin, and a gamepass would stay for sale to
  someone who has it already. The skin gets a GIFT product too; the bundle and Dr Demise don't.
- **The skin and the bundle are never refused** (owner, 2026-12-27: "Both unlimited"): every one is another sealed
  copy. Until then it was one bundle per player, and a doubled skin became 699 Infinity Gems.
- **Dr Demise is never refused either** (owner, 2026-12-28: "when u buy secret and divine it becomes bag items. So they
  can buy infinite amounts if they want"): every one is a sealed copy in BAG > HEROES, like a recruited one. It can be
  used (the hero, then a grade each up to +5), traded or auctioned. Until then he joined at once, once per player, so
  that a bought one couldn't be traded. After the purchase he gets a recruited Divine's full reveal, with BAG > HEROES at the end.
  Built 2026-12-28. The menus, receipts and Doom Tokens checks were changed for it and pass in Studio. Not seen on
  screen: buying him in the shop.
- Without Dr Demise, the skin waits in the BAG. The banners don't say so any more: the owner took out every line about
  owning a skin or having it in the BAG on 2026-12-28 (`docs/SKINS.md`). The bundle's gems are 150 INFINITY recruits: a 3% chance of him on the event banner, 6% with
  2x Recruit Luck, so most buyers without him still won't have him.
- They count as VIP XP at their price, like everything else.
- Off sale when the event ends. Whoever has the skin keeps it, and unused copies can still be used and traded.

## The skin

- **25% stronger** (35% until 2026-12-27, when the owner lowered it): his HP and his attack are 1.25 times as
  high, after level, grade, gear and everything else. The game's strength is made of those two, so that is
  exactly 25% more strength, and his ultimate, passive and gear abilities grow with his attack. Raising his
  speed, crit and special too would come to far more than 25%. His power number shows 1.34 times as much,
  because power climbs faster than strength (`HeroStats.POWER_CURVE`). The number is `bonus` in
  `SkinDefinitions`, and every screen reads it from there; the Roblox product's description has it typed in
  (changed to 25% on 2026-12-27), in English and in Roblox's automatic translations.
- It counts while it's worn, in every mode, in duels and on the leaderboards. SKINS on his page in the
  Heroes menu puts it on and takes it off.
- **His look:** the white and gold body in every menu and fight, seen by everyone. Attacks fire the golden
  comet (row 2). Doom's Judgement keeps its scene, in gold: the golden rings and starburst from his sheet,
  and the pieces the sheet doesn't have (the three pillars, the meteor, the quake) recolored from green.
  The scene's dark green veil and green flash (`VEIL` and `FLASH` in `EmeraldHex.luau`) are colors in the
  code, not pieces, so EG2 gives them gold ones; (30, 20, 6) and (255, 232, 150) looked right in the EG1 mock.
- **How it's built:** the save gets `skins` (owned) and `skin` on the hero (worn). The bonus travels in the
  per-hero bonus every menu and the battle already add up (`EmblemStats.heroBonus`, `heroBonuses`), as a
  new `skin` part that `HeroStats.sheet` multiplies by last. The art goes through `HeroArt`, which 17 client
  files ask already; the few that read `SpriteSheets.heroes` directly are moved over.
- It's made so later skins are only data: a hero, a sheet, a bonus and a price. (A scene with colors in its
  code, like Doom's Judgement, also needs that skin's colors: `SKIN_LOOKS` in `EmeraldHex.luau`.)
- **Built (EG2):** `Features/Skins/SkinDefinitions` lists the skins and `Skins` answers for them.
  `Progress.giveSkin(data, "EmperorGod")` unlocks it: it's owned for good and he puts it on at once. Since
  2026-12-27 only using a sealed copy calls it (below). `Progress.wearSkin` is the SKINS popup (`SkinsModal`).
  Pass `skin` along wherever a hero's `ascended` goes to `HeroArt`, `MenuKit.showArt` or `showHeroBadge`.
- **Assumptions:** his name stays DR DEMISE and his color turns gold. A grade-up doesn't put a skin back on.
  Recruiting, sealed items and enemies keep the normal look. Studio's test save owns the skin but doesn't
  wear it. SKINS and its locked card show for everyone from the first publish, before the event too.
- **Check:** `tools/events/verify_emperor_god_skin.luau` (server, in a playtest).

### The skin is an item (the owner's, 2026-12-27)

"Can you make the emperor god skin be an item, like secret/divine heroes." Every way to get it (the shop, a gift, the
bundle, the TOKEN SHOP, a Doom Crystal) now puts a sealed **Emperor God Skin** in BAG > HEROES. A copy can be used,
traded or auctioned.

- **USE / UNLOCK** asks first (THIS COPY WILL BE CONSUMED AND CAN'T BE TRADED), takes one copy, unlocks the skin for good
  and puts it on Dr Demise, with its own moment on screen. It needs Dr Demise (NEEDS DR DEMISE) and does nothing for a
  player who has the skin already (OWNED), so a spare copy can't be wasted. The server checks all of it.
- **SKINS on his page** says USE IN BAG while a copy is unused, and the button goes there. Without one it says GET SKIN
  and opens the SHOP on the skin's banner (owner, 2026-12-28); LOCKED is only for a skin the shop doesn't sell then.
- **Trades** show it with the heroes; the **Auction House** lists one copy at a time, under HEROES.
- **Choices by Claude:** a player who got the skin before this keeps it as a used one, so it can't be traded. The
  refunds for a doubled skin (699 Infinity Gems, 10 Mythic tokens) are gone, because a double is now a copy. Since 2026-12-28 the
  TOKEN SHOP has no limit on it, and Dr Demise is a sealed item too (owner).
- **How it's built:** the save's `skinItems` counts the sealed copies (`skins` stays what's unlocked).
  `Progress.giveSkinItem` adds one, `Progress.useSkinItem` uses one ("UseSkinItem" on the Summon remote).
  `Skins.item` is its name and rarity and `Skins.useProblem` why it can't be used. `BagItems` has an entry for every
  skin, and `Tradeable` a kind "Skins" (keys start with S). The scene is `CrystalScene.skin`.
- **When it's published, shut every old server down:** an old server doesn't know the item, and a copy that's traded,
  auctioned or mailed there would be lost.
- **Checks (Studio, 2026-12-27):** skin 474, menus 396, receipts 153, Doom Tokens 757, `Trade_Test` 17, `Auction_Test` 10
  and `Summoning_Test` 30 pass. Seen on screen: the BAG, using one, the shop, the TOKEN SHOP, SKINS, and the trade and
  auction screens (staged, with pretend players); the BAG and the unlock moment also at iPhone 14 size. Not tested: a
  real purchase, two real players, a real phone.

## The banner

It takes over from ASGARDIAN RIVALS, which ends on 2026-12-27 at 00:00 UTC.

| Tier | Dr Demise today | On the event banner | With 2x Recruit Luck |
|---|---|---|---|
| NORMAL | 1 in 7,000,000 | 1 in 500,000 | 1 in 250,000 |
| GOLD | 1 in 3,500,000 | 1 in 250,000 | 1 in 125,000 |
| DIAMOND | 1 in 1,400,000 | 1 in 100,000 | 1 in 50,000 |
| INFINITY | 1 in 63,636 | 1 in 4,545 | 1 in 2,273 |

- That's 14 times today's chance: double the Divine chance, and none of it goes to the other six Divines.
- Rare gives up the difference. Every other rarity has its usual heroes and odds, and pity stays at 5,000
  for a Mythic, shared with Standard. The odds page shows the real numbers.
- **Proposal:** he stays in the Standard banner too, at his usual chance, so nobody loses anything.
- **How it's built (EG3):** `Features/Events/LimitedEvents` holds each event's one start and end, for the
  banner now and the boss and shop later. `SummonConfig.EVENT_BANNERS` lists the LIMITED banners: the only
  heroes of a rarity (`only`), the rarities that come more often (`boost`) and whether its heroes leave
  Standard (`exclusive`). `SummonOdds.eventBanner` picks the latest one that has started, so a published
  game changes over by itself at the start, in an open menu too. `SummonBanners.SHOWCASES` has one
  showcase a banner.
- **Around the switch:** AUTO RECRUIT stops when another banner takes over, also through an idle rejoin.
  A recruit names the banner it was tapped on, and the server refuses it if another is up by then.
- **Mythics** are even on this banner, with no featured one (assumption).
- **The look (2026-12-25):** Dr Demise in green before his turning rune circle, as you recruit him. The card
  on the left shows the Emperor God skin (LIMITED SKIN, SOLD IN THE SHOP); a tap opens LIMITED at the skin.
- **Other dates:** change `LimitedEvents`, and `START` and `FINISH` in
  `tools/events/verify_emperor_god_banner.luau`. A later start leaves ASGARDIAN RIVALS up as ended until then.

## The boss: Emperor God (proposal)

Fought like a raid: solo or in a party of up to four, with AUTO, four heroes and the pet. It runs on the
Raids engine but isn't on the raid ladder, so the four raids' unlocks, achievements and daily quests
don't change. Everyone can start on Normal; a win opens the next difficulty.

| | Normal | Hard | Nightmare |
|---|---|---|---|
| Recommended power | 40,000 | 250,000 | 1,000,000 |
| Gems a win | 30 | 70 | 160 |
| Mythic piece (each of two) | 0.15% | 0.3% | 0.6% |
| Secret piece (each of two) | 0.01% | 0.02% | 0.04% |
| Divine piece | 0.002% | 0.005% | 0.01% |
| **Dr Demise** (owner) | **1 in 999,999** | **1 in 666,666** | **1 in 333,333** |

- Pay and gear odds are the raids' own, so nobody gets more Mythic gear an hour than today (the owner
  wants less of it, not more).
- **Dr Demise is a roll of his own,** after the gear's. 2x Gear & Boss Drops doubles the gear but not him.
  He comes as the same sealed item a recruit gives (BAG > HEROES), so he can be traded and auctioned, and
  the whole server hears about it.
- About how rare that is (EG4, simulated): a maxed team on Nightmare wins in 27.5 s at 1x, plus AUTO's 3 s
  countdown. AUTO without a break for all 14 days gives about 39,700 wins at 1x (an 11% chance of one),
  72,200 at 2x (19%) and 99,400 at 3x (26%).

### SUPER LUCK (built 2026-12-25)

The owner's idea; the bullets marked proposal are Claude's.

- 40,000 power, level 70 and Normal's pay (proposal). **The gear drops at Nightmare's odds** (owner, 2026-12-28; Normal's
  until then): 0.6% for each Mythic piece, 0.04% for each Secret one, 0.01% for the Divine one. His own roll is
  50 / 333,333.
- **Only a win uses a fight** (proposal): a loss, leaving or a crash is free. The 3 are back at 00:00 UTC.
- **Bought fights** go on top, are used after the day's own and never expire (proposal), but they can only be
  used while the event runs.
- A win doesn't open Hard and doesn't count for RAIDS WON (proposal).
- **Solo only:** no PARTY or FIND on its tab, it isn't on the party's CHANGE screen, and the server refuses it.
- **AUTO RAID** goes on until no fight is left. His screen opens on SUPER LUCK while there are some.
- **To Roblox the refill is a paid random item,** because it buys chances at a hero. It isn't sold where those are
  restricted, like the INFINITY recruit, and the odds are on the screen.
- **In the code:** `RaidsConfig.LUCK`, `RaidsRules` (`luckLeft`, `useLuck`, `addLuck`), the save's `raids.luck`,
  `EventOffers.REFILL`, and "BuyLuck" in `ShopService`. Its check is `tools/events/verify_super_luck.luau` (Server).

### His kit

**Approved by the owner on 2026-12-24.** He switches to something else at 50% HP and again at 25%, and he
uses Doom's Judgement in gold in the last part. Each part has one rule of its own, and the rules pull
against each other: spend ultimates early, then aim them at his seals, then hold them back. EG4 tuned
the numbers and left what the parts do; they are in `RaidsConfig.KITS.EMPEROR`.

- **Stats:** the raid's range and pace (range 30, an attack every 1.5 s, 16% crit), scaled to the powers above.
  His bolts hit for 1x his attack in part 1, 2x in part 2 and 2.5x in part 3.

| Part | HP | What he does | What the player does |
|---|---|---|---|
| 1. Tribute | 100% to 50% | Taxes full energy bars to feed his Verdict | Spend ultimates as soon as they're ready |
| 2. The Four Seals | 50% to 25% | Hides behind four seals | Break the seals, then hit him while he's open |
| 3. Last Decree | 25% to 0% | Drops his guard and counts down to Doom's Judgement on the whole team | Hold each ultimate until a diamond is lit, then put it out |

- **Part 1, Tribute:** every 4th bolt takes 10 energy (of 100) from the hero it hits, and each time his next
  Verdict hits 8% harder, up to 40%. A hero with an empty bar pays nothing.
- **Ultimate, Emperor's Verdict (parts 1 and 2):** every 11 s (first at 6 s) the golden seal opens over
  the team, turns for 2 s and bursts: 1.6x his attack to every hero, and the hero with the most HP kneels
  (Stunned 2 s). The Tributes are spent.
- **Part 2, The Four Seals:** he stops taking energy. The crescent behind him closes into a full ring and
  four golden diamonds take their places on it. Each one still standing takes 15% off the damage he takes
  (60% in all). A seal breaks after 10 normal hits, or at once from any ultimate that hits him. When the
  last one breaks he's Stunned for 2 s and takes 30% more damage for 6 s; 9 s after it broke the ring
  closes again. His Verdict comes 1 s after the ring closes, then every 5 s while a seal stands.
- **Part 3, Last Decree:** the ring shatters for good, and he has no guard left. No more Verdict:
  - The seal opens in the sky over the whole arena with its four diamonds dark. One lights every second. When
    all four are lit he casts **Doom's Judgement** in gold: the golden meteor comes out of the seal onto the
    team, 3x his attack to every hero, and Weakens them 30% for 5 s. Then the diamonds go dark and it starts over.
  - It leaves out the hero version's Seal: Sealed heroes gain no energy, so they couldn't stop the next one.
  - Every ultimate that hits him puts out one lit diamond and stops the count for 1 s (the stops don't add
    up). With none lit an ultimate only does its damage, so the thing to do is wait for a light.
  - His comets fall from the sky on a random hero, so neither the front line nor a Taunt covers the others.
- **The switch:** his HP stops at 50% and at 25%, so one big hit can't skip a part. For 1.5 s he takes no
  damage while the part's name shows; the heroes keep their energy. His HP bar has a mark at both lines.
- **Different from the other fights:** the other raids change once, at half HP. The nearest thing to Last
  Decree is The Above All's Final Judgement, a bar the team's damage fills; here only ultimates count, and
  their timing.
- **AUTO** casts ultimates as soon as they're ready. Holding them for a lit diamond in part 3 stops a few more
  Judgements, but in the simulation it doesn't win more: 102 of 128 fights by hand, 103 on AUTO.
- **Tip:** Spend ultimates early, break his seals with them, then hold them at the end: each one puts out a lit
  diamond, and four lit bring down Doom's Judgement.
- **Look:** the golden comet (row 2) and its burst; the seal with four diamonds (row 3, fifth and sixth)
  over the team, then the great starburst (row 4, third). In part 2 the same seal stands behind him, losing a
  diamond as each breaks, and the shards (row 4, second and fourth) when it shatters. In part 3 it hangs in
  the sky and the diamonds light up instead, comets fall out of it, and Doom's Judgement comes through it.
  EG1's pieces cover all three parts (`sealDark` and `sealGem` for both seals).
- **Doom's Judgement on the team (EG6):** `EmeraldHex.luau`, with the golden pieces of the skin
  (`SpriteSheets.heroes.EmperorGod`; the boss's own set has no meteor or pillars) and EG2's gold veil and
  flash. It aims at the middle of its targets already, and the meteor falls from the circle to there by
  itself. `HANDS` and `RUNE_BACK` are written for a hero facing right, so they get mirrored.
- **New engine parts:** a boss with more than one HP line, and HP that stops at each; energy taken by an
  attack; seals counted off by hits and ultimates; a closing window of extra damage; a countdown that
  ultimates push back; attacks on a random hero.
- **Measured (EG4, `tools/events/emperor_god_balance.luau`):** eight squads against him and the four raid
  bosses at the same power, 16 fights each.
  - His danger is 1.05 times the raid bosses' on AUTO and 1.09 by hand (0.65 to 1.38 for single squads).
  - Damage the team takes for each 1% of his HP: 1.13 in part 1, 1.20 in part 2, 1.66 in part 3.
  - A win takes 52 to 70 s at the recommended power, at 1x.
  - A healthy team lives through a Judgement; a worn-down one often doesn't. A full team on Normal goes from
    4 heroes to 3.25 on average, a maxed one on Nightmare from 1 to 0.17 (3.05 to 1.75 with a healer).
- **How it's built (EG4):** he's in `RaidsDefinitions.EVENTS`, apart from the ladder's `BOSSES`, and
  `RaidsRules.open` opens him by `LimitedEvents`. His parts are `EmperorRun` and `tickEmperor` in `BattleSim`; the
  screen gets them in `RaidState` (`part`, `tribute`, `seals`, `open`, `lit`) and as `RaidCue`s (`BattleTypes`).
  `RaidsProgress.finish` rolls the hero (`result.hero`). `EmperorScenes.luau` has only the Verdict's seal and
  burst; EG6 builds the rest there.
- **How the rules read where the plan was silent (EG4):**
  - Tributes he holds when part 2 starts stay for his next Verdict.
  - A Verdict already on its way still bursts as part 2 starts, but is dropped when part 3 does.
  - His Verdict clock stands still while no seal is up.
  - No hero casts during a switch, and an ultimate used before it doesn't count after it.
  - An ultimate counts once, however many hits it has. Hits from pets, passives and status effects never count.
  - With all four diamonds lit nothing stops the Judgement; a Seal on him only delays it. A Stun or Seal
    doesn't slow the diamonds.
  - His wins don't count for RAIDS WON, the raid quest or the raid achievements.
- **Check:** `tools/events/verify_emperor_god_boss.luau` (server, in a playtest).

### His gear

Dr Demise's pieces, recolored: green to ivory and gold. The stats, passives and abilities are the same
numbers under new names. The names are proposals.

| Dr Demise's | Emperor God's | Slot | Rarity | Passive | Ability |
|---|---|---|---|---|---|
| Demise's Glove | **Emperor's Hand** | Weapon | Mythic | Golden Lightning | Emperor's Dominion |
| Demise's Staff | **Emperor's Scepter** | Weapon | Mythic | Divine Arts | Pillar of Judgement |
| Demise's Mask | **Mask of the Emperor God** | Armor | Divine | Emperor's Retort | Godhood Unleashed |
| Demise's Plate | **Emperor's Regalia** | Armor | Secret | Immortal Emperor | Golden Aegis |
| Demise's Amulet | **Golden Crescent** | Accessory | Secret | Imperial Malice | Chains of Heaven |

They stay in the bag after the event, and can be traded and auctioned like any gear of their rarity.

## Doom Tokens (EG8, built 2026-12-25)

The owner's idea with Claude's numbers: **every number here is a proposal.** They are all in
`Features/Events/DoomTokens.luau`. Tokens, quests, shop and crystals work only while the event runs.

**What earns them, at most 3,000 a day:**

| From | Pays |
|---|---|
| A win over Emperor God | 10 on Normal and SUPER LUCK, 20 on Hard, 30 on Nightmare, up to **2,000 a day** (without a cap, AUTO RAID overnight would buy the skin) |
| Five daily quests, the same for everyone that day | 100, two of 150, two of 200, and 200 for finishing all five: **1,000 a day** |

- **The quests:** always FIGHT EMPEROR GOD 3 TIMES (win or lose, so a new player can do it), two of recruit 20
  heroes / win 5 story stages / roll 10 emblems, and two of 100 waves / 600 enemies / 10 boss waves / 60
  ultimates. They come back at 00:00 UTC. A finished quest nobody claimed is paid when the day turns.

**The TOKEN SHOP:**

| Item | Tokens | How many |
|---|---|---|
| **Emperor God skin** (a sealed BAG item) | **40,000** | as many as a player can pay for (owner, 2026-12-28; once until then) |
| Mythic token | 500 | 10 in the whole event |
| Lucky Recruit (one INFINITY recruit) | 250 | 10 in the whole event |
| Arena Ticket (one arena fight) | 100 | 10 in the whole event |
| 10,000 gems | 60 | 10 a day |
| 1,000 ore | 100 | 5 a day |
| 100 emblem tokens | 60 | 5 a day |
| Pet Egg | 100 | 5 a day |

The tiles stand in two rows of four (owner, 2026-12-27): the whole event's and the way to DOOM CRYSTALS on top, the
day's under them. `DoomTokens.SHOP` keeps that order, and the check counts both rows.

- **Why 40,000:** 14 days of everything pay 42,000; with one day missed it's 39,000. A player who joins late, or
  misses a day, needs a pack or luck. All 2,000 a day from wins takes 67 wins on Nightmare, one to two hours.
- **It competes with the rest:** all the other stock for 14 days costs 35,100, so a player picks one.

**Doom Crystals, 200 tokens each (or ten for 2,000).** The odds are always on the screen:

| Prize | Chance |
|---|---|
| **Emperor God skin** | **0.005%** (1 in 20,000) |
| 3 Mythic tokens | 0.995% |
| Mythic token | 5% |
| 3 Lucky Recruits / 3 Arena Tickets / 5 Pet Eggs | 2% each |
| Lucky Recruit | 8% |
| Arena Ticket / 2 Pet Eggs | 10% each |
| 75,000 gems / 5,000 ore / 750 emblem tokens | 3% each |
| 25,000 gems / 1,500 ore / 250 emblem tokens | 17% each |

- A crystal is worth about 239 tokens at the shop's prices. A player who spends the whole event's 42,000 on them has
  about a 1% chance of the skin. It's a sealed BAG item, so a second one is a copy to trade.

**The packs (for Robux):**

| Pack | Doom Tokens | Price |
|---|---|---|
| Token Pouch | 500 | R$ 49 |
| Token Sack (POPULAR) | 3,000 | R$ 249 |
| Token Chest | 6,500 | R$ 499 |
| Token Vault (BEST VALUE) | 15,000 | R$ 999 |

- The prices are the owner's, the tokens a proposal. The Pouch has 500, not the first 600: at R$ 49 for 600, five
  Pouches would beat the Sack.

- **Buying the skin's 40,000 tokens costs about R$ 2,800,** four times its R$ 699 in the shop. The packs page says
  what the skin costs in the shop, so nobody buys tokens for it by mistake.
- **They end with the event,** which the page says before anyone pays. A receipt that arrives after the end gives
  11 Infinity Gems a Robux instead.
- **Roblox's rule on paid random items:** tokens are sold for Robux, so a Doom Crystal is one. Its odds are always
  shown, and crystals are closed where `ShopService.restricted` says so. The quests, the shop and the packs stay
  open there, because the TOKEN SHOP sells fixed things. All but two: a Lucky Recruit is a random hero and a Pet Egg
  a random pet, so `DoomTokens.paidRandom` closes their cards there and `DoomService` refuses them.
- **Lucky Recruits** (owner, 2026-12-27: "add them to our current doom event instead of pet eggs, and as a rarer
  buyable"; the eggs came back the same day), in the crystals and the TOKEN SHOP. The price, the 10 and the odds are proposals. 250 tokens
  cost at least R$ 17 in packs, and the 100 Infinity Gems a recruit takes about R$ 7, so tokens don't undercut them.
- **Arena Tickets, and the Pet Eggs back** (owner, 2026-12-27: "add arena tickets to the limited event token shop and
  doom crystals ... place them back so its rows of 4 and 4"). The eggs have their old price and limit; the tickets'
  price, the 10 and all the odds are proposals. How a ticket works is in `docs/ARENA.md`, "How it plays".
- **When the event comes back,** raise `DoomTokens.RUN`: everyone starts from nothing again.

**How it's built:** `DoomProgress` (Server/Events) works on the save (`SaveData.doom`), `RewardsProgress.track`
counts the quests with the game's own counters, `RaidsProgress.finish` pays the wins, and `DoomService` answers the
"Doom" remote. `ShopService` sells the packs ("BuyTokens"). On the client, `DoomPages.luau` is the tab row (FIGHT,
QUESTS, TOKEN SHOP, CRYSTALS) and the pages, `CrystalScene.luau` the opening and the skin's moment, and
`RaidsMenu` draws FIGHT. The art is `tools/events/make_doom_art.py`. The admin's test save has 100,000 tokens.

**Checks:** `tools/events/verify_doom_tokens.luau` (Server) and part 10 of `verify_emperor_god_receipts.luau`.

## Where players see it (built in EG5; proposal)

- **PLAY:** nothing (owner, 2026-12-25). It had a card until then.
- **The event screen:** the boss, the difficulties, the drops with Dr Demise on top, SOLO and PARTY, and
  buttons to the banner and the shop.
- **The battle screen:** LIMITED EVENT! in FREE HERO's place, with the time left. It opens the event screen.
- **SHOP:** a LIMITED tab, first: the bundle, the skin and Dr Demise, a page-sized banner each. Since 2026-12-27 the
  weekly skin bundle is there too, after the event's bundle, and keeps the tab open once the event is over (owner;
  `docs/SKINS.md`).
- **Ends for everyone at once:** one start and one end date drive the banner, the boss and the shop. A fight
  still running at the end is finished and paid. Bringing the event back later is a change of dates.

### How it's built (EG5)

- **The clock:** `EventClock.luau` reads `LimitedEvents` for the banner, the card, his screen and the shop.
- **PLAY:** no card; the strip still says EMPEROR GOD, ACTIVE NOW while he's fought.
- **His screen** is the raids' boss room in `RaidsMenu.luau` (`open("EmperorGodBoss")`), with ENDS IN, Dr Demise
  over the gear, and QUARTER HP in INTEL. BACK goes to the battle; he's never in the RAIDS hub. The
  result counts his own wins (`RaidsProgress`, `bossWins`) and shows a hero drop on a plate of its own.
- **Parties:** `PartyPanel.luau` lists him first in CHOOSE RAID while the event runs.
- **SHOP:** what's sold is in `EventOffers.luau`, the tab is `EventPage.luau` (its banners `OfferBanner.luau`), `ShopService` sells it and
  `OfferGrant.luau` puts it in the save. The product ids are set since
  2026-12-25; an offer whose id is 0 says NOT ON SALE YET.
- **The LIMITED look (2026-12-25):** rainbow words stand on near-black (`SuperheroTheme.BUTTONS.Black`), where every
  color shows: the LIMITED tab and title, SUPER LUCK. `UI/RainbowEdge.luau` gives them the other buttons' raised
  edges, with a rainbow lip (and outline, on the chosen one). `UI/Rainbow.luau` is the flowing rainbow, `UI/IdleSprite.luau` the living
  hero (the recruit banners use it too), and `Battle/LimitedButton.luau` the button. It shows by itself while
  `RaidsRules.eventBoss()` gives a boss; `LoyaltyReward`'s `setLowered` moves FREE HERO. The stamps (`kindStamp`)
  come from the offer itself, RECRUIT's tag from `SummonOdds.eventState` (`BattleHud`). The two buttons' size,
  next to RECRUIT's, is `SIDE_SCALE` in `BattleLayout`, and the faint light on SHOP and the Infinity Gem is
  `UI/ShopGlow.luau`. A new offer needs a
  look in `OfferLooks.luau`, a new event boss an icon in `LimitedButton`'s ICONS.
- **Checks, in a playtest:** `verify_emperor_god_menus.luau` and `verify_emperor_god_receipts.luau` (Server; the
  second runs the real `ShopService` with pretend players and products), `verify_emperor_god_play.luau` (Client),
  all in `tools/events`.
- **For EG7:** put the nine products on sale and check at once that the catalog says Unlisted. Shut the old
  servers down then: a server from before EG5 throws away a skin gift that reaches a player on it. Delete the
  two `TEMP_EventLive` scripts from the place before publishing.

## The art (EG1, 2026-12-24)

All of it is cut, uploaded and on `SpriteSheets`. `tools/events/make_emperor_god_art.py` recolors what his
sheet doesn't have, in colors taken from it; `tools/events/verify_emperor_god_art.luau` is the Studio check.

- **The skin:** `SpriteSheets.heroes.EmperorGod`. It stands as tall as Dr Demise and has a golden piece under
  every name Doom's Judgement looks up, so the scene plays with his pieces swapped in. From his sheet:
  the sky seal (`skyRune` round `innerRune`), `nova`, `burst`, `handSigil`, `ember`, his attack and its burst.
  Recolored: `meteor`, `core`, `flame`, `ground`, `splash`, `star`, `sparkle`, `chunk`, `chunk2`, `crown`,
  `pillarA` to `pillarC`, `quake`, `fireRing`, `boltA`, `boltB`. His sheet's comet was tried as the meteor, but
  its pointed head sat apart from the round core; it's his normal attack.
- **The boss:** `SpriteSheets.enemies.EmperorGodBoss`, facing left at Dr Demise's raid size (1.55). His pieces
  share one scale, so they line up when laid on each other:
  - the seal: `sealSmall`, `sealForm`, `seal`, `sealGrand`, `sealCore`, `sealBreak`, `sealFade`;
  - for The Four Seals: `sealDark` (the same seal, its four diamonds burnt out) and `sealGem` (one lit
    diamond, laid over a dark one while that seal stands; its middle is 20 sheet pixels, 61 image pixels,
    in from the seal's edge);
  - the bursts: `starburst`, `shards`, `ringBurst`, `sunburst`, `mote`; the comet: `comet`, `cometRing`,
    `cometMotes`;
  - `slam` and `fan`, so the shared boss blast stands in until EG6.
- **The gear:** `EmperorsHand`, `EmperorsScepter`, `MaskOfTheEmperorGod`, `EmperorsRegalia`, `GoldenCrescent` in
  `SpriteSheets.gear` (the ids stay if the names change). Cloth went ivory and gems gold; the amulet has a
  golden crescent on dark glass in place of the green gem (proposal).
- **The arena:** `SpriteSheets.backgrounds.EmperorGodMap`, Dr Demise's raid map with its green light turned
  gold (proposal).
- **The PLAY card (gone since 2026-12-25) needed no picture of its own.** PLAY builds its cards live from the boss's sprite, map and
  pieces (`PlayMenu.luau`), so EG5 builds this one from the above: the arena, `sealGrand` behind him, his card.
- **Dr Demise's gear abilities have no scenes that borrow pieces,** so the event's gear needs none in gold.

## EG6: the scenes, built 2026-12-25

The code: `EmperorScenes.luau` (all of it but the Judgement's own pictures), `EmeraldHex.luau` (its `Boss` option
throws the Judgement to the left), `BattleHud.markBossHp`, and in `BattleView.luau` `raidState`, `onHit`,
`showAttack`, `onUltimate` and the `RaidCue` handler.

- **The check:** `tools/events/verify_emperor_god_scenes.luau` (Client). Its "screen" group compares the real
  battle screen with the fight `tools/events/emperor_god_stage.luau` (Server) plays on it, act by act; the same
  stage is what the videos were filmed with.
- **His color is his skin's gold** (Claude's choice), not Mystic's purple: his cut-ins, the parts' names and the
  flash of his ultimates.

- **What stays on the screen follows `RaidState`,** so a rejoin rebuilds it: the Tributes as golden motes behind
  him (part 1), the ring round him (`sealDark` and one `sealGem` a standing seal, on the ground layer, following
  his root), its fragments (`sealFade`) while it's broken, and in part 3 the seal in the sky with its lit diamonds.
  A changed count plays the moment: a seal breaks, the ring shatters or closes, a diamond lights or goes out.
- **Wait for the ultimate:** `SealBroke` and `PutOut` arrive as an ultimate is cast, but its hits wait in
  `pendingLeap`. The cue comes right after its Hit event, then the new state. Keep the old count on the screen (and in the boss
  bar's label) until that hit lands; a normal hit's waits `PROJECTILE_TIME`. A new part drops all waits, and so does a count that goes up
  again first (an ultimate slower than the 1 s stop).
- **Tribute:** a mote flies from the hero who paid to his place behind him.
- **Verdict:** his Tributes fly into the seal, which builds over the 2 s (`sealSmall`, `sealForm`, `seal`,
  `sealGrand`) and keeps turning until its cue: cut-ins stop the fight's clock. Then `starburst`, `ringBurst`
  and a `sunburst` on each hero. `Kneel`: `sealCore` comes down on that hero for the Stun's 2 s.
- **Switches (1.5 s):** part 2, the crescent closes into the ring and the diamonds fly in one by one. Part 3, the
  ring shatters and its pieces rise into the seal in the sky.
- **Last Decree:** his comets leave the seal in the sky, not his hand (`showAttack`). After a `PutOut` the seal
  dims for the 1 s the count stops.
- **Doom's Judgement:** a `BossScenes` entry for him that plays `EmeraldHex` with the skin's pieces
  (`SpriteSheets.heroes.EmperorGod`, preloaded with his own), and gold veil and flash. `HANDS` and `RUNE_BACK` are
  mirrored when the caster stands right of his targets, and the circle opens round the seal already in the sky.
  The state's `lit = 0` comes in the same batch, so the diamonds stay lit until the meteor leaves (0.55 s).
  Its word is THOOOM!, as the menu column covers the start of a longer one; KNEEL! stays the Verdict's.
- **His HP bar** gets its marks at 50% and 25% (approved with the kit): gold, and slate once passed.
- **Speed:** cues and `raidState` run outside `SceneClock`, so wrap these scenes in `SceneClock.run(speed, ...)`.
- **Clear everything** on his death, the fight's end and a reload.

## Open for the owner

1. **The skin's price:** R$ 699 is the proposal.
2. **The bundle's emblem tokens:** keep 500, or 5,000?
3. **The gear's names,** above.
4. **The dates:** 14 days from 2026-12-27 00:00 UTC (to 2027-01-10 00:00 UTC) is the proposal, and what the
   code has. To start on time, the game must be published with EG3 before then.
5. **The arena:** Dr Demise's raid map recolored to gold (proposal), unless the owner sends one.
6. **On Roblox:** the nine products exist since 2026-12-25 (ids under "Prices and what they buy"), off sale. Open:
   putting them on sale (and checking Unlisted then). Their icons are on since 2026-12-25.

7. **Doom Tokens' numbers** ("Doom Tokens" above): the skin's 40,000, the quests, the odds, the packs' sizes. The
   four packs are on Roblox, off sale, and their ids are in `DoomTokens.PACKS`.

## Event intro

The Last Decree plays once per event run on each player's first ordinary join. It uses
the existing event clock and sound library. The gates close on the team and the camera
pulls back from the Emperor's eye to reveal him seated. The throne artwork lives in
`src/assets/Limited_Events/emperor_throne.png` (Roblox 110694276651960). Both the throne
reveal and title use `src/assets/Limited_Events/emperor_court.png` (Roblox 97785242316552).
The Emperor charges and fires from his throne. EmperorFilm follows the star to Earth
and cuts on contact without an explosion. The cutscene uses its own Earth artwork
in `src/assets/Limited_Events/emperor_earth.png` (Roblox 133271341750650) so the oceans,
continents and clouds keep their colors without changing Galaxus's ability.
The comet crosses from upper right to lower left against a centered nebula with extra
room for the pan and camera shake. The same sprite, flare and three layers of trail
continue on that diagonal above the team until the slam. The diamond and overhead
seal are absent from this shot. The Emperor stays out of the landing frame.
The closing card reads
`LIMITED EVENT DOOMSDAY - EMPEROR GOD EDITION` across three lines.
The rotating seal and both lightning arcs render above the throne and below the star.
Run the client check after changing the throne art to verify the launch point and layer order.

The Last Decree marks four slots on a cinematic copy of the event board. A brand-new player
doesn't get the film: the welcome and the first mission come first, and it plays on their next
join (owner, 2026-12-26). With no team to show (PlayPreview on a new save), the opening and landing
use Thunder Hero, Stretchy Hero, Shield Hero and Winged Hero. After recruits, both shots use the player's equipped team with
its skins, ascensions and any open slots. Pending tutorial tips wait for the intro to close.
On a slow join the screen can stay black with SKIP available for up to 2.5 seconds
while the set and equipped team load. If a texture fails or times out,
the intro closes without marking it seen and a later visit can try again.
Idle reconnects skip the film. Starting playback sets `doom.introSeen` for the current
`DoomTokens.RUN` so skipping or leaving on the title counts. The daily reset keeps it.

The film has 15 seconds of animation and an untimed pause on the final card.
SKIP, Space and gamepad B dismiss it before that pause.
The throne shot runs from 1.28 to 7.04 seconds. The camera pushes in as the star gathers
over the palm at 3.93 seconds, then pulls back for the launch at 6.72. The closing card
begins at 10.17 seconds. DOOMSDAY appears at 10.73 on the orchestral hit. The lettering
settles by 11.69. At 14 seconds SKIP gives way to a continue prompt. The card stays up
until a click or tap anywhere, Enter or gamepad A. The score ends once while waiting.
Confirmation plays the last second of the fade. Game audio resumes on skip or completion.
The Earth contact at
8.10 cuts directly to the beam travel shot. The travel shot holds to 9.18, then the team impact
begins on the diagonal entry path. The slam lands at 9.52 seconds.

The original score lives in `src/assets/Limited_Events/EmperorDecree.ogg` (Roblox
128572146307770). EmperorIntro uses EmperorFilm.beat for the sound cues. SoundPlayer
silences regular music while the score plays through the player's MUSIC and MASTER
controls. A late score joins at the current film time until the title hit. The screen
owns the score and releases it on skip or completion. Studio previews use the running
client's mixer through a local BindableFunction.
The player's flash, shake and volume settings apply. The battle continues underneath.
In PlayerDataConfig, `STUDIO_PREVIEW_EMPEROR_INTRO = true` previews the movie on every
Studio Play regardless of dates or prior views, without acknowledging it. Set it to
false to exercise the normal event rules. `STUDIO_NEW_PLAYER` with `STUDIO_TEST_SAVE`
uses the placeholder team. To replay manually during Play, use the Client command bar.

```luau
require(game.Players.LocalPlayer.PlayerScripts.Client.UI.EmperorIntro).preview()
```

Run `tools/events/verify_emperor_intro.luau` on both Client and Server during Play.
In the interactive preview, wait past 15 seconds and check that the title remains visible
with no SKIP button. Click away from the prompt and check the fade and music return.

## Batches

One batch a session. Each is tested in Studio before the next.

| Batch | What | Done when |
|---|---|---|
| EG1 | **The art:** the skin's and the boss's cuts, the gold ultimate pieces, the five gear icons, the arena, the PLAY card | Everything on `SpriteSheets`, seen in Studio |
| EG2 | **The skin:** save, the 35%, SKINS on his page, the look everywhere, Doom's Judgement in gold | He's exactly 35% stronger on test saves, and white and gold on every screen |
| EG3 | **The banner:** the Divine list and multiplier, the odds page, the one-hero showcase, the event dates | A test of a few million recruits matches the table above |
| EG4 | **The fight:** the kit, the difficulties, the pay, the gear, the hero drop | Headless wins at each power; all three parts play in every fight; his danger within 15% of the other bosses |
| EG5 | **The menus:** the PLAY card, the event screen, parties, results, the SHOP's LIMITED tab | Playable from PLAY; the shop shows both, not on sale yet |
| EG6 | **The scenes:** Tribute, Emperor's Verdict, The Four Seals and Last Decree, new, Doom's Judgement aimed at the team, and the two switches | One video each |
| EG7 | **Release:** the products on Roblox (owner's yes), test purchases, the dates, the whole check | The owner publishes |
| EG8 | **Doom Tokens:** the daily quests, the TOKEN SHOP, the Doom Crystals and the packs for Robux | A player who does everything can buy the skin on the last day, and one who misses a day can't |

The banner alone needs only EG1 and EG3, so it can go live before the rest if the owner wants it on
2026-12-27.

**The 28 new heroes** were merged with this event on 2026-12-25 (57c54f7). All the event's check scripts pass on the
merged game: odds 2,165, fight 1,149, skin 445, menus 325, art 271, scenes 195 ("pieces"), receipts 121, SUPER LUCK
117 and PLAY 45.

## Status

| Batch | Status |
|---|---|
| Event intro | Verified new-player preview, Continue, Skip, returning-player lineup and event acknowledgement in main Studio. Client checks and 10 server checks passed. Preview enabled, place unpublished. Physical touch, gamepad and live persistence untested. |
| Design | 2026-12-24: the owner's idea and answers in, and the fight in three parts (50% and 25%) approved; the open points above wait for the owner |
| Spelling | done 2026-12-24: Dr Demise in the game, the docs and the art's file names; Selene, StyLua and the Rojo build pass, and no screen in a Studio playtest says Demice |
| EG1 | done 2026-12-24: 55 images uploaded (one replaced after the mock), 271 checks pass in Studio, seen in a mock battle and a mock PLAY card. Not committed |
| EG3 | done 2026-12-24, with the proposed dates: 1,725 checks pass in Studio, with 4 million recruits on each tier with and without 2x luck; Standard's odds and the ASGARDIAN RIVALS page are unchanged; seen at desktop and two phone sizes, before and after the start, with AUTO RECRUIT over the switch and the end. Not tested: a published server, two players, a real touch screen. Not committed |
| EG2 | done 2026-12-24, not published: the skin works in every mode and on every screen checked; nothing sells it yet (EG5). Two real clients, touch and a live save aren't tested |
| EG4 | done 2026-12-24, not published: 958 checks pass in Studio; AUTO wins 12 of 12, 12 of 12 and 4 of 12 fights at the three recommended powers (the check's Nightmare squad also beats the raid bosses in only 28 of 64), and every won fight plays all three parts. Seen in Studio on his arena. No menu starts him yet (EG5). Two real clients, touch and a live server aren't tested |
| EG5 | done 2026-12-24, not published: playable from PLAY, solo and in a party (with stand-ins); the shop shows both, not on sale. 170 menu, 103 receipt and 21 PLAY checks pass in Studio, and the earlier event, raid and shop checks still do. Seen at desktop size and in phone-sized frames. Two real clients, touch, a live server and real purchases aren't tested |
| EG6 | done 2026-12-25, not published: every scene in its section above. 195 scene checks pass in Studio, and 53 on the real battle screen through a whole fight; the seven earlier event checks still pass. One video a scene, and the whole fight at 2x at desktop and phone size (a phone-sized frame). A real phone, two clients and a live server aren't tested. Not committed |
| SUPER LUCK | done 2026-12-25, not published: the fourth difficulty, its 3 daily fights and the R$ 49 refill (its product exists, off sale), and the event off PLAY. In Studio 117 SUPER LUCK, 45 PLAY, 325 menu and 121 receipt checks pass, and the fight, raid and party checks still do. Seen at desktop and phone size. A real purchase, two clients and a live server aren't tested. Not committed |
| EG7 | started 2026-12-25: the nine products are on Roblox, off sale, and their ids are in `EventOffers.luau` and `DoomTokens.luau` (the token packs). The menu check now expects those ids (325), receipts (121) and SUPER LUCK (117) pass with them, and the shop and the refill show their prices in a playtest. 2026-12-26: both `TEMP_EventLive` scripts are deleted, every script in Studio matches the repo and the place is saved (version 1231), and the nine prices on Roblox match the game. All nine were put on sale the same day, on the owner's yes. Left: the owner checking in the Creator Hub that they're Unlisted, test purchases, and publishing and updating the servers by hand at 2026-12-27 00:00 UTC |
| EG8 | done 2026-12-25, not published, and the token packs are on Roblox but off sale (a tap reaches Roblox's "not currently for sale"): the quests, the TOKEN SHOP, the Doom Crystals and the packs' screen. In Studio 751 Doom Token, 144 receipt, 325 menu, 117 SUPER LUCK, 1,149 fight, 445 skin, 45 PLAY, 271 art, 195 scene and 2,165 banner checks pass, and the raid, raid party, VIP, story pay, recruit and trade tests. Seen at desktop and phone size: claiming, buying, the skin moment, opening ten, too few tokens, a restricted region, and a won fight's +10. The code review found no important issues. The owner's changes of 2026-12-25 (no RECRUIT and SHOP, EMPEROR GOD SKIN on QUESTS, the new prices) are in: the 751, 325 and 144 checks pass with them, and FIGHT, QUESTS, the packs and Dr Demise's banner were seen on screen at desktop size. Dr Demise's product is R$ 3,999 on Roblox. 2026-12-27: Arena Tickets and the Pet Eggs are in, 850 checks pass, and the shop, the crystals, opening ten and buying both were seen at desktop size and on the smallest phone. Not tested: a real phone, two real clients, a live server, real purchases |
