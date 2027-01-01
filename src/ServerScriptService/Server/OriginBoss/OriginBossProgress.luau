--!strict
local Features = game:GetService("ReplicatedStorage").Features
local Config = require(Features.OriginBoss.OriginBossConfig)
local Definitions = require(Features.OriginBoss.OriginBossDefinitions)
local Rules = require(Features.OriginBoss.OriginBossRules)
local GearUpgrade = require(Features.Gear.GearUpgrade)
local Passes = require(Features.Shop.Passes)
local PlayerDataTypes = require(Features.PlayerData.PlayerDataTypes)
local Armory = require(script.Parent.Parent.Gear.Armory)
local Progress = require(script.Parent.Parent.PlayerData.Progress)
local RewardsProgress = require(script.Parent.Parent.Rewards.RewardsProgress)
local GemFlow = require(script.Parent.Parent.Analytics.GemFlow)
type Save = PlayerDataTypes.SaveData
type Boss = Definitions.Boss

export type Run = { boss: Boss, tier: number, squad: { string }, settled: boolean }
local OriginBossProgress = {}

function OriginBossProgress.prepare(
	data: Save,
	id: unknown,
	difficulty: unknown,
	squad: unknown,
	now: number?
): (Run?, string)
	local boss = if typeof(id) == "string" then Definitions.byId[id] else nil
	local tier = Rules.tierIndex(difficulty)
	if not boss or not tier then
		return nil, "INVALID BOSS OR TIER"
	end
	local allowed, reason = Rules.allowed(data.originBoss, boss.id, tier, now)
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

-- Settle once on the server. A fight spanning an hourly reset counts when the boss falls.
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
	local id = boss.id
	local tier = Config.TIERS[run.tier]
	local save = data.originBoss
	local time = now or os.time()
	RewardsProgress.track(data, "originPlays", 1, time)
	local hour = Rules.hourOf(time)
	if save.hour ~= hour then
		save.hour = hour
		save.wins = {}
	end
	local paid = won and Rules.allowed(save, id, run.tier, time)
	local first = paid and not save.firstPaid[id .. "/" .. tier.name]
	-- 2x GEMS and VIP raise every fight's gems (Passes.gems), first wins too, and VIP its ore.
	local bonus = if first then Passes.gems(data, tier.first) else 0
	local gems = if paid then Passes.gems(data, tier.gems) else 0
	local ore = if paid then Passes.ore(data, tier.ore) else 0
	local drop: PlayerDataTypes.StoryDrop? = nil
	local soldGems, autoSold = 0, false
	if paid then
		save.wins[id] = (save.wins[id] or 0) + 1
		save.highest[id] = math.max(run.tier, save.highest[id] or 0)
		save.firstPaid[id .. "/" .. tier.name] = true
		RewardsProgress.track(data, "originWins", 1, time)
		data.gems += gems + bonus
		GemFlow.note(data, "Gems", gems + bonus, "Origin Boss")
		data.ore += ore
		local item = Rules.rollDrop(boss, run.tier, rng, Passes.dropTimes(data))
		if item then
			local quality = Armory.rollQuality(rng)
			drop = { gearId = item, quality = quality }
			autoSold = GearUpgrade.autoSells(data, item, quality)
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
		drop = drop,
		soldGems = soldGems,
		autoSold = autoSold,
		seconds = seconds,
		falls = falls,
		winsLeft = Rules.winsLeft(save, id, time),
	}
end

return OriginBossProgress
