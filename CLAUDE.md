# Superhero Pixel Legends

A 2D pixel-art auto battler for Roblox (Rojo, Rokit, Selene, StyLua). The plan, the settled
decisions and the build order are in `docs/PLAN.md`. The sprite pipeline is in
`tools/sprites/README.md`.

- **Ultimate reworks:** when the owner sends a list of heroes whose ultimates need reworking (for
  example "needs ultimate rework: Oracle is a support (give team buffs instead) ..."), read
  `docs/ULTIMATE_REWORK.md` first and follow it. It holds the why, the quality standard, when to
  ask, the steps, how to test in Studio and how to report. Codex (the `codex` command line) is the
  creative director: it writes each ultimate's concept, and Claude builds it.
- **Git:** the owner handles it. Don't commit, stage, push or merge unless they say so. For now,
  all work happens on `main` in this folder: no worktrees and no other branches (owner, 2026-12-09).
- **Questions:** ask when a request is really open rather than guessing, and mark ideas of your own
  as proposals.
