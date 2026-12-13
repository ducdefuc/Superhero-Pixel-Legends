--!strict
-- MORE > CODES: the codes a player can redeem, once each per player. Kept on the server so a
-- client can't read them. Codes are matched in upper case, with spaces taken out, so "welcome" and
-- "WELCOME" are the same code.
--
-- To add a code, add a line: its reward (RewardsConfig.Reward), and `expires` (an os.time, UTC) to
-- stop it working after that time. To end a code, delete its line or give it an `expires`.
--
-- These starter codes are Claude's proposal (2026-12-13): the owner picks the real ones.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)

export type Code = {
	reward: RewardsConfig.Reward,
	expires: number?,
}

local RewardCodes: { [string]: Code } = {
	WELCOME = { reward = { gems = 500, eggs = 2 } },
	PIXELPOWER = { reward = { gems = 300, medium = 3 } },
	HEROTIME = { reward = { emblemTokens = 5 } },
	LEGENDS = { reward = { gems = 1000, ore = 150 } },
}

return RewardCodes
