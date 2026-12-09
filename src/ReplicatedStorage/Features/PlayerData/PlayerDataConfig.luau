--!strict
-- Numbers for saved progress: what a cleared wave gives, how much XP a player level takes and what
-- a new save starts with. Balance changes go here, not in the code. They're starting values, to be
-- tuned in playtests.

local PlayerDataConfig = {
	-- The DataStore every save lives in. A new name starts everyone over with empty saves.
	STORE_NAME = "PlayerData",

	-- Studio playtests use a throwaway test save that owns every hero, so new heroes can be tried
	-- without summoning them. It's kept only until the playtest stops and never touches the real
	-- saves. Set to false to playtest in Studio with your real save, e.g. to test a new player's
	-- free recruits. The live game never uses it.
	STUDIO_TEST_SAVE = true,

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

	-- A new save starts with no heroes: its free recruits (SummonConfig.FREE_RECRUITS) are its
	-- first heroes, and the best of them its team.
}

-- XP it takes to go from `level` to the next level.
function PlayerDataConfig.xpToNext(level: number): number
	return PlayerDataConfig.XP_PER_LEVEL * level
end

return PlayerDataConfig
