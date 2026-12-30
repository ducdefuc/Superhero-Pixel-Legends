-- How hard the secret boss is (docs/BOSS_FIGHTS.md, "The secret boss"). He's as strong as the team's power makes him;
-- his attack stops growing at SecretBoss.STRONGEST. Two things to see (owner, 2026-12-30): below that the setup
-- decides, so each tier has the same four setups (a tank and a healer, only one of them, neither); past it a team, one
-- full of Secrets say, wins basically every time. Run in Studio's Edit view with nobody playing (it slows a playtest
-- down): synthetic saves and seeded battles only. Returns TSV: how many of the fights were won, their seconds (cut-ins
-- not counted), the heroes fallen and his HP left on a loss. AUTO plays, so a player who follows his tip does better.
-- What to try, each { hp, attack, the power his attack stops growing at }; an empty list takes the game's.
local TRY = {}
-- Which tiers to run ("Rare", "Epic", ...); an empty list runs all.
local ONLY = {}
local seeds = 16
local f = game.ReplicatedStorage.Features
local s = game.ServerScriptService.Server
local fights = require(f.Bosses.BossFights)
local secret = require(f.SecretBoss.SecretBoss)
local sim = require(s.Battle.BattleSim)
local battleConfig = require(f.Battle.BattleConfig)
local progress = require(s.PlayerData.Progress)
local stats = require(f.Heroes.HeroStats)
local emblems = require(f.Emblems.EmblemStats)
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
local pet = { petId = "Allyoth", quality = 1, stars = 5 }
-- Each tier's tank, two attackers and healer, and the attackers that stand in for the tank and the healer. The healer
-- has to heal at that level: TyranHero, say, only does once ascended.
local tiers = {
	{
		name = "Rare, new",
		team = { "Mpaku", "AgentHero", "ArrowHero", "Wung" },
		extra = { "CondorHero", "Akoya" },
		level = 5,
	},
	{
		name = "Rare",
		team = { "Mpaku", "AgentHero", "ArrowHero", "Wung" },
		extra = { "CondorHero", "Akoya" },
		level = 40,
		grade = 1,
		bond = 2,
	},
	{
		name = "Epic",
		team = { "ShieldHero", "Deathpool", "WingedHero", "EmpathyAlien" },
		extra = { "ColdSoldier", "Gamble" },
		level = 50,
		grade = 1,
		bond = 3,
	},
	{
		name = "Legendary",
		team = { "GiantBuster", "SpiderHero", "MetalHero", "StretchyHero" },
		extra = { "ClawMutant", "LaserEye" },
		level = 60,
		grade = 2,
		bond = 4,
	},
	{
		name = "Mythic",
		team = { "AngryHero", "ThunderHero", "StormMutant", "JeanGravy" },
		extra = { "RingHero", "MetalSurfer" },
		level = 60,
		grade = 2,
		bond = 5,
	},
	{
		name = "Mythic, level 100",
		team = { "AngryHero", "ThunderHero", "StormMutant", "JeanGravy" },
		extra = { "RingHero", "MetalSurfer" },
		level = 100,
		grade = 4,
		bond = 8,
	},
	{
		name = "Mythic, geared",
		team = { "AngryHero", "ThunderHero", "StormMutant", "JeanGravy" },
		extra = { "RingHero", "MetalSurfer" },
		level = 80,
		grade = 3,
		bond = 6,
		gear = mythic,
		pet = pet,
	},
	{
		name = "Secret, fresh",
		team = { "Crisis", "GodKiller", "DarkBolt", "Oracle" },
		extra = { "Saber", "RedWitch" },
		level = 60,
	},
	{
		name = "Secret",
		team = { "Crisis", "GodKiller", "DarkBolt", "Oracle" },
		extra = { "Saber", "RedWitch" },
		level = 100,
		grade = 2,
		bond = 6,
	},
	{
		name = "Secret, geared",
		team = { "Crisis", "GodKiller", "DarkBolt", "Oracle" },
		extra = { "Saber", "RedWitch" },
		level = 100,
		grade = 3,
		bond = 8,
		gear = mythic,
		pet = pet,
	},
	{
		name = "Divine",
		team = { "GauntletTitan", "AzureMarvel", "Onslay", "JeanGravy" },
		extra = { "SymbioteFather", "Athena" },
		level = 100,
		grade = 3,
		bond = 6,
	},
	{
		name = "Maxed",
		team = { "GauntletTitan", "InfinityMadRobot", "DrDemice", "JeanGravy" },
		extra = { "SymbioteFather", "Athena" },
		gear = divine,
		pet = pet,
	},
}
local profiles = {}
for _, tier in tiers do
	if #ONLY > 0 and not table.find(ONLY, tier.name) then
		continue
	end
	local tank, one, two, healer = table.unpack(tier.team)
	for _, setup in
		{
			{ "tank + healer", { tank, one, two, healer } },
			{ "tank", { tank, one, two, tier.extra[2] } },
			{ "healer", { tier.extra[1], one, two, healer } },
			{ "neither", { tier.extra[1], one, two, tier.extra[2] } },
		}
	do
		local profile = table.clone(tier) :: any
		profile.name = `{tier.name}: {setup[1]}`
		profile.ids = setup[2]
		table.insert(profiles, profile)
	end
end

local function build(profile)
	local data = progress.template()
	progress.giveAllHeroes(data)
	data.gear = {}
	for i, id in profile.ids do
		local hero = data.heroes[id]
		hero.level, hero.grade = profile.level or 100, profile.grade or (if profile.gear == divine then 5 else 0)
		hero.bondLevel = profile.bond or (if profile.gear == divine then 10 else 0)
		hero.ascended = (profile.ascend or profile.gear == divine) and true or nil
		for _, gearId in (profile.gear or {})[i] or {} do
			local piece = assert(armory.give(data, gearId, 1), "Missing gear " .. gearId)
			piece.hero, piece.level = id, if profile.gear == divine then 10 else 5
		end
	end
	local passive = if profile.pet then pets.passive(pet.petId, pet.quality, pet.stars) else nil
	local power =
		stats.teamPower(profile.ids, data.heroes, emblems.heroBonuses(data.gear, data.emblems, data.heroes, passive))
	local team = {}
	for i, id in profile.ids do
		team[i] = assert(progress.battleMember(data, id, i), "Missing hero " .. id)
	end
	return team, power
end

local function fight(team, plan, seed, withPet)
	local battle = sim.new(team, Random.new(seed), 1, true, withPet, plan)
	battle.auto = true
	local heroes, boss = {}, nil
	for _, fighter in battle.fighters do
		if fighter.side == "Hero" then
			heroes[fighter.id] = true
		else
			boss = fighter
		end
	end
	local falls = 0
	for _ = 1, battleConfig.TICK_RATE * 60 * 6 do
		for _, event in sim.step(battle, dt) do
			if event.kind == "Death" and heroes[event.id] then
				falls += 1
			elseif event.kind == "StageOver" then
				return event.won, battle.elapsed, falls, math.max(boss.hp, 0) / boss.maxHp
			end
		end
	end
	return false, battle.elapsed, falls, math.max(boss.hp, 0) / boss.maxHp
end

local kept, strongest = fights.SCALE.DunphyBoss, secret.STRONGEST
local lines = { "team\tpower\thp / attack / up to\twon\tseconds\tfalls\the had left" }
for _, try in if #TRY > 0 then TRY else { { kept.hp, kept.attack, strongest } } do
	fights.SCALE.DunphyBoss = { hp = try[1], attack = try[2] }
	secret.STRONGEST = try[3]
	for _, profile in profiles do
		local team, power = build(profile)
		local plan = secret.plan(power)
		local won, seconds, falls, left = 0, 0, 0, 0
		for seed = 1, seeds do
			local win, took, fell, rest = fight(team, plan, seed * 101, profile.pet)
			won += if win then 1 else 0
			seconds += took / seeds
			falls += fell / seeds
			left += if win then 0 else rest
			task.wait()
		end
		table.insert(
			lines,
			string.format(
				"%s\t%d\t%d / %d / %d\t%d%%\t%.0f\t%.1f\t%s",
				profile.name,
				power,
				try[1],
				try[2],
				try[3],
				won / seeds * 100,
				seconds,
				falls,
				if won < seeds then string.format("%d%%", left / (seeds - won) * 100) else "-"
			)
		)
	end
end
fights.SCALE.DunphyBoss, secret.STRONGEST = kept, strongest
return table.concat(lines, "\n")
