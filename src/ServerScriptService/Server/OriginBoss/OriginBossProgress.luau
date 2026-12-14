--!strict
local Features = game:GetService("ReplicatedStorage").Features
local Config = require(Features.OriginBoss.OriginBossConfig)
local Definitions = require(Features.OriginBoss.OriginBossDefinitions)
local Rules = require(Features.OriginBoss.OriginBossRules)
local RewardsConfig = require(Features.Rewards.RewardsConfig)
local GearDefinitions = require(Features.Gear.GearDefinitions)
local GearUpgrade = require(Features.Gear.GearUpgrade)
local GearTypes = require(Features.Gear.GearTypes)
local PlayerDataTypes = require(Features.PlayerData.PlayerDataTypes)
local Armory = require(script.Parent.Parent.Gear.Armory)
local Progress = require(script.Parent.Parent.PlayerData.Progress)
type Save = PlayerDataTypes.SaveData
type Boss = Definitions.Boss

export type Run = { boss: Boss, tier: number, squad: { string }, settled: boolean }
local OriginBossProgress = {}

function OriginBossProgress.prepare(data: Save, id: unknown, difficulty: unknown, squad: unknown): (Run?, string)
	local boss = if typeof(id) == "string" then Definitions.byId[id] else nil
	local tier = Rules.tierIndex(difficulty)
	if not boss or not tier then
		return nil, "INVALID BOSS OR TIER"
	end
	local allowed, reason = Rules.allowed(data.originBoss, boss.id, tier)
	if not allowed then
		return nil, reason
	end
	-- Only an omitted squad selects a default. Never silently replace a bad request.
	if squad == nil then
		squad = data.originBoss.squads[boss.origin] or Progress.bestTeam(data, boss.origin)
	end
	local ids, why = Rules.squad(boss, data.heroes, squad)
	if not ids then
		return nil, why
	end
	return { boss = boss, tier = tier, squad = ids, settled = false }, ""
end

-- Settle once on the server. A win spanning midnight counts on the new day.
function OriginBossProgress.finish(
	data: Save,
	run: Run,
	won: boolean,
	seconds: number,
	falls: number,
	rng: Random,
	now: number?
)
	if run.settled then
		return nil
	end
	run.settled = true
	local boss = run.boss
	local id, origin = boss.id, boss.origin
	local tier = Config.TIERS[run.tier]
	local save = data.originBoss
	local time = now or os.time()
	local day = RewardsConfig.dayOf(time)
	if save.day ~= day then
		save.day = day
		save.wins = {}
	end
	local paid = won and Rules.allowed(save, id, run.tier, time)
	local first = paid and not save.firstPaid[id .. "/" .. tier.name]
	local bonus = if first then tier.first else 0
	local gems = if paid then tier.gems else 0
	local ore = if paid then tier.ore else 0
	local sigils = if paid then tier.sigils else 0
	local drop: PlayerDataTypes.StoryDrop? = nil
	local soldGems, autoSold = 0, false
	if paid then
		save.wins[id] = (save.wins[id] or 0) + 1
		save.highest[id] = math.max(run.tier, save.highest[id] or 0)
		save.firstPaid[id .. "/" .. tier.name] = true
		save.sigils[origin] = (save.sigils[origin] or 0) + sigils
		data.gems += gems + bonus
		data.ore += ore
		local item = Rules.rollDrop(boss, run.tier, rng)
		if item then
			local quality = Armory.rollQuality(rng)
			drop = { gearId = item, quality = quality }
			autoSold = GearUpgrade.autoSells(data.gearAutoSell, item, quality)
			if autoSold or not Armory.give(data, item, quality) then
				soldGems = Armory.sellDrop(data, item, quality)
			end
		end
	end
	return {
		boss = id,
		tier = tier.name,
		won = won,
		paid = paid,
		first = first,
		firstGems = bonus,
		gems = gems,
		ore = ore,
		sigils = sigils,
		sigilsOwned = save.sigils[origin] or 0,
		drop = drop,
		soldGems = soldGems,
		autoSold = autoSold,
		seconds = seconds,
		falls = falls,
		winsLeft = Rules.winsLeft(save, id, time),
	}
end

function OriginBossProgress.craft(data: Save, id: unknown, rng: Random): (GearTypes.GearSave?, string)
	if typeof(id) ~= "string" then
		return nil, "INVALID PIECE"
	end
	local boss = Definitions.byPiece[id]
	local definition = GearDefinitions[id]
	if not boss or not definition then
		return nil, "INVALID PIECE"
	end
	local price = Config.CRAFT[definition.rarity]
	local wallet = data.originBoss.sigils
	if not price or (wallet[boss.origin] or 0) < price then
		return nil, "NOT ENOUGH SIGILS"
	end
	local piece = Armory.give(data, id, Armory.rollQuality(rng))
	if not piece then
		return nil, "YOUR BAG IS FULL"
	end
	wallet[boss.origin] -= price
	local entry = data.gearLog[#data.gearLog]
	if entry and entry.kind == "Gain" then
		entry.kind = "Craft"
	end
	return piece, ""
end

return OriginBossProgress
