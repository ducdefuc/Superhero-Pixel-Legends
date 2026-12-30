--!strict
-- ROUTINES in a save (docs/ROUTINES.md, RoutinesConfig): counting the step in front of the player, opening the next one,
-- and the gems that wait for CLAIM. RewardsProgress.track hands on whatever is counted.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroPassConfig = require(ReplicatedStorage.Features.HeroPass.HeroPassConfig)
local HeroPassRules = require(ReplicatedStorage.Features.HeroPass.HeroPassRules)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local RoutinesConfig = require(ReplicatedStorage.Features.Routines.RoutinesConfig)
local RoutinesRules = require(ReplicatedStorage.Features.Routines.RoutinesRules)

type SaveData = PlayerDataTypes.SaveData

local STEPS, EXTRAS = RoutinesConfig.STEPS, RoutinesConfig.EXTRAS
-- Every stat a step counts, and whether the ones from before the step came up count too.
local COUNTED: { [string]: boolean } = {}
for _, list in { STEPS, EXTRAS } do
	for _, step in list do
		COUNTED[step.stat] = step.early == true
	end
end

local RoutinesProgress = {}

-- A new day starts the path over. Gems that wait stay until they're claimed.
function RoutinesProgress.refresh(data: SaveData, now: number)
	local save, day = data.routine, RewardsConfig.dayOf(now)
	if save.day ~= day then
		save.day, save.done, save.count = day, 0, 0
		save.early, save.extras = {}, {}
	end
end

-- Finishes every step that has reached its goal. Returns whether one did.
local function advance(data: SaveData): boolean
	local save = data.routine
	local moved = false
	local step = RoutinesRules.current(save)
	while step and RoutinesRules.progress(save, step) >= step.goal do
		save.done += 1
		save.count = 0
		moved = true
		HeroPassRules.earn(data.heroPass, HeroPassConfig.ROUTINE)
		step = RoutinesRules.current(save)
		if step == nil then
			save.waiting += RoutinesConfig.GEMS
			save.finished += 1
		elseif step.gift then
			data.eggs += step.gift.eggs
		end
	end
	if step == nil then
		for _, extra in EXTRAS do
			if not save.extras[extra.id] and RoutinesRules.progress(save, extra) >= extra.goal then
				save.extras[extra.id] = true
				save.waiting += RoutinesConfig.EXTRA_GEMS
				moved = true
				HeroPassRules.earn(data.heroPass, HeroPassConfig.ROUTINE)
			end
		end
	end
	return moved
end

-- Counts `amount` of `stat` if the step in front of the player is about it, or if it counts early. Returns whether the
-- screen should hear of it at once: a step is done, or another minute of one that counts seconds.
function RoutinesProgress.track(data: SaveData, stat: string, amount: number, now: number?): boolean
	local early = COUNTED[stat]
	if early == nil or amount <= 0 or amount ~= amount then
		return false
	end
	RoutinesProgress.refresh(data, now or os.time())
	local save = data.routine
	local step = RoutinesRules.current(save)
	local minute = false
	if early then
		save.early[stat] = (save.early[stat] or 0) + amount
	elseif step and step.stat == stat then
		local before = save.count
		save.count = math.min(before + amount, step.goal)
		minute = step.seconds == true and before // 60 ~= save.count // 60
	end
	return advance(data) or minute
end

function RoutinesProgress.view(data: SaveData, now: number): PlayerDataTypes.RoutineSave
	RoutinesProgress.refresh(data, now)
	local save = data.routine
	return {
		day = save.day,
		done = save.done,
		count = save.count,
		early = table.clone(save.early),
		extras = table.clone(save.extras),
		waiting = save.waiting,
		finished = save.finished,
	}
end

-- CLAIM: what it gives, or nil if no gems wait.
function RoutinesProgress.claim(data: SaveData): RewardsConfig.Reward?
	local gems = data.routine.waiting
	if gems <= 0 then
		return nil
	end
	data.routine.waiting = 0
	return { gems = gems }
end

-- Admin mode's: finishes the step in front of the player, and after the path the next extra one.
function RoutinesProgress.finishStep(data: SaveData, now: number)
	RoutinesProgress.refresh(data, now)
	local step = RoutinesRules.current(data.routine)
	if step == nil then
		for _, extra in EXTRAS do
			if step == nil and not data.routine.extras[extra.id] then
				step = extra
			end
		end
	end
	if step then
		RoutinesProgress.track(data, step.stat, step.goal, now)
	end
end

return RoutinesProgress
