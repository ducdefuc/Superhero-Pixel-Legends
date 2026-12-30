-- How hard the five boss-fight bosses are, next to a raid boss at the same power (docs/BOSS_FIGHTS.md). Run on
-- a Studio playtest's Server: synthetic saves and seeded battles only. Returns TSV: how many of the fights were
-- won, their seconds (cut-ins not counted), the damage the heroes lost as a share of the team's max HP, the
-- heroes fallen, and the seconds each part took. AUTO plays, so a player who follows the tips does better.
local seeds = 12
local f = game.ReplicatedStorage.Features
local s = game.ServerScriptService.Server
local fights = require(f.Bosses.BossFights)
local raids = require(f.Raids.RaidsDefinitions)
local rules = require(f.Raids.RaidsRules)
local sim = require(s.Battle.BattleSim)
local battleConfig = require(f.Battle.BattleConfig)
local progress = require(s.PlayerData.Progress)
local stats = require(f.Heroes.HeroStats)
local pets = require(f.Pets.PetStats)
local armory = require(s.Gear.Armory)
local dt = 1 / battleConfig.TICK_RATE

local mythic = {
	{ "BosspinsEnergyCane", "CrimsonConquerorsGauntlet", "ElectricsLightningCore" },
	{ "ColdSoldiersBionicArm", "MakersCerebralHelmet", "GreenImpsGlider" },
	{ "CowseyesAdamantiumSai", "InfernalSovereignsCrown", "Draupnir" },
	{ "DrSquidsMechanicalArms" },
}
local divine = {
	{ "AbsoluteMeasureOfCreation", "ArmorOfAbsoluteConsensus", "AbsoluteCosmosAstrolabe" },
	{ "TheFinalEquation", "GalacticAssimilationAegis", "EyeOfInfiniteWorlds" },
	{ "SpearOfCosmicPerfection", "ArmorOfTheSilentCosmos", "SingularitySpecimenVault" },
	{ "FinalJudgment", "DemisesMask", "EyeOfInfiniteWorlds" },
}
-- The raids' benchmark squads (tools/raids/balance.luau), each at the level that fits the power best.
local squads = {
	{ name = "Matched", ids = { "AngryHero", "ThunderHero", "StormMutant", "JeanGravy" }, gear = mythic },
	{ name = "RareKit", ids = { "Mpaku", "AgentHero", "ArrowHero", "NicholasFurios" }, gear = mythic },
	{ name = "Max", ids = { "GauntletTitan", "InfinityMadRobot", "Athena", "DrDemice" }, gear = divine },
	{ name = "MaxHeal", ids = { "GauntletTitan", "Athena", "DrDemice", "JeanGravy" }, gear = divine },
}
local pet = { petId = "Allyoth", quality = 1, stars = 5 }
local passive = pets.passive(pet.petId, pet.quality, pet.stars)

local function build(squad, target)
	local data = progress.template()
	progress.maxEverything(data)
	data.gear = {}
	for i, id in squad.ids do
		data.emblems[id] = "Avengers"
		for _, gearId in squad.gear[i] do
			local piece = assert(armory.give(data, gearId, 1), "Missing gear " .. gearId)
			piece.hero, piece.level = id, 10
		end
	end
	local best, power = nil, 0
	for level = 1, stats.MAX_LEVEL do
		local team, score = {}, 0
		for i, id in squad.ids do
			data.heroes[id].level = level
			local member = assert(progress.battleMember(data, id, i), "Missing hero " .. id)
			score += stats.power(id, level, member.grade, stats.addBonuses(member.gear, passive), member.ascended)
			team[i] = member
		end
		if best == nil or math.abs(score - target) < math.abs(power - target) then
			best, power = team, score
		end
		if score >= target then
			break
		end
	end
	return best, power
end

local function fight(team, plan, seed)
	local battle = sim.new(team, Random.new(seed), 1, true, pet, plan)
	battle.auto = true
	local heroHp, hero = 0, {}
	for _, fighter in battle.fighters do
		if fighter.side == "Hero" then
			heroHp += fighter.maxHp
			hero[fighter.id] = true
		end
	end
	local result = { won = 0, seconds = 0, taken = 0, falls = 0, parts = { 0, 0, 0 } }
	for _ = 1, 20 * 60 * 6 do
		local before = battle.elapsed
		local part = battle.raid.view.part
		for _, event in sim.step(battle, dt) do
			if event.kind == "Hit" and hero[event.target] then
				result.taken += event.damage / heroHp
			elseif event.kind == "Death" and hero[event.id] then
				result.falls += 1
			elseif event.kind == "StageOver" then
				result.won = if event.won then 1 else 0
				result.seconds = battle.elapsed
				return result
			end
		end
		result.parts[part] += battle.elapsed - before
	end
	result.seconds = battle.elapsed
	return result
end

local lines = { "squad\tboss\twon\tseconds\ttaken\tfalls\tparts" }
local function measure(squad, name, team, plan)
	local sum = { won = 0, seconds = 0, taken = 0, falls = 0, parts = { 0, 0, 0 } }
	for seed = 1, seeds do
		local one = fight(team, plan, seed * 101)
		for _, key in { "won", "seconds", "taken", "falls" } do
			sum[key] += one[key] / seeds
		end
		for part = 1, 3 do
			sum.parts[part] += one.parts[part] / seeds
		end
		if seed % 4 == 0 then
			task.wait()
		end
	end
	table.insert(
		lines,
		string.format(
			"%s\t%s\t%d%%\t%.1f\t%.2f\t%.1f\t%.0f / %.0f / %.0f",
			squad,
			name,
			sum.won * 100,
			sum.seconds,
			sum.taken,
			sum.falls,
			sum.parts[1],
			sum.parts[2],
			sum.parts[3]
		)
	)
end

for index = 1, 2 do
	local squad = squads[index]
	local team = build(squad, fights.POWER)
	-- The yardstick: the first raid at its recommended power on Normal, the same power as here.
	measure(squad.name, "(Deceptive God)", team, rules.plan(raids.byId.RaidDeceptiveGod, 1))
	measure(squad.name, "(Emperor God)", team, rules.plan(raids.byId.EmperorGodBoss, 1))
	for _, boss in fights.BOSSES do
		measure(squad.name, boss.name, team, fights.plan(boss.id))
	end
end
return table.concat(lines, "\n")
