# Codex Studio workflow

For Superhero Pixel Legends batches use the existing `codex/studio-34784` worktree under
`~/.codex/worktrees/studio-34784/Superhero-Pixel-Legends`. Rojo now uses **34874**.
Before each batch run `./tools/prepare-codex.ps1` there. It fetches GitHub main, compares
both local main and origin/main, fast-forwards clean updates, and starts or reuses Rojo.
Preserve pending work if the branches diverge or the checkout is dirty. Never reset it.
Do not push or change the owner's main checkout unless requested.

List open Roblox Studios. Reuse **SuperheroPixelLegends-Codex-34784-AT3-sim.rbxl**
in that worktree's build folder for every batch. This existing filename stays the same.
Only if closed, reopen that file once. Only if missing, build it first with Rojo.
Connect its Rojo plugin to localhost port 34874, check the incoming changes and
verify the synced scripts before testing. Leave it in Edit mode when done.
Keep the cloud place and other Studio windows and ports separate.
Follow CLAUDE.md for the project workflow and batch plans.
