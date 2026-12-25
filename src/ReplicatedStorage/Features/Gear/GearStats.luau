--!strict
-- What a piece of gear gives, for the server's battle and the menus alike: its stats at its
-- quality, its grade's letter, what a hero's gear adds up to, and the words the menus show.
--
-- A piece's stats are worth GearConfig.RARITY_POINTS times STAT_TOTAL for its rarity (its act
-- doesn't change it). They share those points out (GearRolls.shares), and each gets its share times
-- the strength of its own roll, from GearConfig.WORST_STRENGTH at 0 to 1 at 1, and its power-up
-- level's scale (GearConfig.LEVEL_GAIN a level). Each point buys GearConfig.POINT of its stat. The
-- rolls average the piece's quality, so two pieces of the same quality are worth the same in all.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearRolls = require(ReplicatedStorage.Features.Gear.GearRolls)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local OriginBossConfig = require(ReplicatedStorage.Features.OriginBoss.OriginBossConfig)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local Passives = require(ReplicatedStorage.Features.Heroes.Passives)
local PowerConfig = require(ReplicatedStorage.Features.Heroes.PowerConfig)

type Bonus = GearTypes.Bonus
type GearSave = GearTypes.GearSave
type Grade = GearConfig.Grade
type Rolls = GearTypes.Rolls
type Slot = GearTypes.Slot
type Stat = GearTypes.Stat

local GearStats = {
	-- The order stats are listed in.
	STAT_ORDER = {
		"attack",
		"maxHp",
		"attackSpeed",
		"critChance",
		"critDamage",
		"energyGain",
		"special",
		"lifesteal",
		"damageReduction",
		"dodge",
	} :: { Stat },
	-- What the menus call each stat.
	STAT_NAMES = {
		attack = "ATTACK",
		maxHp = "HEALTH",
		attackSpeed = "ATK SPEED",
		critChance = "CRIT RATE",
		critDamage = "CRIT DMG",
		energyGain = "ENERGY GAIN",
		special = "SPECIAL",
		lifesteal = "LIFESTEAL",
		damageReduction = "DEFENSE",
		dodge = "DODGE",
	} :: { [string]: string },
}

-- How strong a piece of this quality is, as a share of a perfect one.
function GearStats.strength(quality: number): number
	local worst = GearConfig.WORST_STRENGTH
	return worst + (1 - worst) * math.clamp(quality, 0, 1)
end

-- The grade a quality falls in, S to D.
function GearStats.grade(quality: number): Grade
	for _, band in GearConfig.GRADES do
		if quality >= band.from then
			return band.grade
		end
	end
	return "D"
end

-- What a power-up level multiplies a piece's stats by: 1 at +0, 2 at +10.
function GearStats.levelScale(level: number?): number
	return 1 + GearConfig.LEVEL_GAIN * math.clamp(level or 0, 0, GearConfig.MAX_LEVEL)
end

-- The piece's stats at this quality and power-up level (+0 if not given; only the stats it has).
-- `rolls` are an owned piece's own; without them they're the ones this quality rolls (GearRolls.roll).
function GearStats.stats(gearId: string, quality: number, level: number?, rolls: Rolls?): { [Stat]: number }
	local definition = GearDefinitions[gearId]
	local stats: { [Stat]: number } = {}
	if definition == nil then
		return stats
	end
	local points = (GearConfig.RARITY_POINTS[definition.rarity] or 0)
		* (GearConfig.STAT_TOTAL[definition.rarity] or 1)
		* GearStats.levelScale(level)
	local mainShare, extraShare = GearRolls.shares(definition.rarity)
	for stat, roll in rolls or GearRolls.roll(gearId, quality) do
		local share = if stat == definition.main then mainShare else extraShare
		stats[stat] = points * share * GearStats.strength(roll) * (GearConfig.POINT[stat] or 0)
	end
	return stats
end

-- The stats in `stats` in the order the menus list them: the piece's main stat first, then the
-- others in STAT_ORDER.
function GearStats.order(gearId: string, stats: { [Stat]: number }): { Stat }
	local definition = GearDefinitions[gearId]
	local main = if definition then definition.main else nil
	local order: { Stat } = {}
	if main and stats[main] then
		table.insert(order, main)
	end
	for _, stat in GearStats.STAT_ORDER do
		if stat ~= main and stats[stat] then
			table.insert(order, stat)
		end
	end
	return order
end

-- Nothing: a hero with no gear.
function GearStats.emptyBonus(): Bonus
	return {
		attack = 0,
		maxHp = 0,
		attackSpeed = 0,
		critChance = 0,
		energyGain = 0,
		damageReduction = 0,
		critDamage = 0,
		special = 0,
		lifesteal = 0,
		dodge = 0,
		abilities = 0,
		skin = 0,
	}
end

-- What the piece's passive and ability are worth on a hero of `origin`, in hits a round
-- (PowerConfig), for the power number. Like them, it goes by the grade and not the power-up level.
function GearStats.abilityWorth(gearId: string, quality: number, origin: string?): number
	local definition = GearDefinitions[gearId]
	if definition == nil then
		return 0
	end
	local worth = 0
	if definition.passive then
		worth += (PowerConfig.GEAR_PASSIVE[definition.rarity] or 0) / PowerConfig.POINTS_PER_HIT * GearStats.passiveStrength(
			gearId,
			quality,
			origin
		)
	end
	if definition.ability then
		worth += (PowerConfig.GEAR_ABILITY[definition.rarity] or 0) * GearStats.strength(quality)
	end
	return worth
end

-- Adds the piece's stats, and what its passive and ability are worth, to `bonus`.
local function addPiece(bonus: Bonus, piece: GearSave)
	local total = bonus :: any
	for stat, value in GearStats.stats(piece.gearId, piece.quality, piece.level, piece.rolls) do
		total[stat] += value
	end
	local hero = HeroDefinitions[piece.hero]
	bonus.abilities += GearStats.abilityWorth(piece.gearId, piece.quality, if hero then hero.origin else nil)
end

-- What the gear `heroId` wears adds up to. Stats add together, and so do the damage cuts.
function GearStats.bonus(pieces: { GearSave }, heroId: string): Bonus
	local bonus = GearStats.emptyBonus()
	for _, piece in pieces do
		if piece.hero == heroId then
			addPiece(bonus, piece)
		end
	end
	return bonus
end

-- Every hero's gear bonus, by hero id (only heroes wearing something).
function GearStats.bonuses(pieces: { GearSave }): { [string]: Bonus }
	local bonuses: { [string]: Bonus } = {}
	for _, piece in pieces do
		if piece.hero ~= "" then
			local bonus = bonuses[piece.hero]
			if bonus == nil then
				bonus = GearStats.emptyBonus()
				bonuses[piece.hero] = bonus
			end
			addPiece(bonus, piece)
		end
	end
	return bonuses
end

-- The pieces `heroId` wears, by slot.
function GearStats.worn(pieces: { GearSave }, heroId: string): { [Slot]: GearSave }
	local worn: { [Slot]: GearSave } = {}
	for _, piece in pieces do
		local definition = GearDefinitions[piece.gearId]
		if piece.hero == heroId and definition then
			worn[definition.slot] = piece
		end
	end
	return worn
end

-- A number rounded to one decimal, without a trailing zero.
local function number(value: number): string
	return string.format("%g", math.round(value * 10) / 10)
end

-- One stat as the menus show it: "+10% ATTACK", "+1.5% CRIT RATE", "+1.8% DEFENSE".
function GearStats.describeStat(stat: Stat, value: number): string
	return `+{number(value * 100)}% {GearStats.STAT_NAMES[stat]}`
end

-- The piece's stats at this quality and power-up level (and with these rolls, see GearStats.stats),
-- one line each, its main stat first.
function GearStats.describe(gearId: string, quality: number, level: number?, rolls: Rolls?): { string }
	local stats = GearStats.stats(gearId, quality, level, rolls)
	local lines = {}
	for _, stat in GearStats.order(gearId, stats) do
		table.insert(lines, GearStats.describeStat(stat, stats[stat]))
	end
	return lines
end

-- An owned piece's stats, one line each: its rolls and its power-up level.
function GearStats.describePiece(piece: GearSave): { string }
	return GearStats.describe(piece.gearId, piece.quality, piece.level, piece.rolls)
end

-- "+3 RANDOM STATS": the extra stats a piece that isn't owned yet will roll, or nil for a piece with
-- only its main stat.
function GearStats.describeExtras(gearId: string): string?
	local definition = GearDefinitions[gearId]
	local extras = if definition then GearRolls.count(definition.rarity) - 1 else 0
	if extras <= 0 then
		return nil
	end
	return `+{extras} RANDOM STAT{if extras == 1 then "" else "S"}`
end

-- What the menus say a piece that isn't owned yet gives, at the best roll: its main stat, then how
-- many random ones.
function GearStats.preview(gearId: string): { string }
	local definition = GearDefinitions[gearId]
	if definition == nil then
		return {}
	end
	local lines = { GearStats.describeStat(definition.main, GearStats.stats(gearId, 1)[definition.main]) }
	local extras = GearStats.describeExtras(gearId)
	if extras then
		table.insert(lines, extras)
	end
	return lines
end

-- Whether the piece's origin bonus works for a hero of `origin`: an Origin Boss piece on a hero of
-- its own origin (docs/ORIGIN_BOSS.md, decided 4).
function GearStats.originBonus(gearId: string, origin: string?): boolean
	local definition = GearDefinitions[gearId]
	return definition ~= nil and definition.origin ~= nil and definition.origin == origin
end

-- What the piece's passive's strengths are multiplied by on a hero of `origin` (nil: no hero): its
-- grade (GearStats.strength), times OriginBossConfig.ORIGIN_BONUS when the origin bonus works. The
-- bonus scales what the grade scales (Passives.scaled), and only the passive, not the ability.
function GearStats.passiveStrength(gearId: string, quality: number, origin: string?): number
	local strength = GearStats.strength(quality)
	return if GearStats.originBonus(gearId, origin) then strength * OriginBossConfig.ORIGIN_BONUS else strength
end

-- The piece's passive at this quality (its grade scales it; its power-up level doesn't), and with its
-- origin bonus on a hero of `origin`; nil for a piece without one.
function GearStats.passive(gearId: string, quality: number, origin: string?): Passives.Passive?
	local definition = GearDefinitions[gearId]
	local passive = if definition then definition.passive else nil
	return if passive then Passives.scaled(passive, GearStats.passiveStrength(gearId, quality, origin)) else nil
end

-- The piece's passive at this quality as the menus say it: its name and what it does (nil for a piece
-- without one).
function GearStats.describePassive(gearId: string, quality: number, origin: string?): (string?, string?)
	local passive = GearStats.passive(gearId, quality, origin)
	if passive == nil then
		return nil, nil
	end
	return passive.name, Passives.describe(passive)
end

-- The piece's ability at this quality as the menus say it: its name, what it does and its cooldown
-- (nil for a piece without one). The grade scales its strengths, not its cooldown.
function GearStats.describeAbility(gearId: string, quality: number): (string?, string?, number?)
	local definition = GearDefinitions[gearId]
	local ability = if definition then definition.ability else nil
	if ability == nil then
		return nil, nil, nil
	end
	local effects = Passives.scaledEffects(ability.effects, GearStats.strength(quality))
	return ability.name, Passives.describeEffects(effects), ability.cooldown
end

-- A piece's name as the menus show it, with its power-up level once it has one: "BASEBALL BAT +3".
function GearStats.title(piece: GearSave): string
	local definition = GearDefinitions[piece.gearId]
	local name = string.upper(if definition then definition.name else piece.gearId)
	return if (piece.level or 0) > 0 then `{name} +{piece.level}` else name
end

return GearStats
