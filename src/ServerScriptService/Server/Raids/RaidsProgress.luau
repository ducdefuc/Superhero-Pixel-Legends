--!strict
-- A raid in a player's save (docs/RAIDS.md, RD4): checks a solo raid can start, and settles one
-- that ended: the pay, the gear roll, the unlocks and RAIDS WON.
local Features = game:GetService("ReplicatedStorage").Features
local Config = require(Features.Raids.RaidsConfig)
local Definitions = require(Features.Raids.RaidsDefinitions)
local Rules = require(Features.Raids.RaidsRules)
local Passes = require(Features.Shop.Passes)
local GearDefinitions = require(Features.Gear.GearDefinitions)
local GearUpgrade = require(Features.Gear.GearUpgrade)
local PlayerDataTypes = require(Features.PlayerData.PlayerDataTypes)
local Armory = require(script.Parent.Parent.Gear.Armory)
local RewardsProgress = require(script.Parent.Parent.Rewards.RewardsProgress)
type Save = PlayerDataTypes.SaveData
type Boss = Definitions.Boss

-- One raid: the boss, the difficulty (1 to 3), the team, whether it was settled, and a piece the
-- admin tools forced for its win (nil for the roll).
export type Run = {
	boss: Boss,
	difficulty: number,
	squad: { string },
	useActiveTeam: boolean?,
	settled: boolean,
	-- How it ended, nil while it's being fought.
	won: boolean?,
	forced: string?,
	repeated: boolean?,
}

export type Result = {
	boss: string,
	difficulty: string,
	bossLeft: number?,
	won: boolean,
	gems: number,
	scroll: string,
	scrolls: number,
	ore: number,
	tokens: number,
	-- The piece that dropped (in the bag, or sold: soldGems), nil for none.
	drop: PlayerDataTypes.StoryDrop?,
	soldGems: number,
	autoSold: boolean,
	-- The roll is saved until there is room after AUTO RAID.
	pending: PlayerDataTypes.StoryDrop?,
	-- What the win opened, as "id/Difficulty" keys.
	opened: { string },
	raidsWon: number,
	seconds: number,
	falls: number,
}

local RaidsProgress = {}

-- Whether the bag is full: AUTO RAID stops then, so a rare piece is never sold by accident.
function RaidsProgress.bagFull(data: Save): boolean
	return #data.gear + #data.raids.pending >= Passes.gearBag(data)
end

-- A solo raid on the boss `id` at `difficulty`, with `squad` (hero ids, front first). Nil and why
-- not if it can't start.
function RaidsProgress.prepare(data: Save, id: unknown, difficulty: unknown, squad: unknown): (Run?, string)
	local boss = if typeof(id) == "string" then Definitions.byId[id] else nil
	local index = Rules.difficultyIndex(difficulty)
	if not boss or not index then
		return nil, "NO SUCH RAID"
	end
	local open, reason = Rules.open(data.raids, boss.id, index)
	if not open then
		return nil, reason
	end
	-- Solo raids follow the player's active team (`data.team`) when `squad` is omitted, preserving
	-- slot positions and allowing partial teams just like Story, World Boss, and Infinite.
	if squad == nil then
		local main = {}
		for _, heroId in data.team do
			if heroId ~= "" and data.heroes[heroId] then
				table.insert(main, heroId)
			end
		end
		if #main == 0 then
			return nil, "RECRUIT YOUR TEAM FIRST"
		end
		return { boss = boss, difficulty = index, squad = main, useActiveTeam = true, settled = false }, ""
	end
	local ids, why = Rules.squad(data.heroes, squad)
	if not ids then
		return nil, why
	end
	return { boss = boss, difficulty = index, squad = ids, settled = false }, ""
end

-- Settles the raid once, on the server: a win pays, rolls for gear, counts and opens what it opens.
-- A loss costs nothing. Returns what to tell the player (nil if it was settled already).
function RaidsProgress.finish(
	data: Save,
	run: Run,
	won: boolean,
	seconds: number,
	falls: number,
	rng: Random,
	bossHealth: { hp: number, maxHp: number }?
): Result?
	if run.settled then
		return nil
	end
	run.settled = true
	run.won = won
	local boss = run.boss
	local index = run.difficulty
	local save = data.raids
	local pay = Rules.pay(boss, index)
	local result: Result = {
		boss = boss.id,
		difficulty = Config.DIFFICULTIES[index],
		won = won,
		bossLeft = if not won and bossHealth
			then math.clamp(math.ceil(bossHealth.hp * 100 / math.max(1, bossHealth.maxHp)), 1, 100)
			else nil,
		gems = 0,
		scroll = pay.scroll,
		scrolls = 0,
		ore = 0,
		tokens = 0,
		drop = nil,
		soldGems = 0,
		autoSold = false,
		pending = nil,
		opened = {},
		raidsWon = save.won,
		seconds = seconds,
		falls = falls,
	}
	if not won then
		return result
	end
	local before = Rules.openKeys(save)
	local key = Rules.key(boss.id, index)
	save.wins[key] = (save.wins[key] or 0) + 1
	save.highest[boss.id] = math.max(index, save.highest[boss.id] or 0)
	save.won += 1
	result.raidsWon = save.won
	RewardsProgress.track(data, "raidWins", 1)
	for opened in Rules.openKeys(save) do
		if not before[opened] then
			table.insert(result.opened, opened)
		end
	end
	table.sort(result.opened)
	local gems, ore = Passes.gems(data, pay.gems), Passes.ore(data, pay.ore)
	data.gems += gems
	data.scrolls[pay.scroll] += pay.scrolls
	data.ore += ore
	data.emblemTokens += pay.tokens
	result.gems, result.scrolls, result.ore, result.tokens = gems, pay.scrolls, ore, pay.tokens
	local item = run.forced or Rules.rollDrop(boss, index, rng, Passes.dropTimes(data))
	if item then
		local quality = Armory.rollQuality(rng)
		if GearDefinitions[item] == nil or (run.repeated and RaidsProgress.bagFull(data)) then
			local pending = { gearId = item, quality = quality }
			table.insert(save.pending, pending)
			result.pending = table.clone(pending)
			return result
		end
		result.drop = { gearId = item, quality = quality }
		result.autoSold = GearUpgrade.autoSells(data.gearAutoSell, item, quality)
		if result.autoSold or not Armory.give(data, item, quality) then
			result.soldGems = Armory.sellDrop(data, item, quality)
		end
	end
	return result
end

return RaidsProgress
