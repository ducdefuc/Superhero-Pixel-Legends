---
name: build-batch
description: Build one batch of Superhero Pixel Legends from docs/BUILD_PLAN.md or a feature doc's Status table (hero kits T/F/R/S, gear G, pets P, Origin Boss O, World Boss W, Ascension A/AS, Raids RD, Monetization M, Auction House AH). Use when the owner names a batch or asks for the next one.
argument-hint: "[batch id, e.g. W5; empty = the next open batch]"
---

# Build a batch

Batch: $ARGUMENTS (if empty, the first batch not marked done in the Status table that owns it).

One batch per session: the owner's usage is limited, and each batch is built, checked and
reported before the next starts.

1. **Find the batch.** Its row is in `docs/BUILD_PLAN.md`, or in the Status table of its feature
   doc (`MONETIZATION.md`, `AUCTION_HOUSE.md`). Read the row, then search the feature doc for the
   batch id and read that section. Big docs are read by section, never whole. Hero batches also
   follow "How each hero batch runs" in `BUILD_PLAN.md`.
2. **Settle what "done" means** from the row and the doc. If something is open in a way that
   changes what gets built, ask before building; otherwise follow the doc and the existing code and
   note your assumption for the report.
3. **Checks first.** Write or extend the batch's Studio check (`tools/<feature>/verify_*.luau` or
   `tools/tests/*_Test.luau`, following the existing ones) from the doc's description of done. Run
   it and note which checks fail before any code changes. Later, never edit a check just to make it
   pass: if a check turns out to be wrong, say why in the report.
4. **Build it.** Engine parts first, then content. Numbers come from the doc's plan tools
   (`tools/kits`, `tools/gear/gear_plan.py`, `tools/pets/pet_plan.py`, ...), not typed in by hand.
5. **Verify** with the `verify` skill: static checks, Rojo sync, the batch's Studio checks and the
   checks the doc lists alongside it.
6. **Fresh review for a big batch** (shared systems, data saving, purchases, or many files): run
   the `code-review` skill at medium effort on the uncommitted diff, fix the findings you confirm,
   and list the rest with a reason. One round only.
7. **Update the Status table** (and the status line in `HERO_KITS.md` for hero batches).
8. **Report** to the owner: what was built; each check and its result; what wasn't tested and why
   (multi-client, physical touch, live cross-server, purchases); assumptions; ideas of your own
   marked as proposals. Nothing is committed: the owner handles git.
