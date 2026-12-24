-- How far each team gets in Story (docs/CONTENT_REBALANCE.md, "How far each team gets"). Run on a Studio
-- playtest server; synthetic saves only. Each team below goes up the climb (StoryConfig.ACT_POWER: an act's
-- Normal, Hard and Nightmare, then the next act) and fights each step's last stage TRIALS times, AUTO on.
-- Returns one line per team: its power, the last step it won at least 3 fights in 5, and its wins on every
-- step up to two past that. An act without stages is stood in for by act 1's last stage at the step's
-- highest power (marked *).
local asked = (...) or {}
local TRIALS: number = asked.trials or 5
-- Picks some of the teams by name (nil: all).
local TEAMS: { string }? = asked.teams

local f = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local sim = require(server.Battle.BattleSim)
local progress = require(server.PlayerData.Progress)
local armory = require(server.Gear.Armory)
local stats = require(f.Heroes.HeroStats)
local pets = require(f.Pets.PetStats)
local rules = require(f.Story.StoryRules)
local config = require(f.Story.StoryConfig)
local stages = require(f.Story.StoryDefinitions)
local dt = 1 / require(f.Battle.BattleConfig).TICK_RATE

-- The gear and the heroes of tools/battle/modes.luau.
local LEGENDARY = {
	{ "CowseyesThrowingCards", "CowseyesMask", "BosspinsDiamondRing" },
	{ "ZappersVibroGauntlets", "BosspinsWhiteSuit", "CrossSkeletonsSkullMask" },
	{ "StingersMechanicalTail", "CrossSkeletonsExoskeleton", "JobmastersShield" },
	{ "GreenImpsPumpkinBombs", "RedSkeletonsCommandCoat", "ColdSoldiersMask" },
}
local MYTHIC = {
	{ "BosspinsEnergyCane", "CrimsonConquerorsGauntlet", "ElectricsLightningCore" },
	{ "ColdSoldiersBionicArm", "MakersCerebralHelmet", "GreenImpsGlider" },
	{ "CowseyesAdamantiumSai", "InfernalSovereignsCrown", "Draupnir" },
	{ "DrSquidsMechanicalArms" },
}
local DIVINE = {
	{ "AbsoluteMeasureOfCreation", "ArmorOfAbsoluteConsensus", "AbsoluteCosmosAstrolabe" },
	{ "TheFinalEquation", "GalacticAssimilationAegis", "EyeOfInfiniteWorlds" },
	{ "SpearOfCosmicPerfection", "ArmorOfTheSilentCosmos", "SingularitySpecimenVault" },
	{ "FinalJudgment", "DemisesMask", "EyeOfInfiniteWorlds" },
}
local RARES = { "Mpaku", "AgentHero", "ArrowHero", "NicholasFurios" }
local EPICS = { "BosspinHero", "AmericaMaria", "WingedHero", "Shukri" }
local LEGENDARIES = { "RockHero", "ClawMutant", "FlameHero", "StretchyHero" }
local MYTHICS = { "AngryHero", "ThunderHero", "StormMutant", "JeanGravy" }
local SECRETS = { "Crisis", "GodKiller", "RedWitch", "InvisibleHero" }
local DIVINES = { "GauntletTitan", "InfinityMadRobot", "Athena", "DrDemice" }
-- What "basic", "good" and "best" gear means: quality, level, Bond, the pet's quality, an emblem.
local BUILD = {
	basic = { quality = 0.5, gear = 5, bond = 6 },
	good = { quality = 0.75, gear = 10, bond = 8, pet = 0.75 },
	best = { quality = 1, gear = 10, bond = 10, pet = 1, emblem = true },
}
local PROFILES = {
	{
		name = "Rares +2, level 75, basic Legendary gear",
		ids = RARES,
		level = 75,
		grade = 2,
		gear = LEGENDARY,
		build = "basic",
	},
	{ name = "Rares, max, basic Legendary gear", ids = RARES, grade = 5, gear = LEGENDARY, build = "basic" },
	{
		name = "Legendaries, new, basic Legendary gear",
		ids = LEGENDARIES,
		grade = 0,
		gear = LEGENDARY,
		build = "basic",
	},
	{ name = "Legendaries +3, basic Mythic gear", ids = LEGENDARIES, grade = 3, gear = MYTHIC, build = "basic" },
	{ name = "Epics, max, good Legendary gear", ids = EPICS, grade = 5, gear = LEGENDARY, build = "good" },
	{ name = "Legendaries, max, good Mythic gear", ids = LEGENDARIES, grade = 5, gear = MYTHIC, build = "good" },
	{ name = "Mythics, new, good Mythic gear", ids = MYTHICS, grade = 0, gear = MYTHIC, build = "good" },
	{ name = "Legendaries, max, best Mythic gear", ids = LEGENDARIES, grade = 5, gear = MYTHIC, build = "best" },
	{ name = "Mythics, max, best Mythic gear", ids = MYTHICS, grade = 5, gear = MYTHIC, build = "best" },
	{ name = "Legendaries, max, best Divine gear", ids = LEGENDARIES, grade = 5, gear = DIVINE, build = "best" },
	{ name = "Secrets, new, best Mythic gear", ids = SECRETS, grade = 0, gear = MYTHIC, build = "best" },
	{ name = "Divines, new, best Mythic gear", ids = DIVINES, grade = 0, gear = MYTHIC, build = "best" },
	{ name = "Mythics, max, best Divine gear", ids = MYTHICS, grade = 5, gear = DIVINE, build = "best" },
	{ name = "Secrets, max, best Divine gear", ids = SECRETS, grade = 5, gear = DIVINE, build = "best" },
	{ name = "Divines, max, best Divine gear", ids = DIVINES, grade = 5, gear = DIVINE, build = "best" },
}

local function squad(profile)
	local build = BUILD[profile.build]
	local data = progress.template()
	progress.giveAllHeroes(data)
	data.gear = {}
	local pet = if build.pet then { petId = "Allyoth", quality = build.pet, stars = 5 } else nil
	local passive = if pet then pets.passive(pet.petId, pet.quality, pet.stars) else nil
	local team, power = {}, 0
	for slot, id in profile.ids do
		local hero = data.heroes[id]
		hero.level, hero.grade, hero.bondLevel = profile.level or stats.MAX_LEVEL, profile.grade, build.bond
		hero.ascended = if profile.grade >= 5 and stats.ascendProblem(id, hero, 1e6) == nil then true else nil
		if build.emblem then
			data.emblems[id] = "Avengers"
		end
		for _, gearId in profile.gear[slot] or {} do
			local piece = assert(armory.give(data, gearId, build.quality), "No gear " .. gearId)
			piece.hero, piece.level = id, build.gear
		end
		local member = assert(progress.battleMember(data, id, slot), "Invalid hero " .. id)
		team[slot] = member
		local bonus = if passive then stats.addBonuses(member.gear, passive) else member.gear
		power += stats.power(id, member.level, member.grade, bonus, member.ascended)
	end
	return team, power, pet
end

-- The steps of the climb, each with its last stage's plan.
local lastStage: { [number]: string } = {}
for _, key in stages.playableKeys() do
	lastStage[stages.numbers(key)] = key
end
local steps = {}
for act, ranges in config.ACT_POWER do
	for _, difficulty in { "Normal", "Hard", "Nightmare" } do
		local plan
		local key = lastStage[act]
		if key then
			plan = rules.plan(key, difficulty :: any)
		else
			-- Act 1's last stage at this step's highest power; the range goes back at once.
			local first = config.ACT_POWER[1] :: any
			local was = first[difficulty]
			local top = ranges[difficulty][2]
			first[difficulty] = { top, top }
			plan = rules.plan(lastStage[1], difficulty :: any)
			first[difficulty] = was
		end
		table.insert(
			steps,
			{ name = `{act} {difficulty}{if key then "" else "*"}`, plan = assert(plan, "No plan for a step") }
		)
	end
end

local function won(team, pet, plan, seed: number): boolean
	local battle = sim.new(team, Random.new(seed), 1, true, pet, plan)
	battle.auto = true
	for frame = 1, math.ceil(500 / dt) do
		for _, event in sim.step(battle, dt) do
			if event.kind == "StageOver" then
				return event.won == true
			end
		end
		if frame % 1500 == 0 then
			task.wait()
		end
	end
	return false
end

local rows = {}
for _, profile in PROFILES do
	if TEAMS and not table.find(TEAMS, profile.name) then
		continue
	end
	local team, power, pet = squad(profile)
	local reached, since, bits = "nothing", 0, {}
	for _, step in steps do
		local wins = 0
		for seed = 1, TRIALS do
			wins += if won(team, pet, step.plan, seed * 17) then 1 else 0
		end
		table.insert(bits, `{step.name} {wins}`)
		if wins >= TRIALS * 0.6 then
			reached, since = step.name, 0
		else
			since += 1
			if since == 2 then
				break
			end
		end
		task.wait()
	end
	table.insert(
		rows,
		string.format("%s | %dK | act %s | %s", profile.name, power / 1000, reached, table.concat(bits, ", "))
	)
end
return table.concat(rows, "\n")
