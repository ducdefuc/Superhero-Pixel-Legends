-- Run in a local Studio playtest's Server data model. Compare the same teams and
-- seeds four ways. Rotate real loadouts so each form, item and pet gets a turn.
local features = game.ReplicatedStorage.Features
local sim = require(game.ServerScriptService.Server.Battle.BattleSim)
local config = require(features.Battle.BattleConfig)
local heroes = require(features.Heroes.HeroDefinitions)
local stats = require(features.Heroes.HeroStats)
local gear = require(features.Gear.GearDefinitions)
local gearStats = require(features.Gear.GearStats)
local pets = require(features.Pets.PetDefinitions)
local dt = 1 / config.TICK_RATE
local quality = 0.75
-- Use 1, 0, 10 for the early wave comparison against the historical KitLab fixtures.
local level, grade, firstWave = 60, 2, 80
local seconds = 90

local function list(defs, matches)
	local ids = {}
	for id, def in defs do
		if matches(def) then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return ids
end

local function pick(ids, index)
	return ids[(index - 1) % #ids + 1]
end

local petIds = list(pets, function()
	return true
end)
local count = #petIds
local slots = {}
local itemCount = 0
for i, slot in { "Weapon", "Armor", "Accessory" } do
	slots[i] = list(gear, function(g)
		return g.slot == slot
	end)
	itemCount += #slots[i]
	count = math.max(count, math.ceil(#slots[i] / 4))
end
local teams = {}
local forms = 0
for i, role in { "Tank", "Fighter", "Range", "Support" } do
	local roster = {}
	local ids = list(heroes, function(h)
		return h.role == role
	end)
	for _, id in ids do
		assert(not id:match("^KitLab"), "Wait for KitLab.run to finish first")
		table.insert(roster, { id = id, slot = i, level = level, grade = grade })
		if stats.canAscend(id) then
			table.insert(roster, { id = id, slot = i, level = level, grade = grade, ascended = true })
		end
	end
	teams[i] = roster
	forms += #roster
	count = math.max(count, #roster)
end

-- Count only progress beyond the starting point. After a wipe the team
-- can replay waves from an earlier checkpoint, which must not inflate clears.
local function run(index, withGear, withPet, total)
	local team = {}
	for i, roster in teams do
		local hero = table.clone(pick(roster, index))
		if withGear then
			local pieces = {}
			for j, ids in slots do
				local id = pick(ids, (index - 1) * 4 + i)
				pieces[j] = { id = j, gearId = id, hero = hero.id, quality = quality, level = 0 }
			end
			hero.pieces = pieces
			hero.gear = gearStats.bonus(pieces, hero.id)
		end
		team[i] = hero
	end
	local pet = if withPet then { petId = pick(petIds, index), quality = quality, stars = 0 } else nil
	local battle = sim.new(team, Random.new(index), firstWave, false, pet)
	battle.auto = true
	local best = firstWave - 1
	local steps = 0
	while battle.elapsed < seconds do
		steps += 1
		assert(steps < 20 * seconds / dt, "Stalled team " .. index)
		for _, e in sim.step(battle, dt) do
			if e.kind == "WaveCleared" then
				best = math.max(best, e.wave)
			elseif total[e.kind] then
				total[e.kind] += 1
			end
		end
	end
	total.cleared += best - firstWave + 1
end

local result = {
	level = level,
	grade = grade,
	firstWave = firstWave,
	forms = forms,
	items = itemCount,
	pets = #petIds,
	teams = count,
}
for i, mode in { "plain", "gear", "pet", "both" } do
	local total = { cleared = 0, Defeat = 0, Ultimate = 0, GearAbility = 0, PetSkill = 0 }
	for index = 1, count do
		run(index, i == 2 or i == 4, i >= 3, total)
		task.wait()
	end
	assert(total.cleared > 0 and total.Ultimate > 0, mode)
	assert((total.GearAbility > 0) == (i == 2 or i == 4), mode)
	assert((total.PetSkill > 0) == (i >= 3), mode)
	result[mode] = total
end
return result
