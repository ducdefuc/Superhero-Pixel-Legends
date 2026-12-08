--!strict
-- Changes to a save's progress, worked out on plain data (no Roblox instances), so they can be
-- tested on their own: what a cleared wave gives, levelling up (the player and their heroes), the
-- team, the starting heroes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PlayerDataConfig = require(ReplicatedStorage.Features.PlayerData.PlayerDataConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Waves = require(ReplicatedStorage.Features.Battle.Waves)

type SaveData = PlayerDataTypes.SaveData
type HeroSave = PlayerDataTypes.HeroSave
type TeamMember = BattleTypes.TeamMember
type WaveRewards = PlayerDataTypes.WaveRewards
type PlayerView = PlayerDataTypes.PlayerView

local Progress = {}

-- An empty save. New saves start as a copy of this; saves made before a field existed get that
-- field from here when they load.
function Progress.template(): SaveData
	return {
		gems = 0,
		scrolls = { small = 0, medium = 0, large = 0 },
		level = 1,
		xp = 0,
		heroes = {},
		team = {},
		bestWave = 0,
		checkpoint = 1,
		settings = { speed = 1, auto = false },
		starterGiven = false,
	}
end

-- Gives a new save its starting heroes, once.
function Progress.giveStarter(data: SaveData)
	if data.starterGiven then
		return
	end
	data.starterGiven = true
	for _, heroId in PlayerDataConfig.STARTER_TEAM do
		if data.heroes[heroId] == nil then
			data.heroes[heroId] = { level = 1, xp = 0, grade = 0 }
		end
	end
	if #data.team == 0 then
		data.team = table.clone(PlayerDataConfig.STARTER_TEAM)
	end
end

-- Fills in what saves made before a hero field existed are missing (ProfileStore's Reconcile only
-- fills in the top level).
function Progress.normalize(data: SaveData)
	for _, hero in data.heroes do
		local loose = hero :: any
		loose.xp = if typeof(loose.xp) == "number" then loose.xp else 0
		loose.grade = if typeof(loose.grade) == "number" then loose.grade else 0
		loose.level = if typeof(loose.level) == "number" then math.clamp(loose.level, 1, HeroStats.MAX_LEVEL) else 1
	end
end

-- Adds player XP, levelling up as many times as it fills. Returns the levels gained.
function Progress.addXp(data: SaveData, xp: number): number
	data.xp += xp
	local gained = 0
	while data.xp >= PlayerDataConfig.xpToNext(data.level) do
		data.xp -= PlayerDataConfig.xpToNext(data.level)
		data.level += 1
		gained += 1
	end
	return gained
end

-- Gives what clearing `wave` is worth, and moves the best wave and the checkpoint on.
function Progress.clearWave(data: SaveData, wave: number): WaveRewards
	local boss = Waves.isBossWave(wave)
	local milestone = if wave > data.bestWave then PlayerDataConfig.MILESTONE_GEMS[wave] or 0 else 0
	local rewards: WaveRewards = {
		gems = (if boss then PlayerDataConfig.BOSS_GEMS else PlayerDataConfig.WAVE_GEMS) + milestone,
		xp = PlayerDataConfig.XP_PER_WAVE_NUMBER * wave,
		smallScrolls = PlayerDataConfig.WAVE_SMALL_SCROLLS,
		mediumScrolls = if boss then PlayerDataConfig.BOSS_MEDIUM_SCROLLS else 0,
		milestoneGems = milestone,
		levelsGained = 0,
	}
	data.gems += rewards.gems
	data.scrolls.small += rewards.smallScrolls
	data.scrolls.medium += rewards.mediumScrolls
	rewards.levelsGained = Progress.addXp(data, rewards.xp)
	data.bestWave = math.max(data.bestWave, wave)
	-- The wave a defeat (or coming back later) restarts from.
	data.checkpoint = Waves.checkpointFor(wave + 1)
	return rewards
end

-- Levels the hero up once with the player's XP scrolls, smallest first, using only as many as the
-- level takes; XP a scroll gives beyond that stays with the hero for its next level. Returns
-- whether it levelled up (not if the player doesn't own the hero, it's at MAX_LEVEL or there
-- aren't enough scrolls).
function Progress.levelUpHero(data: SaveData, heroId: string): boolean
	local hero: HeroSave? = data.heroes[heroId]
	if hero == nil or HeroDefinitions[heroId] == nil or hero.level >= HeroStats.MAX_LEVEL then
		return false
	end
	local scrolls = data.scrolls :: any
	local needed = HeroStats.xpToNext(hero.level) - hero.xp
	local available = 0
	for _, kind in HeroStats.SCROLL_ORDER do
		available += scrolls[kind] * HeroStats.SCROLL_XP[kind]
	end
	if available < needed then
		return false
	end
	for _, kind in HeroStats.SCROLL_ORDER do
		while needed > 0 and scrolls[kind] > 0 do
			scrolls[kind] -= 1
			hero.xp += HeroStats.SCROLL_XP[kind]
			needed -= HeroStats.SCROLL_XP[kind]
		end
	end
	-- A big scroll can be worth more than one level.
	while hero.level < HeroStats.MAX_LEVEL and hero.xp >= HeroStats.xpToNext(hero.level) do
		hero.xp -= HeroStats.xpToNext(hero.level)
		hero.level += 1
	end
	if hero.level >= HeroStats.MAX_LEVEL then
		hero.xp = 0
	end
	return true
end

-- Makes `team` (hero ids, front slot first) the saved team, if it's a team the player can field:
-- heroes they own, each once, and as many as they own up to a full team. Returns whether it did.
function Progress.setTeam(data: SaveData, team: { string }): boolean
	local owned = 0
	for heroId in data.heroes do
		if HeroDefinitions[heroId] then
			owned += 1
		end
	end
	if #team == 0 or #team ~= math.min(owned, #BattleConfig.HERO_HOME_X) then
		return false
	end
	local seen = {}
	for _, heroId in team do
		if HeroDefinitions[heroId] == nil or data.heroes[heroId] == nil or seen[heroId] then
			return false
		end
		seen[heroId] = true
	end
	data.team = table.clone(team)
	return true
end

-- The team to fight with, with each hero's level and grade: the saved team without any hero that
-- isn't in the game (any more), or the starting team at level 1 if nothing is left.
function Progress.battleTeam(data: SaveData): { TeamMember }
	local team: { TeamMember } = {}
	for _, heroId in data.team do
		local hero = data.heroes[heroId]
		if HeroDefinitions[heroId] and hero then
			table.insert(team, { id = heroId, level = hero.level, grade = hero.grade })
		end
	end
	if #team == 0 then
		for _, heroId in PlayerDataConfig.STARTER_TEAM do
			table.insert(team, { id = heroId, level = 1, grade = 0 })
		end
	end
	return team
end

function Progress.view(data: SaveData): PlayerView
	return {
		gems = data.gems,
		scrolls = table.clone(data.scrolls),
		level = data.level,
		xp = data.xp,
		xpToNext = PlayerDataConfig.xpToNext(data.level),
		bestWave = data.bestWave,
		heroes = table.clone(data.heroes),
		team = table.clone(data.team),
	}
end

return Progress
