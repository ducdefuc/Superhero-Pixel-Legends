--!strict
-- What a player was doing, for their next visit: the story stage, solo raid or World Boss AUTO goes on
-- with (a Point). It's kept in their save when they leave, however they leave (BattleService). An idle
-- rejoin (AutoRejoin) also carries it as teleport data, with the recruit AUTO RECRUIT repeats. Infinite
-- needs nothing: the save keeps its next wave.
-- Teleport data passes through the player's own client, so `read` checks its shape, and starting the
-- fight or the recruit checks the rest, as for any other request. It never holds anything worth faking.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local IdleConfig = require(ReplicatedStorage.Features.Idle.IdleConfig)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RaidsRules = require(ReplicatedStorage.Features.Raids.RaidsRules)
local StoryConfig = require(ReplicatedStorage.Features.Story.StoryConfig)
local StoryRules = require(ReplicatedStorage.Features.Story.StoryRules)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local RaidsProgress = require(script.Parent.Parent.Raids.RaidsProgress)

type SaveData = PlayerDataTypes.SaveData

export type StoryAuto = "Next" | "Repeat"
export type Point = PlayerDataTypes.ResumePoint
export type Story = { key: string, difficulty: string, auto: StoryAuto }
-- `squad` nil: the player's active team.
export type Raid = { id: string, difficulty: string, squad: { string }? }
-- `event`: the LIMITED banner it was started on. AUTO RECRUIT stops if another one is up by then.
-- `hidden`: it ran behind the game (HIDE AUTO on the results screen).
export type Recruit = { count: number, banner: string, pool: string, event: string?, hidden: boolean? }
export type Resume = {
	-- os.time() when the rejoin was asked for.
	at: number,
	story: Story?,
	raid: Raid?,
	world: boolean?,
	recruit: Recruit?,
}

local ResumeData = {}

-- Story's AUTO from a client or a save; nil if it's off.
function ResumeData.readAuto(value: unknown): StoryAuto?
	return if value == "Next" then "Next" elseif value == "Repeat" then "Repeat" else nil
end

-- The stage AUTO goes on with after `key`, by the story result's own rules (StoryMenu.autoContinue):
-- the same one if it was cut short or AUTO is on REPEAT, or the one after it if that's open. Nil when
-- AUTO is off or stops there: a loss, a full gear bag, the end of the route.
function ResumeData.story(
	save: SaveData,
	key: string,
	difficulty: StoryConfig.Difficulty,
	-- Whether the stage was won, nil while it's being fought.
	won: boolean?,
	auto: unknown
): Story?
	local mode = ResumeData.readAuto(auto)
	if mode == nil or won == false or #save.gear >= Passes.gearBag(save) then
		return nil
	end
	local nextKey: string? = key
	if won and mode == "Next" then
		nextKey = StoryRules.following(key)
	end
	if nextKey == nil or not StoryRules.unlocked(save.story, difficulty, nextKey) then
		return nil
	end
	return { key = nextKey, difficulty = difficulty, auto = mode }
end

-- The raid AUTO RAID goes on with, by BattleService's own rules: the same one, unless AUTO RAID is
-- off, the raid was lost or the gear bag is full.
function ResumeData.raid(save: SaveData, run: RaidsProgress.Run): Raid?
	if not save.raids.auto or run.won == false or RaidsProgress.bagFull(save) then
		return nil
	end
	return {
		id = run.boss.id,
		difficulty = RaidsRules.tierName(run.difficulty),
		squad = if run.useActiveTeam then nil else table.clone(run.squad),
	}
end

-- The recruit AUTO RECRUIT repeats, from a client or from teleport data; nil if it isn't one. The
-- INFINITY tier never carries over: it spends Infinity Gems, so only the player starts it.
function ResumeData.recruit(value: unknown): Recruit?
	if typeof(value) ~= "table" then
		return nil
	end
	local recruit = value :: { [string]: unknown }
	local count, banner, pool = recruit.count, recruit.banner, recruit.pool
	if
		typeof(count) ~= "number"
		or typeof(banner) ~= "string"
		or typeof(pool) ~= "string"
		or banner == SummonConfig.INFINITY_BANNER
		or SummonConfig.BANNERS[banner] == nil
		or not table.find(SummonConfig.COUNTS, count)
		or not table.find(SummonConfig.POOL_ORDER, pool)
	then
		return nil
	end
	local event: string? = nil
	for _, limited in SummonConfig.EVENT_BANNERS do
		if recruit.event == limited.id then
			event = limited.id
		end
	end
	return {
		count = count,
		banner = banner,
		pool = pool,
		event = event,
		hidden = if recruit.hidden == true then true else nil,
	}
end

local function readStory(value: unknown): Story?
	if typeof(value) ~= "table" then
		return nil
	end
	local story = value :: { [string]: unknown }
	local auto = ResumeData.readAuto(story.auto)
	local difficulty = StoryRules.readDifficulty(story.difficulty)
	if auto == nil or difficulty == nil or typeof(story.key) ~= "string" then
		return nil
	end
	return { key = story.key, difficulty = difficulty, auto = auto }
end

local function readRaid(value: unknown): Raid?
	if typeof(value) ~= "table" then
		return nil
	end
	local raid = value :: { [string]: unknown }
	if typeof(raid.id) ~= "string" or typeof(raid.difficulty) ~= "string" then
		return nil
	end
	-- Starting the raid checks the squad (RaidsRules.squad).
	return { id = raid.id, difficulty = raid.difficulty, squad = raid.squad :: any }
end

-- The fight to go on with, from a save or teleport data; empty if there is none.
function ResumeData.point(value: unknown): Point
	if typeof(value) ~= "table" then
		return {}
	end
	local point = value :: { [string]: unknown }
	return {
		story = readStory(point.story),
		raid = readRaid(point.raid),
		world = if point.world == true then true else nil,
	}
end

-- Teleport data as a Resume; nil if it isn't one, or if it's older than RESUME_WITHIN at `now`
-- (os.time()).
function ResumeData.read(value: unknown, now: number): Resume?
	if typeof(value) ~= "table" then
		return nil
	end
	local data = (value :: { [string]: unknown }).idleRejoin
	if typeof(data) ~= "table" then
		return nil
	end
	local resume = data :: { [string]: unknown }
	local at = resume.at
	if typeof(at) ~= "number" or not (math.abs(now - at) <= IdleConfig.RESUME_WITHIN) then
		return nil
	end
	local point = ResumeData.point(resume)
	return {
		at = at,
		story = point.story,
		raid = point.raid,
		world = point.world,
		recruit = ResumeData.recruit(resume.recruit),
	}
end

-- The teleport data for a Resume.
function ResumeData.pack(resume: Resume): { [string]: any }
	return { idleRejoin = resume }
end

-- What this player was doing before the idle rejoin that brought them here; nil for any other join.
-- Only teleports from this game count, so no other game can start anything here.
function ResumeData.of(player: Player): Resume?
	local join = player:GetJoinData() :: { [string]: any }
	if join.SourceGameId ~= game.GameId then
		return nil
	end
	return ResumeData.read(join.TeleportData, os.time())
end

return ResumeData
