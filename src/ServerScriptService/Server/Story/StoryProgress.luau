--!strict
-- What a finished story stage does to a save, worked out on plain data (no Roblox instances) so it
-- can be tested on its own: the stars, what the win pays (StoryRules.winPay and the first-clear
-- bonus: gems, XP, scrolls, ore and the chapter's crafting material), eggs for the first 3 stars and
-- the first boss win, and emblem tokens from its enemies (the same chance as in Infinite). A loss
-- gives nothing and changes nothing.
-- Gear doesn't wait for the end: each enemy that falls may drop a piece of the chapter's gear
-- (rollDrop, StoryConfig), which goes straight to the bag, or is sold if the bag is full
-- (PlayerDataService.storyDrop). The result lists what dropped, won or lost.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EmblemConfig = require(ReplicatedStorage.Features.Emblems.EmblemConfig)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearMaterials = require(ReplicatedStorage.Features.Gear.GearMaterials)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local StoryConfig = require(ReplicatedStorage.Features.Story.StoryConfig)
local StoryDefinitions = require(ReplicatedStorage.Features.Story.StoryDefinitions)
local StoryRules = require(ReplicatedStorage.Features.Story.StoryRules)
local Progress = require(script.Parent.Parent.PlayerData.Progress)
local GemFlow = require(script.Parent.Parent.Analytics.GemFlow)

type SaveData = PlayerDataTypes.SaveData
type StoryResult = PlayerDataTypes.StoryResult
type Difficulty = StoryConfig.Difficulty

local StoryProgress = {}

-- Rarities a piece can drop as, worst first.
local DROP_RARITIES = { "Rare", "Epic", "Legendary", "Mythic", "Secret" }

-- One roll against the chances of each rarity (StoryConfig.drops), the rarest first: the rarity
-- that dropped, or nil. `times` (2x DROPS: Passes.dropTimes) multiplies every chance.
local function rollRarity(rng: Random, chances: { [string]: number }, times: number): string?
	local roll = rng:NextNumber() / times
	for rank = #DROP_RARITIES, 1, -1 do
		local chance = chances[DROP_RARITIES[rank]] or 0
		if roll < chance then
			return DROP_RARITIES[rank]
		end
		roll -= chance
	end
	return nil
end

-- What the enemy `enemyId` drops as it falls in the stage `key` on `difficulty`, if anything: a
-- piece of the chapter's gear of the rolled rarity, or of the best rarity below it the chapter has.
-- `times` (2x DROPS: Passes.dropTimes, 1 if nil) multiplies every chance.
function StoryProgress.rollDrop(
	rng: Random,
	key: string,
	enemyId: string,
	difficulty: Difficulty,
	times: number?
): string?
	local act, chapter = StoryDefinitions.find(key)
	if act == nil or chapter == nil or StoryConfig.RULES[difficulty] == nil then
		return nil
	end
	local rarity = rollRarity(rng, StoryRules.dropChances(enemyId, act.number, difficulty), times or 1)
	if rarity == nil then
		return nil
	end
	local pool = StoryRules.chapterGear(act.number, chapter.number)
	if #pool == 0 then
		return nil
	end
	local wanted = table.find(DROP_RARITIES, rarity) or 1
	for rank = wanted, 1, -1 do
		local matching = {}
		for _, gearId in pool do
			if GearDefinitions[gearId].rarity == DROP_RARITIES[rank] then
				table.insert(matching, gearId)
			end
		end
		if #matching > 0 then
			return matching[rng:NextInteger(1, #matching)]
		end
	end
	return pool[1]
end

-- The stage `key` on `difficulty` ended: won or lost, with `falls` heroes fallen in `seconds` of
-- battle. Gives what it's worth and keeps the best stars. `drops` is the gear its enemies dropped
-- (already in the bag), and `sold` and `soldGems` the pieces a full bag sold and their gems (already
-- given); the result shows them. `forcedStars`, if given, is what the win earns in place of the falls and
-- time (SKIP and BEAT FLOOR: Shop/StageSkips). `skipped` (SKIP) pays no player XP: it takes no
-- time, and Story pays player XP at Infinite's rate (owner, 2026-12-23). Nil if there's no
-- such stage.
function StoryProgress.finish(
	data: SaveData,
	key: string,
	difficulty: Difficulty,
	won: boolean,
	falls: number,
	seconds: number,
	rng: Random,
	drops: { PlayerDataTypes.StoryDrop },
	sold: number,
	soldGems: number,
	forcedStars: number?,
	skipped: boolean?
): StoryResult?
	local act, chapter, stage = StoryDefinitions.find(key)
	if act == nil or chapter == nil or stage == nil or StoryConfig.RULES[difficulty] == nil then
		return nil
	end
	local stars = data.story[difficulty]
	local previous = stars[key] or 0
	local result: StoryResult = {
		key = key,
		difficulty = difficulty,
		won = won,
		stars = 0,
		best = previous,
		improved = false,
		seconds = seconds,
		falls = falls,
		firstClear = false,
		gems = 0,
		firstClearGems = 0,
		xp = 0,
		smallScrolls = 0,
		mediumScrolls = 0,
		eggs = 0,
		emblemTokens = 0,
		ore = 0,
		material = "",
		materials = 0,
		gear = table.clone(drops),
		gearSold = sold,
		gearSoldGems = soldGems,
		gearAutoSold = 0,
		gearAutoSoldGems = 0,
		levelsGained = 0,
		heroXp = 0,
		heroLevels = {},
	}
	if not won then
		return result
	end

	local earned = forcedStars or StoryRules.stars(stage, falls, seconds)
	result.stars = earned
	result.best = math.max(previous, earned)
	result.improved = earned > previous
	result.firstClear = previous == 0
	stars[key] = result.best

	local pay = StoryRules.winPay(key, difficulty, result.firstClear)
	-- 2x GEMS and VIP raise every fight's gems (Passes.gems), first clears too, and VIP its ore and
	-- player XP.
	result.firstClearGems =
		Passes.gems(data, if result.firstClear then StoryRules.firstClearGems(key, difficulty) else 0)
	result.gems = Passes.gems(data, pay.gems) + result.firstClearGems
	result.xp = if skipped then 0 else Passes.playerXp(data, pay.xp)
	result.smallScrolls = pay.smallScrolls
	result.mediumScrolls = pay.mediumScrolls
	result.ore = Passes.ore(data, pay.ore)
	local material = GearMaterials.forChapter(act.number, chapter.number)
	if material and pay.materials > 0 then
		result.material = material.id
		result.materials = pay.materials
	end
	if earned == 3 and previous < 3 then
		result.eggs += StoryConfig.THREE_STAR_EGGS
	end
	if result.firstClear and stage.kind == "Boss" then
		result.eggs += StoryConfig.FIRST_BOSS_EGGS
	end
	for _, round in stage.rounds do
		for _ in round do
			if rng:NextNumber() < EmblemConfig.TOKEN_CHANCE then
				result.emblemTokens += 1
			end
		end
	end
	data.gems += result.gems
	GemFlow.note(data, "Gems", result.gems, "Story")
	data.eggs += result.eggs
	data.emblemTokens += result.emblemTokens
	data.scrolls.small += result.smallScrolls
	data.scrolls.medium += result.mediumScrolls
	data.ore += result.ore
	if result.material ~= "" then
		data.materials[result.material] = (data.materials[result.material] or 0) + result.materials
	end
	result.levelsGained = Progress.addXp(data, result.xp)
	-- The team's heroes level by fighting too, with their own VIP and 2x Hero XP boosts.
	result.heroXp = Passes.heroXp(data, pay.heroXp)
	result.heroLevels = Progress.teamXp(data, result.heroXp)
	return result
end

return StoryProgress
