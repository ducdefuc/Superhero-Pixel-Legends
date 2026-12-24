-- Run on the Studio server in Play. Uses only synthetic saves.
-- Each cell contains wins, median seconds at 1x, longest seconds, twists, boss casts.
-- Set group to "modes" for isolated comparisons or "runs" for complete battles.
-- "story" checks every encounter and measures waves in selected full stages.
local group = "origin"
local trials = 10
local r = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local defs = require(r.OriginBoss.OriginBossDefinitions)
local rules = require(r.OriginBoss.OriginBossRules)
local config = require(r.OriginBoss.OriginBossConfig)
local sim = require(server.Battle.BattleSim)
local progress = require(server.PlayerData.Progress)
local armory = require(server.Gear.Armory)
local stats = require(r.Heroes.HeroStats)
local pets = require(r.Pets.PetStats)
local rush = require(r.BossRush.BossRushRules)
local story = require(r.Story.StoryRules)
local stages = require(r.Story.StoryDefinitions)

-- Freeze the ten Mythics from the baseline save. Two slots on the fourth
-- hero are empty. Keep the same loadout even if the Studio bag size changes.
local kits = {
	{ "BosspinsEnergyCane", "CrimsonConquerorsGauntlet", "ElectricsLightningCore" },
	{ "ColdSoldiersBionicArm", "MakersCerebralHelmet", "GreenImpsGlider" },
	{ "CowseyesAdamantiumSai", "InfernalSovereignsCrown", "Draupnir" },
	{ "DrSquidsMechanicalArms" },
}
local rate = require(r.Battle.BattleConfig).TICK_RATE
local function squad(origin, n, level, grade, bond, upgrade, maxed, roster)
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
	for k, id in roster or progress.bestTeam(data, origin) do
		if k > n then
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
		if upgrade then
			assert(#m.pieces == #kits[k], "Missing benchmark gear")
		end
		power += stats.power(
			id,
			level,
			h.grade,
			if maxed then stats.addBonuses(m.gear, pets.passive("Allyoth", 1, 5)) else m.gear
		)
		table.insert(team, m)
	end
	assert(#team == n, "Missing eligible hero")
	return team, power, if maxed then { petId = "Allyoth", quality = 1, stars = 5 } else nil
end
local function run(team, plan, seed, pet, wave, limit, roundTicks)
	local b = sim.new(team, Random.new(seed), wave or 1, plan ~= nil, pet, plan)
	b.auto = true
	local twists = 0
	local casts = 0
	for frame = 1, (limit or 120) * rate do
		if roundTicks and b.phase == "Fighting" then
			roundTicks[b.wave] += 1
		end
		for _, e in sim.step(b, 1 / rate) do
			if e.kind == "Ultimate" and e.id > #team then
				casts += 1
			end
			if e.kind == "OriginState" and e.state.twisted or e.kind == "Celestial" then
				twists = 1
			end
			if e.kind == "StageOver" or (not plan and (e.kind == "WaveCleared" or e.kind == "Defeat")) then
				return (if e.won or e.kind == "WaveCleared" then 1 else 0), frame / rate, twists, casts
			end
		end
	end
	error(("Timeout at seed %d, %s"):format(seed, if plan then plan.key else tostring(wave)))
end

local profiles = { { 2, 80 }, { 4, 55 }, { 4, 100, 5, 10, 10 }, { 4, 100, 5, 10 }, { 4, 100, 5, 10, 10, true } }
local rows = {}
local function series(team, plan, seed, pet, wave, limit)
	local times = {}
	local wins, twists, casts = 0, 0, 0
	for trial = 1, trials do
		local win, time, twist, count = run(team, plan, seed + trial * 719, pet, wave, limit)
		table.insert(times, time)
		wins += win
		twists += twist
		casts += count
	end
	table.sort(times)
	local median = (times[math.ceil(trials / 2)] + times[math.floor(trials / 2) + 1]) / 2
	return { wins, math.round(median * 100) / 100, times[trials], twists, casts }
end

if group == "origin" then
	for i, boss in defs.BOSSES do
		local row = { boss.id }
		for _, pr in profiles do
			local team, p, pet = squad(boss.origin, table.unpack(pr))
			local a = { p }
			for _, j in { 2, 1, 3 } do
				local plan = rules.plan(boss, j)
				assert(plan.difficulty == config.TIERS[j].name, "Wrong tier")
				a[j + 1] = series(team, plan, i * 91 + j, pet)
			end
			table.insert(row, a)
		end
		table.insert(rows, row)
		task.wait()
	end
elseif group == "modes" then
	for _, pr in { { 4, 1 }, { 4, 55 }, { 4, 100, 5, 10 }, { 4, 100, 5, 10, 10 }, { 4, 100, 5, 10, 10, true } } do
		local team, p, pet = squad(nil, table.unpack(pr))
		local row = { p }
		for _, diff in { "Normal", "Hard", "Nightmare" } do
			local _, _, stage = stages.find("1-10-6")
			local plan = assert(story.plan("1-10-6", diff))
			local final = #stage.rounds
			plan.rounds = { stage.rounds[final] }
			plan.roundScales = { plan.roundScales[final] }
			table.insert(row, series(team, plan, 201, pet))
		end
		for _, i in { 1, 10 } do
			local plan = rush.plan()
			plan.rounds = { plan.rounds[i] }
			plan.roundScales = { plan.roundScales[i] }
			table.insert(row, series(team, plan, 302, pet))
		end
		for _, wave in { 45, 90, 120, 135, 145 } do
			table.insert(row, series(team, nil, 401, pet, wave))
		end
		table.insert(rows, row)
		task.wait()
	end
elseif group == "story" then
	local enemies = require(r.Enemies.EnemyDefinitions)
	local settings = require(r.Story.StoryConfig)
	for _, ids in rush.plan().rounds do
		assert(#ids == 1 and enemies[ids[1]].boss, "Celestial Rush lineup changed")
	end
	local rare = { "Trunk", "DareDemon", "GalaxyLord", "Wung" }
	local teams = {
		{ squad(nil, 4, 1, nil, nil, nil, nil, rare) },
		{ squad(nil, 4, 15, nil, nil, nil, nil, rare) },
		{ squad(nil, 4, 1) },
		{ squad(nil, 4, 15) },
		{ squad(nil, 4, 55) },
		{ squad(nil, 4, 100, 5, 10) },
		{ squad(nil, 4, 100, 5, 10, 10) },
		{ squad(nil, 4, 100, 5, 10, 10, true) },
	}
	-- One seeded playthrough per stage at the closest available power.
	for _, diff in settings.DIFFICULTIES do
		local wins, seconds, count = 0, 0, 0
		for _, key in stages.playableKeys() do
			local _, _, stage = stages.find(key)
			local level = stages.level(stage, diff)
			local power = story.recommendedPower(level)
			local plan = assert(story.plan(key, diff))
			if level <= 13 then
				assert(
					plan.hpScale == 1.08 ^ (level - 1) and plan.attackScale == 1.05 ^ (level - 1),
					"Opening stats changed"
				)
			end
			for i, ids in plan.rounds do
				local override = plan.roundScales and plan.roundScales[i]
				for _, id in ids do
					assert((override ~= nil) == (enemies[id].boss == true), "Wrong scaling for " .. id)
				end
				if override then
					local factor = (power / 30000) ^ (1 / stats.POWER_CURVE)
					assert(override.hp == 24 * factor and override.attack == 89 * factor, "Boss stats changed")
				end
			end
			local nearest = teams[1]
			for _, candidate in teams do
				if math.abs(math.log(candidate[2] / power)) < math.abs(math.log(nearest[2] / power)) then
					nearest = candidate
				end
			end
			local win, time = run(nearest[1], plan, 920, nearest[3], nil, 300)
			wins += win
			seconds += time
			count += 1
			if count % 10 == 0 then
				task.wait()
			end
		end
		table.insert(rows, { diff, count, wins, seconds / count })
	end
	-- Each row gives the stage, difficulty, power, wins, mean seconds for
	-- each round, and mean total including intermissions.
	for _, case in
		{
			{ "1-1-1", 1, 1 },
			{ "1-1-3", 1, 1 },
			{ "1-4-3", 1, 1 },
			{ "1-6-4", 1, 1 },
			{ "1-8-3", 1, 2 },
			{ "1-9-3", 1, 2 },
			{ "1-10-4", 1, 4 },
			{ "1-10-6", 1, 4 },
			{ "1-8-4", 2, 4 },
			{ "1-9-3", 2, 5 },
			{ "1-10-4", 2, 5 },
			{ "1-10-6", 2, 5 },
			{ "1-9-3", 3, 5 },
			{ "1-10-4", 3, 6 },
			{ "1-10-6", 3, 6 },
			{ "1-9-3", 3, 7 },
			{ "1-10-4", 3, 7 },
			{ "1-10-6", 3, 7 },
			{ "1-10-6", 3, 8 },
		}
	do
		local plan = assert(story.plan(case[1], settings.DIFFICULTIES[case[2]]))
		local team, power, pet = table.unpack(teams[case[3]])
		local wins, seconds, ticks = 0, 0, { 0, 0, 0 }
		for trial = 1, trials do
			local win, time = run(team, plan, 201 + 719 * trial, pet, nil, 300, ticks)
			wins += win
			seconds += time
		end
		local row = { plan.key, plan.difficulty, power, wins }
		for _, n in ticks do
			table.insert(row, n / rate / trials)
		end
		table.insert(row, seconds / trials)
		table.insert(rows, row)
		task.wait()
	end
elseif group == "runs" then
	for _, pr in { profiles[2], profiles[4], profiles[3], profiles[5] } do
		local team, p, pet = squad(nil, table.unpack(pr))
		local row = { p }
		for _, diff in { "Normal", "Hard", "Nightmare" } do
			local plan = assert(story.plan("1-10-6", diff))
			table.insert(row, series(team, plan, 201, pet, nil, 300))
		end
		table.insert(row, series(team, rush.plan(), 302, pet, nil, 420))
		table.insert(rows, row)
		task.wait()
	end
else
	error("Unknown benchmark group")
end
return game.HttpService:JSONEncode(rows)
