-- Who beats what (docs/CONTENT_REBALANCE.md). Run on a Studio playtest server; synthetic saves only. Puts
-- twelve squads, from Rares at level 50 to maxed Divines, through every difficulty with the game's own
-- numbers, AUTO on. Returns one line per squad: its power, then wins of TRIALS (mean fight seconds of
-- the wins) for
--   story: act 1's chapter 1, 5 and 9 bosses' stages, on Normal, Hard and Nightmare;
--   origin: Normal, Hard and Nightmare, over the six bosses;
--   raid: Deceptive God, Mad Robot, Gauntlet Titan and Dr Demise, on each difficulty;
--   rush: the mean bosses beaten of ten, and the full clears.
-- SQUADS picks some of them by name (nil: all). World Boss and Infinite have no winner: see
-- tools/world_boss/balance.luau and tools/kits/balance_maxed.luau.
-- With PROPOSED on, the fights use the numbers planned in docs/CONTENT_REBALANCE.md instead of the
-- game's. The files stay as they are, but Studio keeps the changed numbers loaded for later scripts in the
-- same session: start a new playtest before a run with it off. Batch CB8 takes it out.
local SQUADS: { string }? = nil
local TRIALS = 10
local PROPOSED = false

local f = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local sim = require(server.Battle.BattleSim)
local progress = require(server.PlayerData.Progress)
local armory = require(server.Gear.Armory)
local stats = require(f.Heroes.HeroStats)
local pets = require(f.Pets.PetStats)
local story = require(f.Story.StoryRules)
local stages = require(f.Story.StoryDefinitions)
local rush = require(f.BossRush.BossRushRules)
local originRules = require(f.OriginBoss.OriginBossRules)
local origins = require(f.OriginBoss.OriginBossDefinitions)
local raidRules = require(f.Raids.RaidsRules)
local raids = require(f.Raids.RaidsDefinitions)
local dt = 1 / require(f.Battle.BattleConfig).TICK_RATE

if PROPOSED then
	require(f.Story.StoryConfig).ACT_POWER[1] = {
		Normal = { 2000, 60000 },
		Hard = { 60000, 140000 },
		Nightmare = { 140000, 250000 },
	}
	for tier, power in { 60000, 250000, 750000 } do
		require(f.OriginBoss.OriginBossConfig).TIERS[tier].power = power
	end
	local raidConfig = require(f.Raids.RaidsConfig)
	raidConfig.POWERS = {
		RaidDeceptiveGod = { 40000, 130000, 410000 },
		RaidMadRobot = { 55000, 170000, 550000 },
		RaidGauntletTitan = { 75000, 230000, 750000 },
		RaidDrDemise = { 100000, 310000, 1000000 },
	}
	raidConfig.SCALE.RaidMadRobot = { hp = 56, attack = 0.78 }
	raidConfig.SCALE.RaidDrDemise = { hp = 58, attack = 0.9 }
	raidConfig.ATTACK_FROM, raidConfig.ATTACK_TO, raidConfig.ATTACK_HIGH = 120000, 500000, 95
	for index, boss in require(f.BossRush.BossRushDefinitions).BOSSES do
		boss.power = 1000000 + 500000 * (index - 1) / 9
	end
end

-- The gear: twelve Legendaries, the balance scripts' ten benchmark Mythics, the raids' twelve Divines.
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

-- Level 100 unless it says so. "full" is Bond 10, S gear at +10, an emblem and a 5-star Allyoth;
-- otherwise the gear is of quality 0.5 at +5, with no emblem or pet.
local PROFILES = {
	{ name = "RareMid", ids = RARES, level = 50, grade = 2, bond = 3 },
	{ name = "RareMax", ids = RARES, grade = 5, ascended = true, gear = LEGENDARY, bond = 10 },
	{ name = "EpicMax", ids = EPICS, grade = 5, ascended = true, gear = LEGENDARY, bond = 10 },
	{ name = "LegendaryNew", ids = LEGENDARIES, grade = 0, gear = LEGENDARY, bond = 3 },
	{ name = "LegendaryBuilt", ids = LEGENDARIES, grade = 3, ascended = true, gear = MYTHIC, bond = 6 },
	{ name = "LegendaryMax", ids = LEGENDARIES, grade = 5, ascended = true, gear = MYTHIC, full = true },
	{ name = "LegendaryMaxDivineGear", ids = LEGENDARIES, grade = 5, ascended = true, gear = DIVINE, full = true },
	{ name = "MythicNew", ids = MYTHICS, grade = 0, gear = MYTHIC, full = true },
	{ name = "MythicMax", ids = MYTHICS, grade = 5, ascended = true, gear = MYTHIC, full = true },
	{ name = "SecretNew", ids = SECRETS, grade = 0, gear = MYTHIC, full = true },
	{ name = "SecretMax", ids = SECRETS, grade = 5, gear = MYTHIC, full = true },
	{ name = "DivineNew", ids = DIVINES, grade = 0, gear = MYTHIC, full = true },
	{ name = "DivineMax", ids = DIVINES, grade = 5, gear = DIVINE, full = true },
}
local PET = { petId = "Allyoth", quality = 1, stars = 5 }

local function squad(profile)
	local data = progress.template()
	progress.giveAllHeroes(data)
	data.gear = {}
	local passive = if profile.full then pets.passive(PET.petId, PET.quality, PET.stars) else nil
	local team, power = {}, 0
	for slot, id in profile.ids do
		local hero = data.heroes[id]
		hero.level = profile.level or stats.MAX_LEVEL
		hero.grade = profile.grade
		hero.bondLevel = if profile.full then 10 else profile.bond
		hero.ascended = profile.ascended
		if profile.full then
			data.emblems[id] = "Avengers"
		end
		if profile.gear then
			for _, gearId in profile.gear[slot] do
				local piece = assert(armory.give(data, gearId, if profile.full then 1 else 0.5), "No gear " .. gearId)
				piece.hero = id
				piece.level = if profile.full then 10 else 5
			end
		end
		local member = assert(progress.battleMember(data, id, slot), "Invalid hero " .. id)
		team[slot] = member
		local bonus = if passive then stats.addBonuses(member.gear, passive) else member.gear
		power += stats.power(id, member.level, member.grade, bonus, member.ascended)
	end
	return team, power, if profile.full then PET else nil
end

-- Won, fight seconds, rounds beaten. A fight still going after 500 s counts as lost.
local function fight(team, pet, plan, seed)
	local battle = sim.new(team, Random.new(seed), 1, true, pet, plan)
	battle.auto = true
	for frame = 1, math.ceil(500 / dt) do
		for _, e in sim.step(battle, dt) do
			if e.kind == "StageOver" then
				return e.won == true, e.seconds, if e.won then #plan.rounds else battle.wave - 1
			end
		end
		if frame % 1500 == 0 then
			task.wait()
		end
	end
	return false, 500, battle.wave - 1
end

-- "wins/fights(seconds)" and the mean rounds beaten, each plan TRIALS / per times.
local function rate(team, pet, plans, per: number?)
	local wins, seconds, fights, rounds = 0, 0, 0, 0
	for seed = 1, math.max(1, TRIALS // (per or 1)) do
		for index, plan in plans do
			local won, took, beaten = fight(team, pet, plan, seed * 17 + index)
			fights += 1
			rounds += beaten
			if won then
				wins += 1
				seconds += took
			end
		end
		task.wait()
	end
	return string.format("%d/%d(%.0f)", wins, fights, if wins > 0 then seconds / wins else 0), rounds / fights
end

-- The last stage of a chapter: its boss's.
local function bossStage(chapter: number): string
	local found
	for _, key in stages.playableKeys() do
		if string.match(key, `^1%-{chapter}%-`) then
			found = key
		end
	end
	return assert(found, "No chapter " .. chapter)
end

local rows = {}
for _, profile in PROFILES do
	if SQUADS == nil or table.find(SQUADS, profile.name) then
		local team, power, pet = squad(profile)
		local row = { string.format("%s %dK", profile.name, power / 1000) }
		for _, difficulty in { "Normal", "Hard", "Nightmare" } do
			local bits = {}
			for _, chapter in { 1, 5, 9 } do
				table.insert(bits, (rate(team, pet, { assert(story.plan(bossStage(chapter), difficulty)) })))
			end
			table.insert(row, `story {difficulty} {table.concat(bits, " ")}`)
		end
		local bits = {}
		for tier = 1, 3 do
			local plans = {}
			for _, boss in origins.BOSSES do
				table.insert(plans, originRules.plan(boss, tier))
			end
			table.insert(bits, (rate(team, pet, plans, 2)))
		end
		table.insert(row, "origin " .. table.concat(bits, " "))
		for index = 1, 3 do
			bits = {}
			for _, boss in raids.BOSSES do
				table.insert(bits, (rate(team, pet, { raidRules.plan(boss, index) })))
			end
			table.insert(row, `raid {index} {table.concat(bits, " ")}`)
		end
		if power > 150000 then
			local clears, beaten = rate(team, pet, { rush.plan() })
			table.insert(row, string.format("rush %.1f %s", beaten, clears))
		end
		table.insert(rows, table.concat(row, " | "))
	end
end
return table.concat(rows, "\n")
