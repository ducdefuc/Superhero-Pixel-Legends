--!strict
-- What a pet's grade does, for the server's battle and the menus alike: its numbers at its quality,
-- its grade's letter, and the words the menus show for its passive and skill.
--
-- A pet hatches with a quality from 0 to 1 (PetConfig.GRADES). Its strength goes from
-- PetConfig.WORST_STRENGTH at quality 0 to 1 at quality 1, and scales what its passive and skill
-- give: damage, stuns, heals, energy, shields, dodge, the damage cut, the speed-up and the strength
-- of its status effects. How long its effects last, how many hits, the cap on a shield and the
-- cooldown stay as they are (docs/PETS.md, "Proposals").

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PowerConfig = require(ReplicatedStorage.Features.Heroes.PowerConfig)
local PetConfig = require(ReplicatedStorage.Features.Pets.PetConfig)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PetTypes = require(ReplicatedStorage.Features.Pets.PetTypes)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)

type Grade = PetConfig.Grade
type Passive = PetDefinitions.Passive
type Revive = PetDefinitions.Revive
type Skill = PetDefinitions.Skill
type SkillStep = PetDefinitions.SkillStep
type PetStatus = PetDefinitions.PetStatus

local PetStats = {}

-- Whether the player can part with the pet (sell it, use it up in a fuse, trade or auction it): it isn't
-- the equipped one and isn't locked (PetSave.locked).
function PetStats.canPart(pet: PetTypes.PetSave, equippedPet: number): boolean
	return pet.id ~= equippedPet and not pet.locked
end

-- Multiplier from a pet's star level (0 to MAX_STARS): +10% per star, up to 1.5x at 5 stars.
function PetStats.starMultiplier(stars: number?): number
	local clamped = math.clamp(math.floor(stars or 0), 0, PetConfig.MAX_STARS)
	return 1 + clamped * PetConfig.STAR_BONUS
end

-- How strong a pet of this quality and star level is, as a share of its numbers in PetDefinitions.
function PetStats.strength(quality: number, stars: number?): number
	local worst = PetConfig.WORST_STRENGTH
	local base = worst + (1 - worst) * math.clamp(quality, 0, 1)
	return base * PetStats.starMultiplier(stars)
end

-- The grade a quality falls in.
function PetStats.grade(quality: number): Grade
	for _, band in PetConfig.GRADES do
		if quality >= band.from then
			return band.grade
		end
	end
	return "D"
end

local function scale(value: number?, strength: number): number?
	return if value then value * strength else nil
end

-- The pet's passive at this quality and star level, and each hero's share of what its skill is worth
-- (`abilities`, for the power number).
function PetStats.passive(petId: string, quality: number, stars: number?): Passive
	local passive = PetDefinitions[petId].passive
	local strength = PetStats.strength(quality, stars)
	local dmgRed = scale(passive.damageReduction, strength)
	local dodge = scale(passive.dodge, strength)
	return {
		attack = scale(passive.attack, strength),
		attackSpeed = scale(passive.attackSpeed, strength),
		critChance = scale(passive.critChance, strength),
		maxHp = scale(passive.maxHp, strength),
		damageReduction = if dmgRed then math.min(dmgRed, 0.9) else nil,
		energyGain = scale(passive.energyGain, strength),
		critDamage = scale(passive.critDamage, strength),
		special = scale(passive.special, strength),
		lifesteal = scale(passive.lifesteal, strength),
		dodge = if dodge then math.min(dodge, 0.9) else nil,
		abilities = (PowerConfig.PET_SKILL[PetDefinitions[petId].rarity] or 0) * strength / PowerConfig.PET_SHARED_BY,
	}
end

-- The equipped pet's passive (`equippedPet` is its number in the save; 0 for none), or nil.
function PetStats.equippedPassive(
	pets: { { id: number, petId: string, quality: number, stars: number? } },
	equippedPet: number
): Passive?
	if equippedPet == 0 then
		return nil
	end
	for _, pet in pets do
		if pet.id == equippedPet and PetDefinitions[pet.petId] then
			return PetStats.passive(pet.petId, pet.quality, pet.stars)
		end
	end
	return nil
end

-- The step's status effect with its usual seconds and strength filled in, the strength scaled.
local function scaleStatus(status: PetStatus?, strength: number): PetStatus?
	if status == nil then
		return nil
	end
	local definition = StatusEffects.DEFINITIONS[status.effect]
	return {
		effect = status.effect,
		seconds = status.seconds or definition.seconds,
		strength = (status.strength or definition.strength) * strength,
	}
end

local function scaleStep(step: SkillStep, strength: number): SkillStep
	return {
		target = step.target,
		delay = step.delay,
		count = step.count,
		damage = scale(step.damage, strength),
		hits = step.hits,
		stun = scale(step.stun, strength),
		heal = scale(step.heal, strength),
		energy = scale(step.energy, strength),
		shield = scale(step.shield, strength),
		shieldPool = scale(step.shieldPool, strength),
		shieldCap = step.shieldCap,
		-- The damage it cuts scales: 0.74x (26% less) at half strength is 0.87x (13% less).
		damageTaken = if step.damageTaken then math.max(0.1, 1 - (1 - step.damageTaken) * strength) else nil,
		dodge = scale(step.dodge, strength),
		-- The speed-up scales the same way: 1.39x at half strength is 1.195x.
		haste = if step.haste then 1 + (step.haste - 1) * strength else nil,
		seconds = step.seconds,
		status = scaleStatus(step.status, strength),
	}
end

-- The pet's skill at this quality and star level.
function PetStats.skill(petId: string, quality: number, stars: number?): Skill
	local skill = PetDefinitions[petId].skill
	local strength = PetStats.strength(quality, stars)
	local steps = {}
	for _, step in skill.steps do
		table.insert(steps, scaleStep(step, strength))
	end
	local revive: Revive? = nil
	if skill.revive then
		revive = {
			hpPerHero = skill.revive.hpPerHero * strength,
			hpCap = skill.revive.hpCap * strength,
			heal = skill.revive.heal * strength,
			energy = skill.revive.energy * strength,
		}
	end
	return {
		name = skill.name,
		word = skill.word,
		cooldown = skill.cooldown,
		steps = steps,
		revive = revive,
		text = skill.text,
	}
end

-- A number rounded to `places` decimals, without trailing zeros.
local function number(value: number, places: number): string
	local factor = 10 ^ places
	return string.format("%g", math.round(value * factor) / factor)
end

-- Fields that are shares of something, shown as percents.
local PERCENT_FIELDS = {
	heal = true,
	shield = true,
	shieldPool = true,
	shieldCap = true,
	dodge = true,
	hpPerHero = true,
	hpCap = true,
	-- A status effect's.
	strength = true,
}

-- How one of a skill's numbers reads in its text.
local function formatField(field: string, value: number): string
	if PERCENT_FIELDS[field] then
		return number(value * 100, 1)
	elseif field == "damageTaken" then
		return number((1 - value) * 100, 1)
	elseif field == "energy" or field == "seconds" or field == "delay" then
		return number(value, 1)
	end
	-- damage, haste, stun and hits.
	return number(value, 2)
end

-- Fills each {step.field} (or {step.status.field}) in a skill's text with its number. A token that
-- doesn't name a number is left as it is, braces and all, so a mistake shows.
local function fillText(skill: Skill): string
	return (
		string.gsub(skill.text, "{(%w+)%.([%w%.]+)}", function(source: string, path: string): string?
			local value: any = if source == "revive" then skill.revive else skill.steps[tonumber(source) or 0]
			local field = path
			for part in string.gmatch(path, "[^%.]+") do
				value = if typeof(value) == "table" then value[part] else nil
				field = part
			end
			if typeof(value) ~= "number" then
				return nil
			end
			return formatField(field, value)
		end)
	)
end

-- What the pet's skill does at this quality and star level, for the menus.
function PetStats.describeSkill(petId: string, quality: number, stars: number?): string
	return fillText(PetStats.skill(petId, quality, stars))
end

-- What the pet's passive gives the team at this quality and star level, for the menus ("+3% attack, +1% crit
-- chance").
function PetStats.describePassive(petId: string, quality: number, stars: number?): string
	local passive = PetStats.passive(petId, quality, stars)
	local parts = {}
	local function add(value: number?, before: string, after: string)
		if value then
			table.insert(parts, `{before}{number(value * 100, 1)}% {after}`)
		end
	end
	add(passive.attack, "+", "attack")
	add(passive.attackSpeed, "+", "attack speed")
	add(passive.critChance, "+", "crit chance")
	add(passive.maxHp, "+", "max HP")
	add(passive.damageReduction, "-", "damage taken")
	add(passive.energyGain, "+", "energy gain")
	add(passive.critDamage, "+", "crit damage")
	add(passive.special, "+", "special")
	add(passive.lifesteal, "+", "lifesteal")
	add(passive.dodge, "+", "dodge")
	return table.concat(parts, ", ")
end

return PetStats
