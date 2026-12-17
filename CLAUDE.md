# Superhero Pixel Legends

A 2D pixel-art auto battler for Roblox (Rojo, Rokit, Selene, StyLua). The plan, the settled
decisions and the build order are in `docs/PLAN.md`. The sprite pipeline is in
`tools/sprites/README.md`.

- **Ultimate reworks:** when the owner sends a list of heroes whose ultimates need reworking (for
  example "needs ultimate rework: Oracle is a support (give team buffs instead) ..."), read
  `docs/ULTIMATE_REWORK.md` first and follow it. It holds the why, the quality standard, when to
  ask, the steps, how to test in Studio and how to report. Hero ultimates are now planned by Claude
  in `docs/KIT_PLAN.md` (next item), not by Codex.
- **Hero kits:** for hero passives, ultimates, ascensions, the new characters or wiring a redrawn
  hero's sheet, read `docs/HERO_KITS.md` first and follow it; every hero's planned kit is in
  `docs/KIT_PLAN.md`. Codex implements the planned hero batches from T4 onward. Claude handles pets.
- **Gear:** for gear passives, Mythic (and rarer) abilities or gear stats, read `docs/GEAR_PLAN.md`
  first; its numbers are in `tools/gear/gear_plan.py`. Claude designs the gear too: the owner took it
  off Codex (2026-12-12). `docs/GEAR_CONCEPTS.md` is Codex's earlier design, kept for the record.
- **Pets:** for any pet work (eggs, hatching, the Pets menu, pets in battle, a batch of pet skills),
  read `docs/PETS.md` first and follow it. Claude designs the pets' passives and skills now (owner,
  2026-12-12): the plan is `docs/PET_PLAN.md`, its numbers in `tools/pets/pet_plan.py`. Codex's looks
  in `docs/PET_CONCEPTS.md` stay the look for the skill scenes.
- **Origin Boss:** for the Origin Boss mode (the six origin bosses, their squads, their gear and
  their ultimate scenes), read `docs/ORIGIN_BOSS.md` first; its batches are O1 to O10 in
  `docs/BUILD_PLAN.md`.
- **World Boss:** for the World Boss mode (the three rotating bosses, the shared HP and leaderboard,
  the loot bags and their gear), read `docs/WORLD_BOSS.md` first; its batches are W1 to W11 in
  `docs/BUILD_PLAN.md`.
- **Ascension:** for ascending heroes (the ASCEND flow, the ascended sheets, each hero's ascended
  ultimate and passive line), read `docs/ASCENSION.md` first; the names are in
  `docs/ASCENDED_NAMES.md` and its batches are A1 to AS2 in `docs/BUILD_PLAN.md`.
- **Raids:** for the Raids mode (the four raid bosses on their heroes' sheets, parties in the same
  server, AUTO RAID, their gear and their boss scenes), read `docs/RAIDS.md` first; its batches
  are RD1 to RD11 in `docs/BUILD_PLAN.md`.
- **Monetization:** for the Robux shop, Infinity Gems, gamepasses, gem packs, SKIP / BEAT, the
  INFINITY recruit tier and revives, read `docs/MONETIZATION.md` first; its batches are M1 to M6
  and its Status table is there.
- **Auction House:** for the Auction House (listing, bidding, MAIL, the shared store, what's
  tradeable), read `docs/AUCTION_HOUSE.md` first; its batches are AH1 to AH7 and its Status table
  is there.
- **Building in batches:** the order of the build (hero kits, gear abilities, pet scenes), one batch
  per session, is in `docs/BUILD_PLAN.md`. Start from its Status table and update it after each
  batch.
- **Git:** the owner handles it. Don't commit, stage, push or merge unless they say so. For parallel
  batches, Claude uses main for pets and Codex uses a separate hero worktree and local Studio
  file. Keep their Rojo servers separate (34872 for main and 34873 for T4).
- **Questions:** ask when a request is really open rather than guessing, and mark ideas of your own
  as proposals.
