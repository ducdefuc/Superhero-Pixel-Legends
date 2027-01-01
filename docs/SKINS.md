# Skins: the SHOP's SKINS tab and the weekly bundle

The owner's request (2026-12-27): more skins at R$ 499 each, a permanent SKINS tab in the shop, and a new
rotating bundle at R$ 1,199 that gives the same as the Emperor God bundle but with a new skin, right after it.
The first seven are for the seven Secret heroes, from the owner's own sheets. All are sold, and one is the arena's too
(below). The Emperor God's skin, and how
skins work in general (sealed copies, wearing, the bonus), is in `docs/EMPEROR_GOD.md`, "The skin".

## The owner's answers (2026-12-27)

1. **The bundle's skin changes every week,** in a fixed order that repeats, with a countdown on the banner.
2. **Each skin makes its hero 25% stronger,** like the Emperor God's.
3. **LIMITED stays open after the event,** with just the weekly bundle in it.
4. **The seven names** are the owner's, and Claude was to choose one skin for the arena. Claude chose Slayer of Gods:
   the name fits a CHALLENGER's reward, and the other six are likelier to sell.
5. **Slayer of Gods is sold too** (2026-12-28: "make slayer of gods sold in the shop aswell"), for R$ 499 like the
   others and as a gift. Until then it was only in the arena (Claude's choice). It has no weekly bundle, so the weeks
   stay as they were (Claude's choice).

## The skins

In the order SKINS shows them, which is also the order of the weeks. `name` in `SkinDefinitions` is free to change, but
never the ids: saves keep them.

| Week | Skin | Hero | Id | From (00:00 UTC), and every 6 weeks after |
|---|---|---|---|---|
| 1 | Scarlet Hex | Red Witch | `RedWitchSecret` | 27 December 2026 |
| 2 | Magnet X | Professor Magnet | `ProfessorMagnetSecret` | 3 January 2027 |
| 3 | Mega Crisis | Crisis | `CrisisSecret` | 10 January 2027 |
| 4 | Crimson Beast | Saber | `SaberSecret` | 17 January 2027 |
| 5 | Ace Field | Invisible Hero | `InvisibleHeroSecret` | 24 January 2027 |
| 6 | Spectral Oracle | Oracle | `OracleSecret` | 31 January 2027 |

**No week, and in the arena too:** Slayer of Gods (God Killer, `GodKillerSecret`). It's the seventh in SKINS, and
CHALLENGER's reward in season 1 (`ArenaConfig.SKINS`, `docs/ARENA.md`). It comes as a sealed copy from both, so it can be traded.

Each is a full look: idle, attack, ultimate, hit and death poses, its own hit effect, and every piece of its
hero's ultimate in its colors.

Crimson Beast's slashes, aura and swords are black, gold and steel since 2026-12-28, for a rating with no blood
(`Superhero-Pixel-Legends-old-art/README.md`, the folder next to this one). His clothes stay red. Scarlet Hex's hits
are orange explosions since the same day; her magic and symbols stay scarlet.

## The New Year skins (2026-12-31)

Twenty-one skins, one for every Mythic hero, all sent on the same day, from the owner's own sheets (`src/assets/Skins/new_year/`). **The owner's answers:** R$ 299 each;
the event ends 7 January 2027. **How players get them:** in the New Year event's own window, bought or, nearly impossibly, from a
firework (`docs/NEW_YEAR_EVENT.md`, with their products). They aren't in the SHOP.

**The twenty-second is Happy New Homan** (`HappyHoganNewYear`), for the event's own LIMITED hero, Happy Homan (`HappyHogan`):
R$ 499, or in his bundle. He doesn't ascend, so it has one sheet. In it he throws fireworks and firecrackers instead of burgers
(`docs/NEW_SECRETS.md`). The champagne on its sheet isn't used (owner). The rest of this section is about the other 21.

**Look at the outfit before every upload.** On 2026-12-31 Roblox gave the owner's account a warning for sexual content over
Jean Gravy's, in the strapless dress it was first drawn in, while its pictures were being uploaded. The owner drew her a
new one with a high collar: that's `jean_gravy.webp` now, cut as it is, and the first drawing isn't in the repo any
more. **Never cut or upload `hellene.webp` or `storm_mutant.webp` themselves,** only their `_covered.png`. The owner
looked at all of them after that ("upload all, they all pass"), and every picture is up since the same day.

- **Two dresses are covered up:** `tools/skins/cover_new_year.py` writes `<sheet>_covered.png` from the owner's own
  sheet, which stays as it was. Hellene and Storm Mutant lost the neckline and the skirt's slit (Claude's choice; the
  owner: "the rest is good now with your fixes").
- **Two sheets each.** These are the first skins for heroes that ascend, so besides `<id>` each has `<id>_A`: the same
  poses with the ascended ultimate's pieces. `HeroArt.id` picks it.
- **Pieces the sheets lack** are recolored from the hero's own: `tools/skins/make_new_year_pieces.py`.
- **Shades, tints and hand positions** in the scenes' code: `Client/Battle/SkinLooks.luau`. A scene's later stages know
  the skin too (`FighterScene.Later.skin`, in battles and in duels).
- **A skin without its art stays out of sight:** the SKINS window only lists skins whose art is up (`HeroArt.skins`).
- **Names and colors** are Claude's proposals. All are 25% stronger, like the others.

| Skin | Hero | Id |
|---|---|---|
| Midnight Smash | Angry Hero | `AngryHeroNewYear` |
| Golden Phoenix | Jean Gravy | `JeanGravyNewYear` |
| Countdown Machine | Mad Robot | `MadRobotNewYear` |
| Golden Comet | Metal Surfer | `MetalSurferNewYear` |
| Midnight Thunder | Thunder Hero | `ThunderHeroNewYear` |
| Twelfth Hour | Sorcerer Hero | `SorcererHeroNewYear` |
| Burning Midnight | Skull Rider | `SkullRiderNewYear` |
| First Light | Quantum Light | `QuantumLightNewYear` |
| Firework Storm | Storm Mutant | `StormMutantNewYear` |
| Golden Mind | Mind Professor | `MindProfessorNewYear` |
| Midnight Queen | Hellene | `HelleneNewYear` |
| Golden Gala | Ring Hero | `RingHeroNewYear` |
| Last Second | Conqueror | `ConquerorNewYear` |
| Black Tie Unit | Senti Robot | `SentiRobotNewYear` |
| Ring It In | Canto | `CantoHeroNewYear` |
| Golden Hour | Living Beam | `LivingBeamHeroNewYear` |
| Party Crasher | Wonder Skroll | `WonderSkrollHeroNewYear` |
| Big Bash | Abom | `AbomHeroNewYear` |
| Short Fuse | Red Angry Hero | `RedAngryHeroHeroNewYear` |
| Grand Toast | Exudos | `ExudosHeroNewYear` |
| Crystal Countdown | Mole Guy & Gaginto | `MoleGuyGagintoHeroNewYear` |

## What's sold

- **A skin: R$ 499,** always, in SKINS. It can be bought as a GIFT.
- **The weekly bundle: R$ 1,199,** in LIMITED: that week's skin, 15,000 Infinity Gems, 150,000 gems, 30,000 ore and
  500 emblem tokens. No gift, like the Emperor God's.
- Both are never refused to someone who has the skin: every one is another sealed copy, to trade or auction.
- **No lines about having it** (owner, 2026-12-28: "remove these type descriptions everywhere for the skins, even in
  bundle, also everything about owned and in bag. Display the price always"): the banners have no line over BUY, and
  the cards under them always show the price. The same goes for the event's TOKEN SHOP and Doom Crystals. So nothing
  warns a player without the hero any more: the banner says FOR whom the skin is, and the skin waits in the BAG. Only
  after getting one does the screen say where it is (IT'S IN YOUR BAG).
- They count as VIP XP at their price.
- **The six bundles are six products,** so a receipt gives the skin that was on the banner, even when the week
  turned before it was paid. The server refuses another week's bundle.
- **GET SKIN** (owner, 2026-12-28): in the SKINS window on a hero's page, a skin the player doesn't have no longer says
  LOCKED. The button opens the SHOP on that skin's banner. LOCKED stays on a skin the shop doesn't sell: the Emperor
  God's once its event is over.
- **NEW SKINS!** (owner, 2026-12-28): an animated red tag (`Client/UI/HopTag`) on the battle screen's SHOP tile and on
  the shop's SKINS tab, always there. The tile's red dot (a VIP reward waits) moved to its left corner to make room.
- **SKINS is right after LIMITED** (owner, 2026-12-28), and LIMITED's tab has the same kind of tag with the time left:
  the event's while one runs, else the weekly bundle's (`EventOffers.limitedLeft`).

## How it's built

- **The skins:** `Features/Skins/SkinDefinitions`. **What's sold, the prices and the weeks:**
  `Features/Shop/EventOffers` (`SKINS`, `SKIN_PRICE`, `BUNDLE_PRICE`, `FIRST_WEEK`, `WEEK`). `turn(now)` says whose
  week it is, `inTab(tab, now)` what a tab shows, `refusal` who may buy.
- **How each looks in the shop, and when it's unlocked:** `Client/Shop/OfferLooks` (place, light, colors, ring, rows).
  `OfferBanner` draws a banner for both tabs, `EventPage` is LIMITED and `SkinsPage` is SKINS. The cards under SKINS'
  banner are it in small, from the same look (owner, 2026-12-28: "the cards below can look better"), so a new skin
  gets its card from `OfferLooks` too.
  `CrystalScene.skin` is the unlock screen.
- **Colors that are in a scene's code:** `SKIN_LOOKS` in `RadiantAegis.luau` (Oracle) and `SurvivalOfTheFittest.luau`
  (Crisis). The other five scenes take all their colors from the pieces.
- **The art:** the sheets are `src/assets/Skins/*_skin.png`. They came on solid black, so `tools/sprites/unblack.py`
  gave them their transparency back. Oracle's sheet lacks four pieces of his ultimate:
  `tools/skins/make_oracle_pieces.py` recolors them from his gold ones (`oracle_pieces.png`). Red Witch, Professor
  Magnet and the Invisible Hero share a few pieces with their own look that have the right color already
  (`SHARED` in `verify_skins.luau`).

## Adding a skin

1. Its sheet: an entry in `tools/sprites/heroes.json`, cut, uploaded and written like a hero's
   (`tools/sprites/README.md`), with every ultimate piece its hero has.
2. An entry in `SkinDefinitions`, a line in `EventOffers`' `SKINS`, and a look in `OfferLooks`.
3. Its scene's `SKIN_LOOKS`, if the ultimate has colors in its code, or a line in `SkinLooks.luau` for a shade, a tint or
   where its hands are. A hero that ascends needs a second sheet, `<id>_A`, with the ascended ultimate's pieces.
4. `verify_skins.luau`: its hero in `HEROES`. **A new bundle changes the rotation:** the turn is counted from
   `FIRST_WEEK`, so with a seventh bundle other weeks fall on other skins. Move `FIRST_WEEK` so that the running week
   keeps its skin. A line in `SKINS` without a `bundleProductId` leaves the weeks alone. The row under the banner in
   SKINS scrolls once there are more than seven, and nothing scrolls it to the picked one yet.
5. Its three products on Roblox (skin, gift, bundle), with the owner's yes: products can't be deleted. Their icons:
   a line in `SKINS` in `tools/skins/make_product_icons.py`.

## On Roblox

Made 2026-12-27 with the owner's yes, through Open Cloud (a multipart POST with the icon as `imageFile`), and on sale.
Skins and gifts are R$ 499, bundles R$ 1,199. They can't be deleted.

| Skin | Skin's product | Gift | Bundle |
|---|---|---|---|
| Scarlet Hex | 3753792241 | 3753792707 | 3753793073 |
| Magnet X | 3753792597 | 3753792731 | 3753793089 |
| Mega Crisis | 3753792615 | 3753792762 | 3753793111 |
| Crimson Beast | 3753792643 | 3753792800 | 3753793135 |
| Ace Field | 3753792663 | 3753792832 | 3753793154 |
| Spectral Oracle | 3753792679 | 3753792854 | 3753793182 |
| Slayer of Gods (made 2026-12-28) | 3754200150 | 3754200223 | none |

- **Icons:** `tools/skins/make_product_icons.py` draws them into `src/assets/Skins/product_icons/`.
- **Unlisted:** Open Cloud neither sets nor shows it (`docs/EMPEROR_GOD.md`, "On Roblox"). All older products made this
  way started Unlisted; the switch is in the Creator Hub. Keep them so: a Listed bundle could be bought outside the
  game, in another skin's week.
- **A new price** is changed in both places: the product on Roblox and `SKIN_PRICE` or `BUNDLE_PRICE`.

When it's published, old servers don't know the new skins: shut them down, so that nobody carries one there.

## Checks

In a playtest, on the Server: `tools/shop/verify_skins.luau` (the art, what's sold, 61 weeks of the rotation to the
second, who may buy, using, wearing, trading and loading, and that the arena's is in SKINS too but in no bundle), `tools/events/verify_emperor_god_receipts.luau` (the real
`ShopService` with pretend products: the weekly bundle, last week's receipt, a skin and its gift) and
`tools/events/verify_emperor_god_menus.luau` (what LIMITED shows during and after the event).

## Status

| What | State |
|---|---|
| The seven skins, SKINS, the weekly bundle, the unlock screens, the arena's skin | Built 2026-12-27 and tested in Studio the same day. All checks above pass, and so do the Emperor God's, Doom Tokens', pass upgrades', Trade, Auction and Summoning tests. Seen on screen: all seven banners, every ultimate in its skin, the week turning and the event ending with the shop open, the BAG, unlocking one, the SKINS window on a hero's page, all unlock screens, and both tabs on a small phone. The running server refused broken requests and another week's bundle. In the arena: its RANKS page with the skin, claiming it on CHALLENGER, and the copy in the BAG |
| The 18 products on Roblox | Made 2026-12-27. All 67 passes and products of the game were compared with Roblox: same price, on sale, the right name. In Studio, two test purchases through Roblox's own window: Scarlet Hex (a copy in the BAG) and its bundle (a second copy, 15,000 Infinity Gems, 150,000 gems). Another week's bundle is refused |
| The whole update before publishing | 2026-12-27: all 21 `_Test` scripts (251 tests) and all 42 `verify` scripts pass, but for `verify_rarity`'s 12 old misses (`docs/NEW_HEROES.md`). All 160 new images are through moderation |
| GET SKIN, the tags, SKINS after LIMITED, the new cards, no owned or bag lines | Built 2026-12-28 and tested in Studio the same day: the changed verify scripts pass (`verify_skins` 2138 checks). Seen on screen: GET SKIN opening the shop on that skin, the tags on SHOP, LIMITED and SKINS, the new cards, and the token shop's skin bought twice (two copies in the BAG). Not seen on a phone-sized screen |
| Slayer of Gods in SKINS | Built 2026-12-28, live in version 1645 (2026-12-31) at the latest. `verify_skins` (2,172 checks), the receipts (204) and the event's menus (405) pass in Studio. Seen: GET SKIN on God Killer opening the shop on it, seven cards at desktop size and on the smallest phone, a copy in the BAG, and the arena's RANKS as before |
| The New Year skins | All twenty-one cut, coded and uploaded 2026-12-31. `verify_skins` (3,065 checks) passes in Studio. All 42 ultimates ran in the TEST LAB with the skins' shades and hand positions before the upload; with their own pictures all 21 fought in Infinite with AUTO on, without an error. All 42 ultimates, normal and ascended, were then filmed with the final pictures and looked at one by one: nothing missing or off. None was tried in a duel. Sold in the New Year event (`docs/NEW_YEAR_EVENT.md`). Happy New Homan came the same day: `verify_skins` passes with him (3,070 checks), and his ultimate was filmed and looked at |
| Not tested | A purchase with real Robux, and a gift, trade or auction of one between two players on screen |
