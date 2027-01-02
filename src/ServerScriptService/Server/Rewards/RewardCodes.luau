--!strict
-- MORE > CODES: the codes a player can redeem, once each per player. Kept on the server so a
-- client can't read what they pay; the names of the codes that haven't expired are sent to the
-- CODES page, whose buttons fill them in (owner, 2026-12-18), except the `community` one. Codes are matched in upper case, with
-- spaces taken out, so "release" and "RELEASE" are the same code.
--
-- To add a code, add a line: its reward (RewardsConfig.Reward), `expires` (an os.time, UTC) to
-- stop it working after that time, and `minLevel` for the player level it needs. To end a code, give
-- it an `expires` that has passed: it leaves the CODES page, and typing it says it has expired (a
-- deleted code "doesn't exist"). To bring back a name that was a code before, give it a new `savedAs`,
-- or players who used the old one are told they already used it. While a listed code waits that a player can use,
-- the battle screen's MORE tile says CODES AVAILABLE! (owner, 2027-01-01), so a new code shows by itself.
--
-- The codes are the owner's (2026-12-25: these four are active and RELEASE has expired; NEWDISCORD 2026-12-27;
-- ARENA 2026-12-28; NEWACT3 2026-12-29, when NEWACT expired; GUILDS 2026-12-30, when ARENA expired).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)

export type Code = {
	reward: RewardsConfig.Reward,
	expires: number?,
	-- The player level (PlayerData level) a player needs to redeem it.
	minLevel: number?,
	-- What a save remembers it by once it's used (the code itself if nil).
	savedAs: string?,
	-- The code only our community server reveals: it's left off the CODES page, and the community window says what
	-- it pays (docs/COMMUNITY.md). One code at a time.
	community: boolean?,
}

local RewardCodes: { [string]: Code } = {
	-- An older WELCOME was a code until 2026-12-22: whoever used that one can use this one too.
	WELCOME = { reward = { gems = 50000 }, savedAs = "WELCOME-2" },
	NEWCONTENT = { reward = { gems = 150000 }, minLevel = 40 },
	NEWACT3 = { reward = { gems = 150000 }, minLevel = 40 },
	DOOMSDAY = { reward = { gems = 150000 }, minLevel = 40 },
	GUILDS = { reward = { gems = 150000 }, minLevel = 40 },
	NEWDISCORD = { reward = { gems = 150000 }, community = true },

	-- Expired (RELEASE 2026-12-25, NEWACT 2026-12-29, ARENA 2026-12-30, all 00:00 UTC).
	RELEASE = { reward = { gems = 500000 }, minLevel = 30, expires = 1798156800 },
	NEWACT = { reward = { gems = 150000 }, minLevel = 40, expires = 1798502400 },
	ARENA = { reward = { gems = 150000 }, minLevel = 40, expires = 1798588800 },
}

return RewardCodes
