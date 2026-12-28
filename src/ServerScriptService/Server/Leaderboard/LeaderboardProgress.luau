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
local VipRules = require(ReplicatedStorage.Features.Shop.VipRules)

local LeaderboardProgress = {}

export type HeroPower = { heroId: string, power: number }

-- The save's numbers, and the power of each of its heroes, strongest first (on the team or not, with
-- its gear, emblem, Bond and the equipped pet).
function LeaderboardProgress.numbers(data: PlayerDataTypes.SaveData): (LeaderboardRules.Numbers, { HeroPower })
	local bonuses = EmblemStats.heroBonuses(
		data.gear,
		data.emblems,
		data.heroes,
		PetStats.equippedPassive(data.pets, data.equippedPet)
	)
	local heroes: { HeroPower } = {}
	for heroId, hero in data.heroes do
		if HeroDefinitions[heroId] then
			local power = HeroStats.power(heroId, hero.level, hero.grade, bonuses[heroId], hero.ascended)
			table.insert(heroes, { heroId = heroId, power = power })
		end
	end
	table.sort(heroes, function(a: HeroPower, b: HeroPower): boolean
		if a.power ~= b.power then
			return a.power > b.power
		end
		return a.heroId < b.heroId
	end)
	return {
		power = HeroStats.teamPower(data.team, data.heroes, bonuses),
		level = data.level,
		xp = data.xp,
		wave = data.bestWave,
		waveAt = data.bestWaveAt,
		hero = if heroes[1] then heroes[1].power else 0,
		summons = data.rewards.stats.summons or 0,
		playtime = data.playtime,
		vipXp = if VipRules.level(data) > 0 then VipRules.xp(data) else nil,
		vipHidden = data.settings.hideVip,
	},
		heroes
end

return LeaderboardProgress
