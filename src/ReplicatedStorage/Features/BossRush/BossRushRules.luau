--!strict
-- Boss Rush's rules, shared by the server (the run and its rewards) and the BOSS RUSH menu: how
-- strong each boss is, what a run's pile is worth, the rare drop roll and the Divine craft.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local StoryConfig = require(ReplicatedStorage.Features.Story.StoryConfig)
local BossRushConfig = require(script.Parent.BossRushConfig)
local BossRushDefinitions = require(script.Parent.BossRushDefinitions)

type Boss = BossRushDefinitions.Boss

-- Boss Rush's part of the save.
export type Save = PlayerDataTypes.BossRushSave
-- A run's pile (gems, ore and emblem tokens).
export type Pile = PlayerDataTypes.BossRushPile

local BossRushRules = {}

-- The story level (with fractions) whose recommended power is `power`: the inverse of
-- StoryRules.recommendedPower, a team strength of four even heroes grown by POWER_GROWTH a level.
local function levelForPower(power: number): number
	local strength = 4 * ((power / 4) / HeroStats.POWER_SCALE) ^ (1 / HeroStats.POWER_CURVE)
	local steps = math.log(strength / StoryConfig.RECOMMENDED_POWER) / math.log(StoryConfig.POWER_GROWTH)
	return 1 + math.max(steps, 0)
end

-- How many times its base HP and attack the boss has: what a story stage's enemies have at the
-- level whose recommended power is the boss's (StoryRules.statScale), times HP_BONUS and
-- ATTACK_BONUS. So a team at the boss's recommended power fights it as it would a story boss.
function BossRushRules.scaleForPower(power: number): (number, number)
	local steps = levelForPower(power) - 1
	return StoryConfig.LEVEL_HP_GROWTH ^ steps * BossRushConfig.HP_BONUS,
		StoryConfig.LEVEL_ATTACK_GROWTH ^ steps * BossRushConfig.ATTACK_BONUS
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

-- What the player keeps of the pile: all of it when they bank (or clear all ten), DEFEAT_KEEP of
-- each part, rounded down, when the run is lost.
function BossRushRules.kept(beaten: number, lost: boolean): Pile
	local pile = BossRushRules.pile(beaten)
	if not lost then
		return pile
	end
	local keep = BossRushConfig.DEFEAT_KEEP
	return {
		gems = math.floor(pile.gems * keep),
		ore = math.floor(pile.ore * keep),
		emblemTokens = math.floor(pile.emblemTokens * keep),
	}
end

-- The chance of each of the boss's pieces dropping from a win, in its item order (DROP_ODDS by
-- rarity). They add up to much less than 1: most wins drop no gear.
function BossRushRules.dropChances(boss: Boss): { number }
	local chances = {}
	for _, gearId in boss.items do
		local definition = GearDefinitions[gearId]
		table.insert(chances, if definition then BossRushConfig.DROP_ODDS[definition.rarity] or 0 else 0)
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

-- Remaining cooldown seconds after a full clear (0 when ready to enter).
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
