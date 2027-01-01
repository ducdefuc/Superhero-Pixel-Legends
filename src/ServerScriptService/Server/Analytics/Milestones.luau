--!strict
-- How far a save has come in the three climbs the analytics follow (docs/ANALYTICS.md), read from the save alone: the
-- first minutes (AnalyticsConfig.FIRST_STEPS), Infinite's waves and the story. Each answers the number of the last step
-- reached, so a step is never missed because the code that pays it was changed.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnalyticsConfig = require(ReplicatedStorage.Features.Analytics.AnalyticsConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local StoryConfig = require(ReplicatedStorage.Features.Story.StoryConfig)
local StoryDefinitions = require(ReplicatedStorage.Features.Story.StoryDefinitions)
local StoryRules = require(ReplicatedStorage.Features.Story.StoryRules)
local TutorialConfig = require(ReplicatedStorage.Features.Tutorial.TutorialConfig)

type SaveData = PlayerDataTypes.SaveData

-- What the save doesn't know: what the player's screen showed, and how far the first boss fight is.
export type Seen = {
	shown: boolean,
	letsGo: boolean,
	choosing: boolean,
	fight: ("Film" | "Fight" | "Ultimate")?,
}
type StoryStep = { name: string, reached: (SaveData) -> boolean }

local Milestones = {}

local FIRST = {}
for index, name in AnalyticsConfig.FIRST_STEPS do
	FIRST[name] = index
end
local FIRST_STAGE = StoryDefinitions.key(1, 1, 1)

-- The first mission's states in the order a player goes through them.
local ORDER = {
	[TutorialConfig.PICK] = 1,
	[TutorialConfig.BOSS] = 2,
	[TutorialConfig.GEAR] = 3,
	[TutorialConfig.GOAL] = 4,
	[TutorialConfig.READY] = 5,
	[TutorialConfig.DONE] = 6,
}

-- The last step of the first minutes `data` has reached.
function Milestones.first(data: SaveData, seen: Seen): number
	local state = ORDER[data.tutorial] or 0
	if state >= 6 then
		return if StoryRules.cleared(data.story, "Normal", FIRST_STAGE)
			then FIRST["First Story Win"]
			else FIRST["Next Step Chosen"]
	elseif state == 5 then
		return FIRST["Wave 5"]
	elseif state == 4 then
		return if data.bestWave >= 3
			then FIRST["Wave 3"]
			elseif data.bestWave >= 1 then FIRST["Wave 1"]
			else FIRST["Gear On"]
	elseif state == 3 then
		return FIRST["Boss Beaten"]
	elseif state == 2 then
		return if seen.fight == "Ultimate"
			then FIRST["Ultimate Ready"]
			elseif seen.fight == "Fight" then FIRST["Boss Fight"]
			else FIRST["Team Chosen"]
	elseif data.starterGiven then
		return if seen.choosing then FIRST["Choosing Team"] else FIRST.Recruited
	elseif seen.letsGo then
		return FIRST["Lets Go"]
	end
	return if seen.shown then FIRST["Game Shown"] else FIRST.Joined
end

-- The last of AnalyticsConfig.WAVES `data`'s best wave has reached (0 for none).
function Milestones.infinite(data: SaveData): number
	local reached = 0
	for index, wave in AnalyticsConfig.WAVES do
		if data.bestWave < wave then
			break
		end
		reached = index
	end
	return reached
end

-- The story's climb: every chapter of act 1 on Normal, then each act's difficulties whole.
local storySteps: { StoryStep } = {
	{
		-- The gear is on, and with it the menus are there for the first time.
		name = "Menus Open",
		reached = function(data: SaveData)
			return (ORDER[data.tutorial] or 0) >= ORDER[TutorialConfig.GOAL]
		end,
	},
	-- The map was opened (Milestones.story is told): a stage can't be won without it.
	{
		name = "Map Opened",
		reached = function(data: SaveData)
			return StoryRules.cleared(data.story, "Normal", FIRST_STAGE)
		end,
	},
	{
		name = "First Stage Won",
		reached = function(data: SaveData)
			return StoryRules.cleared(data.story, "Normal", FIRST_STAGE)
		end,
	},
}
for actIndex, act in StoryDefinitions.ACTS do
	for _, difficulty in StoryConfig.DIFFICULTIES do
		if actIndex == 1 and difficulty == "Normal" then
			for index in act.chapters do
				table.insert(storySteps, {
					name = `Act 1 Chapter {index}`,
					reached = function(data: SaveData)
						return StoryRules.chapterCleared(data.story, "Normal", 1, index)
					end,
				})
			end
		else
			table.insert(storySteps, {
				name = `Act {actIndex} {difficulty}`,
				reached = function(data: SaveData)
					return StoryRules.difficultyCleared(data.story, difficulty, actIndex)
				end,
			})
		end
	end
end

local MAP_OPENED = 2

-- The last step of the story's climb after `from` that `data` has reached. `opened`: its map was on the screen.
function Milestones.story(data: SaveData, from: number, opened: boolean): number
	local reached = from
	while reached < #storySteps do
		local step = storySteps[reached + 1]
		if not step.reached(data) and not (reached + 1 == MAP_OPENED and opened) then
			break
		end
		reached += 1
	end
	return reached
end

function Milestones.storyName(step: number): string
	return storySteps[step].name
end

function Milestones.storySteps(): number
	return #storySteps
end

function Milestones.infiniteName(step: number): string
	return `Wave {AnalyticsConfig.WAVES[step]}`
end

return Milestones
