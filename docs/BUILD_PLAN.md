# Build plan: the batches

Claude's proposal (2026-12-12), for the owner to approve. It puts everything still to build for the
heroes, the gear and the pets into batches: one batch per session, each built, tested and reported
before the next starts. The plans themselves stay where they are: the kits in `docs/KIT_PLAN.md`,
how a kit is built in `docs/HERO_KITS.md`, gear in `docs/GEAR_PLAN.md`, pets in `docs/PETS.md` and
`docs/PET_PLAN.md`. This file only says what gets built when.

## Where it stands

- **Battle prompts, 2026-12-18.** Celestial Rush shows the next boss, countdown, reward icons and
  gear during breaks. The HUD, defeat screen, loot receipts, party warnings, revives, duel and trade
  prompts use existing pixel art. `tools/verify_results.luau` passed in the local Studio client.
  Checked all nine Rush breaks on a simulated landscape iPhone 17 Pro. Multiplayer prompts used
  local test data. Physical touch and live multi-client play remain unverified.

- **Battle results, 2026-12-16.** Implemented the six modes in [the results audit](RESULTS_AUDIT.md)
  in the Codex worktree. Story stops at route boundaries and full bags. Infinite keeps an in-session
  run summary. Origin can retry the same squad. Rush confirms the current break before banking.
  Raid rematches require the guests to ready up. World Boss receipts follow their event through payment.
  Run `tools/verify_results.luau` on the Studio client alongside the Origin, raid and World Boss checks.
  Live multi-client parties, cross-server payment and physical touch still need a release check.

- **Done:** the boss rule and Despair; the passive system (`Passives`, `PassiveRunner`) and its menu
  switch; all 88 passives drafted (`PassiveDrafts.luau`); the variety pass's passive mechanics
  (`docs/VARIETY_AUDIT.md`, "Status"); the gear passives; the pets' rules, menus and their Rare
  batch's scenes; the stats (0a), ultimates by shape (0b) and the kit lab (0c), 2026-12-12.
- **All 88 hero kits are complete on main (2026-12-13).** All 20 Tanks (T1–T4), 30 Fighters
  (F1–F7), 27 Range heroes (R1–R7) and 11 Supports (S1–S3) have their kits, and no drafts are left
  in `PassiveDrafts.luau`. Codex built R5, R6 and S1 to S3 in its own worktree; Claude built R7 on
  main and finished S3's art and checks after Codex hit its usage limit.
- The gear abilities are done: they work in battle and all ten have their scenes (G1 to G3). Every
  pet's skill scene is done (P1 to P4).
- **Ascension** is implemented locally for all 74 eligible heroes. See `docs/ASCENSION.md` for the batch results.
- **28 new heroes** (88 to 116): roster, kits, batches and tests in [NEW_HEROES.md](NEW_HEROES.md). N1's six
  heroes, the four each of N2 to N5 and the three each of N6 and N7 are built (2026-12-25).
- **Combined balance pass started.** The first six heroes, mixed teams and Normal story results
  are in [KIT_BALANCE.md](KIT_BALANCE.md). Energy and Haste are tuned. Next, compare wave specialists in longer fights.

## How each hero batch runs

One batch is one session (the owner's usage is limited). In order:

1. **Engine parts first.** The parts the batch's heroes need (the tables below say which), each
   tested headless in a playtest's server before a hero uses it.
2. **Each hero:**
   - its passive moves from `PassiveDrafts.luau` into `HeroDefinitions`, with the ascended blocks;
   - its ultimate's rule and numbers, and the menu text checked against `KIT_PLAN.md`;
   - a redrawn hero's parts numbered again in `tools/sprites/heroes.json`;
   - a new hero's `HeroAudioMap` entry (the 35 new heroes have none yet);
   - its look. **Kept:** the scene it has, with the new rule. **New:** a new scene from its sheet.
     **Big:** a battlefield-sized set piece (Secrets and Divines, `KIT_PLAN.md` "Big ultimates").
3. **Tests:**
   - the kit lab: each hero's damage a round within 15% of its rarity's ladder;
   - the TEST LAB on screen, against 1, 3 and 5 dummies and a boss;
   - real fights headless, since the dummies never attack or fall (revives, kills, taunts, holds);
   - the everything-on check with the drafts still waiting: 22 battles, no errors;
   - Selene and StyLua clean.
4. **Report** to the owner, and a status line in `HERO_KITS.md`. Nothing is committed: the owner
   handles git.

The ascended passives go in with each batch (they're data). The ascended ultimates and their looks
wait for ascension (the last phase).

## Phase 0: foundations (2 sessions)

| # | What | Why first |
|---|---|---|
| 0a | **The stats:** `kits.py stats` writes all 88 heroes' stats (ladder x build) into `HeroDefinitions` in one change, as `KIT_PLAN.md` plans. | Every batch's kit lab numbers depend on them. |
| 0b | **Ultimates by shape** (proposal): the server picks an ultimate's targets from a `shape` field, the price list's own shapes (every enemy in place, the front ones, one enemy with a splash, the screen, the back one, random hits, passes, sweeps, hits on one enemy, hits on the weakest), with which enemy a one-enemy shape picks (the front one, the back one, the most or the least HP), instead of from lists of kind names. The kind only picks the scene. | Then most of a batch's ultimate is numbers, not new server code. Tested by running the 53 ultimates in the game before and after on the same seeds: the same events. |
| 0c | **The kit lab** (`HERO_KITS.md` step 2, piece 6): a headless run that puts each hero in a standard team against standard waves and reports its damage a round against the ladder. | Every batch reports with it. |

## Phase 1: Tanks (4 batches, 20 heroes)

| Batch | Heroes | Looks | New engine parts |
|---|---|---|---|
| T1, Rare | Beasto, Trunk, Mpaku, Invisible Warrior, Reptile, Rino | 2 kept, 4 new | a dodge buff from an ultimate (Beasto) |
| T2, Epic | Bosspin, Cull Obsi, Gravelman, Insect Man, Shield Hero | 2 kept, 3 new | a giant form whose attacks hit every enemy for 5 s (Gravelman) |
| T3, Legendary | Giant Buster, Jugg Titan, Rock Hero, Steel Mutant, Stone Giant, Symbiote Vigilante | 4 kept, 2 new | an extra hit on the back enemy (Jugg Titan; Agent Hero uses it later) |
| T4, Mythic to Divine | Angry Hero, Crisis, Gauntlet Titan | 1 kept, 2 big | losing a share of HP (Gauntlet Titan's Snap) |

## Phase 2: Fighters (7 batches, 30 heroes)

| Batch | Heroes | Looks | New engine parts |
|---|---|---|---|
| F1, Rare | Agent Hero, Akoya, Condor, Cross Skeleton, Dare Demon, Stinger | 2 kept, 4 new | hits that land later, on fighting time (Cross Skeleton's charge); energy back on a kill (Condor) |
| F2, Epic, kept scenes | Cold Soldier, Death Monger, Deathpool, Speedy Silver, Mister Positive | 4 kept, 1 new | none |
| F3, Epic, new | America Maria, Corve Glavius, Job Master, Proxima Night | 4 new | a returning glaive (Corve Glavius); a burst after the hits (America Maria) |
| F4, Legendary | Claw Mutant, Spider Hero, Star Hero, Panther Hero, Rowg | 3 kept, 2 new | none |
| F5, Legendary and Mythic | Dr Squid, Magika, Ring Hero, Thunder Hero | 2 kept, 2 new | a second strike (Dr Squid); Limbo, a hold and then F1's later hit (Magika) |
| F6, Secret and Divine | God Killer, Saber, Symbiote Father | 3 big | none |
| F7, Divine | Athena, Azure Marvel, Infinity Mad Robot | 3 big | more volleys (Athena); a random stone's effect (Infinity Mad Robot) |

## Phase 3: Range (7 batches, 27 heroes)

The looks follow the owner's review of every Range hero (2026-12-13, `KIT_PLAN.md`, "The owner's
review of the Range heroes"): **kept** is a scene the owner found good as it is (its kit's rule,
statuses and passive still go in); **tweaked** and **changed** are the owner's notes on a kept scene.

| Batch | Heroes | Looks | New engine parts |
|---|---|---|---|
| R1, Rare | Arrow Hero, Galaxy Lord, Rocket Vermin, Red Skeleton, Cowseye, Zapper | 3 kept (Cowseye on the stand-in's knives), 2 tweaked (Red Skeleton's gun beams, Rocket Vermin's scatter), 1 new | double damage below 30% HP (Cowseye) |
| R2, Epic and Legendaries | Battle Machine, Winged Hero, Laser Eye, Metal Hero, Gamble | 2 kept, 2 changed (Winged Hero flies over the enemies, Metal Hero stays grounded on one enemy), 1 new | a random suit on each hit, rolled by the server (Gamble) |
| R3, Legendary | Ebony Mao, Electric, Flame Hero, Green Imp | 2 kept (Fire Tornado, Pumpkin Bombs), 2 new | none (the gas cloud went with Green Imp's big bomb) |
| R4, Mythic, kept scenes | Conqueror, Hellene, Mad Robot, Storm Mutant, Metal Surfer | 4 kept, 1 new | none |
| R5, Mythic | Senti Robot, Skull Rider, Mind Professor | 1 kept (Mind Lock), 2 new | a chain from one enemy to the others (Skull Rider); Charm is dropped |
| R6, Secret | Professor Magnet, Red Witch | 1 kept (Iron Sphere, no Big set piece), 1 big | a random curse on each enemy (Red Witch, on R2's suits) |
| R7, Divine | Dr Demise, Onslay | 1 kept (Emerald Hex, no Big rework), 1 big | more waves (Onslay, on F7's volleys) |

## Phase 4: Supports (3 batches, 11 heroes)

| Batch | Heroes | Looks | New engine parts |
|---|---|---|---|
| S1, Rare and Epic | Nicholas Furios, Empathy Alien, Shukri, Wung, Enigma | 3 kept, 2 new | ending the team's debuffs (Wung) |
| S2, Legendary and Mythic | Deceptive God, Stretchy Hero, Sorcerer Hero, Jean Gravy | 3 kept, 1 new | a revive from an ultimate (Jean Gravy, on the one revive path); each hero's HP 5 s ago (Sorcerer Hero's Time Loop) |
| S3, Secret | Invisible Hero, Oracle | 2 big | none |

`PassiveDrafts.luau` is empty after S3 and goes.

## Side tracks: gear abilities and pet scenes (7 sessions)

They don't depend on the heroes, so they can go between the classes.

| Batch | What |
|---|---|
| G1 | **Gear abilities on the server and the HUD** (`GEAR_PLAN.md` build step 3): each worn Mythic piece's cooldown and its square above the hero's card, tapping it, AUTO, and the ten abilities' rules, tested headless. |
| G2, G3 | **The ten ability scenes,** five at a time (`GEAR_PLAN.md` build step 4). |
| P1 to P4 | **The other 20 pet skill scenes** (`PETS.md` step 5): Epic (5), Legendary (6), Mythic (5), Secret and Divine (4). |

## Phase 5: Origin Boss (about 11 sessions)

The owner's new mode (2026-12-14): six bosses, one per origin, fought only by a squad of that
origin, each dropping five pieces of its own. The plan, the owner's decisions and Claude's proposals
are in `docs/ORIGIN_BOSS.md`. The owner approves O1 and O2 before O4 starts; O3 can go at any time.

| Batch | What |
|---|---|
| O1 | The six bosses' kits: traits, ultimates, half-HP twists, stats for each tier, priced (design only) |
| O2 | The 30 pieces in `tools/gear/gear_plan.py`: stats, passives, 12 abilities (design only) |
| O3 | The art: six boss sheets, six gear sheets, sigil icons, the PLAY banner |
| O4 | Engine and save (likely two sessions): the squad run, the twists, the enrage, new boss mechanics, pay, drops, sigils, 3 wins a day |
| O5 | The gear in the game, with the origin bonus |
| O6 | The menus: PLAY card, ring, dossier, squad picker, results, CRAFT (playable from here) |
| O7 to O9 | The six ultimate scenes, two a session |
| O10 | The balance check: each boss and tier against real squads |
| G4 | Optional: the 12 origin gear ability scenes, on the boss sheets' effects |

## Phase 6: World Boss (about 11 sessions)

The owner's World Boss mode (2026-12-14): Galaxus, Infinity and The Above All take turns, a new one
every 4 hours, with one HP pool (25 billion) shared by every server, a damage leaderboard across all
servers and loot bags (BAG items) when he falls. The plan, the owner's decisions and Claude's
proposals are in `docs/WORLD_BOSS.md`. The owner approves W1 and W2 before W4 starts (both approved 2026-12-14); W3 can go at
any time.

| Batch | What |
|---|---|
| W1 | The three bosses' kits: traits, ultimates, fight-clock twists, the 10-second ramp, how they follow the team's power, priced (design only) |
| W2 | The 18 pieces in `tools/gear/gear_plan.py`: stats, passives, 12 abilities (design only) |
| W3 | The art: three boss sheets, three gear sheets, the bag icons and reveal art, the PLAY banner |
| W4 | Shared state and save: the clock and rotation, the shared HP and leaderboard (MemoryStore), the results (DataStore), paying the bags, the bags in the BAG with OPEN, admin commands |
| W5 | The fight: the main team's run, the ramp, the kits in `BattleSim`, damage sent to the shared HP, a fall mid-fight |
| W6 | The gear in the game: the 18 pieces and their 12 abilities |
| W7 | The menus: PLAY card, World Boss screen, leaderboard, result, OPEN and its reveal (playable from here) |
| W8 to W10 | The three ultimate scenes, one a session |
| W11 | The balance check: fight length and damage per fight from new to maxed teams, a report for scaling the HP |
| W12 | MemoryStore clean-up: once a window's result is written, delete its leaderboard and shared HP from MemoryStore. Keep the 7-day expiry as the backstop for a quiet game. Needed before the Auction House goes live (it shares the memory) |
| G5 | Optional: the 12 World Boss gear ability scenes, on the boss sheets' effects |

## Phase 7: Ascension (about 21 sessions)

The owner's 74 ascended sheets came in on 2026-12-15. The plan, the owner's answers (art-led
ultimates, the base passive plus one new line, ascend at level 60 with the cap kept at 100) and
Claude's proposals are in `docs/ASCENSION.md`, which also says which heroes each batch holds.

| Batch | What |
|---|---|
| A1 | The system: save flag, `Ascend` and its cost, x1.10, ASCEND button and scene, UPGRADE > ASCENSIONS, TEST LAB switch, the kit lab's `ascended` option (playable from here, on stand-in kits) |
| A2, A3 | Design: Rare and Epic (40), then Legendary and Mythic (34): ascended ultimates and passive lines in `tools/kits/`, priced; the owner approves each |
| AT1 | Rare Tanks (6): their sheets, ultimate scenes and passive lines, built before the reorder |
| AA1 to AA3 | The art, before the kits (owner, 2026-12-15): every other ascended sheet cut with its poses' effects, sized, uploaded and shown in game. AA1 Tanks and Supports (21), AA2 Fighters (24), AA3 Range (23) |
| AT2, AT3 | Tanks (12): bigger ultimate scenes (Big for the Mythics) and their pieces, passive lines |
| AF1 to AF5 | Fighters (24) |
| AR1 to AR5 | Range (23) |
| AS1, AS2 | Supports (9) |

## Phase 8: Raids (about 11 sessions)

The owner's Raids mode (2026-12-15): four raid bosses on a ladder (Deceptive God, Mad Robot,
Gauntlet Titan, Dr Demise, on their heroes' sheets), fought solo or by a party of up to four players
in this server who make one team of four heroes and pick one pet, with AUTO RAID and gear on every
win. Each boss has his own trait, ultimate and half-HP twist, with new scenes from the raid sheets
(owner: "quality over cheapness"). The plan, the owner's decisions and Claude's proposals are in
`docs/RAIDS.md`. The owner approves RD1 and RD2 before RD4 starts; RD3 can go any time after RD1.

| Batch | What |
|---|---|
| RD1 | The four bosses' kits: unique traits, ultimates and half-HP twists, stats, HP and attack for the owner's powers, their looks, priced (design only) |
| RD2 | The 20 pieces in `tools/gear/gear_plan.py`: stats, passives, 17 abilities (design only) |
| RD3 | The art: the bosses on their heroes' bodies, the raid sheets' effect pieces and any new ones, four gear sheets, four backgrounds, the RAIDS banner |
| RD4 | The solo raid: config, save, the kits in `BattleSim`, pay, the gear roll, unlocks, AUTO RAID, admin commands |
| RD5 | The gear in the game: the 20 pieces and their 17 abilities |
| RD6 | The menus, solo: PLAY card, RAIDS screen, BOSS INFO + DROPS, result (playable solo from here) |
| RD7 | Parties, the server: lobbies, the shared run, heroes from several saves, inputs by owner, leaving, pay for every member |
| RD8 | Parties, the screens: CREATE PARTY, FIND PARTY, the lobby, the battle screen with owners' names (playable in a party) |
| RD9, RD10 | The four bosses' new ultimate scenes and half-HP moments, two bosses a session |
| RD11 | The balance check: bosses and difficulties against real squads, wins an hour, pay and odds |
| G6 | Optional: the 17 Raids gear ability scenes |

## Phase 9: Auction House (about 7 sessions)

The owner's Auction House (2026-12-17): from level 30, players list tradeable things for 30
minutes and others bid gems; every server shares it, and wins and sales wait in MAIL. One listing
slot, more at R$ 50 each; a 5% house cut on sales. The spec, Claude's proposals and the open questions are in
`docs/AUCTION_HOUSE.md`, which holds the batches' status.

| Batch | What |
|---|---|
| AH1 | Config, types, the tradeable rules, the auction rules, the save fields, headless tests |
| AH2 | The shared store (stand-in and Roblox), settling, results, deliveries, the load check |
| AH3 | The service and its remote: list, cancel, bid, claim; the admin-mode lock |
| AH4 | The panel, the MORE tile's lock, AUCTIONS and the BID screen |
| AH5 | SELL and MY LISTINGS |
| AH6 | CURRENT BIDS, MAIL, LOGS, HOW TO, red dots and toasts |
| AH7 | Extra slots, a two-client Studio test, a live check on two servers (owner) |

## Phase 10: Leaderboard (3 batches)

The owner's six all-time boards shared by every server (2026-12-22): team power, player level, best
Infinite wave, summons, strongest hero and playtime, in MORE > LEADERBOARD. No rewards. The spec and
the proposals are in `docs/LEADERBOARD.md`, which holds the batches' status.

| Batch | What |
|---|---|
| LB1 | The boards, server side: rules, the shared store, sending and reading scores, headless tests |
| LB2 | The page: six boards, podium, list, your row, player cards |
| LB3 | A live check on two servers (owner) |

## Phase 11: Content rebalance (8 batches)

The owner made rarer heroes stronger on 2026-12-22, so the content follows. Only numbers change: no new
difficulties or modes above Nightmare, everything gets harder, and a maxed Legendary team can't beat
Celestial Rush (owner). Power counts everything a team has built up and has no ceiling (owner). The
measurements, the numbers and each batch's "done when" are in `docs/CONTENT_REBALANCE.md`, which holds
the batches' status. CB1 to CB8 are published together.

| Batch | What |
|---|---|
| CB1 | The new power number, and the World Boss numbers that follow it |
| CB2 | World Boss: Gauntlet Titan's Snap no longer takes a tenth of the shared HP (a live bug) |
| CB3 | Celestial Rush's recommended powers, and the daily quest WIN A RAID in place of BEAT 3 CELESTIALS |
| CB4 | Raids: recommended powers, attack ramp, Mad Robot's and Dr Demise's scales, levels |
| CB5 | Origin Boss: the three tiers' powers and levels |
| CB6 | Story act 1's powers, the ranges for the planned acts 2 to 5, and the next act opening with this act's Nightmare |
| CB7 | World Boss: +50% damage every 5 s and the bag steps (his HP stays the owner's). Infinite: more gems past wave 100, REACH WAVE 150 |
| CB8 | The whole-game check: pay and drops an hour, every test script, small power text |

## Phase 12: Emperor God, a limited event (7 batches)

The owner's limited event (2026-12-24): a two-week banner with Dr Demise as its only Divine at double the
chance, the Emperor God as an event boss with his own gear, and the Emperor God skin and bundle in the
shop. The decisions, the proposals and the open points are in `docs/EMPEROR_GOD.md`, which holds the
batches' status.

| Batch | What |
|---|---|
| EG1 | The art: skin, boss, gold ultimate pieces, gear icons, arena (the PLAY card is built live from them) |
| EG2 | The skin: save, the 35%, SKINS on his page, the look everywhere |
| EG3 | The banner: double Divine, only Dr Demise, the one-hero showcase, the event dates |
| EG4 | The fight: the kit, difficulties, pay, gear and the hero drop |
| EG5 | The menus: PLAY card, event screen, parties, results, the SHOP's LIMITED tab |
| EG6 | The boss's scenes |
| EG7 | Release: the products on Roblox, test purchases, the dates, the whole check |

## The order (proposal)

1. Phase 0 (0a to 0c).
2. Tanks (T1 to T4), then G1: the abilities reuse the ultimates' parts, and by then those are in.
3. Fighters (F1 to F7), then P1 and P2.
4. Range (R1 to R7), then G2 and G3.
5. Supports (S1 to S3), then P3 and P4.
6. **Origin Boss** (O1 to O10, proposal: before the balance pass, so its bosses and gear are
   balanced with the rest).
7. **World Boss** (W1 to W11, proposal: also before the balance pass, for the same reason).
8. **Ascension** (A1 to AS2, `docs/ASCENSION.md`; proposal: before the balance pass, as the two
   boss modes, so the pass covers ascended heroes too).
9. **Raids** (RD1 to RD11, `docs/RAIDS.md`; proposal: also before the balance pass, so its bosses
   and gear are balanced with the rest).
10. **The balance pass** (`HERO_KITS.md` step 7): heroes, ascended heroes, gear, pets and passives
   together, and the story re-check with a Rare team (`KIT_PLAN.md` build step 6).

About 30 sessions before the balance pass: 2 foundations, 21 hero batches, 3 gear, 4 pets. After
each class, the owner plays it before the next class starts (proposal).

## Status

| Batch | Status |
|---|---|
| Emperor God intro | Verified in main Studio, unpublished. The Last Decree plays once per event run on join. New players see four stand-ins before the welcome and tutorial. Returning players see their equipped team. The DOOMSDAY card waits for confirmation. Studio preview is enabled in PlayerDataConfig. Preview and checks in `EMPEROR_GOD.md`. |
| 0a | done 2026-12-12: all 88 heroes' planned stats in `HeroDefinitions` (`kits.py stats`), tested in Studio |
| 0b | done 2026-12-12: every ultimate's targets come from its `shape` (and a `pick`), what it does from its numbers, and its kind only picks the scene (`HeroDefinitions`, `BattleSim.useUltimate`); all 88 heroes give the same events as before on 1,320 seeded fights, tested in Studio (`HERO_KITS.md`, "Status") |
| 0c | done 2026-12-12: the kit lab (`KitLab.luau`, how to run it in `HERO_KITS.md` step 2, piece 6), tested in Studio; its first readings (energy and Haste priced too high, for the balance pass; the attack timer a tick slow, fixed the same day) are in `KIT_PLAN.md`, "Build order and testing" |
| T1 | done 2026-12-12: the six Rare Tanks' kits (Beasto, Trunk, Mpaku, Invisible Warrior, Reptile, Rino) in `HeroDefinitions`, with two new ultimate fields any ultimate can use, `holdTo` (hold only the first enemy hit, or only the others) and `selfBuffs` (a dodge, crit, damage, damage-taken or attack-speed buff on the hero); Beasto's and Trunk's scenes kept, four new scenes from the redrawn sheets; tested in Studio (`HERO_KITS.md`, "Status") |
| T2 | done 2026-12-12: the five Epic Tanks' kits (Bosspin, Cull Obsi, Gravelman, Insect Man, Shield Hero) in `HeroDefinitions`, with a new ultimate field any ultimate can use, `giant` (for its seconds the hero's attacks also hit every other enemy), and two new passive conditions, `selfHas` and `selfLacks`; Shield Charge and Quantum Quake kept, three new scenes from the sheets (Kingpin's Crush, Chain Hammer, Sand Giant); tested in Studio (`HERO_KITS.md`, "Status") |
| T3 | done 2026-12-12: the six Legendary Tanks' kits (Giant Buster, Jugg Titan, Rock Hero, Steel Mutant, Stone Giant, Symbiote Vigilante) in `HeroDefinitions`, with a new ultimate field any ultimate can use, `backHit` (an extra hit on the enemy furthest back among those hit); Boulder Crash, Titanium Haymaker, Seismic Slam (on Stone Giant's redrawn pieces) and Tendril Eruption kept, two new scenes from the sheets (Buster Barrier, with a rock wall in front of each hero while the team's shield lasts, and Unstoppable Charge); tested in Studio (`HERO_KITS.md`, "Status") |
| T4 | Implemented and tested 2026-12-13. Angry Hero, Crisis and Gauntlet Titan complete the 20 Tanks. See the T4 entry in `HERO_KITS.md` for Snap’s balance exception. |
| G1 | done 2026-12-13: the Mythic pieces' abilities in battle: the ten abilities as effects on their pieces (`GearDefinitions`, `ability`), a cooldown for each worn one in `BattleSim`, a square above each hero's card that fires it when tapped (`AbilitySquares.luau`, the `Ability` request), AUTO, and the gear picker's ABILITY line; built before T4 (Codex's), which it doesn't touch; tested in Studio, headless and on screen (`PLAN.md`, "Gear: the Mythic abilities in battle") |
| F1 | Implemented and tested 2026-12-13. See the F1 entry in `HERO_KITS.md` for the balance results for Cross Skeleton, Stinger and Condor. |
| F2 | Implemented and tested 2026-12-13. Five Epic Fighters. See the F2 entry in `HERO_KITS.md` for Speedy Silver’s dummy and wave results. |
| F3 | Implemented and tested 2026-12-13. Four Epic Fighters. See the F3 entry in `HERO_KITS.md` for the balance results for America Maria and Corve Glavius. |
| F4 | Implemented and tested 2026-12-13. Five Legendary Fighters. See the F4 entry in `HERO_KITS.md` for the balance results. |
| F5 | Implemented and tested 2026-12-13. Dr Squid, Magika, Ring Hero and Thunder Hero, with Limbo (`limbo`) and the two-hit screen strike. See the F5 entry in `HERO_KITS.md` for the follow-up checks and the two low wave ratios. |
| F6 | Implemented and tested 2026-12-13. God Killer, Saber and Symbiote Father. See the F6 entry in `HERO_KITS.md` for the two low balance ratios. |
| F7 | Implemented and tested 2026-12-13. Athena, Azure Marvel and Infinity Mad Robot complete the Fighters. See the F7 entry in `HERO_KITS.md` for the stone rules and Athena's wave result. |
| P1 | done 2026-12-13: the five Epic pets' skill scenes (Morris, Batty, Invincible Dog, Toothlasher, Toothhustler) in Codex's looks, with `PetView.move` for pets that cross the field; tested in Studio (`PLAN.md`, "Pets: step 5, the Epic batch") |
| P2 | done 2026-12-13: the six Legendary pets' skill scenes (Jeffy, Alliloki, Baby Trunk, Locked, Locky, Cosmoze), in Codex's looks where the skill kept its idea and in Claude's for the reworked Baby Trunk and Cosmoze; tested in Studio (`PLAN.md`, "Pets: step 5, the Legendary batch") |
| R1 | done 2026-12-13: the six Rare Range heroes' kits (Arrow Hero, Cowseye, Galaxy Lord, Red Skeleton, Rocket Vermin, Zapper) in `HeroDefinitions`, with a new ultimate field any ultimate can use, `lowHp` (more damage to an enemy below a share of its HP: Cowseye's double below 30%); Explosive Arrow, Twin Blasters and Cowseye's falling knives kept; Red Skeleton's gun beams and Rocket Vermin's scatter from the owner's notes; a new scene for Zapper (Vibro Shockwave); tested in Studio (`HERO_KITS.md`, "Status") |
| R2 | done 2026-12-13: the Epic and Legendary Range heroes' kits (Battle Machine, Gamble, Winged Hero, Laser Eye, Metal Hero) in `HeroDefinitions`, with a new ultimate field, `suits` (a random suit on each hit, rolled by the server, sent on its Hit event); Full Arsenal and Optic Blast kept; Winged Hero now flies over the enemies and shoots, Metal Hero stays on the ground on one enemy (the owner's notes); a new scene for Gamble (Royal Flush), with suit icons drawn for it; tested in Studio (`HERO_KITS.md`, "Status") |
| R3 | done 2026-12-13: the Legendary Range heroes' kits (Ebony Mao, Electric, Flame Hero, Green Imp) in `HeroDefinitions`, no new engine parts; Fire Tornado and Pumpkin Bombs kept with hotter Burn and stronger Poison; new scenes for Ebony Mao (Debris Storm) and Electric (Chain Lightning); tested in Studio (`HERO_KITS.md`, "Status") |
| R4 | done 2026-12-13: the first five Mythic Range heroes' kits (Conqueror, Hellene, Mad Robot, Storm Mutant, Metal Surfer) in `HeroDefinitions`, no new engine parts; four looks kept with new numbers; a new scene for Metal Surfer (Power Cosmic); tested in Studio (`HERO_KITS.md`, "Status") |
| R5 | Implemented and tested 2026-12-13. Senti Robot, Skull Rider and Mind Professor complete the Mythic Range kits. See the R5 entry in `HERO_KITS.md` for the Hellfire fix and wave balance results. |
| R6 | Implemented and tested 2026-12-13. Professor Magnet keeps Iron Sphere. Red Witch's Chaos Hex rolls a curse for each enemy. See the R6 entry in `HERO_KITS.md` for tests and wave balance results. |
| R7 | done 2026-12-13 (Claude, on main): the two Divine Range heroes' kits (Dr Demise, Onslay) in `HeroDefinitions`. Dr Demise's Doom's Judgement keeps Emerald Hex's scene and now reaches the whole screen (5x, Weaken 30% for 5 s, Sealed 4 s). Onslay's Psionic Cataclysm is a new Big scene (`PsionicCataclysm`): three passes over the screen, with Despair. The "more waves" part was already there (the `Screen` shape's `hits`, from F7); `price.py` now counts them, so Athena's Sword Sun prices at 1.12 instead of 0.53. Tested in Studio (`HERO_KITS.md`, "Status") |
| G2 | done 2026-12-13: the first five ability scenes (Snap Decision, Protection Racket, Bunker Buster, Dead-Stop Piston, Blue Room), in this plan's order, on art borrowed from heroes' sheets with Codex's comic words; the screen now holds an ability's hits back until its scene lands them (new `AbilityStep` and `AbilityEnd` events), as it does a pet's skill; tested in Studio (`PLAN.md`, "Gear: ability scenes, the first five") |
| G3 | done 2026-12-13: the other five ability scenes (Spiked Plates, Circuit Breaker, Four-Point Lock, Buzzsaw Flyby, Black Graft), on art borrowed from heroes' and pets' sheets (nothing new uploaded), with Codex's comic words for the last three and his words for Rino's and Electric's earlier abilities on the first two; tested in Studio (`PLAN.md`, "Gear: ability scenes, the other five") |
| S1 | Implemented and tested 2026-12-13. Nicholas Furios, Empathy Alien, Shukri, Wung and Enigma complete the Rare and Epic Supports. See the S1 entry in `HERO_KITS.md` for the cleanse rule, kit lab fix and balance results. |
| S2 | Implemented and tested 2026-12-13. Deceptive God, Stretchy Hero, Sorcerer Hero and Jean Gravy complete the Legendary and Mythic Supports. See the S2 entry in `HERO_KITS.md` for HP history, revivals and balance results. |
| S3 | Implemented and tested 2026-12-13 (Codex built it; Claude uploaded the art and ran the checks after Codex hit its usage limit). Invisible Hero's Force Fields and Oracle's Radiant Aegis on their redrawn sheets, with Unseen and Foresight. See the S3 entry in `HERO_KITS.md`. |
| P3 | done 2026-12-13: the five Mythic pets' skill scenes (Geese, Throggy, Fenris, Hell Dino, Behemoth), in Codex's looks where the skill kept its idea, Throggy's turned to the reworked storm, and Claude's for the reworked Behemoth (its spikes as a second beat two seconds later); tested in Studio (`PLAN.md`, "Pets: step 5, the Mythic batch") |
| P4 | done 2026-12-13: the Secret and Divine pets' skill scenes (Grand Protector, Fon Fong Fan, Allyoth, Phoenix), in Codex's looks; Phoenix's revive needed a `revived` flag on the scene's contacts; tested in Studio, Phoenix's revive in a real fight (`PLAN.md`, "Pets: step 5, the Secret and Divine batch"). Step 5 of the pets is complete |
| O1 | done 2026-12-14, approved by the owner the same day: the six bosses' kits (traits, ultimates, half-HP twists, stats, tiers) in `ORIGIN_BOSS.md`, priced against the ten Celestials by a new model, `tools/origin_boss/boss_plan.py` (all six at 0.96 to 0.99 of their average); 13 new engine parts and the half-HP hook listed for O4 |
| O2 | designed 2026-12-14, built in O5 the same day (the owner asked for O5): the 30 pieces' stats, passives and 12 abilities in `tools/gear/gear_plan.py` (planned, not in the game until O5), tables in `GEAR_PLAN.md`; passives 0.92 to 1.10 of budget, abilities 0.96 to 1.08; three new engine parts listed for O5 |
| O3 | done 2026-12-14: the six boss sheets cut (poses, attack and hit effects, the ultimate pieces each scene's "Look" names, and `slam`/`fan` for the shared blast until O7 to O9), the 30 pieces on six gear atlases, the six Origin Sigils and the ORIGIN BOSS banner (`tools/ui/make_origin_boss_art.py`); Elevated Evolusionary's haze cuts clean; 94 images uploaded and seen in a Studio playtest (`ORIGIN_BOSS.md`, "Done in O3") |
| O4 | done 2026-12-14 (built by Codex, merged into main by Claude): the `OriginBoss` config, definitions, rules and progress; the `originBoss` save; the squad run ("StartOriginBoss", "OriginBossResult", "CraftOriginPiece"); the six bosses' traits, ultimates and half-HP twists, and Fury, in `BattleSim`; pay, drops, sigils, crafting and the 3 wins a day; admin commands; the boss's states on the battle screen; stand-in entries for the 30 pieces until O5. Tested headless (`tools/origin_boss/verify.luau`) and through the real remotes on the main place (`ORIGIN_BOSS.md`, "Done in O4") |
| O5 | done 2026-12-14: the 30 pieces in `GearDefinitions` with their passives, 12 abilities and `origin` (Codex's stand-ins removed; `gear_plan.py`: 152 pieces, 0 problems); the origin bonus (`GearStats.passiveStrength`, 1.25x on a hero of the piece's origin); lifesteal in an aura (Prime Strain); a curse on each enemy struck (Helix Curse); the picker's ORIGIN BONUS line and ORIGIN BOSS labels. Tested headless in Studio: every piece worn with no errors, every ability and the forced triggers checked (`ORIGIN_BOSS.md`, "Done in O5") |
| O6 | done 2026-12-14: the ORIGIN BOSS card in PLAY (in CRISIS RUSH's slot); `Client/OriginBoss/OriginBossMenu.luau` with the ring, the dossier (tiers, moves, drops with odds and the origin bonus, CRAFT), the squad picker and the result; a background per boss. **Playable from PLAY.** Tested by clicking through the menus in Studio, wins, losses, drops, CRAFT and a phone-sized canvas (`ORIGIN_BOSS.md`, "Done in O6") |
| O7 | done 2026-12-14: Dormama's Dark Dimension Gate and Xu Wenxu's Ten Rings Barrage in `Client/Battle/Bosses/` (`OriginScenes`, `BossKit`), played through the Celestial scene path, so their hits wait for the scene; the boss's pieces preload as his fight loads. One video each in `build/o7/` (`ORIGIN_BOSS.md`, "Done in O7") |
| O8 | done 2026-12-14 with The Creator's Reality Rewrite and Odin's Rain of Gungnir in `Client/Battle/Bosses/`. One video each in `build/o8/` (`ORIGIN_BOSS.md`, "Done in O8") |
| O9 | done 2026-12-14 with Mister Wicked's Genome Rewrite and Elevated Evolusionary's Graviton Collapse in `Client/Battle/Bosses/`. One video each in `build/o9/` (`ORIGIN_BOSS.md`, "Done in O9") |
| O10 | done 2026-12-14. Tuned the three tiers, drops and ore. Timed all six bosses and adjusted boss pacing in Story, Celestial Rush and Infinite. See [measurements and test squads](ORIGIN_BALANCE.md). |
| G4 | planned 2026-12-14 (`ORIGIN_BOSS.md`) |
| W1 | done 2026-12-14, approved by the owner the same day: the three bosses' kits (Galaxus's Hunger, Planet Eater and Titan Form; Infinity's Constellation, Galaxy Collapse and Star Twin; The Above All's Prism Light, Pillars of Creation and Final Judgement), the shared rules (+25% damage every 10 s, the twist at 40 s, a 180 s cap, attack 20x base at 30,000 from the team's power), priced by a new fight model, `tools/world_boss/boss_plan.py` (fights 72 to 81 s, damage within 5% of each other); 6 new engine parts listed for W5 (`WORLD_BOSS.md`, "The three bosses") |
| W2 | done 2026-12-14, approved by the owner the same day: the 18 pieces in `tools/gear/gear_plan.py` as `planned` (not in `GearDefinitions` until W6), passives 0.95 to 1.07 of budget and the 12 abilities 0.95 to 1.13; 16 kinds of trigger; two new engine parts, each shared with a W1 boss part (stars on an enemy, a timed splash) (`GEAR_PLAN.md`, "World Boss"; `WORLD_BOSS.md`, "The gear") |
| W3 | done 2026-12-14: the three bosses cut (poses, attack and hit effects, the pieces W1's looks name, and `slam`/`fan` for the shared blast until W8 to W10); the haze cuts clean, and The Above All's joined pieces are cut by a box on the sheet (new in `build.py`); the 18 pieces on three gear atlases (the bag cells skipped); the three loot bags and the WORLD BOSS banner (`tools/ui/make_world_boss_art.py`); 72 images uploaded and seen in a Studio playtest (`WORLD_BOSS.md`, "Done in W3") |
| W4 | done 2026-12-14: `WorldBoss` config, definitions and rules (the clock and rotation, the bags, the piece roll); `WorldBossStore` (shared HP and leaderboard on MemoryStore, results on a DataStore, a stand-in Studio always uses); the `worldBoss` save; paying on join and every 30 s, once; the three bags in the BAG with OPEN; stand-ins for the 18 pieces until W6; admin commands on the server. Tested headless on two stand-in servers (`tools/world_boss/verify_w4.luau`), end to end in a playtest, and once on the real stores under test names (`WORLD_BOSS.md`, "Done in W4") |
| W5 | done 2026-12-14. Main-team fights, three boss kits, shared damage and mid-fight kills, 180-second cap, disconnect handling, ramp pips and gold Judgement meter. Calibrated to 20,954 DPS at 30,000 power. All 31 checks passed in Studio (`WORLD_BOSS.md`, “Done in W5”). |
| W6 | done 2026-12-14. All 18 drops have their passives and all 12 Mythic and Secret abilities work. Studio verified bag opening, equipping, upgrades, 18 passive checks and 24 casts (`WORLD_BOSS.md`, “Done in W6”). |
| W7 | done 2026-12-14. PLAY opens World Boss in the RAIDS preview slot. Shared HP, top 50, gear odds, next bosses, Fight Again, payouts and BAG reveals. Tested on desktop and iPhone 17 Pro in Studio (`WORLD_BOSS.md`, “Done in W7”). |
| W8 | done 2026-12-14. Galaxus’s Planet Eater, Hunger crescents, Titan Form pillars and splash rings. Studio checks passed. Video in `build/w8/galaxus-planet-eater.mp4` (`WORLD_BOSS.md`, “Done in W8”). |
| W9 | done 2026-12-14. Infinity’s Galaxy Collapse, Constellation marks and Star Twin entrance and defeat. Studio checks passed. Video in `build/w9/infinity-galaxy-collapse.mp4` (`WORLD_BOSS.md`, “Done in W9”). |
| W10 | done 2026-12-14. The Above All’s Pillars of Creation, Prism Light and both Final Judgement outcomes. Studio checks passed. Video in `build/w10/the-above-all-pillars-of-creation.mp4` (`WORLD_BOSS.md`, “Done in W10”). |
| W11 | done 2026-12-14. `tools/world_boss/balance.luau`: 144 fights, from new to maxed teams. The twists now use the team's own damage, and the Planetbreaker Gauntlet and Ring of Absolute Infinity were repriced (owner). Fight lengths are kept, and 25B HP is reported, not changed. Report in `WORLD_BOSS_BALANCE.md` (`WORLD_BOSS.md`, "Done in W11"). |
| W12 | 2026-12-17 implemented. Settled World Boss boards are cleared in batches. The result retains the top ten, and an early defeat stays closed through rollover. Two stand-in servers passed. Live memory chart check pending. |
| G5 | planned 2026-12-14 (`WORLD_BOSS.md`) |
| Ascension | planned 2026-12-15 (`ASCENSION.md`); the owner's four questions answered, all 74 sheets in at full size. A1 (the system) done 2026-12-15, on stand-in kits. A2 (the Rare and Epic kits) designed and approved 2026-12-15. A3 (the Legendary and Mythic kits) designed 2026-12-15: 34 kits, 28 new and 6 bigger, all within 15%, approved the same day. AT1 (the six Rare Tanks) built 2026-12-15: their sheets, scenes and kits; Invisible Warrior reads low. Reordered the same day (owner): the other 68 sheets first (AA1 to AA3), then the kits. AA1 done 2026-12-15. All 21 Tank and Support sets are uploaded and tested. AA2 done 2026-12-15. All 24 Fighters are uploaded and tested. AA3 done 2026-12-15. All 23 Range heroes are uploaded and tested. All 74 ascended forms have art. AT2 built 2026-12-15. Five Epic Tank kits tested. Cull Obsi reads low in waves. AT3 built 2026-12-15. Seven Legendary and Mythic Tank kits tested. Jugg Titan, Rock Hero and Stone Giant read low in waves, Steel Mutant high. AF1 built 2026-12-15. Six Rare Fighter kits tested. Agent Hero, Dare Demon and Stinger read low in waves. AF2 built 2026-12-15. Five Epic Fighter kits tested. Cold Soldier, Death Monger and Mister Positive read low in waves. AF3 built 2026-12-15. Four Epic Fighter kits tested. America Maria reads high in waves and Proxima Night high against dummies. AF4 and AF5 built 2026-12-15. All nine tested. Eight read low in waves. All 24 Fighters are built. AR1 and AR2 built 2026-12-15. Eleven Range kits tested. Zapper, Battle Machine, Winged Hero and Laser Eye read low in waves. AR3 through AR5 tested 2026-12-15. All 23 Range kits are playable. All 83 remaining Range effects are registered. Nine read low and Hellene high in waves. AS1 and AS2 built and tested locally 2026-12-15. Nine Support kits and 72 effects. Nicholas Furios, Shukri, Deceptive God and Sorcerer Hero read low in waves. All 74 ascended kits are implemented. |
| Balance, first pass | 2026-12-15. All 162 forms screened, six heroes adjusted, 54 teams tested with gear and pets. All 43 Normal stages cleared with Rare heroes, including a Tech substitution on 9-5. See `KIT_BALANCE.md`. |
| Balance, Energy and Haste | 2026-12-15. Carry up to 20 Energy, serve the longest-ready hero on AUTO, and tune nine ultimates across six heroes. See `KIT_BALANCE.md` for the squad and story results. |
| Balance, longer fights | 2026-12-15. Six heroes adjusted across eight forms. In 256 Infinite runs, full clears went from 11 to 24. See `KIT_BALANCE.md` for the boss, trio and wave tests. |
| Raids | planned 2026-12-15 (`RAIDS.md`): the owner's four answers in (same-server parties of up to 4 players making one team of four heroes and one pet; every win drops, with AUTO RAID; a ladder). Changed the same day (owner): each boss gets a unique trait, ultimate and half-HP twist with new scenes from the raid sheets (no reused hero scenes), sizes kept as they are, and Dr Demise is the right spelling. The owner set the recommended powers (Normal 30k to 90k, Hard 60k to 180k, Nightmare 120k to 240k up the ladder). RD1 designed and approved 2026-12-15 (owner). The four kits are in `RAIDS.md` and priced by `tools/raids/boss_plan.py`, at danger 0.91, 0.95, 0.98 and 1.07 of the Celestials' average, rising with the ladder. Each kit lists its new engine parts (Confuse on heroes, the fakes, Threat Assessment, Overload, the Six Stones, the Snap, Doom's Retort, Hex, Doom Unleashed). The proposed fights run about 45 s at recommended power, with HP 48x and attack 60x to 77x of base at 30k. That likely means about 100 wins an hour, so RD11 may cut the pay and odds to about 40%. RD2 designed and approved 2026-12-15 (owner): the 20 pieces are in `gear_plan.py` (planned, built in RD5) and `GEAR_PLAN.md` ("Raids"). Every passive is within 9% of its budget and every ability within 7%, with 17 kinds of trigger. Each set plays like its boss's kit, and several answer a raid boss (specials, ranged hits, debuffs on one target, saves). RD3 done 2026-12-15: the four bosses cut as enemies from the `Raids_Mode` sheets at 1.55 times their heroes' scale, 90 named scene pieces (with `slam` and `fan` for the shared boss blast) plus each boss's attack and hit effects, Mad Robot's reticle and brackets and Deceptive God's question mark drawn (`tools/raids/draw_pieces.py`), the four gear atlases, the four boss maps, and a second RAIDS banner from the four bosses (`tools/ui/make_raid_art.py`, `UiIcons.Banners.Raids`, the owner's pick over the painted one). Gauntlet Titan's and Dr Demise's hit poses got their loose sparks, so both heroes were re-uploaded. All 123 uploads load in a playtest. RD4 done locally 2026-12-15. All four solo raids, the ladder, pay, gear rolls, AUTO RAID and admin commands tested. The 96 timing runs averaged 29 to 39 seconds by matchup. See `RAIDS.md` for the RD11 follow-up. RD5 done locally 2026-12-15. All 20 raid drops, their passives and 17 abilities passed Studio checks. RD6 done locally 2026-12-15. The fifth PLAY card opens solo raids with a squad picker, boss details, drop odds, results and AUTO RAID. RD7 done locally 2026-12-15. Party lobbies, shared battles, owner controls, per-member pay and five-second repeat passed headless tests and a local Studio run with stand-ins. RD8 screens implemented locally 2026-12-15. Phone-sized and two-client checks partly verified. End-to-end multiplayer verification remains open. See RAIDS.md before testing again. RD9 implemented locally 2026-12-15. Deceptive God and Mad Robot ultimates and half-HP transitions passed offline Luau checks. Two local previews rendered. Live Studio checks pending. RD10 implemented locally 2026-12-15. Gauntlet Titan and Dr Demise scenes passed offline Luau checks. Two previews rendered. Live Studio checks pending. RD11 implemented locally 2026-12-15. Tuned all 12 encounters, payouts and odds after 2,160 final raid fights with stand-ins. See [RAIDS_BALANCE.md](RAIDS_BALANCE.md). Live multiplayer and scene verification remain open. |
| Monetization | 2026-12-16 (owner reversed the no-Robux rule): the Robux shop and Infinity Gems, batches M1 to M6 in `MONETIZATION.md`. M1 to M5 built, Selene and StyLua clean. M1 to M5 tested in Studio 2026-12-16 (the Status table in `MONETIZATION.md` says what is still unseen); the menus' reward previews count the passes since 2026-12-16. M6 (creating the passes and products on Roblox) waits for the owner's yes. See its Status table |
| Secret+ hero items | 2026-12-16. Every Secret and Divine pull stacks in BAG > HEROES. Confirm one copy to unlock or grade up. 23 Studio tests passed. |
| Player trading | 2026-12-17. Built locally for level 30 and up. Unopened Secret and Divine copies, all unequipped gear and pets, eggs and all three World Boss loot bags. Passed 14 Studio tests, an exchange with a simulated partner, and recovery after reopening temporary profiles. Two real clients and live DataStore saves remain unverified. |
| Player duels | 2026-12-17. Built locally. CHALLENGE from the player list or inspect card, Infinite-only invites, AUTO duels and independent result screens. Each side has two rows of hero portraits with live HP and ultimate meters. Verified the numbers fit all eight cards in a Studio duel. Eight duel cases and 14 trading cases passed in Studio. Tested decline, victory, defeat, forfeit and return with a simulated partner. Two live clients remain unverified. |
| Auction House | 2026-12-17 AH1–AH6 implemented and tested locally. AH7 slot receipts and purchase prompt wired. Product creation in M6, a two-client session and the live two-server check remain. See `AUCTION_HOUSE.md`. |
| Leaderboard | planned 2026-12-22 (`LEADERBOARD.md`). LB1 (server side) and LB2 (the page) done 2026-12-22. Next: LB3 (the owner's live check on two servers). |
| Arena | 2026-12-27 (`ARENA.md`, batches PVP1 to PVP5, status there). PVP1 to PVP4 done and run in Studio, with a colosseum look, map and six rank crests. Open to everyone from season 1, Monday 2026-12-28, with the owner's next publish; the two-account check on the live game is still to do. |
| Content rebalance | CB1 (the new power), CB2 (Snap against a World Boss), CB3 (Celestial Rush, WIN A RAID), CB4 (Raids), CB5 (Origin Boss), CB6 (Story), CB7 (World Boss, Infinite) and CB8 (the whole-game check) done 2026-12-22, not published (`CONTENT_REBALANCE.md`, "Status"). Next: the owner publishes them together. |
| Emperor God event | EG1 (the art) done 2026-12-24 (`EMPEROR_GOD.md`): the skin, the boss, the gear and the arena are uploaded and on `SpriteSheets`. EG3 (the banner) done 2026-12-24: it takes over from ASGARDIAN RIVALS by itself on 2026-12-27 00:00 UTC, if the game is published before then (the dates are a proposal). EG2 (the skin) done 2026-12-24: +35% HP and attack and the white and gold look, not on sale until EG5. EG4 (the fight) done 2026-12-24: three parts, three difficulties, pay, gear and the hero drop, on the Raids engine; EG5 (the menus) done 2026-12-24: the PLAY card, his screen, parties, results and the SHOP's EVENT tab, nothing on sale yet. EG6 (the scenes) done 2026-12-25: every part of the fight, both switches and Doom's Judgement in gold at the team. The owner's changes (2026-12-25) done: the LIMITED EVENT! button, the shop's LIMITED page with a banner each, 15,000 Infinity Gems in the bundle, Dr Demise for R$ 4,999, and Dr Demise on the recruit banner; then the event off PLAY, and SUPER LUCK (50x luck, 3 fights a day, solo only, a R$ 49 refill). EG7 (the release) started 2026-12-25: the five products are on Roblox, off sale, with their ids in the code. Next: putting them on sale (then checking they're Unlisted), test purchases and publishing; the open points wait for the owner. |
| First mission | Done 2026-12-26. Players fill four formation slots after their ten free reveals, fight a weakened Dr Demise, equip one vest and earn 5,000 gems on Infinite Wave 5. Tested locally in Studio. See the first-time tutorial in `PLAN.md`. |
| New heroes | N1 (Agent Sister, Arrow Apprentice, Red Protector, Elektri, Angry Woman, Quantum Light), N2 (Barber, Snow Tempest, Whip Hero, Winged Juan), N3 (7/11 Shield Hero, Ms. Wonder, Vasp Hero, Yellowcoat) and N4 (Beatle Hero, Metal Monger, Phantom, Whirlgust) done 2026-12-24, with their ascended forms. N5 (Aldich Kian, Fire Force, Klav, Radioactive Guy) N6 (Ezzkil Sten, Red Dynamo, Titanium Guy) and N7 (Canto, Living Beam, Sentri, who doesn't ascend) done 2026-12-25. That's all 28, with every kit approved, merged into main 2026-12-25 (`NEW_HEROES.md`). |
| Story Act 3 | 2026-12-29 (`STORY_ACT3.md`, batches S3-1 to S3-7, status there). All seven built, not published: S3-1 (the act to play), S3-2 (its gear, materials and drops), S3-3 (the scenes of its 30 abilities), S3-4 to S3-6 (the 16 heroes, `ACT3_HEROES.md`) and S3-7 (team-ups). Played in Studio 2026-12-29: the last stage of all ten chapters with the new gear, and three arena fights with the new heroes, without an error. |
