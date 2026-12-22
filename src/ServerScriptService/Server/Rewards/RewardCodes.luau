--!strict
-- MORE > CODES: the codes a player can redeem, once each per player. Kept on the server so a
-- client can't read what they pay; the names of the codes that haven't expired are sent to the
-- CODES page, whose buttons fill them in (owner, 2026-12-18). Codes are matched in upper case, with
-- spaces taken out, so "release" and "RELEASE" are the same code.
--
-- To add a code, add a line: its reward (RewardsConfig.Reward), `expires` (an os.time, UTC) to
-- stop it working after that time, and `minLevel` for the player level it needs. To end a code,
-- delete its line or give it an `expires`.
--
-- RELEASE is the owner's, and the only code (owner, 2026-12-22: the starter codes are gone).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)

export type Code = {
	reward: RewardsConfig.Reward,
	expires: number?,
	-- The player level (PlayerData level) a player needs to redeem it.
	minLevel: number?,
}

local RewardCodes: { [string]: Code } = {
	RELEASE = { reward = { gems = 500000 }, minLevel = 30 },
}

return RewardCodes
