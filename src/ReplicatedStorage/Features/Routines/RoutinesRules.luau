--!strict
-- ROUTINES' rules (RoutinesConfig, docs/ROUTINES.md) on plain data, for the server and the screens.

local Config = require(script.Parent.RoutinesConfig)
local PlayerDataTypes = require(script.Parent.Parent.PlayerData.PlayerDataTypes)

type Step = Config.Step
type Save = PlayerDataTypes.RoutineSave

local STEPS, EXTRAS = Config.STEPS, Config.EXTRAS
-- More than any goal, so a number from a save can't grow without end.
local MOST = 1e6

local RoutinesRules = {}

function RoutinesRules.newSave(): Save
	return { day = 0, done = 0, count = 0, early = {}, extras = {}, waiting = 0, finished = 0 }
end

local function whole(value: unknown, most: number): number
	return if typeof(value) == "number" and value == value then math.clamp(math.floor(value), 0, most) else 0
end

function RoutinesRules.normalize(value: unknown): Save
	local save = RoutinesRules.newSave()
	if typeof(value) ~= "table" then
		return save
	end
	local raw: any = value
	save.day = whole(raw.day, math.huge)
	save.done = whole(raw.done, #STEPS)
	local step = STEPS[save.done + 1]
	save.count = whole(raw.count, if step then step.goal else 0)
	save.waiting = whole(raw.waiting, math.huge)
	save.finished = whole(raw.finished, math.huge)
	for _, list in { STEPS, EXTRAS } do
		for _, one in list do
			if one.early and typeof(raw.early) == "table" then
				local count = whole(raw.early[one.stat], MOST)
				save.early[one.stat] = if count > 0 then count else nil
			end
		end
	end
	for _, extra in EXTRAS do
		if typeof(raw.extras) == "table" and raw.extras[extra.id] == true then
			save.extras[extra.id] = true
		end
	end
	return save
end

-- The step in front of the player; nil once the path is done.
function RoutinesRules.current(save: Save): Step?
	return STEPS[save.done + 1]
end

-- Whether the path is done, which opens the extra steps.
function RoutinesRules.isDone(save: Save): boolean
	return save.done >= #STEPS
end

-- How far `step` is, up to its goal.
function RoutinesRules.progress(save: Save, step: Step): number
	local at = table.find(STEPS, step)
	if (at and at <= save.done) or save.extras[step.id] then
		return step.goal
	elseif step.early then
		return math.min(save.early[step.stat] or 0, step.goal)
	end
	return if at == save.done + 1 then math.min(save.count, step.goal) else 0
end

-- The step to do next: the one in front of the player, then the extra ones (the guild's last for someone without a guild).
-- Nil once the whole day is done.
function RoutinesRules.next(save: Save, inGuild: boolean): Step?
	local step = RoutinesRules.current(save)
	if step then
		return step
	end
	local later: Step? = nil
	for _, extra in EXTRAS do
		if not save.extras[extra.id] then
			if not extra.guild or inGuild then
				return extra
			end
			later = extra
		end
	end
	return later
end

-- The save as it is on `day`: a new one starts the path over, and gems that wait stay. The server starts it with the next
-- thing it counts, the screens at 00:00.
function RoutinesRules.on(save: Save, day: number): Save
	if save.day == day then
		return save
	end
	local fresh = RoutinesRules.newSave()
	fresh.day, fresh.waiting, fresh.finished = day, save.waiting, save.finished
	return fresh
end

-- The day's gems with every extra step.
function RoutinesRules.most(): number
	return Config.GEMS + #EXTRAS * Config.EXTRA_GEMS
end

return RoutinesRules
