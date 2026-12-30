--!strict
-- Story mode's rules, worked out on plain data so the server and the menu agree: which stages are
-- open, the stars a win earns, what a win pays, which gear a chapter drops, and a check that every
-- stage follows the owner's round rules (problems).
--
-- A player's story progress is their best stars on each stage they've won, by difficulty and stage
-- key (StoryDefinitions.key): { Normal = { ["1-1-1"] = 3 }, Hard = {}, Nightmare = {} }. A stage
-- with stars is cleared.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local BossScaling = require(ReplicatedStorage.Features.Battle.BossScaling)
local EnemyDefinitions = require(ReplicatedStorage.Features.Enemies.EnemyDefinitions)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearMaterials = require(ReplicatedStorage.Features.Gear.GearMaterials)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PlayerDataConfig = require(ReplicatedStorage.Features.PlayerData.PlayerDataConfig)
local StoryConfig = require(script.Parent.StoryConfig)
local StoryDefinitions = require(script.Parent.StoryDefinitions)

type Difficulty = StoryConfig.Difficulty
type Stage = StoryDefinitions.Stage
type Chapter = StoryDefinitions.Chapter

export type Progress = { [string]: { [string]: number } }

-- What a win pays before drops: gems, player XP, the hero XP each hero on the team gets, and XP
-- scrolls.
export type WinPay = {
	gems: number,
	xp: number,
	heroXp: number,
	smallScrolls: number,
	mediumScrolls: number,
	-- Ore, and how much of the chapter's crafting material (GearMaterials.forChapter).
	ore: number,
	materials: number,
}

local StoryRules = {}

-- The rarities gear comes in, worst first.
local RARITY_ORDER = { "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine" }

-- A difficulty a client sent, or nil if it isn't one.
function StoryRules.readDifficulty(value: unknown): Difficulty?
	if value == "Normal" or value == "Hard" or value == "Nightmare" then
		return value
	end
	return nil
end

-- The best stars the player has on a stage (0 if they haven't won it).
function StoryRules.best(progress: Progress, difficulty: Difficulty, key: string): number
	local stars = progress[difficulty]
	return if stars then stars[key] or 0 else 0
end

function StoryRules.cleared(progress: Progress, difficulty: Difficulty, key: string): boolean
	return StoryRules.best(progress, difficulty, key) > 0
end

-- Whether the chapter's last stage (its boss) has been won on this difficulty.
function StoryRules.chapterCleared(progress: Progress, difficulty: Difficulty, act: number, chapter: number): boolean
	local definition = StoryDefinitions.ACTS[act]
	local found = if definition then definition.chapters[chapter] else nil
	if found == nil then
		return false
	end
	return StoryRules.cleared(progress, difficulty, StoryDefinitions.key(act, chapter, #found.stages))
end

-- Whether every playable stage of the act has been won on this difficulty (false for an act with
-- nothing playable yet).
function StoryRules.difficultyCleared(progress: Progress, difficulty: Difficulty, act: number): boolean
	local definition = StoryDefinitions.ACTS[act]
	local any = false
	if definition then
		for _, chapter in definition.chapters do
			if not chapter.playable then
				continue
			end
			for index in chapter.stages do
				any = true
				if not StoryRules.cleared(progress, difficulty, StoryDefinitions.key(act, chapter.number, index)) then
					return false
				end
			end
		end
	end
	return any
end

-- The difficulty that has to be beaten in full, in the same act, before this one opens (nil for
-- Normal): Hard opens once every Normal stage of the act is won, and Nightmare once every Hard stage
-- of it is (owner, 2026-12-15).
function StoryRules.previousDifficulty(difficulty: Difficulty): Difficulty?
	local index = table.find(StoryConfig.DIFFICULTIES, difficulty) or 1
	return StoryConfig.DIFFICULTIES[index - 1]
end

-- Whether the player may play the act at all: act 1 always, any other once the act before it is
-- cleared on StoryConfig.NEXT_ACT_AFTER.
function StoryRules.actOpen(progress: Progress, act: number): boolean
	if act <= 1 then
		return StoryDefinitions.ACTS[act] ~= nil
	end
	return StoryDefinitions.ACTS[act] ~= nil
		and StoryRules.difficultyCleared(progress, StoryConfig.NEXT_ACT_AFTER, act - 1)
end

-- Whether the chapter can be played on this difficulty at all: it has to be playable, its act open,
-- and the act beaten in full on the difficulty before this one.
function StoryRules.difficultyOpen(progress: Progress, difficulty: Difficulty, act: number, chapter: number): boolean
	local definition = StoryDefinitions.ACTS[act]
	local found = if definition then definition.chapters[chapter] else nil
	if found == nil or not found.playable then
		return false
	end
	local previous = StoryRules.previousDifficulty(difficulty)
	return StoryRules.actOpen(progress, act)
		and (previous == nil or StoryRules.difficultyCleared(progress, previous, act))
end

-- Whether the player can fight this stage: the difficulty is open, and the stage before it is won.
-- A chapter's first stage needs the chapter before it won on the same difficulty, so every
-- difficulty is played through from the act's 1-1. An act's first stage on Normal needs the act
-- before it cleared on StoryConfig.NEXT_ACT_AFTER (difficultyOpen checks that, with actOpen).
function StoryRules.unlocked(progress: Progress, difficulty: Difficulty, key: string): boolean
	local act, chapter, stage = StoryDefinitions.find(key)
	if act == nil or chapter == nil or stage == nil then
		return false
	end
	if not StoryRules.difficultyOpen(progress, difficulty, act.number, chapter.number) then
		return false
	end
	local _, _, index = StoryDefinitions.numbers(key)
	if index > 1 then
		return StoryRules.cleared(progress, difficulty, StoryDefinitions.key(act.number, chapter.number, index - 1))
	end
	if chapter.number > 1 then
		return StoryRules.chapterCleared(progress, difficulty, act.number, chapter.number - 1)
	end
	return true
end

-- The stage after this one in its act (the next chapter's first after a boss), or nil after the
-- last. It may not be playable or open yet.
function StoryRules.following(key: string): string?
	local act, chapter = StoryDefinitions.find(key)
	if act == nil or chapter == nil then
		return nil
	end
	local _, _, index = StoryDefinitions.numbers(key)
	if index < #chapter.stages then
		return StoryDefinitions.key(act.number, chapter.number, index + 1)
	end
	if act.chapters[chapter.number + 1] then
		return StoryDefinitions.key(act.number, chapter.number + 1, 1)
	end
	return nil
end

-- "Continue story": the first stage on the one climb (an act's Normal, Hard and Nightmare, then the
-- next act) that's open and not won yet, and its difficulty. Nil when every playable stage is won on
-- every difficulty. With `only`, the first one in that act.
function StoryRules.nextStage(progress: Progress, only: number?): (string?, Difficulty?)
	for _, act in StoryDefinitions.ACTS do
		if only and act.number ~= only then
			continue
		end
		for _, difficulty in StoryConfig.DIFFICULTIES do
			for _, chapter in act.chapters do
				for index in chapter.stages do
					local key = StoryDefinitions.key(act.number, chapter.number, index)
					if
						not StoryRules.cleared(progress, difficulty, key)
						and StoryRules.unlocked(progress, difficulty, key)
					then
						return key, difficulty
					end
				end
			end
		end
	end
	return nil, nil
end

-- Stars the player has in the whole act on a difficulty, and the most it can have.
function StoryRules.actStars(progress: Progress, difficulty: Difficulty, act: number): (number, number)
	local total, most = 0, 0
	local definition = StoryDefinitions.ACTS[act]
	for _, chapter in if definition then definition.chapters else {} do
		if chapter.playable then
			local have, max = StoryRules.chapterStars(progress, difficulty, act, chapter)
			total += have
			most += max
		end
	end
	return total, most
end

-- Stars the player has in the chapter on a difficulty, and the most it can have.
function StoryRules.chapterStars(
	progress: Progress,
	difficulty: Difficulty,
	act: number,
	chapter: Chapter
): (number, number)
	local total = 0
	for index in chapter.stages do
		total += StoryRules.best(progress, difficulty, StoryDefinitions.key(act, chapter.number, index))
	end
	return total, #chapter.stages * 3
end

-- The stage's time limit for the third star, in battle seconds.
function StoryRules.timeLimit(stage: Stage): number
	return StoryConfig.TIME_LIMIT[stage.kind]
end

-- Stars for a win: 1, one more if no hero fell, one more within the time limit.
function StoryRules.stars(stage: Stage, falls: number, seconds: number): number
	local stars = 1
	if falls == 0 then
		stars += 1
	end
	if seconds <= StoryRules.timeLimit(stage) then
		stars += 1
	end
	return stars
end

-- Goons and elites use the effective level, including the difficulty bonus.
-- Beyond the opening chapters, HP grows at the same rate as recommended
-- strength. The extra attack multiplier ramps up once and caps at level 65.
function StoryRules.statScale(level: number): (number, number)
	local early = math.max(math.min(level, StoryConfig.OPENING_LEVELS) - 1, 0)
	local later = math.max(level - StoryConfig.OPENING_LEVELS, 0)
	local strength = StoryConfig.POWER_GROWTH ^ later
	local ramp = math.min(later / StoryConfig.WAVE_ATTACK_RAMP_LEVELS, 1)
	local attack = 1 + ramp * (StoryConfig.WAVE_ATTACK_MULTIPLIER - 1)
	return StoryConfig.LEVEL_HP_GROWTH ^ early * strength, StoryConfig.LEVEL_ATTACK_GROWTH ^ early * strength * attack
end

-- The team power for a level before rounding: four heroes sharing the recommended strength, on the
-- power number's scale (HeroStats.powerOf).
local function exactPower(level: number): number
	local strength = StoryConfig.RECOMMENDED_POWER * StoryConfig.POWER_GROWTH ^ math.max(level - 1, 0)
	return 4 * HeroStats.POWER_SCALE * (strength / 4) ^ HeroStats.POWER_CURVE
end

-- The level whose recommended power is power (exactPower turned around; not whole).
local function levelFor(power: number): number
	local strength = 4 * (power / (4 * HeroStats.POWER_SCALE)) ^ (1 / HeroStats.POWER_CURVE)
	return math.max(1 + math.log(strength / StoryConfig.RECOMMENDED_POWER) / math.log(StoryConfig.POWER_GROWTH), 1)
end

-- Each act's lowest and highest stage levels, worked out once.
local actLevels: { [number]: { number } } = {}
local function levelsOf(act: number): { number }
	local found = actLevels[act]
	if found == nil then
		local lowest, highest = math.huge, -math.huge
		local definition = StoryDefinitions.ACTS[act]
		if definition then
			for _, chapter in definition.chapters do
				for _, stage in chapter.stages do
					lowest = math.min(lowest, stage.level)
					highest = math.max(highest, stage.level)
				end
			end
		end
		found = { lowest, highest }
		actLevels[act] = found
	end
	return found
end

-- Where the stage's own level puts it in its act: 0 for the act's first stage, 1 for its last.
local function placeInAct(act: number, stage: Stage): number
	local levels = levelsOf(act)
	return if levels[2] > levels[1] then (stage.level - levels[1]) / (levels[2] - levels[1]) else 0
end

-- The team power a stage is built for on a difficulty (StoryConfig.ACT_POWER): the act's range on
-- that difficulty, with the stage at its own level's place in it, by ratio.
function StoryRules.stagePower(key: string, difficulty: Difficulty): number
	local act, _, stage = StoryDefinitions.find(key)
	assert(act and stage, `no stage {key}`)
	local ranges = StoryConfig.ACT_POWER[act.number] or StoryConfig.ACT_POWER[#StoryConfig.ACT_POWER]
	local span = ranges[difficulty]
	return span[1] * (span[2] / span[1]) ^ placeInAct(act.number, stage)
end

-- The enemies' level on the stage on a difficulty: the level that recommends its power (not whole;
-- menus round it to show it).
function StoryRules.level(key: string, difficulty: Difficulty): number
	return levelFor(StoryRules.stagePower(key, difficulty))
end

-- The team power the menu recommends for a level: four heroes sharing the recommended strength,
-- on the power number's scale (HeroStats.powerOf).
function StoryRules.recommendedPower(level: number): number
	local power = exactPower(level)
	-- Rounded (to a hundred, or a thousand from 10,000), so it reads as a guide and not a promise.
	local step = if power >= 10000 then 1000 else 100
	return math.round(power / step) * step
end

-- A boss stage ends with the boss alone. Only its last round overrides
-- the wave scaling shared by all three kinds of stage.
function StoryRules.plan(key: string, difficulty: Difficulty): BattleTypes.StagePlan?
	local _, _, stage = StoryDefinitions.find(key)
	if stage == nil then
		return nil
	end
	local level = StoryRules.level(key, difficulty)
	local hp, attack = StoryRules.statScale(level)
	if stage.kind == "Elite" then
		hp *= StoryConfig.ELITE_STAGE_HP
	end
	local plan: BattleTypes.StagePlan = {
		key = key,
		difficulty = difficulty,
		rounds = stage.rounds,
		hpScale = hp,
		attackScale = attack,
	}
	if stage.kind == "Boss" then
		local bossHp, bossAttack = BossScaling.forPower(
			StoryRules.recommendedPower(level),
			StoryConfig.BOSS_HP_SCALE,
			StoryConfig.BOSS_ATTACK_SCALE
		)
		plan.roundScales = { [#stage.rounds] = { hp = bossHp, attack = bossAttack } }
	end
	return plan
end

-- Where the stage sits on the pay steps (StoryConfig.WIN_ORE and WIN_MATERIALS): a boss takes the
-- last step, any other stage the step of its place in its chapter, short of the last.
function StoryRules.payStep(key: string): number
	local _, chapter, stage = StoryDefinitions.find(key)
	local steps = #StoryConfig.WIN_ORE
	if chapter == nil or stage == nil then
		return 1
	end
	if stage.kind == "Boss" then
		return steps
	end
	local _, _, index = StoryDefinitions.numbers(key)
	local count = #chapter.stages
	local step = if count > 1 then 1 + math.round((index - 1) / (count - 1) * (steps - 1)) else 1
	return math.clamp(step, 1, steps - 1)
end

-- What the pay of the stage `key` is worked out from on the difficulty: how many times the Normal pay
-- it gives, the chapter its ore counts and the level its XP counts. Act 1 has its own numbers (its
-- difficulties' scales, and pay that grows with the chapter and level). Every later act pays what act
-- 1's last stages do, and the times go on from act 1's 1, 2 and 3 in a straight line (owner,
-- 2026-12-24): each difficulty of each act is one step, it starts where the step before it ended,
-- and a stage has the same place in it as in the step's powers (StoryRules.stagePower).
local function payBasis(key: string, difficulty: Difficulty): (number, number, number)
	local act, chapter, stage = StoryDefinitions.find(key)
	assert(act and chapter and stage, `no stage {key}`)
	if act.number <= 1 then
		return StoryConfig.RULES[difficulty].rewardScale,
			math.min(chapter.number, StoryConfig.ORE_CHAPTERS),
			stage.level
	end
	local steps = #StoryConfig.DIFFICULTIES
	local before = steps * (act.number - 1) + (table.find(StoryConfig.DIFFICULTIES, difficulty) or 1) - 1
	return before + placeInAct(act.number, stage), StoryConfig.ORE_CHAPTERS, levelsOf(1)[2]
end

-- How many times act 1's Normal ore a stage pays that gives `times` the rest of that pay. Ore climbs in
-- its own, slower line: even steps from act 1 on Normal to StoryConfig.TOP_ORE for the last boss of
-- the last act on Nightmare.
function StoryRules.oreTimes(times: number): number
	local boss = StoryConfig.WIN_ORE[#StoryConfig.WIN_ORE]
		+ (StoryConfig.ORE_CHAPTERS - 1) * StoryConfig.ORE_PER_CHAPTER
	local last = #StoryConfig.ACT_POWER * #StoryConfig.DIFFICULTIES
	return 1 + (times - 1) * (StoryConfig.TOP_ORE / boss - 1) / (last - 1)
end

-- What every win of the stage `key` pays on the difficulty, before drops. `firstClear` is whether
-- it's the stage's first win there (a boss's pays more material).
function StoryRules.winPay(key: string, difficulty: Difficulty, firstClear: boolean): WinPay
	local _, _, stage = StoryDefinitions.find(key)
	assert(stage, `no stage {key}`)
	local scale, chapter, level = payBasis(key, difficulty)
	local xp = StoryConfig.WIN_XP + StoryConfig.XP_PER_LEVEL * level
	-- Player XP stays at Infinite's rate however far the story goes (StoryConfig.PLAYER_XP_MAX): a
	-- later act pays act 1's Nightmare amount on every difficulty.
	local later = StoryDefinitions.numbers(key) > 1
	local xpRules = StoryConfig.RULES[if later then StoryConfig.DIFFICULTIES[#StoryConfig.DIFFICULTIES] else difficulty]
	local boss = stage.kind == "Boss"
	local step = StoryRules.payStep(key)
	local ore = StoryConfig.WIN_ORE[step] + (chapter - 1) * StoryConfig.ORE_PER_CHAPTER
	-- The same in every act, however far the rest climbs (StoryConfig.DifficultyRules.rewardScale).
	local materials = StoryConfig.WIN_MATERIALS[step] * StoryConfig.RULES[difficulty].rewardScale
	if boss and firstClear then
		materials *= StoryConfig.BOSS_FIRST_CLEAR_MATERIALS
	end
	return {
		gems = math.round(StoryConfig.WIN_GEMS[stage.kind] * scale),
		xp = math.round(math.min(xp, StoryConfig.PLAYER_XP_MAX) * xpRules.playerXpScale),
		heroXp = math.round(xp * scale * PlayerDataConfig.HERO_XP_SHARE),
		smallScrolls = math.round(StoryConfig.WIN_SMALL_SCROLLS * scale),
		mediumScrolls = if boss then StoryConfig.BOSS_MEDIUM_SCROLLS else 0,
		ore = math.round(ore * StoryRules.oreTimes(scale)),
		materials = materials,
	}
end

-- Extra gems for the first win of the stage `key` on the difficulty.
function StoryRules.firstClearGems(key: string, difficulty: Difficulty): number
	local _, _, stage = StoryDefinitions.find(key)
	assert(stage, `no stage {key}`)
	return math.round(StoryConfig.FIRST_CLEAR_GEMS[stage.kind] * (payBasis(key, difficulty)))
end

-- What the enemy `enemyId` is, for its drops: a boss, an elite or a goon.
function StoryRules.enemyRank(enemyId: string): StoryConfig.EnemyRank
	local enemy = EnemyDefinitions[enemyId]
	if enemy and enemy.boss then
		return "Boss"
	elseif enemy and enemy.elite then
		return "Elite"
	end
	return "Goon"
end

-- The act's drop chances on the difficulty, by what the enemy is: its own table if it has one.
function StoryRules.drops(act: number, difficulty: Difficulty): StoryConfig.Drops
	local own = StoryConfig.ACT_DROPS[act]
	return if own then own[difficulty] else StoryConfig.RULES[difficulty].drops
end

-- The chance the enemy `enemyId` drops a piece of its chapter's gear of each rarity when it falls
-- in a story stage of the act on the difficulty (StoryConfig: one roll, at most one piece).
function StoryRules.dropChances(enemyId: string, act: number, difficulty: Difficulty): { [string]: number }
	return StoryRules.drops(act, difficulty)[StoryRules.enemyRank(enemyId)]
end

-- The gear the chapter drops, worst rarity first: GearDefinitions' pieces whose `act` is the
-- chapter's number. Every one of them can
-- drop on every stage of the chapter (owner, 2026-12-11).
function StoryRules.chapterGear(act: number, chapter: number): { string }
	local ids = {}
	for gearId in GearDefinitions do
		local gearAct, gearChapter = GearMaterials.gearChapter(gearId)
		if gearAct == act and gearChapter == chapter then
			table.insert(ids, gearId)
		end
	end
	table.sort(ids, function(a: string, b: string): boolean
		local rankA = table.find(RARITY_ORDER, GearDefinitions[a].rarity) or 0
		local rankB = table.find(RARITY_ORDER, GearDefinitions[b].rarity) or 0
		if rankA ~= rankB then
			return rankA < rankB
		end
		return a < b
	end)
	return ids
end

-- The enemy ids in a stage, each once, in the order they first come.
function StoryRules.enemiesIn(stage: Stage): { string }
	local seen: { [string]: boolean } = {}
	local list = {}
	for _, round in stage.rounds do
		for _, enemyId in round do
			if not seen[enemyId] then
				seen[enemyId] = true
				table.insert(list, enemyId)
			end
		end
	end
	return list
end

-- What the stages of an act's last two chapters should be (StoryDefinitions.LAYOUTS). Their stories differ:
-- act 1's chapter 9 has one elite, act 2's chapter 10 none.
local LAST_CHAPTERS: { [number]: { [number]: string } } = {
	{ [9] = "Gang", [10] = "Long" },
	{ [9] = "Long", [10] = "Temple" },
}
-- What a chapter's stages should be, by its number (the owner's sketch).
local function layoutFor(act: number, chapter: number): string
	if chapter <= 3 then
		return "Short"
	elseif chapter <= 6 then
		return "Medium"
	elseif chapter <= 8 then
		return "Long"
	end
	local last = LAST_CHAPTERS[act]
	return if last then last[chapter] or "Long" else "Long"
end

-- Everything in StoryDefinitions that breaks the owner's rules, as sentences (none if it's right):
-- each chapter's stages in its sketch's order, and in every playable stage StoryConfig.ROUNDS
-- rounds of known enemies, goon rounds of StoryConfig's sizes with the chapter's own goons, an
-- elite stage's last round its goons and one elite, and a boss stage's last round the boss alone.
function StoryRules.problems(): { string }
	local problems = {}
	local function report(text: string)
		table.insert(problems, text)
	end
	local function kindOf(enemyId: string): string
		local definition = EnemyDefinitions[enemyId]
		if definition == nil then
			return "Unknown"
		end
		return if definition.boss then "Boss" elseif definition.elite then "Elite" else "Goon"
	end
	for actIndex, act in StoryDefinitions.ACTS do
		if act.number ~= actIndex then
			report(`act {actIndex} says it's number {act.number}`)
		end
		local ranges = StoryConfig.ACT_POWER[actIndex]
		for _, difficulty in StoryConfig.DIFFICULTIES do
			if ranges == nil or ranges[difficulty] == nil then
				report(`act {actIndex} has no {difficulty} power range in StoryConfig.ACT_POWER`)
			end
		end
		for chapterIndex, chapter in act.chapters do
			local where = `chapter {act.number}-{chapterIndex}`
			if chapter.number ~= chapterIndex then
				report(`{where} says it's number {chapter.number}`)
			end
			local layout = StoryDefinitions.LAYOUTS[layoutFor(actIndex, chapterIndex)]
			if #layout.nodes ~= #layout.kinds then
				report(`{where}'s layout has {#layout.kinds} stages but {#layout.nodes} map spots`)
			end
			if #chapter.stages ~= #layout.kinds then
				report(`{where} has {#chapter.stages} stages, the sketch {#layout.kinds}`)
			end
			for index, stage in chapter.stages do
				local label = `stage {act.number}-{chapterIndex}-{index}`
				if stage.kind ~= layout.kinds[index] then
					report(`{label} is {stage.kind}, the sketch has {layout.kinds[index]}`)
				end
				if not chapter.playable then
					continue
				end
				if #stage.rounds ~= StoryConfig.ROUNDS then
					report(`{label} has {#stage.rounds} rounds, not {StoryConfig.ROUNDS}`)
					continue
				end
				for roundIndex, round in stage.rounds do
					local counts: { [string]: number } = { Goon = 0, Elite = 0, Boss = 0, Unknown = 0 }
					for _, enemyId in round do
						local kind = kindOf(enemyId)
						counts[kind] += 1
						if kind == "Unknown" then
							report(`{label} round {roundIndex}: no enemy "{enemyId}"`)
						elseif kind == "Goon" and not table.find(chapter.goons, enemyId) then
							report(`{label} round {roundIndex}: {enemyId} isn't one of the chapter's goons`)
						end
					end
					local last = roundIndex == StoryConfig.ROUNDS
					local want: { [string]: number } = { Goon = 0, Elite = 0, Boss = 0 }
					if stage.kind == "Goons" then
						want.Goon = StoryConfig.GOON_ROUND_SIZES[roundIndex]
					elseif not last then
						want.Goon = StoryConfig.BIG_STAGE_ROUND_SIZES[roundIndex]
					elseif stage.kind == "Elite" then
						want.Goon = StoryConfig.ELITE_ROUND_GOONS
						want.Elite = 1
					else
						want.Boss = 1
					end
					for _, kind in { "Goon", "Elite", "Boss" } do
						if counts[kind] ~= want[kind] then
							report(`{label} round {roundIndex}: {counts[kind]} {kind}, should be {want[kind]}`)
						end
					end
				end
			end
		end
	end
	return problems
end

return StoryRules
