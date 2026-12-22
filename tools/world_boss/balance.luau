-- W11's balance check: run on the Studio server in Play (execute_luau, Server), main place, Rojo
-- on 34872. Synthetic saves only, no stores. Returns its results; ServerStorage's "W11" attribute
-- says how far it got (and holds the results as JSON at the end), in case the call times out.
-- ServerStorage's attributes pick what runs: "W11Group" ("fights" by default, or "gear") and
-- "W11Profiles" (a JSON list of PROFILES' numbers for "fights", all six by default), to split a run,
-- and "W11Seeds".
--
-- "fights": each World Boss against six teams from new to maxed, SEEDS fights each, played out
-- as the server plays them (AUTO on, no UNKILLABLE, a pool too big to fall). For each: how it
-- ended, fight seconds (cut-ins don't count), the real seconds at 1x and 3x (cut-ins and the
-- ultimate's scene run at 1x at every speed, BattleService), the damage, the twists' outcomes.
--
-- "gear": W2's guesses in gear_plan.py, measured. BIGGER: the share of a hero's damage that lands on
-- enemies with more max HP than it, in Infinite, story stages and the boss modes. UNHIT: the Ring
-- of Absolute Infinity's bonus (2.5% a second unhit, up to 10 s) each hero would have had on its
-- damage, by place, in World Boss fights and in Infinite.
local HttpService = game:GetService("HttpService")
local ServerStorage = game:GetService("ServerStorage")
local group = ServerStorage:GetAttribute("W11Group") or "fights"
local PROFILES_RUN = HttpService:JSONDecode(ServerStorage:GetAttribute("W11Profiles") or "[1, 2, 3, 4, 5, 6]")
-- Fights for each team and boss ("W11Seeds", 8 by default).
local SEEDS = ServerStorage:GetAttribute("W11Seeds") or 8
-- Seconds between two fights (the result, FIGHT AGAIN, the walk in): a proposal for the hour's sums.
local BETWEEN = 10

local r = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local sim = require(server.Battle.BattleSim)
local progress = require(server.PlayerData.Progress)
local armory = require(server.Gear.Armory)
local stats = require(r.Heroes.HeroStats)
local pets = require(r.Pets.PetStats)
local config = require(r.WorldBoss.WorldBossConfig)
local defs = require(r.WorldBoss.WorldBossDefinitions)
local rules = require(r.WorldBoss.WorldBossRules)
local rate = require(r.Battle.BattleConfig).TICK_RATE
local dt = 1 / rate

-- The balance scripts' ten benchmark Mythics (tools/origin_boss/balance.luau).
local kits = {
	{ "BosspinsEnergyCane", "CrimsonConquerorsGauntlet", "ElectricsLightningCore" },
	{ "ColdSoldiersBionicArm", "MakersCerebralHelmet", "GreenImpsGlider" },
	{ "CowseyesAdamantiumSai", "InfernalSovereignsCrown", "Draupnir" },
	{ "DrSquidsMechanicalArms" },
}
-- A new player's team: the free Rares.
local RARE = { "Trunk", "DareDemon", "GalaxyLord", "Wung" }

local function squad(level, grade, bond, upgrade, maxed, roster)
	local data = progress.template()
	progress.giveAllHeroes(data)
	if maxed then
		progress.maxEverything(data)
	end
	if upgrade then
		-- The test save holds only the first 100 pieces, not all of the kits' ones.
		data.gear = {}
	end
	local team, power = {}, 0
	for k, id in roster or progress.bestTeam(data, nil) do
		if k > 4 then
			break
		end
		local h = data.heroes[id]
		h.level = level
		h.grade = grade or 0
		h.bondLevel = bond or 1
		if upgrade then
			for _, gearId in kits[k] do
				local piece = assert(armory.give(data, gearId, 1), "Missing benchmark gear " .. gearId)
				piece.hero = id
				piece.level = upgrade
			end
		end
		if maxed then
			data.emblems[id] = "Avengers"
		end
		local m = assert(progress.battleMember(data, id, k))
		power += stats.power(
			id,
			level,
			h.grade,
			if maxed then stats.addBonuses(m.gear, pets.passive("Allyoth", 1, 5)) else m.gear
		)
		table.insert(team, m)
	end
	return team, math.round(power), if maxed then { petId = "Allyoth", quality = 1, stars = 5 } else nil
end

local PROFILES = {
	{ name = "New", args = { 1, nil, nil, nil, nil, RARE } },
	{ name = "Early", args = { 15, nil, nil, nil, nil, RARE } },
	{ name = "Middle", args = { 55 } },
	{ name = "Veteran", args = { 100, 5, 10 } },
	{ name = "Strong", args = { 100, 5, 10, 10 } },
	{ name = "Endgame", args = { 100, 5, 10, 10, true } },
}

local function median(list)
	local copy = table.clone(list)
	table.sort(copy)
	local n = #copy
	if n == 0 then
		return 0
	end
	return (copy[math.ceil(n / 2)] + copy[math.floor(n / 2) + 1]) / 2
end

local function mean(list)
	local sum = 0
	for _, v in list do
		sum += v
	end
	return if #list > 0 then sum / #list else 0
end

local function round(x, places)
	local f = 10 ^ (places or 0)
	return math.round(x * f) / f
end

-- Tracks, for every hero, the damage it deals, the share of it on bigger enemies, and the Unhit
-- share it would have had (seconds since it was last hurt, up to 10, over 10).
local function newTally(battle)
	local tally = { slots = {}, time = 0, hurtAt = {}, byId = {} }
	for _, f in battle.fighters do
		if f.side == "Hero" then
			tally.slots[f.id] = f.slot
		end
	end
	return tally
end

local function count(tally, battle, events)
	for _, f in battle.fighters do
		tally.byId[f.id] = f
	end
	for _, e in events do
		if e.kind == "Hit" and e.damage > 0 then
			if tally.slots[e.target] then
				tally.hurtAt[e.target] = tally.time
			end
			local slot = tally.slots[e.source]
			local target = tally.byId[e.target]
			local source = tally.byId[e.source]
			if slot and target and source and target.side == "Enemy" and not e.pet then
				local row = tally[slot] or { damage = 0, bigger = 0, unhit = 0 }
				tally[slot] = row
				row.damage += e.damage
				if target.maxHp > source.maxHp then
					row.bigger += e.damage
				end
				local since = tally.time - (tally.hurtAt[e.source] or 0)
				row.unhit += e.damage * math.min(since / 10, 1)
			end
		end
	end
	tally.time += dt
end

-- One World Boss fight to its end.
local function worldFight(team, power, pet, boss, seed)
	local plan = rules.plan(boss, power, 1e15, 1e15)
	local b = sim.new(team, Random.new(seed), 1, false, pet, plan)
	b.auto = true
	local heroes = {}
	for _, f in b.fighters do
		if f.side == "Hero" then
			heroes[f.id] = true
		end
	end
	local out = { slow = 0, fast = 0, twin = 0, broken = 0, missed = 0, ults = 0 }
	local tally = newTally(b)
	for frame = 1, 600 * rate do
		local playing = sim.ultimatePlaying(b)
		local events = sim.step(b, dt)
		if playing then
			out.slow += dt
		else
			out.fast += dt
		end
		count(tally, b, events)
		for _, e in events do
			if e.kind == "Ultimate" and heroes[e.id] then
				out.ults += 1
			elseif e.kind == "WorldTwist" then
				if e.what == "TwinFell" then
					out.twin += 1
				elseif e.what == "JudgementBroken" then
					out.broken += 1
				elseif e.what == "JudgementFalls" then
					out.missed += 1
				end
			elseif e.kind == "StageOver" then
				out.ending = e.ending
				out.seconds = e.seconds
				out.falls = e.falls
			end
		end
		if out.ending then
			break
		end
		if frame % 400 == 0 then
			task.wait()
		end
	end
	assert(out.ending, "a fight didn't end")
	out.dealt = b.world.view.dealt
	out.tally = tally
	return out
end

local results = {}

if group == "fights" then
	results.profiles = {}
	for _, p in PROFILES_RUN do
		local profile = PROFILES[p]
		local team, power, pet = squad(table.unpack(profile.args))
		local row = { name = profile.name, power = power, teamDps = round(rules.teamDps(power)), bosses = {} }
		for i, boss in defs.BOSSES do
			local seconds, real1, real3, dealt, falls = {}, {}, {}, {}, {}
			local endings, twin, broken, missed, ults = {}, 0, 0, 0, 0
			for seed = 1, SEEDS do
				local f = worldFight(team, power, pet, boss, p * 1000 + i * 100 + seed)
				table.insert(seconds, f.seconds)
				table.insert(real1, f.slow + f.fast)
				table.insert(real3, f.slow + f.fast / 3)
				table.insert(dealt, f.dealt)
				table.insert(falls, f.falls)
				endings[f.ending] = (endings[f.ending] or 0) + 1
				twin += f.twin
				broken += f.broken
				missed += f.missed
				ults += f.ults
			end
			local perFight = mean(dealt)
			local cell = {
				seconds = round(median(seconds), 1),
				shortest = round(math.min(table.unpack(seconds)), 1),
				longest = round(math.max(table.unpack(seconds)), 1),
				real1 = round(mean(real1), 1),
				real3 = round(mean(real3), 1),
				dealt = math.round(perFight),
				-- In seconds of an average team's damage at this power (W1's model said 54 to 56).
				teamSeconds = round(perFight / rules.teamDps(power), 1),
				endings = endings,
				falls = round(mean(falls), 1),
				twinPerFight = round(twin / SEEDS, 1),
				judgementBroken = broken,
				judgementMissed = missed,
				ultsPerFight = round(ults / SEEDS, 1),
				hourAt1x = math.round(perFight * 3600 / (mean(real1) + BETWEEN)),
				hourAt3x = math.round(perFight * 3600 / (mean(real3) + BETWEEN)),
				bagsOneFight = rules.damageBags(perFight),
			}
			cell.bagsOneHour1x = rules.damageBags(cell.hourAt1x)
			cell.bagsOneHour3x = rules.damageBags(cell.hourAt3x)
			-- Solo, 25 billion HP at 3x: hours of fighting to bring him down.
			cell.soloHoursToFell3x = round(rules.hpOf(boss) / cell.hourAt3x, 1)
			row.bosses[boss.id] = cell
			task.wait()
		end
		table.insert(results.profiles, row)
		ServerStorage:SetAttribute("W11", "running " .. p .. "/" .. #PROFILES)
	end
elseif group == "gear" then
	local story = require(r.Story.StoryRules)
	local stages = require(r.Story.StoryDefinitions)
	local origin = require(r.OriginBoss.OriginBossRules)
	local originDefs = require(r.OriginBoss.OriginBossDefinitions)
	local rush = require(r.BossRush.BossRushRules)
	local teams = {}
	for _, profile in PROFILES do
		local team, power, pet = squad(table.unpack(profile.args))
		table.insert(teams, { team = team, power = power, pet = pet })
	end
	local function nearest(power)
		local best = teams[1]
		for _, t in teams do
			if math.abs(math.log(t.power / power)) < math.abs(math.log(best.power / power)) then
				best = t
			end
		end
		return best
	end
	-- Plays a battle until `done(event)` or 300 s; adds its tally to `into`.
	local function play(b, into, done)
		b.auto = true
		local tally = newTally(b)
		for frame = 1, 300 * rate do
			local events = sim.step(b, dt)
			count(tally, b, events)
			local over = false
			for _, e in events do
				if done(e) then
					over = true
				end
			end
			if frame % 400 == 0 then
				task.wait()
			end
			if over then
				break
			end
		end
		for slot = 1, 4 do
			local row = tally[slot]
			if row then
				local sum = into[slot] or { damage = 0, bigger = 0, unhit = 0 }
				into[slot] = sum
				sum.damage += row.damage
				sum.bigger += row.bigger
				sum.unhit += row.unhit
			end
		end
	end
	local modes = { Infinite = {}, Story = {}, OriginBoss = {}, CelestialRush = {}, WorldBoss = {} }
	-- Infinite: a wave every 10 from 5 to 145, each with the team nearest the wave's strength.
	for wave = 5, 145, 10 do
		local t = teams[math.clamp(math.ceil(wave / 25), 1, #teams)]
		local b = sim.new(t.team, Random.new(wave), wave, false, t.pet, nil)
		play(b, modes.Infinite, function(e)
			return e.kind == "WaveCleared" or e.kind == "Defeat"
		end)
	end
	-- Story: every 6th stage on Normal and Hard, with the team nearest its recommended power.
	local keys = stages.playableKeys()
	for index = 1, #keys, 6 do
		for _, diff in { "Normal", "Hard" } do
			local key = keys[index]
			local _, _, stage = stages.find(key)
			local power = story.recommendedPower(stages.level(stage, diff))
			local t = nearest(power)
			local plan = story.plan(key, diff)
			if plan then
				local b = sim.new(t.team, Random.new(index), 1, true, t.pet, plan)
				play(b, modes.Story, function(e)
					return e.kind == "StageOver"
				end)
			end
		end
	end
	-- Origin Boss: each boss on Normal with the Strong team.
	for _, boss in originDefs.BOSSES do
		local t = teams[5]
		local b = sim.new(t.team, Random.new(7), 1, true, t.pet, origin.plan(boss, 1))
		play(b, modes.OriginBoss, function(e)
			return e.kind == "StageOver"
		end)
	end
	-- Celestial Rush: the whole run with the Endgame team.
	do
		local t = teams[6]
		local b = sim.new(t.team, Random.new(8), 1, true, t.pet, rush.plan())
		play(b, modes.CelestialRush, function(e)
			return e.kind == "StageOver"
		end)
	end
	-- World Boss: each boss with the Middle and Endgame teams.
	for i, boss in defs.BOSSES do
		for _, k in { 3, 6 } do
			local t = teams[k]
			local f = worldFight(t.team, t.power, t.pet, boss, 50 + i)
			for slot = 1, 4 do
				local row = f.tally[slot]
				if row then
					local sum = modes.WorldBoss[slot] or { damage = 0, bigger = 0, unhit = 0 }
					modes.WorldBoss[slot] = sum
					sum.damage += row.damage
					sum.bigger += row.bigger
					sum.unhit += row.unhit
				end
			end
		end
	end
	results.gear = {}
	for name, slots in modes do
		local row = { bigger = {}, unhit = {} }
		local all = { damage = 0, bigger = 0, unhit = 0 }
		for slot = 1, 4 do
			local s = slots[slot]
			if s and s.damage > 0 then
				row.bigger[slot] = round(s.bigger / s.damage, 2)
				row.unhit[slot] = round(s.unhit / s.damage, 2)
				all.damage += s.damage
				all.bigger += s.bigger
				all.unhit += s.unhit
			end
		end
		row.biggerAll = if all.damage > 0 then round(all.bigger / all.damage, 2) else 0
		row.unhitAll = if all.damage > 0 then round(all.unhit / all.damage, 2) else 0
		results.gear[name] = row
	end
end

results.config = {
	attackAt30k = config.ATTACK_AT_30K,
	attackByBoss = config.ATTACK_BY_BOSS,
	teamDpsAt30k = config.TEAM_DPS_AT_30K,
	between = BETWEEN,
	seeds = SEEDS,
}
ServerStorage:SetAttribute("W11", HttpService:JSONEncode(results))
return results
