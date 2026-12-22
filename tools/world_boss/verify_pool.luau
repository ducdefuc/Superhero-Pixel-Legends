-- CB2's check (docs/CONTENT_REBALANCE.md, "The Snap bug"): no hero, gear piece or pet deals damage that
-- grows with a World Boss's HP, which is the pool every server shares. Run it on the Studio server in
-- Play (execute_luau, Server); synthetic saves only. Each team fights the same boss with 25 billion HP
-- and with 1,000 times as much, both full and nearly beaten (4% left): the damage it deals must be about
-- the same. Then Gauntlet Titan's Snap: a normal Divine ultimate's damage on a World Boss, and still a
-- tenth of a raid boss's HP.
-- GROUPS picks what to run: all of it takes a few minutes. Returns one line per failure, then each
-- group's count. Admin mode's UNKILLABLE keeps the team up, so every fight gets past his twist (40 s:
-- Infinity's Star Twin and its damage on him) at both sizes.
local GROUPS = { "snap", "pets", "gear", "ascended", "heroes" }
local SECONDS = 75
local POOL = 25_000_000_000
local MORE = 1000
local ALLOWED = 1.5 -- the damage may differ by this much (his ultimates come at other moments)

local f = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local sim = require(server.Battle.BattleSim)
local progress = require(server.PlayerData.Progress)
local armory = require(server.Gear.Armory)
local stats = require(f.Heroes.HeroStats)
local heroes = require(f.Heroes.HeroDefinitions)
local gear = require(f.Gear.GearDefinitions)
local petDefs = require(f.Pets.PetDefinitions)
local bosses = require(f.WorldBoss.WorldBossDefinitions).BOSSES
local rules = require(f.WorldBoss.WorldBossRules)
local raids = require(f.Raids.RaidsDefinitions)
local raidRules = require(f.Raids.RaidsRules)
local dt = 1 / require(f.Battle.BattleConfig).TICK_RATE
local POWER = 300000 -- his attack; low enough that a team lasts

local fails: { string } = {}
local ran = 0

local function team(ids: { string }, ascended: boolean?, pieces: { { string } }?)
	local data = progress.template()
	progress.giveAllHeroes(data)
	data.gear = {}
	local members = {}
	for slot, id in ids do
		local hero = data.heroes[id]
		hero.level, hero.grade, hero.bondLevel = 100, 5, 10
		hero.ascended = if ascended and stats.canAscend(id) then true else nil
		for _, gearId in if pieces then pieces[slot] or {} else {} do
			local piece = assert(armory.give(data, gearId, 1), "No gear " .. gearId)
			piece.hero, piece.level = id, 10
		end
		members[slot] = assert(progress.battleMember(data, id, slot), "Invalid hero " .. id)
	end
	return members
end

local function fight(members, pet, plan, seed: number, watch: ((any, any) -> ())?)
	local battle = sim.new(members, Random.new(seed), 1, true, pet, plan)
	battle.auto = true
	battle.unkillable = true
	for frame = 1, math.ceil(SECONDS / dt) do
		local over = false
		for _, e in sim.step(battle, dt) do
			if watch then
				watch(battle, e)
			end
			over = over or e.kind == "StageOver"
		end
		if over then
			break
		end
		if frame % 1500 == 0 then
			task.wait()
		end
	end
	return battle
end

-- The same team against the same boss, at two sizes of his pool.
local function compare(name: string, members, pet, boss)
	for _, share in { 1, 0.04 } do
		local dealt = {}
		for index, size in { POOL, POOL * MORE } do
			dealt[index] = fight(members, pet, rules.plan(boss, POWER, size, size * share), 7).world.view.dealt
		end
		ran += 1
		local ratio = dealt[2] / math.max(dealt[1], 1)
		if ratio > ALLOWED or ratio < 1 / ALLOWED or dealt[1] > POOL * 0.04 * 0.5 then
			table.insert(
				fails,
				string.format("%s, %s at %d%%: %.3g, then %.3g", name, boss.id, share * 100, dealt[1], dealt[2])
			)
		end
	end
	task.wait()
end

local ids = {}
for id in heroes do
	table.insert(ids, id)
end
table.sort(ids)

local function run(group: string)
	if group == "heroes" or group == "ascended" then
		local list = {}
		for _, id in ids do
			if group == "heroes" or stats.canAscend(id) then
				table.insert(list, id)
			end
		end
		for first = 1, #list, 4 do
			local names = {}
			for index = first, math.min(first + 3, #list) do
				table.insert(names, list[index])
			end
			compare(table.concat(names, "+"), team(names, group == "ascended"), nil, bosses[first // 4 % #bosses + 1])
		end
	elseif group == "gear" then
		local bySlot: { [string]: { string } } = { Weapon = {}, Armor = {}, Accessory = {} }
		for id, piece in gear do
			table.insert(bySlot[piece.slot], id)
		end
		local most = 0
		for _, list in bySlot do
			table.sort(list)
			most = math.max(most, #list)
		end
		local wearers = { "RockHero", "AngryHero", "FlameHero", "JeanGravy" }
		for first = 1, most, 4 do
			local pieces = {}
			for slot = 1, 4 do
				pieces[slot] = {}
				for _, list in bySlot do
					table.insert(pieces[slot], list[(first + slot - 2) % #list + 1])
				end
			end
			compare(
				`gear {first} to {first + 3} of each slot`,
				team(wearers, true, pieces),
				nil,
				bosses[first // 4 % #bosses + 1]
			)
		end
	elseif group == "pets" then
		local members = team({ "RockHero", "AngryHero", "FlameHero", "JeanGravy" }, true)
		local index = 0
		for id in petDefs do
			if type(petDefs[id]) == "table" and petDefs[id].skill then
				index += 1
				compare("pet " .. id, members, { petId = id, quality = 1, stars = 5 }, bosses[index % #bosses + 1])
			end
		end
	elseif group == "snap" then
		-- Each boss, and the copying hero beside him.
		for _, boss in bosses do
			compare("GauntletTitan", team({ "GauntletTitan" }), nil, boss)
		end
		compare(
			"GauntletTitan and Job Master, who copies him",
			team({ "GauntletTitan", "JobMasterHero" }, true),
			nil,
			bosses[1]
		)
		-- Snap itself on a World Boss: between 4 and 25 times his attack (7x, a crit, Might).
		local member = team({ "GauntletTitan" })
		for _, boss in bosses do
			local hits = 0
			fight(member, nil, rules.plan(boss, POWER, POOL, POOL), 3, function(battle, e)
				if e.kind == "Hit" and e.ultimate and e.target == battle.world.boss.id then
					hits += 1
					local times = e.damage / battle.fighters[1].attack
					if times < 4 or times > 25 then
						table.insert(fails, string.format("Snap on %s: %.3g times his attack", boss.id, times))
					end
				end
			end)
			ran += 1
			if hits == 0 then
				table.insert(fails, "Snap never hit " .. boss.id)
			end
		end
		-- On a raid boss it still takes a tenth of what he has left.
		local hits = 0
		fight(member, nil, raidRules.plan(raids.BOSSES[2], 3), 3, function(battle, e)
			if e.kind == "Hit" and e.ultimate and e.source == battle.fighters[1].id then
				hits += 1
				local share = e.damage / (e.hp + e.damage)
				if math.abs(share - 0.1) > 0.002 then
					table.insert(fails, string.format("Snap on a raid boss takes %.3f of his HP, not 0.1", share))
				end
			end
		end)
		ran += 1
		if hits == 0 then
			table.insert(fails, "Snap never hit the raid boss")
		end
	end
end

local lines: { string } = {}
for _, group in GROUPS do
	fails, ran = {}, 0
	run(group)
	for _, line in fails do
		table.insert(lines, line)
	end
	table.insert(lines, string.format("%s: %d comparisons, %d failed", group, ran, #fails))
end
return table.concat(lines, "\n")
