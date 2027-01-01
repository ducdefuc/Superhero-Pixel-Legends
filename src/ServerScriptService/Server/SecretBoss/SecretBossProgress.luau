--!strict
-- The secret boss in a player's save (SecretBoss): what his fight pays, and the way back to Infinite. A win pays and
-- rolls for one of his pieces; a loss sends the Infinite run back to wave 1 (the best wave stays).
local Features = game:GetService("ReplicatedStorage").Features
local GearUpgrade = require(Features.Gear.GearUpgrade)
local Passes = require(Features.Shop.Passes)
local PlayerDataTypes = require(Features.PlayerData.PlayerDataTypes)
local SecretBoss = require(Features.SecretBoss.SecretBoss)
local Armory = require(script.Parent.Parent.Gear.Armory)
local Progress = require(script.Parent.Parent.PlayerData.Progress)
local GemFlow = require(script.Parent.Parent.Analytics.GemFlow)
type Save = PlayerDataTypes.SaveData

-- One fight with him: the save it's on, the last wave cleared before it, and whether it was settled.
export type Run = {
	save: Save,
	wave: number,
	settled: boolean,
	-- Seconds until Infinite goes on by itself, once it's settled.
	leave: number?,
}

local SecretBossProgress = {}

function SecretBossProgress.new(save: Save, wave: number): Run
	return { save = save, wave = wave, settled = false, leave = nil }
end

-- He won, or the player left the fight.
function SecretBossProgress.lose(run: Run)
	if not run.settled then
		run.settled = true
		Progress.runLost(run.save, run.wave)
	end
end

-- Settles the fight once. Returns what to tell the player, nil if it was settled already. `forced` is a piece the
-- admin tools want instead of the roll.
function SecretBossProgress.finish(
	run: Run,
	won: boolean,
	seconds: number,
	falls: number,
	rng: Random,
	health: { hp: number, maxHp: number }?,
	forced: string?
): SecretBoss.Result?
	if run.settled then
		return nil
	end
	local data = run.save
	local pay = SecretBoss.PAY
	local result: SecretBoss.Result = {
		won = won,
		bossLeft = nil,
		gems = 0,
		scroll = pay.scroll,
		scrolls = 0,
		drop = nil,
		soldGems = 0,
		kept = false,
		seconds = seconds,
		falls = falls,
		next = SecretBoss.RESULT,
		wave = data.checkpoint,
	}
	if not won then
		SecretBossProgress.lose(run)
		run.leave = SecretBoss.RESULT
		result.wave = data.checkpoint
		result.bossLeft = if health
			then math.clamp(math.ceil(health.hp * 100 / math.max(1, health.maxHp)), 1, 100)
			else nil
		return result
	end
	run.settled = true
	run.leave = SecretBoss.RESULT
	result.gems = Passes.gems(data, pay.gems)
	result.scrolls = pay.scrolls
	data.gems += result.gems
	GemFlow.note(data, "Gems", result.gems, "Secret Boss")
	local scrolls = data.scrolls :: any
	scrolls[pay.scroll] += pay.scrolls
	local item = forced or SecretBoss.rollDrop(rng, Passes.dropTimes(data))
	if item then
		local quality = Armory.rollQuality(rng)
		result.drop = { gearId = item, quality = quality }
		if GearUpgrade.autoSells(data, item, quality) then
			result.soldGems = Armory.sellDrop(data, item, quality)
		elseif not Armory.give(data, item, quality) then
			-- The rarest gear there is: a full bag never sells it. It waits with the raids' (Armory.claimRaidDrops).
			table.insert(data.raids.pending, { gearId = item, quality = quality })
			result.kept = true
		end
	end
	return result
end

return SecretBossProgress
