--!strict
-- Changes to a save's progress, worked out on plain data (no Roblox instances), so they can be
-- tested on their own: what a cleared wave gives, levelling up, the starting heroes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local PlayerDataConfig = require(ReplicatedStorage.Features.PlayerData.PlayerDataConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Waves = require(ReplicatedStorage.Features.Battle.Waves)

type SaveData = PlayerDataTypes.SaveData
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
			data.heroes[heroId] = { level = 1, grade = 0 }
		end
	end
	if #data.team == 0 then
		data.team = table.clone(PlayerDataConfig.STARTER_TEAM)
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

-- The team to fight with: the saved team without any hero that isn't in the game (any more), or
-- the starting team if nothing is left.
function Progress.battleTeam(data: SaveData): { string }
	local team = {}
	for _, heroId in data.team do
		if HeroDefinitions[heroId] and data.heroes[heroId] then
			table.insert(team, heroId)
		end
	end
	if #team == 0 then
		return table.clone(PlayerDataConfig.STARTER_TEAM)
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
	}
end

return Progress
