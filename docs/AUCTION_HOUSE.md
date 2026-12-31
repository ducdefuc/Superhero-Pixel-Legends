# Auction House: the spec

The owner's Auction House (2026-12-17): players put up what they can trade, others bid gems, and
the top bid takes it when the time the seller picked is up (15 minutes to 12 hours). Every server of the game shares one auction house. This file
is the spec: what's decided, Claude's proposals (marked **proposal**), the screens, how it's built,
the batches and what's still open. The numbers will live in `Features/Auction/AuctionConfig.luau`.

`PLAN.md` ("Other players", "Auction house") had the first sketch. This file replaces it (see
"Changed from PLAN.md's sketch" at the end).

## Decided (owner, 2026-12-17)

1. **Locked until player level 30.**
2. **Only tradeable things can be auctioned**, by the same rules trading will use ("What can be
   auctioned" below).
3. **The seller picks how long an auction lasts:** 15 minutes, 30 minutes, 1 hour, 6 hours or 12 hours, from the
   moment it's listed (owner, 2026-12-31: "12hour is hella long"; every auction was 12 hours since 2026-12-30, and 30
   minutes before that). One listed before the change keeps its old end.
4. **One listing slot for everyone.** More are bought one at a time for **R$ 50 each** (see
   "Extra slots").
5. **Seven tabs:** AUCTIONS, CURRENT BIDS, SELL, MY LISTINGS, MAIL, LOGS, HOW TO.
6. **Every auction row shows** the name, type, quantity where applicable, who listed it, the time left, the current
   bid, how many bids it has, and a BID button.
7. **BID opens its own screen** with a field for any amount and a RAISE 10% button.
8. **AUCTIONS has** a search field (by name), a filter (ALL, GEAR, HEROES, PETS, ITEMS) and a
   REFRESH button. **SELL has** the same filter, a quantity counter for things that stack, a
   starting-price field and a 1 GEM button for a quick auction.
9. **Won auctions and sales go to MAIL** and are claimed by hand.
10. **LOGS** lists the player's auction events. **HOW TO** shows every rule.

### The owner's answers (2026-12-17)

1. **Extra slots:** +1 slot for R$ 50 each.
2. **A 5% house cut** on every sale.
3. **Outbid refunds:** "whatever is easiest to handle". Claude picked **straight back to the
   player's gems**: there's no claim step, and nothing piles up in MAIL. The refund travels the same
   way as any delivery either way.
4. **The minimum raise stays at 5%.** The last-minute extension is **30 seconds**.
5. **All loot bags can be auctioned.**

### The owner's answers, second round (2026-12-17)

From Claude's check for gaps:

1. **Closed where Roblox doesn't allow trading** (`IsPaidItemTradingAllowed`, "Rules and safety").
2. **A cap on live auctions.** The owner asked for a good number. Claude's first pick, 100, was
   replaced in the third round by a cap that grows with players.
3. **Bids can't be taken back.**
4. **Hero copies won at auction can be listed again** ("they're like a consumable").
5. **RELIST** on an UNSOLD entry in MAIL.
6. **A notification when you win or sell** while you're in the game. Claude read "notifications
   are enough" as a short toast, nothing more.
7. **Auctions end on the clock**, whether or not a server is running ("just have it work like
   realistic").
8. **Fine as they are, nothing added:** VIP's daily gems reaching the auction house, alt accounts
   moving gems between themselves (the 5% cut taxes it), AUTO SELL and won gear, Roblox's
   data-erasure requests, and extra support logs and admin tools.
9. **Not wanted:** a LAST SOLD FOR price, more sort orders and a rarity filter, auction
   achievements.

### The owner's answers, third round (2026-12-17)

The owner asked how a similar game holds 3,000 auctions. The answer is Roblox's MemoryStore
allowance, which grows with every player online, plus small listings and pages. The owner chose:

1. **The cap grows with players, up to 3,000:** 200 + 5 for every player online in the game
   (Claude's numbers, "The quotas").
2. **AUCTIONS always shows pages**, at any size ("we should probably have paging anyways").

## What can be auctioned

This follows `PLAN.md`'s trading rules ("Trading: Legendary and better gear, pets, eggs and guild
loot bags can be traded; heroes can't") and the Secret+ hero items (2026-12-16: only unopened,
copies are tradeable). The check lives in one shared module (`Tradeable.luau`), so player
trading uses the same rules when it's built.

| Filter | What | Stacks | Notes |
|---|---|---|---|
| GEAR | Legendary, Mythic, Secret and Divine pieces | No | Keeps its quality, grade, stats and their rolls, and power-up level. A worn piece is taken off its hero when listed (the confirm says so, **proposal**). A piece waiting on a REFORGE choice can't be listed, nor a locked one until it's unlocked (owner, 2026-12-28: `GEAR_PLAN.md`, "Decided", item 12) |
| HEROES | Unopened Secret and Divine hero copies, and Happy Homan's, who is LIMITED (BAG > HEROES) | No | List one copy at a time. Any copy, however it was pulled (owner, 2026-12-22: no more telling paid copies apart). Copies won at auction can be listed again (owner). Heroes on the roster can never be listed. Unused hero skins are here too, one copy at a time (kind "Skins", 2026-12-27; `EMPEROR_GOD.md`, "The skin is an item"); a used skin can't be listed |
| PETS | Any pet but the equipped one | No | Keeps its quality, grade and stars. The equipped pet can't be listed and doesn't show in SELL (owner, 2026-12-23), and nor does a locked one until it's unlocked (owner, 2026-12-31) |
| ITEMS | Eggs and every loot bag, unopened | Yes | The World Boss's three bags and the guilds' Silent King's Bag (owner: all loot bags) |
| ITEMS | Unused gamepasses (BAG > MISC) | No | List one copy at a time (kind "Passes", owner, 2026-12-31; `MONETIZATION.md`, "Passes are items"). A used pass and pass upgrades can't be listed |

Never auctioned: gems, Infinity Gems, scrolls, ore, emblem tokens, mythic tokens, Lucky Recruits, Arena Tickets,
crafting materials, CELESTIAL SEEDS, bound heroes, emblems. They keep farming worth doing (`PLAN.md`'s list
has none of them).

**Bids are in gems only, never Infinity Gems.** Gems aren't sold for Robux. Some come from
Robux passes (VIP's daily 2,000, 2x Gems), and the owner is fine with that (2026-12-17).

## How it works

### Listing

- In SELL the player picks something, sets the quantity (for things that stack) and a starting
  price, and taps LIST. The 1 GEM button sets the starting price to 1.
- The thing leaves the player's bag the moment it's listed and is held by the auction house until
  the auction ends.
- The auction runs for the time picked in SELL (`AuctionConfig.DURATIONS`; the words come from `AuctionRules.lasts`).
  1 HOUR is picked to begin with (Claude's choice, `DURATION`), and the last pick stays for the next item. The server
  refuses any other time ("PICK HOW LONG IT RUNS"). The clock starts when the listing goes live.
- A stack is sold as one lot: the bid is for all of it.
- A listing takes a slot until it ends. With every slot in use, LIST says "ALL SLOTS IN USE".
- No fee to list (**proposal**).
- **A sale pays a 5% house cut** (owner). The seller gets the winning bid less 5%, with the cut
  rounded down, so a sale under 20 gems pays no cut and a 1 GEM sale still pays 1. The cut leaves
  the game.
- **CANCEL** works only while the auction has no bids (**proposal**). The thing goes to MAIL.
- Starting price: a whole number from 1 to 1,000,000,000 gems (**proposal** for the top).

### Bidding

- The first bid must be at least the starting price.
- Every later bid must beat the top bid by at least 5%, rounded up, and by at least 1 gem
  (owner). It stops 1-gem bidding wars. RAISE 10% fills in the top bid plus 10%, rounded up (the
  starting price if there are no bids yet).
- You can't bid on your own listings, and you can't bid while you're already on top
  (**proposal**). BID then says "YOU'RE ON TOP".
- **Your gems are held while you're on top.** They leave your gem total when you bid. If someone
  outbids you, they come straight back to your gems with a toast ("OUTBID ON GALAXUS'S AXE: 1,200
  GEMS BACK") and a LOGS line, on any server and while you're offline (owner's answer 3). MAIL is
  for wins and sales.
- You can bid on as many auctions as your gems cover.
- **A bid can't be taken back** (owner). The BID screen says so above PLACE BID.
- **Last-minute bids:** a bid with under 30 seconds left pushes the end to 30 seconds after that
  bid (owner), so nobody wins by bidding in the final second. It can happen again on every
  later bid.

### When an auction ends

| Case | The buyer | The seller |
|---|---|---|
| It had bids | Gets the thing in MAIL (WON). The held gems are spent | Gets the winning bid less the 5% cut in MAIL (SOLD) |
| No bids | — | Gets the thing back in MAIL (UNSOLD) |
| Cancelled | — | Gets the thing back in MAIL (CANCELLED) |

Players who are offline still get it: it waits in MAIL for their next visit.

**Auctions end on the clock** (owner). An auction ends at its end time even if no server is
running then, and no bid after that time counts. The first server that runs settles it, from what
the auction held at its end. A player can only look while they're in a server, so they always see
it settled.

### MAIL

- Each entry shows what it is (WON, SOLD, UNSOLD, CANCELLED), its picture, name and quantity or
  gems, and when it came. A SOLD entry shows the winning bid, the cut and what you get
  ("1,000 − 50 CUT = 950"). CLAIM takes one, CLAIM ALL takes them all.
- Gear and pets need room: with the gear bag or pet storage full, CLAIM says "BAG FULL" and the
  entry waits. CLAIM ALL takes everything that fits.
- **RELIST** on an UNSOLD entry (owner) puts it up again for the same time, at the same quantity and
  starting price, if a slot is free. The entry shows both ("START 43 • 1 HOUR"). To change them, CLAIM it and list it
  from SELL. Mail from before sellers could pick a time runs 12 hours again (`AuctionConfig.OLD_DURATION`).
- MAIL never expires (**proposal**).
- A red dot on the MORE tile and the MAIL tab while something waits.
- **A notification** (owner) when one of your auctions sells or you win one while you're in the
  game, on any screen: a short toast ("YOU WON GALAXUS'S AXE: IT'S IN MAIL", "SOLD FOR 950 GEMS:
  IT'S IN MAIL"), like the OUTBID one.

## The screens

One AUCTION HOUSE panel from MORE, in the gold and steel card style of the other menus
(`SuperheroTheme.cardBevel`), with the seven tabs across the top. On a phone the tab bar scrolls
sideways (**proposal**). Below level 30 the MORE tile shows a lock and "REACH LV 30", and tapping
it says so. The tile stops saying COMING SOON.

The time left counts down every second on the client from each auction's end time
(`workspace:GetServerTimeNow()`), so timers stay right between refreshes.

### AUCTIONS

- **Top bar:** SEARCH field (by name, any part, case ignored), the filter (ALL, GEAR, HEROES, PETS,
  ITEMS), REFRESH.
- **One row per auction**, ending soonest first (**proposal**):

  | Column | Shows |
  |---|---|
  | Picture and NAME | In its rarity's color; gear with its grade letter and +level, pets with stars |
  | TYPE | GEAR · WEAPON (the slot), HERO, PET, EGG, LOOT BAG |
  | QTY | Hidden for gear and heroes. Pets show x1. Eggs and loot bags show the stack size. |
  | LISTED BY | The seller's display name |
  | ENDS IN | m:ss, red under 30 seconds |
  | CURRENT BID | The top bid, or the starting price marked START when there are none |
  | BIDS | How many bids it has |
  | BID | Opens the BID screen. Your own listings show YOURS instead. ON TOP when you're the top bidder |

- **Pages** (owner): 20 rows a page (**proposal**), with ◀ PAGE 3 / 41 ▶ under the list. Search
  and the filter go back to page 1. The server sends one page at a time, so a big auction house
  never sends the client thousands of rows.
- Tapping a row's picture shows the thing's details (stats, passive, ability; the same card as
  the BAG) (**proposal**).
- REFRESH has a 3-second cooldown (**proposal**). It sends the page again from the server's copy of
  the list, which is at most a few seconds old ("The server's copy"). The page also refreshes when
  the tab opens and after you bid. An empty list says "NO AUCTIONS RIGHT NOW".

### The BID screen

- The thing's picture, name, type, quantity, seller and time left.
- CURRENT BID and MINIMUM BID (the top bid + 5%, or the starting price).
- An AMOUNT field that takes any whole number, filled with the minimum when it opens.
- RAISE 10%: sets the field to the top bid + 10%.
- YOUR GEMS, and what's left after this bid.
- PLACE BID (with the gem icon and the amount) and CANCEL.
- The server checks the bid again. If someone bid first, the screen shows the new top bid and
  "SOMEONE BID FIRST: TRY AGAIN".

### CURRENT BIDS

Every running auction the player has bid on: the picture, name, your bid, the top bid, ON TOP
(green) or OUTBID (red), the time left, and BID AGAIN on the ones you've lost the lead on. They
leave this tab when the auction ends (the result is in MAIL and LOGS). Empty: "YOU HAVE NO BIDS".

### SELL

- The filter (ALL, GEAR, HEROES, PETS, ITEMS) over a grid of the player's tradeable things only,
  with the line "ONLY TRADEABLE THINGS SHOW HERE. HOW TO LISTS THEM."
- Picking one fills the side panel: the picture, name and details; a QUANTITY counter (−, +, MAX)
  for stacks; a STARTING PRICE field, "5% HOUSE CUT" and the 1 GEM button; AUCTION TIME with its
  five buttons;
  "YOU GET THE WINNING BID LESS A 5% HOUSE CUT"; LIST.
- A worn piece shows "TAKEN OFF AZURE MARVEL WHEN LISTED" above LIST. The equipped pet isn't in the grid.
- With no free slot, LIST says "ALL SLOTS IN USE" and a +1 SLOT button (R$ 50) buys one.

### MY LISTINGS

One card per slot:
- **In use:** the picture, name, quantity, starting price, current bid, bids, top bidder's name,
  YOU GET (the current bid less the cut), time left, and CANCEL while it has no bids.
- **Free:** "EMPTY SLOT" and SELL, which opens the SELL tab.
- **One more card to buy:** "+1 SLOT" with the Robux price (R$ 50), which opens Roblox's purchase
  prompt. It's gone once the player has the most slots.

### MAIL

The entries newest first, CLAIM on each and CLAIM ALL at the top (see "MAIL" above).

### LOGS

The player's last 50 auction events, newest first (**proposal** for the count), each with its time:
LISTED, RELISTED, CANCELLED, BID, OUTBID (gems back), WON, SOLD, UNSOLD, CLAIMED.

### HOW TO

Every rule on one scrolling page, in short lines: the level lock; what can be listed (the table
above, in plain words); the five auction times; slots and how to get more; starting prices and the
1 GEM button; the minimum raise and RAISE 10%; bids can't be taken back; held gems and refunds;
the last-minute extension; MAIL, RELIST and full bags; cancelling; the 5% house cut; the limit on
auctions at once, which grows with players.

## How it's built

### The shared store (all servers)

The same pattern as the World Boss (`WorldBossStore`): a backend for Roblox's stores and a
stand-in that keeps everything in the server's memory. Studio always uses the stand-in, so a
playtest never touches the live auction house. Several stand-in stores on one backend act as
several servers for the headless tests.

- **Live auctions:** one MemoryStore sorted map, a listing id as the key, its end time as the sort
  key, the listing as the value, packed into one short string of about 150 bytes: the seller's
  user id, the thing (kind, id and the saved data it needs, so the buyer gets the same quality,
  level and stars), the quantity, the starting price, the top bid and the top bidder's user id,
  the number of bids, the end time and its state. Names aren't stored: each server looks them up
  from the user ids and keeps them. Every bid and cancel is one `UpdateAsync`, so two servers can't
  both take the lead with the same top bid. Entries expire a day after they end, as a backstop.
- **The counter:** one MemoryStore hash map item holding the number of live auctions and a change
  number. LIST adds one only while the count is under the cap, in the same `UpdateAsync`, so two
  servers can't both take the last place. A full house refuses LIST with "AUCTION HOUSE FULL, TRY
  AGAIN SOON". Every list, bid, cancel and settle adds one to the change number.
- **The cap** (owner: grows with players): **200 + 5 for every player online, up to 3,000**
  (Claude's numbers, "The quotas"). Each server writes its player count to a small MemoryStore map
  every minute, and they expire after two minutes. The total is read at most once a minute, and
  only when someone lists.
- **The change feed:** every change also goes into a MemoryStore sorted map under its change
  number, holding the listing's new packed string (or "gone"). Entries expire after 2 minutes
  (**proposal**).
- **Results:** a DataStore record per listing, written once by the first server that settles it
  (`UpdateAsync` that writes only if there's none) and kept for good: who won and for how much, or
  unsold or cancelled.
- **Settling:** each server checks every 10 seconds for ended auctions (**proposal**). It reads
  only the entries whose end time has passed (the sort key's range), so an empty check costs one
  request. It writes the result, sends the deliveries and removes the listing. No bid is taken
  after an auction's end time, so the result is the same whenever it's settled.
- **Deliveries** go to the receiving save with ProfileStore's `MessageAsync`
  (`PlayerDataService.message`, as gifts do), so they arrive even if the player is offline or on
  another server. Each message carries its listing id, and the save keeps the ids it has had, so a
  message sent twice pays once.

### The save (`auction` in `SaveData`)

- `listings`: the player's live listings, each holding the thing it took from the bag.
- `holds`: the gems held on each auction where the player is on top (or a bid is on its way).
- `bidOn`: the auction ids the player has bid on, for CURRENT BIDS.
- `slots`: the bought slots (0 for a new save).
- `mail`, `log`, `received` (the delivered listing ids), `nextListing` (for listing ids).

### Nothing lost, nothing doubled

Each move is written to the save first, then sent to the store, and undone in the save if the store
refuses. That's the same idea as the shop's receipts.

- **LIST:** the thing moves from the bag into `listings`, then the store adds the auction. If the
  store fails, it goes back to the bag.
- **BID:** the gems move from `gems` into `holds`, then the store takes the bid. If the store
  refuses (outbid first, ended), they come back.
- **On load,** the save is checked against the store and the results. A listing with no store entry
  and no result after its end comes back to MAIL. A hold whose auction ended without this player
  winning comes back to `gems`. So a server that stops halfway through a move loses nothing.

### Extra slots

- **A developer product, "+1 Auction Slot", for R$ 50**, bought again for each slot (owner: 50
  Robux each). It's a product and not a gamepass because a gamepass can be bought only once.
- **Up to 10 slots in all** (1 free and 9 bought, R$ 450) (**proposal** for the cap). The +1 SLOT
  card and button aren't offered at the cap. A receipt that still arrives there counts anyway, as
  Roblox has already charged for it.
- **VIP levels add 1 to 5 more** (`MONETIZATION.md`, "VIP levels"; owner approved, 2026-12-22), on top of
  the 10. They last while it's the player's level; auctions already listed run to their end.
- It goes through `ShopService`'s `ProcessReceipt` like the Infinity Gem packs: the receipt id and
  the new slot land in the save in the same change (`auction.slots`), so a slot is never lost or
  doubled. The purchase is logged in `shopLog`.
- Admin mode's throwaway save doesn't take slots: the prompt is refused there.
- The product is created on Roblox with the others in `MONETIZATION.md` M6 (owner's yes).

### Rules and safety

- The server checks everything again: the level, tradeable, the quantity owned, slots, prices
  (whole numbers in range), the gems, and that the bidder isn't the seller. The client sends only
  ids, quantities and amounts.
- At most 2 bids a second per player (**proposal**).
- **Admin mode's throwaway save can't use the auction house** ("NOT IN ADMIN MODE"). Its maxed
  heroes, 10,000,000 gems and S-grade gear must never reach real players.
- The search text stays on the player's own screen and is never shown to others, so it needs no
  text filter. Names shown are Roblox display names and definition names.
- **Closed where Roblox doesn't allow trading** (owner). Roblox's rules for paid random items say
  that a player whose `IsPaidItemTradingAllowed` (`PolicyService:GetPolicyInfoForPlayerAsync`) is
  false must not be able to trade what paid random items or other paid items gave. The simplest
  safe answer: for that player the AUCTION HOUSE tile says "NOT AVAILABLE IN YOUR REGION", and the
  server refuses them every list, bid, relist and slot purchase. MAIL still pays what was theirs
  before. `ShopService` already asks PolicyService on join, so this reuses the same answer.

### The quotas (MemoryStore)

Roblox's limits, from the MemoryStore docs (2026-12-17). They're shared by the whole game, World
Boss included:

| Limit | Amount |
|---|---|
| Memory | 64 KB + 1.2 KB per player in the game. It's slow to come down: it drops 8 days after players leave |
| Requests | 1,000 + 120 per player, each minute. `GetRangeAsync` costs one per item it returns |
| One value | 32 KB |

**Long auctions fill the house sooner:** a listing holds its place, and the seller's slot, until it ends. The more sellers
pick 12 hours, the fewer listings a day the same cap takes in, and past it LIST is refused.

Why the cap is 200 + 5 per player, up to 3,000:

- A packed auction takes about 150 bytes, key included. **200 take about 30 KB**, under half the
  smallest allowance, even with one player online.
- Each player online adds 1.2 KB to the allowance. **5 more auctions take 750 bytes** of it and leave
  the rest for everything else (the World Boss, the change feed, the player counts).
- The cap counts the players online now. The allowance follows the most players in the last 8 days,
  which is never fewer, so the cap stays inside it.
- **3,000 is reached at about 560 players online.** It's the top, the same as the game the owner
  saw.
- The World Boss shares the allowance. Its leaderboards keep one row per player per 4-hour window
  for 7 days (`WorldBossConfig.KEEP_SECONDS`), which can outgrow its share in a game with many
  players a week. The fix is planned as World Boss batch **W12** (`WORLD_BOSS.md`, "W12:
  MemoryStore clean-up"; owner, 2026-12-17), due before this house goes live.

### The server's copy

Each server keeps its own copy of the live auctions, in its memory:

- **Kept up to date from the change feed.** While someone on the server has the AUCTION HOUSE open,
  it asks the feed every 2 seconds (**proposal**) for changes after the last one it has. An empty
  answer costs one request, and each change costs one more.
- **Read in full only when it has to:** when the first player opens the house, after nobody had it
  open for over 2 minutes, or when the feed has lost changes it missed. That's 200 auctions a
  request, so 3,000 cost 3,000 requests once. A game with 3,000 auctions has at least 560 players,
  which allows about 68,000 requests a minute.
- **Search, the filter, ending-soonest order and pages all run on this copy, on the server.** A
  page turn, a search or REFRESH costs no MemoryStore requests. Search stays "any part of the name".
- So a quiet server with the house open spends about 30 requests a minute, and each change adds
  one per server that has it open.
- **Slowed down or full:** a request Roblox slows down is retried with growing waits. A read that
  still fails keeps the last copy on screen with "AUCTION HOUSE BUSY, TRY AGAIN" rather than an
  empty list. A full memory allowance refuses LIST, and bids, cancels and settling still work.
- Studio uses the stand-in, so tests never touch the quotas.

### Files

| File | What |
|---|---|
| `Features/Auction/AuctionConfig.luau` | Every number on this page |
| `Features/Shop/ShopConfig.luau` | The "+1 Auction Slot" product, its price and its Roblox id (0 until created) |
| `Features/Auction/AuctionTypes.luau` | Listing, mail, log and view types |
| `Features/Auction/Tradeable.luau` | What can be listed (and traded later), on plain save data |
| `Features/Auction/AuctionRules.luau` | Minimum bid, RAISE 10%, the last-minute extension, end times, slots: plain functions for the tests |
| `Server/Auction/AuctionStore.luau` | The Roblox and stand-in backends: the auctions, the counter, the change feed, the player counts, the results |
| `Server/Auction/AuctionMirror.luau` | The server's copy: kept up to date from the feed, with search, the filter and pages |
| `Server/Auction/AuctionProgress.luau` | The save side: taking and returning things, holds, mail, log, the load check |
| `Server/Auction/AuctionService.luau` | The "Auction" remote, the sweep, deliveries |
| `Client/More/AuctionPage.luau` (and `AuctionForms.luau`, `AuctionKit.luau`) | The panel, its tabs and the BID screen |
| `tools/tests/Auction_Test.luau` | Headless tests: racing bids from two stand-in servers, settling once, a server stopping mid-move, full bags, the tradeable rules |

## The batches

| Batch | What |
|---|---|
| AH1 | Config, types, `Tradeable`, `AuctionRules`, the save fields, headless tests |
| AH2 | `AuctionStore` (stand-in and Roblox), the counter and the growing cap, the change feed and `AuctionMirror`, settling, results, deliveries, the load check, multi-server headless tests |
| AH3 | `AuctionService` and its remote: list, cancel, bid, claim, the views; the admin-mode lock |
| AH4 | The panel, the MORE tile's lock, AUCTIONS (search, filter, refresh, rows, pages) and the BID screen |
| AH5 | SELL and MY LISTINGS |
| AH6 | CURRENT BIDS, MAIL, LOGS, HOW TO, the red dots and toasts |
| AH7 | The +1 slot product (created with `MONETIZATION.md` M6), a Studio test with two clients, and a live check on two servers with a second account (owner). World Boss W12 must be done first |

### Testing (each batch)

Selene and StyLua clean, the headless tests, then a Studio playtest of what the batch adds. AH7
uses Studio's multi-client test (Test > Clients and Servers) for two bidders. The live store is
only seen on Roblox, with the owner.

## Changed from PLAN.md's sketch

- Level 30 instead of 50 (owner).
- Auctions run 15 or 30 minutes, or 1, 6 or 12 hours (the sketch had 15 or 30 minutes, 1 or 2 hours).
- Bids are any amount with a RAISE 10% helper (the sketch had raises of 10%, 20% or 30%).
- No BUY NOW (it isn't in the owner's list).
- Listing slots, one free and more at R$ 50 each, instead of "one auction at a time, then a
  15-minute wait".
- A 5% house cut on sales (the sketch had none).
- Kept: held gems come back when outbid, and wins and sales wait in MAIL.

## Open for the owner

Nothing. Both rounds were answered on 2026-12-17 ("The owner's answers"). What's still marked
**proposal** stands unless the owner changes it: the cap of 10 slots, no listing fee, no bidding
while on top, CANCEL only without bids, the 1,000,000,000 top price, the 3-second REFRESH, the
10-second sweep, the 2-second feed check, the feed's 2-minute life, 20 rows a page, 50 LOGS lines
and MAIL that never expires. The cap's numbers (200 + 5 per player, up to 3,000) are Claude's,
inside the owner's "grow with players, up to 3,000".

## Status

| Batch | Status |
|---|---|
| Spec | 2026-12-17: written from the owner's list. The owner answered the five open questions the same day: +1 slot for R$ 50 each, a 5% house cut, refunds straight back (Claude's pick), a 5% minimum raise, a 30-second extension, all loot bags. The second round the same day: closed where Roblox doesn't allow trading, a cap on live auctions, no taking bids back, won hero copies can be relisted, RELIST in MAIL, WON and SOLD notifications, auctions end on the clock. The third round: the cap grows with players (200 + 5 per player online, up to 3,000) and AUCTIONS always shows pages |
| AH1–AH3 | 2026-12-17 implemented. Nine auction tests on in-memory stores and 14 direct trade tests passed. Checked competing bids, interrupted writes, expired indexes, duplicate messages, storage limits and recovery. |
| AH4–AH6 | 2026-12-17 implemented. Tested all seven tabs in the local Studio file with temporary sample data. Confirmed the real level lock on both the tile and server after removing the sample data. |
| AH7 | Prompt and receipt handling wired. The product ID stays zero until the 50 Robux product is created in M6. Two simultaneous Studio clients, live cross-server delivery and the purchase flow still need verification. |
| Auction times | 2026-12-31 built and tested in Studio: `Auction_Test` (14 tests) passes. On PC and the smallest phone: each time refused or taken by the server, a 15-minute listing and its clock, one that ran out into MAIL, RELIST at its 30 minutes, HOW TO. Not tested: two players bidding on the live game. |

### Implementation notes

- The authority for a lot is one DataStore record. Every bid, cancellation and settlement uses that key's `UpdateAsync`. A separate ordered store tracks deadlines so a server can settle overdue lots even after a shutdown longer than the MemoryStore lifetime. The shared MemoryStore index and change feed serve browsing, search and paging. The live capacity check uses the index size plus temporary reservations.
- Before a listing or bid becomes visible, the seller's item or bidder's gems must appear in `LastSavedData` as reserved. A unique listing ID and a fresh token for each bid make delivery and refund receipts single-use. Reconciliation on load and during play resolves interrupted writes against the durable lot. A profile holds only its own listings, bids, mail, history and purchase receipts.
- The shared inventory code retains the broader direct-trade rules. Auctions allow Legendary or better gear, worn pieces with an unequip warning, and never the equipped pet (owner, 2026-12-23). Any hero copy can be listed (2026-12-22). The store uses a stand-in in Studio.
- Run `tools/tests/Auction_Test.luau` and `tools/tests/Trade_Test.luau` on a Studio test save. Verify the live quotas, real server handoff, paid slot retry and World Boss memory chart before release.
