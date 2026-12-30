-- An act's stages against teams at their recommended power (docs/CONTENT_REBALANCE.md, "Story over five
-- acts"; act 1 below the power of the weakest build here is tools/kits/balance_story.luau's). Run on a
-- Studio playtest server; synthetic saves only. Every stage asked for is fought TRIALS times by each of
-- two squads of different heroes, AUTO on: the weakest of BUILDS that reaches the stage's recommended
-- power, with its heroes' level lowered until it's as close as it gets. Returns one line per stage:
--   key, kind, recommended power, build and hero level, wins of all its fights, mean seconds of the wins,
--   mean heroes lost in them, wins with 3 stars, then the wins of each squad.
-- The constants pick what to run; a difficulty of one act takes a minute or two.
local asked = (...) or {}
local ACT: number = asked.act or 2
local DIFFICULTIES: { string } = asked.difficulties or { "Normal" }
-- nil: every chapter.
local CHAPTERS: { number }? = asked.chapters
local TRIALS: number = asked.trials or 5
-- The team's power against the recommended one: 1 is right at it.
local SHARE: number = asked.share or 1

local f = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local sim = require(server.Battle.BattleSim)
local progress = require(server.PlayerData.Progress)
local armory = require(server.Gear.Armory)
local stats = require(f.Heroes.HeroStats)
local pets = require(f.Pets.PetStats)
local rules = require(f.Story.StoryRules)
local stages = require(f.Story.StoryDefinitions)
local dt = 1 / require(f.Battle.BattleConfig).TICK_RATE

-- The balance scripts' ten benchmark Mythics.
local GEAR = {
	{ "BosspinsEnergyCane", "CrimsonConquerorsGauntlet", "ElectricsLightningCore" },
	{ "ColdSoldiersBionicArm", "MakersCerebralHelmet", "GreenImpsGlider" },
	{ "CowseyesAdamantiumSai", "InfernalSovereignsCrown", "Draupnir" },
	{ "DrSquidsMechanicalArms" },
}
-- Two squads of a rarity, tank first. There's one Mythic tank, so the second Mythic squad has a Legendary one.
local LEGENDARIES = {
	{ "RockHero", "ClawMutant", "FlameHero", "StretchyHero" },
	{ "GiantBuster", "StarHero", "MetalHero", "DeceptiveGod" },
}
local MYTHICS = {
	{ "AngryHero", "ThunderHero", "StormMutant", "JeanGravy" },
	{ "GiantBuster", "RingHero", "Conqueror", "SorcererHero" },
}
-- Act 3 on Hard and Nightmare is over what Mythics reach: Secret and Divine heroes in Secret gear.
local SECRETS = {
	{ "Crisis", "GodKiller", "ProfessorMagnet", "InvisibleHero" },
	{ "Crisis", "Saber", "RedWitch", "Oracle" },
}
local DIVINES = {
	{ "Sentri", "Athena", "Onslay", "DrDemice" },
	{ "GauntletTitan", "AzureMarvel", "InfinityMadRobot", "SymbioteFather" },
}
local SECRET_GEAR = {
	{ "PlanetbreakerScepter", "SingularityAegis", "HeartOfCreation" },
	{ "GenomeFractureLance", "WorldMetricAegis", "WorldHeartPendant" },
	{ "MeridianRiftLance", "OmniscannerAegis", "PowerCosmicRing" },
	{ "StaffOfCosmicTrials", "InfiniteMatrixAegis", "OrbOfEternity" },
}
-- From the weakest to the strongest: grade, the gear's quality and level, Bond, an emblem and a pet.
local BUILDS = {
	{ name = "Legendary+3", ids = LEGENDARIES, grade = 3, quality = 0.5, gear = 5, bond = 6 },
	{ name = "Legendary+5", ids = LEGENDARIES, grade = 5, quality = 0.5, gear = 7, bond = 8 },
	{ name = "LegendaryGood", ids = LEGENDARIES, grade = 5, quality = 0.75, gear = 10, bond = 8, pet = 0.75 },
	{ name = "MythicGood", ids = MYTHICS, grade = 0, quality = 0.75, gear = 10, bond = 8, pet = 0.75 },
	{ name = "LegendaryMax", ids = LEGENDARIES, grade = 5, quality = 1, gear = 10, bond = 10, pet = 1, emblem = true },
	{ name = "MythicMax", ids = MYTHICS, grade = 5, quality = 1, gear = 10, bond = 10, pet = 1, emblem = true },
	{
		name = "SecretMax",
		ids = SECRETS,
		grade = 5,
		quality = 1,
		gear = 10,
		bond = 10,
		pet = 1,
		emblem = true,
		items = SECRET_GEAR,
	},
	{
		name = "DivineMax",
		ids = DIVINES,
		grade = 5,
		quality = 1,
		gear = 10,
		bond = 10,
		pet = 1,
		emblem = true,
		items = SECRET_GEAR,
	},
}

-- One build's squad: its team and power at any hero level.
local function newSquad(build, ids)
	local data = progress.template()
	progress.giveAllHeroes(data)
	data.gear = {}
	for slot, id in ids do
		local hero = data.heroes[id]
		hero.grade, hero.bondLevel = build.grade, build.bond
		if build.emblem then
			data.emblems[id] = "Avengers"
		end
		for _, gearId in (build.items or GEAR)[slot] do
			local piece = assert(armory.give(data, gearId, build.quality), "No gear " .. gearId)
			piece.hero, piece.level = id, build.gear
		end
	end
	local pet = if build.pet then { petId = "Allyoth", quality = build.pet, stars = 5 } else nil
	local passive = if pet then pets.passive(pet.petId, pet.quality, pet.stars) else nil
	local squad = { name = build.name, pet = pet }
	function squad.at(level: number)
		local team, power = {}, 0
		for slot, id in ids do
			local hero = data.heroes[id]
			hero.level = level
			hero.ascended = if build.grade >= 5 and stats.ascendProblem(id, hero, 1e6) == nil then true else nil
			local member = assert(progress.battleMember(data, id, slot), "Invalid hero " .. id)
			team[slot] = member
			local bonus = if passive then stats.addBonuses(member.gear, passive) else member.gear
			power += stats.power(id, level, member.grade, bonus, member.ascended)
		end
		return team, power
	end
	return squad
end

local squads = { {}, {} }
for index, build in BUILDS do
	for side = 1, 2 do
		local squad = newSquad(build, build.ids[side])
		local _, top = squad.at(stats.MAX_LEVEL)
		squad.top = top
		squads[side][index] = squad
	end
end

-- The weakest build that reaches `target`, at the hero level whose power is closest to it.
local function squadFor(side: number, target: number)
	for _, squad in squads[side] do
		if squad.top >= target then
			local low, high = 1, stats.MAX_LEVEL
			while low < high do
				local middle = (low + high) // 2
				local _, power = squad.at(middle)
				if power >= target then
					high = middle
				else
					low = middle + 1
				end
			end
			local team, power = squad.at(low)
			return team, squad, low, power
		end
	end
	return nil
end

local function fight(team, pet, plan, seed: number)
	local battle = sim.new(team, Random.new(seed), 1, true, pet, plan)
	battle.auto = true
	for frame = 1, math.ceil(500 / dt) do
		for _, event in sim.step(battle, dt) do
			if event.kind == "StageOver" then
				return event
			end
		end
		if frame % 1500 == 0 then
			task.wait()
		end
	end
	return { won = false, seconds = 500, falls = 4 }
end

local rows = {}
for side = 1, 2 do
	local tops = {}
	for _, squad in squads[side] do
		table.insert(tops, string.format("%s %dK", squad.name, squad.top / 1000))
	end
	table.insert(rows, `squad {side}: {table.concat(tops, ", ")}`)
end
local losses = 0
for _, difficulty in DIFFICULTIES do
	table.insert(rows, "== " .. difficulty)
	for _, key in stages.playableKeys() do
		local act, chapter = stages.numbers(key)
		if act ~= ACT or (CHAPTERS and not table.find(CHAPTERS, chapter)) then
			continue
		end
		local _, _, stage = stages.find(key)
		local plan = assert(rules.plan(key, difficulty :: any))
		local target = rules.recommendedPower(rules.level(key, difficulty :: any))
		local wins, seconds, falls, perfect = { 0, 0 }, 0, 0, 0
		local label = "no team that strong"
		for side = 1, 2 do
			local team, squad, level = squadFor(side, target * SHARE)
			if team == nil then
				continue
			end
			label = if side == 1 then `{squad.name} {level}` else `{label}/{level}`
			for seed = 1, TRIALS do
				local result = fight(team, squad.pet, plan, seed * 17 + side)
				if result.won then
					wins[side] += 1
					seconds += result.seconds
					falls += result.falls
					if rules.stars(stage :: any, result.falls, result.seconds) == 3 then
						perfect += 1
					end
				end
			end
			task.wait()
		end
		local won = wins[1] + wins[2]
		if won < TRIALS * 2 * 0.75 then
			losses += 1
		end
		table.insert(
			rows,
			string.format(
				"%s %s %dK %s: %d/%d %.0fs falls %.1f, 3 stars %d (%d+%d)%s",
				key,
				(stage :: any).kind,
				target / 1000,
				label,
				won,
				TRIALS * 2,
				if won > 0 then seconds / won else 0,
				if won > 0 then falls / won else 0,
				perfect,
				wins[1],
				wins[2],
				if won < TRIALS * 2 * 0.75 then " <-- under 3 in 4" else ""
			)
		)
	end
end
table.insert(rows, `{losses} stages under 3 wins in 4`)
return table.concat(rows, "\n")
