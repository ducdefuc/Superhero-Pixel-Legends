--!strict
-- Every hero's planned passive (docs/KIT_PLAN.md) written as Passives blocks: the drafts each kit
-- batch copies into HeroDefinitions (docs/HERO_KITS.md), checked against the plan's text then.
-- Base passives only; a batch adds the ascended blocks. Not used by the game.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Passives = require(ReplicatedStorage.Features.Heroes.Passives)

type Passive = Passives.Passive

local drafts: { [string]: Passive } = {
	-- Every hero's passive is in HeroDefinitions now (S3 and R7, 2026-12-13).
}

return drafts
