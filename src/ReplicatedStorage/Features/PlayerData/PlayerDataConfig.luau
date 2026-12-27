--!strict
-- Numbers for saved progress: what a cleared wave gives, how much XP a player level takes and what
-- a new save starts with. Balance changes go here, not in the code. They're starting values, to be
-- tuned in playtests.

local PlayerDataConfig = {
	-- The DataStore every save lives in. A new name starts everyone over with empty saves.
	STORE_NAME = "PlayerData",

	-- Studio playtests use a throwaway test save that owns every hero, so new heroes can be tried
	-- without summoning them. It's kept only until the playtest stops and never touches the real
	-- saves. Set to false to playtest in Studio with your real save. The live game never uses it.
	STUDIO_TEST_SAVE = true,
	-- Set to true to start every Studio playtest as a brand-new player instead (still a throwaway test
	-- save): the welcome, the free recruits and the tutorial. The live game never uses it.
	STUDIO_NEW_PLAYER = false,
	-- Set to true to start every Studio playtest without the gamepasses the account owns (still a
	-- throwaway test save), so the shop, VIP and the pass upgrades can be tried from zero. BUY then
	-- gives a pass the account owns at once, as Roblox doesn't sell it twice. The live game never uses it.
	STUDIO_NO_PASSES = true,
	-- Play the Emperor intro on each Studio start, even outside the event.
	-- Doesn't mark the intro seen or enable the rest of the event.
	STUDIO_PREVIEW_EMPEROR_INTRO = true,
	-- Show the community window (docs/COMMUNITY.md) on each Studio start, after the film, whoever the test save
	-- is. The live game shows it once, on the visit after the film.
	STUDIO_PREVIEW_COMMUNITY = true,

	-- Gems for clearing a wave (PlayerDataConfig.waveGems): WAVE_GEMS plus WAVE_GEMS_PER_WAVE times
	-- the wave number, and a boss wave BOSS_GEMS_TIMES as many. Matched to the owner's recordings of
	-- the reference game (2026-12-13), which pays in a straight line: about 13 gems on wave 4, 21 on
	-- 9, 155 on 95, 190 on 117 and 196 on 121, and a boss about twice a wave (29 on wave 5, 46 on 10,
	-- 390 on 120), bosses every 5 waves as here. So here: 8 on wave 1, 158 on 95, 200 on 121, the
	-- wave 10 boss 44 and the wave 120 boss 396. (Its 4,248 gems
	-- an hour is the offline rate; while playing at 2x it earns tens of thousands.)
	WAVE_GEMS = 6,
	WAVE_GEMS_PER_WAVE = 1.6,
	BOSS_GEMS_TIMES = 2,
	-- Past wave WAVE_GEMS_BONUS_FROM, each wave adds this share to its gems (wave 110 pays 1.3 times,
	-- wave 149 about 2.5 times), so stronger teams keep earning more an hour although the last waves are
	-- slow (owner, 2026-12-22: docs/CONTENT_REBALANCE.md, CB7). Not in the offline gems.
	WAVE_GEMS_BONUS_FROM = 100,
	WAVE_GEMS_BONUS = 0.03,
	-- Offline rewards (PlayerDataConfig.offlineGems): while away, a player earns OFFLINE_WAVES_PER_HOUR
	-- normal waves' gems an hour at their best wave, for up to OFFLINE_MAX_HOURS, paid when they come
	-- back after at least OFFLINE_MIN_MINUTES. The reference game's offline rate is 4,248 an hour at
	-- best wave 124 (owner's recording, 2026-12-13), about 21 of its waves' gems.
	OFFLINE_WAVES_PER_HOUR = 21,
	OFFLINE_MAX_HOURS = 48,
	OFFLINE_MIN_MINUTES = 5,
	-- Extra gems the first time each of these waves is cleared (wave = gems).
	MILESTONE_GEMS = {
		[10] = 100,
		[25] = 200,
		[50] = 300,
		[100] = 500,
	} :: { [number]: number },

	-- Player XP for clearing a wave: this many times the wave number.
	-- Was 10 until 2026-12-16. Story pays about the same player XP an hour (owner, 2026-12-23:
	-- StoryConfig.PLAYER_XP_MAX), so a change here needs one there.
	XP_PER_WAVE_NUMBER = 6,
	-- Heroes level by fighting too, not only from scrolls (owner, 2026-12-14; PLAN.md's "Heroes level
	-- by fighting"): every hero on the team gets this share of the player XP a cleared wave gives, so 3
	-- times the wave number in Infinite, and of a won story stage's XP before its player XP is held
	-- down (StoryConfig.PLAYER_XP_MAX). Claude's proposal, to be tuned: a
	-- hero levels half as fast as a player of the same level (both took 100 x level XP then; the player's curve is steeper since 2026-12-16), and from
	-- wave 60 on, each of the four gets more a wave than the wave's scrolls give one hero (300 a
	-- wave: a small one, and a medium one every fifth wave). (Written before 2026-12-16, when wave XP
	-- went to 6 and waves from 50 on pay a medium scroll each.)
	HERO_XP_SHARE = 0.5,
	-- XP it takes to go from level n to n + 1: this many times n squared. Was 100 times n until
	-- 2026-12-16 (level 100 in about 2.5 hours of play); the owner wants level 50 after about 2.5 hours
	-- of Story and Infinite, so 12 x n^2 (a model of a new player: level 10 in about 4 minutes, 25 in
	-- 31, 50 in 2.5 hours, 75 in 7.3 and 100 in about 17). Hero levels have their own curve (HeroStats).
	XP_PER_LEVEL = 12,

	-- XP scrolls for clearing a wave: small ones for every wave, and medium ones on top of that for
	-- a boss wave. Large ones aren't given by waves yet.
	WAVE_SMALL_SCROLLS = 1,
	BOSS_MEDIUM_SCROLLS = 1,
	-- From WAVE_MEDIUM_FROM on, every wave also pays WAVE_MEDIUM_SCROLLS medium scrolls (2026-12-16:
	-- Infinite is the best scroll farm, owner's rule).
	WAVE_MEDIUM_FROM = 50,
	WAVE_MEDIUM_SCROLLS = 1,

	-- A new save starts with no heroes: its free recruits (SummonConfig.FREE_RECRUITS) are its
	-- first heroes, and the best of them its team.

	-- The picture of a player who has no heroes yet, so everyone has one (owner, 2026-12-25). Once
	-- they have a team it's the first hero on it, until they pick their own (PlayersService).
	DEFAULT_ICON_HERO = "ArrowHero",
}

-- A wave's gems before the bonus past WAVE_GEMS_BONUS_FROM.
local function straightGems(wave: number): number
	return PlayerDataConfig.WAVE_GEMS + PlayerDataConfig.WAVE_GEMS_PER_WAVE * wave
end

-- Gems for clearing `wave` (a boss wave if `boss`).
function PlayerDataConfig.waveGems(wave: number, boss: boolean): number
	local past = math.max(wave - PlayerDataConfig.WAVE_GEMS_BONUS_FROM, 0)
	local gems = math.round(straightGems(wave) * (1 + PlayerDataConfig.WAVE_GEMS_BONUS * past))
	return if boss then gems * PlayerDataConfig.BOSS_GEMS_TIMES else gems
end

-- Gems an hour while offline, for a best wave of `bestWave`.
function PlayerDataConfig.offlineRate(bestWave: number): number
	return math.round(straightGems(math.max(bestWave, 1))) * PlayerDataConfig.OFFLINE_WAVES_PER_HOUR
end

-- Gems for `seconds` away (0 if under OFFLINE_MIN_MINUTES), capped at OFFLINE_MAX_HOURS.
function PlayerDataConfig.offlineGems(bestWave: number, seconds: number): number
	if seconds < PlayerDataConfig.OFFLINE_MIN_MINUTES * 60 then
		return 0
	end
	local hours = math.min(seconds / 3600, PlayerDataConfig.OFFLINE_MAX_HOURS)
	return math.floor(PlayerDataConfig.offlineRate(bestWave) * hours)
end

-- XP it takes to go from `level` to the next level.
function PlayerDataConfig.xpToNext(level: number): number
	return PlayerDataConfig.XP_PER_LEVEL * level * level
end

return PlayerDataConfig
