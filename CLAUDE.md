# Superhero Pixel Legends

A 2D pixel-art auto battler for Roblox (Rojo, Rokit, Selene, StyLua). The plan, the settled
decisions and the build order are in `docs/PLAN.md`. The sprite pipeline is in
`tools/sprites/README.md`.

- **Big docs:** `PLAN.md`, `KIT_PLAN.md`, `GEAR_PLAN.md`, `ASCENSION.md` and `HERO_KITS.md` are
  90 to 340 KB each, enough to fill most of the context. Search them for the hero, item or batch you
  need and read those sections, not the whole file. The smaller procedure docs below can be read whole.
- **Ultimate reworks:** when the owner sends a list of heroes whose ultimates need reworking (for
  example "needs ultimate rework: Oracle is a support (give team buffs instead) ..."), read
  `docs/ULTIMATE_REWORK.md` first and follow it. It holds the why, the quality standard, when to
  ask, the steps, how to test in Studio and how to report. Hero ultimates are planned in
  `docs/KIT_PLAN.md`.
- **Hero kits:** for hero passives, ultimates, ascensions, the new characters or wiring a redrawn
  hero's sheet, read `docs/HERO_KITS.md` first and follow it; every hero's planned kit is in
  `docs/KIT_PLAN.md`. All 88 kits are built (`docs/BUILD_PLAN.md`).
- **Gear:** for gear passives, Mythic (and rarer) abilities or gear stats, read `docs/GEAR_PLAN.md`
  first; its numbers are in `tools/gear/gear_plan.py`. Claude designs the gear.
  `docs/GEAR_CONCEPTS.md` is an older design: background only, not the plan.
- **Pets:** for any pet work (eggs, hatching, the Pets menu, pets in battle, a batch of pet skills),
  read `docs/PETS.md` first and follow it. Claude designs the pets' passives and skills: the plan is
  `docs/PET_PLAN.md`, its numbers in `tools/pets/pet_plan.py`. The looks in `docs/PET_CONCEPTS.md`
  stay the look for the skill scenes.
- **Origin Boss:** for the Origin Boss mode (the six origin bosses, their squads, their gear and
  their ultimate scenes), read `docs/ORIGIN_BOSS.md` first; its batches are O1 to O10 in
  `docs/BUILD_PLAN.md`.
- **World Boss:** for the World Boss mode (the three rotating bosses, the shared HP and leaderboard,
  the loot bags and their gear), read `docs/WORLD_BOSS.md` first; its batches are W1 to W12 in
  `docs/BUILD_PLAN.md`.
- **Ascension:** for ascending heroes (the ASCEND flow, the ascended sheets, each hero's ascended
  ultimate and passive line), read `docs/ASCENSION.md` first; the names are in
  `docs/ASCENDED_NAMES.md` and its batches are A1 to AS2 in `docs/BUILD_PLAN.md`.
- **Raids:** for the Raids mode (the four raid bosses on their heroes' sheets, parties in the same
  server, AUTO RAID, their gear and their boss scenes), read `docs/RAIDS.md` first; its batches
  are RD1 to RD11 in `docs/BUILD_PLAN.md`.
- **Boss fights:** for the five staged bosses (Dunphy the Duck, Infinite's secret boss, and the guilds' Grandganto,
  Apilfisk, Dwelleran and Hydra), read `docs/BOSS_FIGHTS.md` first; its Status table is there.
- **New Secrets:** for Dark Bolt, Masteros and Happy Homan, id `HappyHogan` (kits, scenes, skins), read `docs/NEW_SECRETS.md` first.
- **Monetization:** for the Robux shop, Infinity Gems, gamepasses, gem packs, SKIP / BEAT, the
  INFINITY recruit tier and revives, read `docs/MONETIZATION.md` first; its batches are M1 to M6
  and its Status table is there.
- **Routines:** for ROUTINES (the day's path through every mode, its window, button and reminder), read
  `docs/ROUTINES.md` first; its Status table is there.
- **Hero Pass:** for the HERO PASS in ROUTINES and the SHOP (the paid pass with Masteros and his skin, its tiers and points, a next pass), read
  `docs/HERO_PASS.md` first; its Status table is there.
- **Skins:** for hero skins, the SHOP's SKINS tab or the weekly skin bundle, read `docs/SKINS.md` first; it says how to
  add one, and its Status table is there.
- **New Year event:** for the fireworks, the LIMITED SKINS and LIMITED HERO tabs, their products or bringing the event back, read
  `docs/NEW_YEAR_EVENT.md` first; its Status table is there.
- **Auction House:** for the Auction House (listing, bidding, MAIL, the shared store, what's
  tradeable), read `docs/AUCTION_HOUSE.md` first; its batches are AH1 to AH7 and its Status table
  is there.
- **Leaderboard:** for the leaderboards (the seven boards, the shared stores, the page), read
  `docs/LEADERBOARD.md` first; its batches are LB1 to LB3 and its Status table is there.
- **Arena:** for the PvP arena (rivals, tickets, ranks, seasons, weekly rules, the token shop),
  read `docs/ARENA.md` first; its batches are PVP1 to PVP5 and its Status table is there.
- **Guilds:** for the guilds (founding, banners, roles, missions, City Patrol, the lab, the weekly guild bosses, the guild race, the loot bag,
  the guild pass), read `docs/GUILDS.md` first; season 1 opens by itself when the owner publishes, and its Status table is there.
- **Analytics:** for player stats, funnels, events or the weekly review (what to improve next), read `docs/ANALYTICS.md`
  first; a new window, fight or way to earn or spend gems needs its line there. Its Status table is there.
- **Team-ups:** for the 45 hero pairs (their stat bonus and status effect), read `docs/TEAM_UPS.md`
  first.
- **Building in batches:** use the `build-batch` skill. The build order and the Status table are in
  `docs/BUILD_PLAN.md`; one batch per session, and update the Status table after each batch.
- **Checks:** Selene and StyLua on changed files plus a Rojo build run automatically when you finish
  (`.claude/hooks/check.ps1`); fix what they report. Studio checks are the `tools/**/verify_*.luau`
  and `tools/tests/*_Test.luau` scripts each doc names. The `verify` skill runs all of it.
- **Git:** the owner handles it. Don't commit, stage, push or merge unless they say so, because the
  owner and Codex both work from this repo. Claude works on main with its Rojo server on port 34872.
  Codex works in its own worktree with its own Rojo port and Studio file (see `AGENTS.md`): don't
  connect to, stop or edit those.
- **Questions:** ask when a request is really open rather than guessing, and mark ideas of your own
  as proposals.
