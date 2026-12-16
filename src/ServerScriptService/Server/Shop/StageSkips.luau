--!strict
-- SKIP and BEAT FLOOR on a story stage (docs/MONETIZATION.md), on plain save data so the rules can
-- be tested on their own:
-- - SKIP (the Skip Fight pass) wins a stage the player has cleared before at once, with its full
--   pay and the stars they had on it.
-- - BEAT FLOOR wins a stage they haven't cleared yet for ShopConfig.BEAT_FLOOR_COST Infinity Gems,
--   with one star and its first-clear pay, at most ShopConfig.BEAT_FLOOR_PER_DAY times a UTC day.
-- BattleService rolls the stage's drops and pays the win (PlayerDataService.stageOver) as if it had
-- been fought.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local ShopConfig = require(ReplicatedStorage.Features.Shop.ShopConfig)
local StoryConfig = require(ReplicatedStorage.Features.Story.StoryConfig)
local StoryDefinitions = require(ReplicatedStorage.Features.Story.StoryDefinitions)
local StoryRules = require(ReplicatedStorage.Features.Story.StoryRules)
local InfinitySpend = require(script.Parent.InfinitySpend)

type SaveData = PlayerDataTypes.SaveData
type Difficulty = StoryConfig.Difficulty

export type How = "Skip" | "Beat"

local StageSkips = {}

-- How many BEAT FLOORs the player has left today (UTC).
function StageSkips.beatsLeft(data: SaveData, now: number): number
	local used = if data.beatFloorDay == RewardsConfig.dayOf(now) then data.beatFloorUsed else 0
	return math.max(0, ShopConfig.BEAT_FLOOR_PER_DAY - used)
end

-- Why `how` can't be done on the stage `key` on `difficulty` (nil if it can), and the stars its win
-- gives.
function StageSkips.check(data: SaveData, key: string, difficulty: Difficulty, how: How, now: number): (string?, number)
	local _, _, stage = StoryDefinitions.find(key)
	if stage == nil or #stage.rounds == 0 then
		return "NO SUCH STAGE", 0
	end
	if not StoryRules.unlocked(data.story, difficulty, key) then
		return "THAT STAGE IS LOCKED", 0
	end
	local best = StoryRules.best(data.story, difficulty, key)
	if how == "Skip" then
		if best < 1 then
			return "CLEAR THE STAGE ONCE TO SKIP IT", 0
		elseif not Passes.has(data, "SkipFight") then
			return "SKIP NEEDS THE SKIP FIGHT PASS", 0
		end
		return nil, best
	end
	if best >= 1 then
		return "YOU'VE CLEARED THIS STAGE ALREADY", 0
	elseif StageSkips.beatsLeft(data, now) < 1 then
		return "NO BEAT FLOORS LEFT TODAY", 0
	elseif data.infinityGems < ShopConfig.BEAT_FLOOR_COST then
		return "NOT ENOUGH INFINITY GEMS", 0
	end
	return nil, 1
end

-- Pays for `how` once StageSkips.check has passed: a BEAT FLOOR takes its gems and one of today's
-- uses (SKIP is free). False, and nothing changes, if it can't be paid.
function StageSkips.spend(data: SaveData, key: string, how: How, now: number): boolean
	if how ~= "Beat" then
		return true
	end
	if not InfinitySpend.spend(data, ShopConfig.BEAT_FLOOR_COST, "BeatFloor", key) then
		return false
	end
	local today = RewardsConfig.dayOf(now)
	if data.beatFloorDay ~= today then
		data.beatFloorDay = today
		data.beatFloorUsed = 0
	end
	data.beatFloorUsed += 1
	return true
end

return StageSkips
