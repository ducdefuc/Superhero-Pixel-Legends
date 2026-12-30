-- How the four guild bosses compare (docs/GUILDS.md): run on a Studio playtest's Server. Synthetic saves and seeded
-- battles only. Returns TSV: a team against each at its power, AUTO playing: the seconds it lasted (cut-ins not
-- counted), the share of fights that reached the second stage, the damage as a multiple of the average over the four, and
-- the same against a World Boss as the yardstick.
local seeds = 10
local f = game.ReplicatedStorage.Features
local s = game.ServerScriptService.Server
local guildBoss = require(f.Guild.GuildBoss)
local worldRules = require(f.WorldBoss.WorldBossRules)
local worldBosses = require(f.WorldBoss.WorldBossDefinitions)
local worldConfig = require(f.WorldBoss.WorldBossConfig)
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
	{
		name = "Matched",
		ids = { "AngryHero", "ThunderHero", "StormMutant", "JeanGravy" },
		gear = mythic,
		power = 40000,
	},
	{ name = "RareKit", ids = { "Mpaku", "AgentHero", "ArrowHero", "NicholasFurios" }, gear = mythic, power = 40000 },
	{ name = "Bare", ids = { "ShieldHero", "AgentHero", "ArrowHero", "NicholasFurios" }, gear = {}, power = 8000 },
	{ name = "Max", ids = { "GauntletTitan", "InfinityMadRobot", "Athena", "DrDemice" }, gear = divine, power = 1e9 },
}
local pet = { petId = "Allyoth", quality = 1, stars = 5 }
local passive = pets.passive(pet.petId, pet.quality, pet.stars)

local function build(squad)
	local data = progress.template()
	progress.maxEverything(data)
	data.gear = {}
	for i, id in squad.ids do
		data.emblems[id] = "Avengers"
		for _, gearId in squad.gear[i] or {} do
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
		if best == nil or math.abs(score - squad.power) < math.abs(power - squad.power) then
			best, power = team, score
		end
		if score >= squad.power then
			break
		end
	end
	return best, power
end

local function fight(team, plan, seed)
	local battle = sim.new(team, Random.new(seed), 1, false, pet, plan)
	battle.auto = true
	local dealt = 0
	while battle.phase ~= "Over" do
		sim.step(battle, dt)
		dealt += sim.worldTake(battle)
	end
	return battle.elapsed, dealt
end

local lines = { "squad\tpower\tboss\tseconds\tsecond stage\tdamage\tof the average" }
for _, squad in squads do
	local team, power = build(squad)
	local results, sum = {}, 0
	local function measure(name, plan)
		local seconds, dealt, reached = 0, 0, 0
		for seed = 1, seeds do
			local lasted, damage = fight(team, plan(), seed * 101)
			seconds += lasted / seeds
			dealt += damage / seeds
			reached += if lasted > worldConfig.TWIST_AT + 1.5 then 1 / seeds else 0
			task.wait()
		end
		table.insert(results, { name = name, seconds = seconds, dealt = dealt, reached = reached })
		return dealt
	end
	for _, boss in guildBoss.BOSSES do
		sum += measure(boss.name, function()
			return guildBoss.plan(boss.id, power, 60, math.huge, 1)
		end)
	end
	measure("(World Boss)", function()
		return worldRules.plan(worldBosses.BOSSES[1], power, 1e15, 1e15)
	end)
	for _, one in results do
		table.insert(
			lines,
			string.format(
				"%s\t%d\t%s\t%.1f\t%d%%\t%.2fM\t%.2f",
				squad.name,
				power,
				one.name,
				one.seconds,
				math.round(one.reached * 100),
				one.dealt / 1e6,
				one.dealt / (sum / #guildBoss.BOSSES)
			)
		)
	end
end
return table.concat(lines, "\n")
