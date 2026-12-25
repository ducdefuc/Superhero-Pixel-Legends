-- Story re-check from KIT_PLAN.md. Run on a local playtest server.
-- Four unascended Rare heroes, a slot each. Only prior chapters supply gear. Act 1 only: this team can't
-- reach the later acts' powers (tools/battle/story_act.luau fights those).
local f = game.ReplicatedStorage.Features
local defs = require(f.Story.StoryDefinitions)
local rules = require(f.Story.StoryRules)
local stats = require(f.Heroes.HeroStats)
local heroes = require(f.Heroes.HeroDefinitions)
local gear = require(f.Gear.GearDefinitions)
local gearStats = require(f.Gear.GearStats)
local sim = require(game.ServerScriptService.Server.Battle.BattleSim)
local dt = 1 / require(f.Battle.BattleConfig).TICK_RATE
local ids = { "Mpaku", "AgentHero", "ArrowHero", "NicholasFurios" }

local function party(act, chapter, seed, target)
	local available = { Weapon = {}, Armor = {}, Accessory = {} }
	for previous = 1, chapter - 1 do
		for _, id in rules.chapterGear(act, previous) do
			local g = gear[id]
			if g.rarity == "Rare" or g.rarity == "Epic" then
				table.insert(available[g.slot], id)
			end
		end
	end
	local team = {}
	for slot, id in ids do
		assert(heroes[id].rarity == "Rare", id)
		local pieces = {}
		for i, kind in { "Weapon", "Armor", "Accessory" } do
			local pool = available[kind]
			if #pool > 0 then
				local index = (seed + slot - 2) % #pool + 1
				table.insert(pieces, { id = i, gearId = pool[index], hero = id, quality = 0.5, level = 0 })
			end
		end
		team[slot] = { id = id, slot = slot, grade = 0, pieces = pieces, gear = gearStats.bonus(pieces, id) }
	end
	-- Stop at the first whole level that reaches the recommendation.
	for level = 1, stats.MAX_LEVEL do
		local power = 0
		for _, hero in team do
			hero.level = level
			power += stats.power(hero.id, level, hero.grade, hero.gear)
		end
		if power >= target then
			return team
		end
	end
	error("Power exceeds the Rare test team's level cap at " .. target)
end

local function fight(team, plan, seed)
	local b = sim.new(team, Random.new(seed), 1, true, nil, plan)
	b.auto = true
	for _ = 1, math.ceil(600 / dt) do
		for _, e in sim.step(b, dt) do
			if e.kind == "StageOver" then
				return e
			end
		end
	end
	error("Stalled stage " .. plan.key)
end

local function check(key, seeds)
	local act, chapter, stage = defs.find(key)
	local plan = assert(rules.plan(key, "Normal"))
	local target = rules.recommendedPower(rules.level(key, "Normal"))
	local wins, perfect, seconds, maxLevel = 0, 0, 0, 0
	for seed = 1, seeds do
		local team = party(act.number, chapter.number, seed, target)
		maxLevel = math.max(maxLevel, team[1].level)
		local e = fight(team, plan, seed)
		if e.won then
			wins += 1
			if rules.stars(stage, e.falls, e.seconds) == 3 then
				perfect += 1
			end
		end
		seconds += e.seconds
		task.wait()
	end
	return { key, stage.kind, ids[3], maxLevel, wins, perfect, math.round(seconds / seeds * 10) / 10 }
end

assert(#rules.problems() == 0, "Invalid stage data")
local results = { stages = {}, matchup = {} }
for _, key in defs.playableKeys() do
	if defs.numbers(key) == 1 then
		table.insert(results.stages, check(key, 8))
	end
end

-- Gecko is a Mutant. Compare the all-Skill squad with one Rare Tech swap.
for _, id in { "ArrowHero", "GalaxyLord", "ZapperHero", "RocketVermin", "RedSkeleton" } do
	ids[3] = id
	table.insert(results.matchup, check("1-10-2", 32))
end
return results
