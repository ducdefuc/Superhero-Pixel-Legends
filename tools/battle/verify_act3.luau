-- Story act 3's checks (docs/STORY_ACT3.md, batch S3-1): its chapters, cast, maps, sheets, power and sounds.
-- Run on a Studio playtest server; it changes nothing. Returns the checks that failed, and how many passed.
local f = game.ReplicatedStorage.Features
local enemies = require(f.Enemies.EnemyDefinitions)
local sheets = require(f.Sprites.SpriteSheets) :: any
local stages = require(f.Story.StoryDefinitions)
local rules = require(f.Story.StoryRules)
local config = require(f.Story.StoryConfig)
local audio = require(f.Audio.HeroAudioMap)
local catalog = require(f.Audio.SoundCatalog) :: any
local rewards = require(f.Rewards.RewardsConfig)

local passed, failed = 0, {}
local function check(what: string, ok: boolean, got: any?)
	if ok then
		passed += 1
	else
		table.insert(failed, if got == nil then what else `{what} (got {got})`)
	end
end

-- The owner's cast: fighter, tank, support, elites, boss.
local CAST = {
	{ { "BrotherhoodMutant", "MutantBrute", "PsychicMutant" }, {}, "Morphique", "MutantHideout" },
	{ { "HunterRobot", "HeavyHunterRobot", "SurveillanceDrone" }, {}, "SentiRobotBoss", "HunterFactory" },
	{ { "EnhancedMercenary", "EnhancedBrute", "GeneticTechnician" }, {}, "JuggTitanBoss", "EnhancementLab" },
	{
		{ "MagneticMutant", "MetalGuardian", "PsychicChanneler" },
		{ "Bladetooth" },
		"ProfessorMagnetBoss",
		"MagnetFortress",
	},
	{ { "GammaMutant", "GammaBrute", "GammaScientist" }, { "AbsorbingGuy" }, "Abom", "GammaRuins" },
	{ { "GammaSoldier", "GammaHeavy", "RadiationTechnician" }, { "BBomb" }, "RedAngryHero", "GammaBase" },
	{
		{ "SkrollInfiltrator", "EnhancedSkroll", "SkrollScientist" },
		{ "WonderSkrollLieutenant", "Bokpai" },
		"WonderSkroll",
		"SkrollShip",
	},
	{
		{ "AncientMutantWarrior", "CelestialEnhancedGuardian", "GeneticPriest" },
		{ "Arkangel", "Exudos" },
		"CrisisBoss",
		"EvolutionTemple",
	},
	{
		{ "MoloidWarrior", "MoloidBrute", "MoloidShaman" },
		{ "Tyran", "AberrantCro" },
		"MoleGuyGaginto",
		"MoloidKingdom",
	},
	{
		{ "ChronalSoldier", "ChronalGuardian", "ChronalTechnician" },
		{ "RamaTit", "RedCenturi" },
		"ConquerorBoss",
		"ChronalCitadel",
	},
}

local problems = rules.problems()
check("the story follows the owner's rules", #problems == 0, table.concat(problems, "; "))
local act = stages.ACTS[3]
check("act 3 is there", act ~= nil)
if act == nil then
	return "NO ACT 3"
end
check("its name", act.name == "AGE OF EVOLUTION", act.name)
check("ten chapters", #act.chapters == 10, #act.chapters)

local count, before = 0, 107
local names: { [string]: boolean } = {}
for number, cast in CAST do
	local chapter = act.chapters[number]
	local where = `chapter 3-{number}`
	check(`{where} is playable`, chapter.playable)
	check(`{where}'s map`, chapter.background == cast[4], chapter.background)
	check(`{where}'s map has a picture`, sheets.backgrounds[cast[4]] ~= nil)
	for _, goon in cast[1] :: any do
		check(`{where} has the goon {goon}`, table.find(chapter.goons, goon) ~= nil)
	end
	local elites, boss = {}, nil
	for index, stage in chapter.stages do
		count += 1
		check(`{where}-{index} is harder than the stage before`, stage.level > before, stage.level)
		before = stage.level
		check(`{where}-{index}'s name is its own`, not names[stage.name], stage.name)
		names[stage.name] = true
		for _, id in rules.enemiesIn(stage) do
			local rank = rules.enemyRank(id)
			if rank == "Elite" then
				table.insert(elites, id)
			elseif rank == "Boss" then
				boss = id
			end
		end
	end
	check(`{where}'s elites`, table.concat(elites, " ") == table.concat(cast[2] :: any, " "), table.concat(elites, " "))
	check(`{where}'s boss`, boss == cast[3], boss)
	local all = table.clone(cast[1] :: any)
	table.move(cast[2] :: any, 1, #(cast[2] :: any), #all + 1, all)
	table.insert(all, cast[3])
	for _, id in all do
		local enemy, sheet = enemies[id], sheets.enemies[id]
		check(`{id} is defined`, enemy ~= nil)
		check(`{id} has a sheet`, sheet ~= nil)
		if enemy == nil or sheet == nil then
			continue
		end
		local big = enemy.boss or enemy.elite
		check(`{id} has a shot or strike and a burst`, sheet.effect ~= nil and sheet.hitEffect ~= nil)
		check(`{id} has an origin only if it's big`, (enemy.origin ~= nil) == (big == true))
		check(`{id} strikes with its burst if it's melee`, (enemy.stats.range <= 10) == (enemy.strikeBurst == true))
		if enemy.special then
			check(
				`{id} has a picture for its special`,
				sheet.ultimateEffects ~= nil and next(sheet.ultimateEffects) ~= nil
			)
		end
		if big then
			check(`{id} has a special that hits`, enemy.special ~= nil and enemy.special.hit ~= nil)
			check(`{id} has an ultimate pose`, sheet.ultimate ~= nil)
			check(`{id} has a sound for its special`, audio.ENEMY_SPECIAL[id] ~= nil)
		end
		for _, cue in { audio.ENEMY_ATTACK[id] or false, audio.ENEMY_SPECIAL[id] or false } :: { any } do
			if cue then
				local found = false
				for _, group in catalog do
					if typeof(group) == "table" and group[cue] ~= nil then
						found = true
					end
				end
				check(`{id}'s sound {cue} exists`, found or catalog[cue] ~= nil)
			end
		end
	end
end
check("48 stages", count == 48, count)

-- The act's power is the owner's (2026-12-29), and it opens after act 2 on Nightmare.
for difficulty, span in { Normal = { 750000, 950000 }, Hard = { 950000, 1200000 }, Nightmare = { 1200000, 1450000 } } do
	local first, last = rules.stagePower("3-1-1", difficulty :: any), rules.stagePower("3-10-6", difficulty :: any)
	check(`{difficulty} starts at its power`, math.abs(first - span[1]) < 1, first)
	check(`{difficulty} ends at its power`, math.abs(last - span[2]) < 1, last)
end
check("act 2 on Nightmare opens it", config.NEXT_ACT_AFTER == "Nightmare")
check("it's closed on an empty save", not rules.actOpen({ Normal = {}, Hard = {}, Nightmare = {} }, 3))
check("its stars", rewards.ACT_STARS[3] == 48 * 3 * 3, rewards.ACT_STARS[3])
check("its chapters", rewards.ACT_CHAPTERS[3] == 10, rewards.ACT_CHAPTERS[3])
local goals = 0
for _, achievement in rewards.ACHIEVEMENTS :: any do
	if string.sub(achievement.measure, 1, 8) == "actThree" then
		goals += 1
	end
end
check("six achievements", goals == 6, goals)

table.insert(failed, 1, `{passed} passed, {#failed} failed`)
return table.concat(failed, "\n")
