--!strict
-- Numbers for saved progress: what a cleared wave gives, how much XP a player level takes and what
-- a new save starts with. Balance changes go here, not in the code. They're starting values, to be
-- tuned in playtests.

local PlayerDataConfig = {
	-- The DataStore every save lives in. A new name starts everyone over with empty saves.
	STORE_NAME = "PlayerData",

	-- Gems for clearing a wave. A boss wave gives BOSS_GEMS instead.
	WAVE_GEMS = 5,
	BOSS_GEMS = 50,
	-- Extra gems the first time each of these waves is cleared (wave = gems).
	MILESTONE_GEMS = {
		[10] = 100,
		[25] = 200,
		[50] = 300,
		[100] = 500,
	} :: { [number]: number },

	-- Player XP for clearing a wave: this many times the wave number.
	XP_PER_WAVE_NUMBER = 10,
	-- XP it takes to go from level n to n + 1: this many times n.
	XP_PER_LEVEL = 100,

	-- XP scrolls for clearing a wave: small ones for every wave, and medium ones on top of that for
	-- a boss wave. Large ones aren't given by waves yet.
	WAVE_SMALL_SCROLLS = 1,
	BOSS_MEDIUM_SCROLLS = 1,

	-- The heroes a new save owns, front slot first; they're also its team. A stand-in until the 10
	-- free recruits at onboarding (summoning, build step 5) decide what a new player starts with.
	STARTER_TEAM = { "AngryHero", "RockHero", "ShieldHero", "SymbioteVigilante" },
}

-- XP it takes to go from `level` to the next level.
function PlayerDataConfig.xpToNext(level: number): number
	return PlayerDataConfig.XP_PER_LEVEL * level
end

return PlayerDataConfig
