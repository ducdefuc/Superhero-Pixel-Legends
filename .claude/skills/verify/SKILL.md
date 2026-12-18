---
name: verify
description: Check that a change in Superhero Pixel Legends really works before calling it done - Selene, StyLua and a Rojo build on the changed files, Rojo sync into Studio, then the Studio verify scripts for the area that changed. Use before reporting any code change as finished, or when asked to test or check something.
---

# Verify a change

Work through these in order and keep each result for the report.

1. **Static checks.** Run
   `powershell -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/check.ps1`
   from the repo root. It runs Selene and StyLua on the changed `.luau` files and builds the place
   with Rojo. Fix everything it reports. (It also runs by itself when you finish.)
2. **Sync.** Claude's Rojo server is port 34872 (start `rojo serve --port 34872` in the background
   if nothing is serving there). Check with Studio MCP that the Studio you use is connected to it
   and the changed scripts arrived. Codex's worktree, port and Studio file are off limits.
3. **Studio checks.** Find the scripts the doc for this area names (search the doc for `verify_`
   and `_Test`). Most run on a playtest server: start Play, run the script in the Server datamodel
   with `execute_luau` (modules load fresh there), read the Output for errors and warnings, then
   stop Play and leave Studio in Edit mode. `tools/tests/*_Test.luau` run in the UnitTest runner
   with the in-memory test save. Never stop a play session you didn't start.
4. **One input that should fail.** For remotes, purchases, trades or rewards, send one bad
   request (wrong type, out of range, not enough currency, someone else's item) and confirm the
   server refuses it.
5. **Report** as a short table: check, result, evidence (output line or screenshot). Then say
   plainly what wasn't tested and why. Don't call anything verified that you didn't run.
