--!strict
-- Boss Rush's rules, shared by the server (the run and its rewards) and the BOSS RUSH menu: how
-- strong each boss is, what a run's pile is worth, the rare drop roll and the Divine craft.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local BossScaling = require(ReplicatedStorage.Features.Battle.BossScaling)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local BossRushConfig = require(script.Parent.BossRushConfig)
local BossRushDefinitions = require(script.Parent.BossRushDefinitions)

type Boss = BossRushDefinitions.Boss

-- Boss Rush's part of the save.
export type Save = PlayerDataTypes.BossRushSave
-- A run's pile (gems, ore and emblem tokens).
export type Pile = PlayerDataTypes.BossRushPile

local BossRushRules = {}

function BossRushRules.scaleForPower(power: number): (number, number)
	return BossScaling.forPower(power, BossRushConfig.HP_SCALE, BossRushConfig.ATTACK_SCALE)
end

function BossRushRules.statScale(boss: Boss): (number, number)
	return BossRushRules.scaleForPower(boss.power)
end

-- The battle plan of a whole run: one round per boss, in order, each with its own scale.
function BossRushRules.plan(): BattleTypes.StagePlan
	local rounds = {}
	local scales = {}
	for _, boss in BossRushDefinitions.BOSSES do
		table.insert(rounds, { boss.id })
		local hp, attack = BossRushRules.statScale(boss)
		table.insert(scales, { hp = hp, attack = attack })
	end
	local first = scales[1]
	return {
		key = BossRushConfig.KEY,
		difficulty = BossRushConfig.DIFFICULTY,
		rounds = rounds,
		hpScale = first.hp,
		attackScale = first.attack,
		roundScales = scales,
		rush = true,
	}
end

-- A run's pile after `beaten` bosses: each one's gems, ore and emblem tokens.
function BossRushRules.pile(beaten: number): Pile
	local pile = { gems = 0, ore = 0, emblemTokens = 0 }
	for number = 1, math.min(beaten, #BossRushDefinitions.BOSSES) do
		pile.gems += BossRushConfig.BOSS_GEMS[number] or 0
		pile.ore += BossRushConfig.BOSS_ORE[number] or 0
		pile.emblemTokens += BossRushConfig.BOSS_TOKENS[number] or 0
	end
	return pile
end

-- What boss `number` adds to the pile.
function BossRushRules.bossPile(number: number): Pile
	return {
		gems = BossRushConfig.BOSS_GEMS[number] or 0,
		ore = BossRushConfig.BOSS_ORE[number] or 0,
		emblemTokens = BossRushConfig.BOSS_TOKENS[number] or 0,
	}
end

-- Split each rarity's total evenly among its pieces for both the roll and the menu.
function BossRushRules.dropChances(boss: Boss): { number }
	local counts: { [string]: number } = {}
	for _, gearId in boss.items do
		local rarity = GearDefinitions[gearId].rarity
		counts[rarity] = (counts[rarity] or 0) + 1
	end
	local chances = {}
	for _, gearId in boss.items do
		local rarity = GearDefinitions[gearId].rarity
		table.insert(chances, (BossRushConfig.DROP_ODDS[rarity] or 0) / counts[rarity])
	end
	return chances
end

-- The piece a win against the boss drops, or nil (the usual: no gear).
function BossRushRules.rollDrop(rng: Random, boss: Boss): string?
	local chances = BossRushRules.dropChances(boss)
	local roll = rng:NextNumber()
	for index, chance in chances do
		roll -= chance
		if roll < 0 then
			return boss.items[index]
		end
	end
	return nil
end

-- The boss's Divine piece: the one CELESTIAL SEEDS craft.
function BossRushRules.divine(boss: Boss): string?
	for _, gearId in boss.items do
		local definition = GearDefinitions[gearId]
		if definition and definition.rarity == "Divine" then
			return gearId
		end
	end
	return nil
end

-- The first cash-out or clear spends the day on which the rewards are claimed.
function BossRushRules.claim(save: Save, now: number): boolean
	if (save.cooldownUntil or 0) > now then
		return false
	end
	save.cooldownUntil = now + RewardsConfig.secondsToNextDay(now)
	return true
end

-- Remaining seconds until entry is available.
function BossRushRules.cooldownLeft(save: Save?, now: number?): number
	if save == nil then
		return 0
	end
	local untilTime = save.cooldownUntil or 0
	return math.max(0, math.ceil(untilTime - (now or os.time())))
end

-- Formats remaining cooldown seconds as MM:SS (or H:MM:SS if >= 1 hour).
function BossRushRules.formatCooldown(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local hours = s // 3600
	local mins = (s % 3600) // 60
	local secs = s % 60
	if hours > 0 then
		return string.format("%d:%02d:%02d", hours, mins, secs)
	end
	return string.format("%02d:%02d", mins, secs)
end

-- A fresh save's part.
function BossRushRules.newSave(): Save
	return { best = 0, firstCleared = false, seeds = 0, cooldownUntil = 0 }
end

return BossRushRules
