# The HERO PASS

One paid pass outside every game mode: the second tab of the ROUTINES window (`ROUTINES.md`), where its card in SHOP >
GAMEPASSES leads too. The first one is Masteros's. Built 2026-12-30.

## What the owner decided (2026-12-30)

- "I want a normal gamepass aswell. not related to any game modes. Here is where we introduce masteros, paid to get
  him + skin."
- **R$ 999** ("the hero pass new price is actually 999 robux"; it was R$ 599 for a day, never on sale).
- **Only paid.** There is no free row ("actually, no free battlepass. Only paid"; the first idea was a Mythic for those
  who don't pay).
- **Masteros comes the moment it's bought, his skin Trophy King with the last tier.**
- **Masteros comes only from the pass, and then from recruits too.** "We need a way to make him +5 aswell, maybe [...]
  after you get the pass. hes also unlockable in recruit": once a player buys it, he's one of the Secrets on their
  banners, for good. For everybody else he's on none.
- **The pass gives him once,** the moment it's bought: "only give them 1 copy, the rest they still have to recruit". No tier
  has another copy (tiers 10 and 20 had one for a day, never published).
- **It isn't in MORE** ("remove the pass menu from more"). Later that day it became a tab of ROUTINES ("Here is also where we
  fit masteros. in seperate tab"), and the shop's card opens it there. The red dot for a tier that waits is on that tab,
  the SHOP tile, the GAMEPASSES tab and the card.
- **"Playing routines gives pass xp".**
- **Masteros can be previewed:** "when clicking him it needs to be previewable".
- "Can we up the visuals and make it more unique": the look below is Claude's proposal for that.

## How it works

The numbers are in `Features/HeroPass/HeroPassConfig.luau`. The points, the tiers' rewards and "no end date" are Claude's
proposals.

- **Points come from ROUTINES and from the daily and weekly quests** (REWARDS > QUESTS), the moment a step or a quest is
  done, not when it's claimed:

| What | Points |
| --- | --- |
| A step of the day's routine, the extra ones too | 30 |
| A daily quest | 20 |
| All five of the day | 20 more |
| A weekly quest | 60 |
| All three of the week | 60 more |

- **A tier is 240 points,** which is a day's routine. All 30 take 30 days of the routine alone, or 19 with every quest as
  well. (It was 120 before ROUTINES, never published.)
- **Everybody gets the points, also before buying.** Buying it opens every tier reached so far at once, and the page says
  how many that is.
- **The 30 tiers give, in all:** 1,000,000 gems, 20,000 ore, 750 emblem tokens, 70 large scrolls, 40 mythic tokens
  (every fifth tier) and Trophy King (tier 30). There are no Infinity Gems in it.
- **Nothing in it is rolled,** and all of it is on the page before it's bought, so it isn't a paid random item.
- **Heroes and skins come sealed,** in BAG > HEROES. Like any other copy there, they can be sold in the Auction House for
  gems (`AUCTION_HOUSE.md`). That's the one way to Masteros without the pass: somebody who has it sells a copy.
- **In recruits,** he shares the Secrets' chance with the others, so with the pass each Secret is an eighth of it instead
  of a seventh, and the odds page shows the player's own odds. The save keeps every pass ever bought (`bought`), so a
  next pass doesn't take him off the banners again. All five grades to +5 come from recruits (one in 400,000 gem
  recruits, one in 8,000 Infinity ones) or the Auction House.
- **It has no end date.** It's on sale until another pass follows it in `HeroPassConfig.PASSES`.
- It's a developer product, not a Roblox game pass, so that each next pass can be bought too. It counts for the VIP
  levels and seasons like every other purchase. A receipt that comes twice is paid back as 999 Infinity Gems, one a Robux.

## The look

Masteros's trophy hall, over the whole window: the dead city behind the great window, his banners, what he took from the
heroes on the walls, gamma fire in two bowls and sparks in the air. `HeroPassMenu.luau` measures everything in the art's own
pixels (186 from top to bottom), so it's as sharp on a phone.

- **Masteros and Trophy King** stand on daises left and right. A tap on either opens the recruits' preview window
  (`HeroPreviewModal`): his stats at level 1 and 100 and his abilities, for Trophy King with the skin's art, name and
  25%. A tap on tier 30 shows Trophy King too, until he can be claimed.
- **The dial** between them is the pass itself: 24 studs and the six stones of his gauntlet are the 30 tiers, clockwise from
  the top. Every fifth tier lights a stone, and each stretch has its stone's color, also on the stands below.
- **The road** has the rewards on stone stands, a bigger one with gold for every fifth tier. As far as the player got it
  burns green, with his fist at the front. When the page opens, the fist runs there from the start and the stones light up
  as it passes.
- **A reward** is lit once its tier is reached: with a small lock until the pass is bought, floating in a beam of light
  while it waits, dimmed with a check once it's claimed (it goes off in a gamma burst). One that isn't reached stands there in full color, without a light.
- The page's messages come where the two lines under the button are.
- **The shop's card** has the hall and the badge: the dial with all its stones and Masteros in it.

The art is `tools/ui/render_hero_pass_hall.py` (Blender, without a window) and `tools/ui/make_hero_pass_art.py` (the pixel
art, and a preview in `build/hero_pass/preview.png`); its ids are in `UiIcons.HeroPass`. The stones, the fist, the burst and
the sparks are Masteros's own ultimate art.

## Where it is

| What | File |
| --- | --- |
| The numbers and the passes | `Features/HeroPass/HeroPassConfig.luau` |
| Points, tiers, the save's shape | `Features/HeroPass/HeroPassRules.luau` |
| Buying, claiming, the next pass | `Server/HeroPass/HeroPassProgress.luau` |
| Points from the quests and the routine | `Server/Rewards/RewardsProgress.luau` (`track`), `Server/Routines/RoutinesProgress.luau` |
| The receipt | `Server/Shop/ShopService.luau` (`buyHeroPass`, `grantHeroPass`) |
| The page | `Client/Shop/HeroPassMenu.luau`, a tab of `Client/Routines/RoutinesMenu.luau`, which `BattleView.luau` also opens from the first card in SHOP > GAMEPASSES |
| Him in recruits | `HeroPassRules.opened`, the `opened` of `Features/Summon/SummonOdds.luau`, `Server/Summon/Summoning.luau` |
| The card's look | `Client/Shop/HeroPassLook.luau` |
| The art | `tools/ui/make_hero_pass_art.py`, `tools/ui/render_hero_pass_hall.py` |
| The product's icon | `tools/ui/make_hero_pass_icon.py`, with the ticket from `tools/ui/make_more_icons.py` |
| The checks | `tools/tests/HeroPass_Test.luau`, part 15 of `tools/events/verify_emperor_god_receipts.luau` |

To try it in a playtest: admin mode, then the Admin remote with `"HeroPass", points` and `"HeroPassBuy"` (on and off).

## A next pass

1. Add it at the end of `PASSES` with a new `id`, its hero, skin, price, tiers and its own product. Never change an older
   one's `id` or product: saves and late receipts name them.
2. Give the hero `elsewhere` in `HeroDefinitions.luau` and the skin `from` and `found` in `SkinDefinitions.luau`.
3. **Decide first what happens to who hasn't finished the old one.** As it is, the switch pays them every tier they had
   reached, their points start at 0, and the old pass's other tiers (its skin too) are gone. With no end date shown, give
   players a warning in the game well before that.
4. Change `SKIN`, `RING` and `OUT` in `tools/ui/make_hero_pass_icon.py`.
5. Give it a look of its own: the hall, the six stones (`CHAPTERS` in `HeroPassMenu.luau`), the fist, the burst and the
   sparks are Masteros's. The dial and the colors expect 30 tiers in six stretches of five.

## Status

| Step | Status |
| --- | --- |
| Points, tiers, buying, claiming, the save | Done; `HeroPass_Test` 9/9 and the receipts' check pass (2026-12-30) |
| The window, its card and red dots in the shop, the two previews | Done; taken out of MORE, every button tried in Studio on a computer, the previews on a small phone too (2026-12-30) |
| Moved into ROUTINES as its second tab, with points for each step | Done; `HeroPass_Test` 9/9 with the 240 points a tier, opened from ROUTINES and from the shop's card, on a computer and a small phone (2026-12-30) |
| The trophy hall look | Done; every state looked at in Studio on a computer, the main ones on a small phone (2026-12-30) |
| Masteros on the banners only with the pass | Done; `Summoning_Test` 41/41, and the odds page looked at with and without it |
| The product on Roblox | Made 2026-12-30 with the owner's yes, through Open Cloud: "Hero Pass: Masteros", 3756307205, on sale at R$ 999, with the icon from `src/assets/HeroPass/product_icons`. It can't be deleted. A new price is changed on Roblox and in `HeroPassConfig`. Keep it Unlisted |
| A real purchase | Not tried: Roblox's Buy window doesn't open in Studio |
