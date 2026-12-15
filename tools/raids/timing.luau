-- RD4 timing sample on the Studio server. Synthetic roster with the Origin benchmark gear.
-- Rows give boss, tier, target, actual power, level, wins, mean combat and 1x seconds, twists and casts.
local f = game.ReplicatedStorage.Features
local s = game.ServerScriptService.Server
local defs = require(f.Raids.RaidsDefinitions)
local rules = require(f.Raids.RaidsRules)
local config = require(f.Raids.RaidsConfig)
local sim = require(s.Battle.BattleSim)
local dt = 1 / require(f.Battle.BattleConfig).TICK_RATE
local progress = require(s.PlayerData.Progress)
local stats = require(f.Heroes.HeroStats)
local pets = require(f.Pets.PetStats)
local kits = {
	{ "BosspinsEnergyCane", "CrimsonConquerorsGauntlet", "ElectricsLightningCore" },
	{ "ColdSoldiersBionicArm", "MakersCerebralHelmet", "GreenImpsGlider" },
	{ "CowseyesAdamantiumSai", "InfernalSovereignsCrown", "Draupnir" },
	{ "DrSquidsMechanicalArms" },
}
local data = progress.template()
progress.maxEverything(data)
-- The test save fills only the first 100 gear ids. Seed the benchmark loadouts explicitly.
local armory = require(s.Gear.Armory)
data.gear = {}
local roster = { "AngryHero", "ThunderHero", "StormMutant", "JeanGravy" }
for i, id in roster do
	data.emblems[id] = "Avengers"
	for _, gearId in kits[i] do
		local piece = assert(armory.give(data, gearId, 1), "Missing benchmark gear " .. gearId)
		piece.hero = id
		piece.level = 10
	end
end
local pet = { petId = "Allyoth", quality = 1, stars = 5 }
local function squad(level)
	local team, power = {}, 0
	for i, id in roster do
		data.heroes[id].level = level
		local m = assert(progress.battleMember(data, id, i), "Missing benchmark hero")
		power += stats.power(
			id,
			level,
			m.grade,
			stats.addBonuses(m.gear, pets.passive(pet.petId, pet.quality, pet.stars))
		)
		team[i] = m
	end
	return team, power
end

local rows = {}
local seeds = 8
for _, boss in defs.BOSSES do
	for i in config.DIFFICULTIES do
		local target = config.POWERS[boss.id][i]
		local team, power = squad(1)
		for level = 2, stats.MAX_LEVEL do
			local party, score = squad(level)
			if math.abs(score - target) < math.abs(power - target) then
				team, power = party, score
			end
			if score >= target then
				break
			end
		end
		assert(math.abs(power - target) < target * 0.06, "Benchmark power out of range " .. power)
		local wins, combat, seconds, twists, casts = 0, 0, 0, 0, 0
		for seed = 1, seeds do
			local b = sim.new(team, Random.new(seed), 1, true, pet, rules.plan(boss, i))
			b.auto = true
			local finished = false
			for step = 1, math.ceil(600 / dt) do
				for _, e in sim.step(b, dt) do
					if e.kind == "Ultimate" and e.id == b.raid.boss.id then
						casts += 1
					end
					if e.kind == "StageOver" then
						if e.won then
							wins += 1
						end
						if b.raid.view.twisted then
							twists += 1
						end
						combat += e.seconds
						seconds += step * dt
						finished = true
					end
				end
				if finished then
					break
				end
			end
			assert(finished, "Stalled raid " .. boss.id)
			task.wait()
		end
		table.insert(rows, {
			boss.id,
			i,
			target,
			power,
			team[1].level,
			wins,
			math.round(combat * 10 / seeds) / 10,
			math.round(seconds * 10 / seeds) / 10,
			twists,
			casts,
		})
	end
end
return rows
