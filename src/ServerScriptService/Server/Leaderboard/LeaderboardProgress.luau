--!strict
-- What a save scores on the leaderboards (docs/LEADERBOARD.md), worked out on plain data: the power
-- it has right now, as the battle screen and the Heroes menu show it, and the numbers it already
-- counts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local LeaderboardRules = require(ReplicatedStorage.Features.Leaderboard.LeaderboardRules)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)

local LeaderboardProgress = {}

-- The save's numbers, and the id of its strongest hero (on the team or not, with its gear, emblem,
-- Bond and the equipped pet), nil for a save without heroes.
function LeaderboardProgress.numbers(data: PlayerDataTypes.SaveData): (LeaderboardRules.Numbers, string?)
	local bonuses = EmblemStats.heroBonuses(
		data.gear,
		data.emblems,
		data.heroes,
		PetStats.equippedPassive(data.pets, data.equippedPet)
	)
	local strongest: string? = nil
	local best = 0
	for heroId, hero in data.heroes do
		if HeroDefinitions[heroId] then
			local power = HeroStats.power(heroId, hero.level, hero.grade, bonuses[heroId], hero.ascended)
			if strongest == nil or power > best or (power == best and heroId < strongest) then
				strongest = heroId
				best = power
			end
		end
	end
	return {
		power = HeroStats.teamPower(data.team, data.heroes, bonuses),
		level = data.level,
		xp = data.xp,
		wave = data.bestWave,
		waveAt = data.bestWaveAt,
		hero = best,
		summons = data.rewards.stats.summons or 0,
		playtime = data.playtime,
	},
		strongest
end

return LeaderboardProgress
