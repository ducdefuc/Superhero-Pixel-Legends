-- What an hour in each mode pays (docs/CONTENT_REBALANCE.md, "Pay and drops an hour"). Run on a Studio
-- playtest server; synthetic saves only. Plays the squads of tools/battle/modes.luau through every mode at
-- 2x speed, AUTO on, no passes and no first-clear bonuses, and works the pay out from the game's own
-- rules: gems, ore, materials, player XP, scroll XP and emblem tokens an hour, and expected Mythic and
-- Secret or Divine pieces an hour. Returns, for each squad:
--   story, infinite, raid: the best an hour of it gives of each reward (not all from the same stage or raid);
--   origin: one win on each of the six bosses at the hardest tier won at least half the time (the hour's
--     limit), and the minutes those take;
--   world: the hour he is alive, no top 10 bags (it comes once every four hours);
--   rush: one run (it pays once a day).
-- Asked for as a table: `squads` picks some of them by name (nil: all), and `quick` measures Story and
-- Infinite only.
local asked = (...) or {}
local SQUADS: { string }? = asked.squads
-- Real seconds between two fights in Story, Raids and Origin (the win's banner, then AUTO's 3 seconds),
-- between two in World Boss, and before Infinite starts again.
local GAP, WORLD_GAP, RESTART = 5, 10, 5
local STORY_TRIALS, RAID_TRIALS, OTHER_TRIALS = 2, 4, 2

local f = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local sim = require(server.Battle.BattleSim)
local progress = require(server.PlayerData.Progress)
local armory = require(server.Gear.Armory)
local stats = require(f.Heroes.HeroStats)
local heroes = require(f.Heroes.HeroDefinitions)
local pets = require(f.Pets.PetStats)
local story = require(f.Story.StoryRules)
local stages = require(f.Story.StoryDefinitions)
local rush = require(f.BossRush.BossRushRules)
local originRules = require(f.OriginBoss.OriginBossRules)
local origins = require(f.OriginBoss.OriginBossDefinitions)
local raidRules = require(f.Raids.RaidsRules)
local raids = require(f.Raids.RaidsDefinitions)
local originConfig = require(f.OriginBoss.OriginBossConfig)
local raidConfig = require(f.Raids.RaidsConfig)
local rushConfig = require(f.BossRush.BossRushConfig)
local rushBosses = require(f.BossRush.BossRushDefinitions).BOSSES
local world = require(f.WorldBoss.WorldBossRules)
local worldConfig = require(f.WorldBoss.WorldBossConfig)
local worldBosses = require(f.WorldBoss.WorldBossDefinitions).BOSSES
local playerConfig = require(f.PlayerData.PlayerDataConfig)
local waves = require(f.Battle.Waves)
local TOKEN = require(f.Emblems.EmblemConfig).TOKEN_CHANCE
local SCROLL = stats.SCROLL_XP
local dt = 1 / require(f.Battle.BattleConfig).TICK_RATE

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
local RANK = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Secret = 7, Divine = 8 }

-- The profile's team, or with `origin` the strongest four of that origin (fewer if it hasn't four) that
-- are no rarer than the profile's own heroes.
local function squad(profile, origin: string?)
	local data = progress.template()
	progress.giveAllHeroes(data)
	data.gear = {}
	local cap = RANK[heroes[profile.ids[1]].rarity]
	for id, hero in data.heroes do
		hero.level = profile.level or stats.MAX_LEVEL
		hero.grade = profile.grade
		hero.bondLevel = if profile.full then 10 else profile.bond
		hero.ascended = if profile.ascended and stats.ascendProblem(id, hero, 1e6) == nil then true else nil
	end
	if origin then
		for id in data.heroes do
			if RANK[heroes[id].rarity] > cap then
				data.heroes[id] = nil
			end
		end
	end
	local passive = if profile.full then pets.passive(PET.petId, PET.quality, PET.stars) else nil
	local team, power = {}, 0
	for slot, id in if origin then progress.bestTeam(data, origin) else profile.ids do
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

local REWARDS = { "gems", "ore", "materials", "xp", "scroll", "tokens", "mythic", "top" }

-- Plays one battle at 2x to its end: how it ended, real seconds (cut-ins run at 1x) and the waves cleared.
local function play(team, pet, plan, seed, limit)
	local battle = sim.new(team, Random.new(seed), 1, plan ~= nil, pet, plan)
	battle.auto = true
	local real, cleared = 0, 0
	for frame = 1, math.ceil(limit / dt) do
		real += if sim.ultimatePlaying(battle) then dt else dt / 2
		for _, e in sim.step(battle, dt) do
			if e.kind == "StageOver" then
				return e.won == true, real, battle, cleared
			elseif e.kind == "WaveCleared" then
				cleared = e.wave
			elseif e.kind == "Defeat" then
				return false, real, battle, cleared
			end
		end
		if frame % 1500 == 0 then
			task.wait()
		end
	end
	return false, real, battle, cleared
end

local function add(to, pay, times)
	for key, amount in pay do
		to[key] = (to[key] or 0) + amount * times
	end
end

-- Wins share and real seconds a fight.
local function rate(team, pet, plan, trials)
	local wins, real = 0, 0
	for seed = 1, trials do
		local won, seconds = play(team, pet, plan, seed * 23, 500)
		wins += if won then 1 else 0
		real += seconds
	end
	task.wait()
	return wins / trials, real / trials
end

local function storyPay(key, difficulty)
	local pay = story.winPay(key, difficulty, false)
	local act, _, stage = stages.find(key)
	local mythic, enemies = 0, 0
	for _, round in stage.rounds do
		for _, enemy in round do
			mythic += story.dropChances(enemy, act.number, difficulty).Mythic or 0
			enemies += 1
		end
	end
	return {
		gems = pay.gems,
		ore = pay.ore,
		materials = pay.materials,
		xp = pay.xp,
		scroll = pay.smallScrolls * SCROLL.small + pay.mediumScrolls * SCROLL.medium,
		tokens = enemies * TOKEN,
		mythic = mythic,
	}
end

local function raidPay(boss, index)
	local pay = raidRules.pay(boss, index)
	local out = {
		gems = pay.gems,
		ore = pay.ore,
		scroll = pay.scrolls * SCROLL[pay.scroll],
		tokens = pay.tokens,
		mythic = 0,
		top = 0,
	}
	for _, piece in boss.items do
		local odds = raidConfig.ODDS[index][piece.rarity] or 0
		if piece.rarity == "Mythic" then
			out.mythic += odds
		elseif piece.rarity ~= "Legendary" then
			out.top += odds
		end
	end
	return out
end

local function wavePay(wave)
	local boss = waves.isBossWave(wave)
	local medium = (if boss then playerConfig.BOSS_MEDIUM_SCROLLS else 0)
		+ (if wave >= playerConfig.WAVE_MEDIUM_FROM then playerConfig.WAVE_MEDIUM_SCROLLS else 0)
	return {
		gems = playerConfig.waveGems(wave, boss),
		xp = playerConfig.XP_PER_WAVE_NUMBER * wave,
		scroll = playerConfig.WAVE_SMALL_SCROLLS * SCROLL.small + medium * SCROLL.medium,
		tokens = waves.enemyCount(wave) * TOKEN,
	}
end

local function show(name, pay, note)
	local bits = {}
	for _, key in REWARDS do
		local n = pay[key] or 0
		local small = key == "mythic" or key == "top"
		table.insert(bits, if n == 0 then "-" elseif small then string.format("%.3f", n) else tostring(math.round(n)))
	end
	return `{name}\t{table.concat(bits, "\t")}\t{note}`
end

local rows = { "mode\t" .. table.concat(REWARDS, "\t") .. "\tnote" }
for _, profile in PROFILES do
	if SQUADS and not table.find(SQUADS, profile.name) then
		continue
	end
	local team, power, pet = squad(profile)
	table.insert(rows, string.format("== %s %dK", profile.name, power / 1000))

	-- The best of each reward over the stages or raids it wins, and which one gives the most Mythic.
	local best, from = {}, ""
	local function offer(pay, share, seconds, label)
		for key, amount in pay do
			local hour = share * amount * 3600 / (seconds + GAP)
			if hour > (best[key] or 0) then
				best[key] = hour
				if key == "mythic" then
					from = label
				end
			end
		end
	end
	for _, difficulty in { "Normal", "Hard", "Nightmare" } do
		for _, key in stages.playableKeys() do
			local share, seconds = rate(team, pet, assert(story.plan(key, difficulty)), STORY_TRIALS)
			if share > 0 then
				offer(storyPay(key, difficulty), share, seconds, `{difficulty} {key}`)
			end
		end
	end
	table.insert(rows, show("story", best, from))

	local pay, real, last = {}, 0, 0
	for seed = 1, OTHER_TRIALS do
		local _, seconds, _, cleared = play(team, pet, nil, seed * 31, 4000)
		real += seconds + RESTART
		last += cleared
		for wave = 1, cleared do
			add(pay, wavePay(wave), 1)
		end
	end
	for key, amount in pay do
		pay[key] = amount * 3600 / real
	end
	table.insert(
		rows,
		show("infinite", pay, string.format("wave %.0f, %.0f min", last / OTHER_TRIALS, real / OTHER_TRIALS / 60))
	)
	if asked.quick then
		continue
	end

	best, from = {}, ""
	for index = 1, 3 do
		for _, boss in raids.BOSSES do
			local share, seconds = rate(team, pet, raidRules.plan(boss, index), RAID_TRIALS)
			if share > 0 then
				offer(raidPay(boss, index), share, seconds, `{index} {boss.id} {share * RAID_TRIALS}/{RAID_TRIALS}`)
			end
		end
	end
	table.insert(rows, show("raid", best, from))

	pay, real = {}, 0
	local tiers = {}
	for _, boss in origins.BOSSES do
		local own, _, ownPet = squad(profile, boss.origin)
		local reached = 0
		for index = 3, 1, -1 do
			local share, seconds = rate(own, ownPet, originRules.plan(boss, index), RAID_TRIALS)
			if share >= 0.5 then
				local tier = originConfig.TIERS[index]
				reached = index
				real += (seconds + GAP) / share
				add(pay, { gems = tier.gems, ore = tier.ore, mythic = tier.mythic, top = tier.secret }, 1)
				break
			end
		end
		table.insert(tiers, tostring(reached))
	end
	table.insert(rows, show("origin", pay, `tiers {table.concat(tiers, "")}, {string.format("%.0f", real / 60)} min`))

	local damage, fights = 0, 0
	for _, boss in worldBosses do
		for seed = 1, OTHER_TRIALS do
			local _, seconds, battle = play(team, pet, world.plan(boss, power, 1e15, 1e15), seed * 41, 600)
			damage += (battle :: any).world.view.dealt * 3600 / (seconds + WORLD_GAP)
			fights += 1
		end
	end
	damage /= fights
	local bags = world.damageBags(damage)
	local odds = { mythic = 0, top = 0 }
	for _, piece in worldConfig.PIECE_ODDS do
		if piece.rarity == "Mythic" then
			odds.mythic += piece.chance
		elseif piece.rarity ~= "Legendary" then
			odds.top += piece.chance
		end
	end
	table.insert(
		rows,
		show("world", {
			gems = bags * worldConfig.BAG_GEMS,
			ore = bags * worldConfig.BAG_ORE,
			tokens = bags * worldConfig.BAG_EMBLEM_TOKENS,
			mythic = bags * odds.mythic,
			top = bags * odds.top,
		}, string.format("%dM, %d bags", damage / 1e6, bags))
	)

	if power > 150000 then
		pay, real = {}, 0
		local clears, beaten = 0, 0
		for seed = 1, OTHER_TRIALS * 2 do
			local won, seconds, battle = play(team, pet, rush.plan(), seed * 53, 2000)
			local count = if won then #rushBosses else battle.wave - 1
			real += seconds
			beaten += count
			if won then
				clears += 1
				local pile = rush.pile(count)
				add(pay, { gems = pile.gems, ore = pile.ore, tokens = pile.emblemTokens }, 1)
				for _, boss in rushBosses do
					for _, chance in rush.dropChances(boss) do
						add(pay, { top = chance }, 1)
					end
				end
				-- Every clear's CELESTIAL SEED is a fifth of a Divine.
				add(pay, { top = rushConfig.SEEDS_PER_CLEAR / rushConfig.CRAFT_SEEDS }, 1)
			end
		end
		local n = OTHER_TRIALS * 2
		for key, amount in pay do
			pay[key] = amount / n
		end
		table.insert(
			rows,
			show(
				"rush, a day",
				pay,
				string.format("%d/%d clears, %.1f bosses, %.0f min", clears, n, beaten / n, real / n / 60)
			)
		)
	end
end
return table.concat(rows, "\n")
