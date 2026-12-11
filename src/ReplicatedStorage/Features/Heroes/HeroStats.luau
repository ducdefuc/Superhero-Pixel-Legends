--!strict
-- What a hero's level and grade do, for the server's battle and the Heroes menu alike: the hero's
-- stats and power, and the XP scrolls that levelling takes. The base stats are in HeroDefinitions;
-- at level L with grade G a hero's HP and attack are
--   base × (1 + LEVEL_GROWTH × (L - 1)) × (1 + GRADE_BONUS × G)
-- and its attack speed, range and crit chance stay as they are. Starting values: balancing is
-- left for later (owner, 2026-12-08). Gear and the pet add to every stat, each stat has a cap,
-- and a stat past its cap gives some ATK or HP instead (HeroStats.sheet, the STATS panel).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)

type FighterStats = BattleTypes.FighterStats
type GearBonus = GearTypes.Bonus
type Ultimate = HeroDefinitions.Ultimate
type UltimateStatus = HeroDefinitions.UltimateStatus

export type ScrollKind = "small" | "medium" | "large"

-- A hero's level and grade (a saved hero has these, and more).
export type Progress = { level: number, grade: number }

local HeroStats = {
	MAX_LEVEL = 100,
	-- Each level after the first adds this share of the base HP and attack.
	LEVEL_GROWTH = 0.1,
	-- Each grade (+1 to +5, from duplicates in summoning) adds this share on top.
	GRADE_BONUS = 0.05,
	-- Hero XP from one scroll of each size.
	SCROLL_XP = { small = 100, medium = 1000, large = 10000 } :: { [string]: number },
	-- The order scrolls get used in when a hero levels up: smallest first, so little goes to waste
	-- (what's left over stays with the hero for its next level).
	SCROLL_ORDER = { "small", "medium", "large" } :: { ScrollKind },
	-- Hero XP from level n to n + 1: this many times n.
	XP_PER_LEVEL = 100,
	-- Stars shown for each rarity: Secret uses 7 black/purple void stars; Divine uses 1 galaxy emblem.
	STARS = { Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Secret = 7, Divine = 1 } :: { [string]: number },
	-- The most stars any rarity has: star rows are built with this many.
	MAX_STARS = 7,
	-- The most each stat can reach (owner's prototype, 2026-12-10; the speed, crit damage and energy
	-- caps are Claude's proposals). Speed's cap is a share over the hero's own speed. Special has no
	-- cap.
	CAPS = {
		speed = 0.5,
		critChance = 0.6,
		critDamage = 3,
		energyGain = 0.4,
		lifesteal = 0.15,
		defense = 0.75,
		dodge = 0.4,
	},
	-- Overcap: each OVERCAP_STEP past a cap gives OVERCAP_GAIN more ATK (crit, crit damage, speed,
	-- energy) or HP (lifesteal, defense, dodge), up to OVERCAP_MAX from each stat.
	OVERCAP_STEP = 0.1,
	OVERCAP_GAIN = 0.01,
	OVERCAP_MAX = 0.1,
}

-- Hero XP it takes to go from `level` to the next level.
function HeroStats.xpToNext(level: number): number
	return HeroStats.XP_PER_LEVEL * level
end

-- How many times the base HP and attack a hero has at this level and grade.
function HeroStats.multiplier(level: number, grade: number): number
	return (1 + HeroStats.LEVEL_GROWTH * (level - 1)) * (1 + HeroStats.GRADE_BONUS * grade)
end

-- One stat on the stat sheet: the hero's own value, what gear and the pet add, the most it can
-- reach (nil for no cap), the value it fights with (capped), and how far past its cap it is.
export type StatLine = { base: number, bonus: number, cap: number?, value: number, over: number }

-- Everything a hero fights with (the STATS panel shows it). HP and attack include the overcap.
export type Sheet = {
	maxHp: number,
	attack: number,
	-- What gear, the pet and overcap add to HP and attack.
	hpBonus: number,
	attackBonus: number,
	attackInterval: number,
	range: number,
	moveSpeed: number,
	-- Attacks per second.
	speed: StatLine,
	critChance: StatLine,
	-- How many times its normal damage a crit does.
	critDamage: StatLine,
	-- The share more energy the hero charges (0.34 = +34%).
	energyGain: StatLine,
	-- How many times their damage its ultimates do (1 = 100%).
	special: StatLine,
	lifesteal: StatLine,
	defense: StatLine,
	dodge: StatLine,
	-- The ATK and HP shares overcap adds (each 10% past a cap gives 1%, up to OVERCAP_MAX a stat).
	overAttack: number,
	overHp: number,
}

-- Adds bonuses together (gear and the pet's passive, whose stats may be missing).
function HeroStats.addBonuses(...: { [string]: number? }?): GearBonus
	local total: { [string]: number } = {
		attack = 0,
		maxHp = 0,
		attackSpeed = 0,
		critChance = 0,
		critDamage = 0,
		energyGain = 0,
		special = 0,
		lifesteal = 0,
		damageReduction = 0,
		dodge = 0,
	}
	for index = 1, select("#", ...) do
		local bonus = select(index, ...)
		if bonus then
			for stat in total do
				total[stat] += bonus[stat] or 0
			end
		end
	end
	return total :: any
end

local function line(base: number, bonus: number, cap: number?): StatLine
	local raw = base + bonus
	return {
		base = base,
		bonus = bonus,
		cap = cap,
		value = if cap then math.min(raw, cap) else raw,
		over = if cap then math.max(raw - cap, 0) else 0,
	}
end

local function overGain(over: number): number
	return math.min(over / HeroStats.OVERCAP_STEP * HeroStats.OVERCAP_GAIN, HeroStats.OVERCAP_MAX)
end

-- The hero's full stat sheet at this level and grade, with `bonus` (gear and pet, from addBonuses).
function HeroStats.sheet(heroId: string, level: number, grade: number, bonus: GearBonus?): Sheet
	local base = HeroDefinitions[heroId].stats
	local b = bonus or HeroStats.addBonuses()
	local caps = HeroStats.CAPS
	local baseSpeed = 1 / base.attackInterval
	local speed = line(baseSpeed, baseSpeed * b.attackSpeed, baseSpeed * (1 + caps.speed))
	local critChance = line(base.critChance, b.critChance, caps.critChance)
	local critDamage = line(BattleConfig.CRIT_MULTIPLIER, b.critDamage, caps.critDamage)
	local energyGain = line(0, b.energyGain, caps.energyGain)
	local special = line(1, b.special, nil)
	local lifesteal = line(0, b.lifesteal, caps.lifesteal)
	local defense = line(0, b.damageReduction, caps.defense)
	local dodge = line(0, b.dodge, caps.dodge)
	local overAttack = overGain(critChance.over)
		+ overGain(critDamage.over)
		+ overGain(speed.over / baseSpeed)
		+ overGain(energyGain.over)
	local overHp = overGain(lifesteal.over) + overGain(defense.over) + overGain(dodge.over)
	local multiplier = HeroStats.multiplier(level, grade)
	local plainHp = math.round(base.maxHp * multiplier)
	local plainAttack = math.round(base.attack * multiplier * 10) / 10
	local maxHp = math.round(base.maxHp * multiplier * (1 + b.maxHp + overHp))
	local attack = math.round(base.attack * multiplier * (1 + b.attack + overAttack) * 10) / 10
	return {
		maxHp = maxHp,
		attack = attack,
		hpBonus = maxHp - plainHp,
		attackBonus = math.round((attack - plainAttack) * 10) / 10,
		attackInterval = 1 / speed.value,
		range = base.range,
		moveSpeed = base.moveSpeed,
		speed = speed,
		critChance = critChance,
		critDamage = critDamage,
		energyGain = energyGain,
		special = special,
		lifesteal = lifesteal,
		defense = defense,
		dodge = dodge,
		overAttack = overAttack,
		overHp = overHp,
	}
end

-- The hero's stats at this level and grade, with `bonus` (gear, and the pet's passive) if given.
function HeroStats.stats(heroId: string, level: number, grade: number, bonus: GearBonus?): FighterStats
	local sheet = HeroStats.sheet(heroId, level, grade, bonus)
	return {
		maxHp = sheet.maxHp,
		attack = sheet.attack,
		attackInterval = sheet.attackInterval,
		range = sheet.range,
		moveSpeed = sheet.moveSpeed,
		critChance = sheet.critChance.value,
	}
end

-- One number for how strong the hero is: a tenth of its HP (more with defense, dodge and
-- lifesteal) plus twice its damage per second (crits counted in, and a little for special).
function HeroStats.power(heroId: string, level: number, grade: number, bonus: GearBonus?): number
	local sheet = HeroStats.sheet(heroId, level, grade, bonus)
	local critBonus = 1 + sheet.critChance.value * (sheet.critDamage.value - 1)
	local damagePerSecond = sheet.attack * critBonus / sheet.attackInterval
	damagePerSecond *= 1 + (sheet.special.value - 1) * 0.3
	local toughness = 1 / ((1 - sheet.defense.value) * (1 - sheet.dodge.value)) * (1 + sheet.lifesteal.value)
	return math.round(sheet.maxHp * toughness / 10 + damagePerSecond * 2)
end
-- The team's power: the sum of its heroes' power, each with its gear and emblem in `gear` (by hero id,
-- from EmblemStats.heroBonuses) if given. Heroes without an entry in `heroes` count at level 1.
-- GearStats.bonuses) if given. Heroes without an entry in `heroes` count at level 1.
function HeroStats.teamPower(team: { string }, heroes: { [string]: Progress }, gear: { [string]: GearBonus }?): number
	local total = 0
	for _, heroId in team do
		if HeroDefinitions[heroId] then
			local hero = heroes[heroId]
			total += HeroStats.power(
				heroId,
				if hero then hero.level else 1,
				if hero then hero.grade else 0,
				if gear then gear[heroId] else nil
			)
		end
	end
	return total
end

local function number(value: number): string
	return string.format("%g", value)
end

local function percent(share: number?): string
	return number(math.round((share or 0) * 100))
end

-- Who gets an ultimate's status effect, at the start of its line in the text.
local STATUS_WHO = {
	Hit = "Each enemy hit",
	FirstHit = "The front enemy",
	OtherHits = "The others",
	Self = "The hero",
	Team = "Every hero",
	Screen = "Every enemy on the screen",
}

-- One of the ultimate's status effects, as its text says it ("Each enemy hit gets Burn for 5s (5% of
-- attack a second)").
local function describeStatus(given: UltimateStatus): string
	local definition = StatusEffects.DEFINITIONS[given.effect]
	local seconds = number(given.seconds or definition.seconds)
	local brief = StatusEffects.brief(given.effect, given.strength)
	local verb = if given.to == "OtherHits" then "get" else "gets"
	return `{STATUS_WHO[given.to]} {verb} {definition.name} for {seconds}s ({brief})`
end

-- What the ultimate's kind does, in a few words (describeUltimate adds its status effects).
local function describeKind(ultimate: Ultimate): string
	local kind = ultimate.kind
	local power = number(ultimate.power)
	local seconds = number(ultimate.seconds or 0)
	local hits = number(ultimate.hits or 0)
	-- What the stun kinds do to the enemies they reach: stun them, or Conqueror's Time stop.
	local holdEffect = ultimate.hold or "Stun"
	local hold = if holdEffect == "Stun"
		then "stuns"
		else `puts {StatusEffects.DEFINITIONS[holdEffect].name} ({StatusEffects.brief(holdEffect)}) on`
	if kind == "ShieldWall" or kind == "ReactorBarrier" or kind == "ElasticWall" then
		local cut = math.round((1 - (ultimate.damageTaken or 1)) * 100)
		return `The team takes {cut}% less damage for {seconds}s`
	elseif kind == "RageSmash" or kind == "GrenadeBarrage" then
		return `{power}x attack to every enemy at the front`
	elseif
		kind == "BoulderCrash"
		or kind == "ShieldCharge"
		or kind == "SeismicSlam"
		or kind == "RootSnare"
		or kind == "IronSphere"
	then
		if ultimate.seconds == nil then
			return `{power}x attack to the enemies at the front`
		end
		return `{power}x attack to the enemies at the front and {hold} them for {seconds}s`
	elseif kind == "TendrilEruption" or kind == "TimeRift" or kind == "ChaosPortal" then
		return `{power}x attack to every enemy on the screen and {hold} them for {seconds}s`
	elseif kind == "QuantumQuake" then
		return `Stuns every enemy on the screen for {seconds}s (no damage)`
	elseif kind == "WebTrap" then
		return `Every enemy is stuck for {seconds}s`
	elseif kind == "ForceBubbles" then
		return `Every hero gets a bubble that soaks up {percent(ultimate.absorb)}% of their max HP in damage, for up to {seconds}s`
	elseif kind == "Mirage" then
		return `Every hero gets a decoy for {seconds}s`
	elseif kind == "Unibeam" or kind == "FeralLunge" or kind == "TitaniumHaymaker" or kind == "AnnihilationRay" then
		return `{power}x attack to the enemy with the most HP`
	elseif
		kind == "GemCataclysm"
		or kind == "BoundingFury"
		or kind == "ApeSpirit"
		or kind == "BinaryBeam"
		or kind == "EmeraldHex"
		or kind == "OpticBlast"
		or kind == "WingStorm"
	then
		return `{power}x attack to every enemy`
	elseif kind == "ThunderStorm" or kind == "BladeField" then
		return `{power}x attack to every enemy on the screen`
	elseif kind == "ShockChain" or kind == "WebBarrage" or kind == "MindLock" then
		return `{power}x attack to every enemy and {hold} them for {seconds}s`
	elseif kind == "MachBlitz" or kind == "FullArsenal" then
		return `{power}x attack to every enemy, {hits} times`
	elseif kind == "KatanaCyclone" then
		return `{power}x attack to every enemy, then heals {percent(ultimate.heal)}% of his HP`
	elseif kind == "KineticBurst" then
		return `{power}x attack to every enemy; the other heroes get {number(ultimate.energy or 0)} energy`
	elseif kind == "ArmShockwave" or kind == "ExplosiveArrow" then
		return `{power}x attack to the enemy at the front, {number(ultimate.splash or 0)}x to the ones behind it`
	elseif kind == "SpearStorm" or kind == "TwinBlasters" then
		return `{hits} hits of {power}x attack on the enemy at the front`
	elseif kind == "UnseenFrenzy" or kind == "PulseBarrage" then
		return `{hits} hits of {power}x attack on the enemy with the most HP`
	elseif kind == "Reaping" or kind == "CubeSurge" then
		return `{hits} hits of {power}x attack, each on the enemy with the least HP`
	elseif kind == "Ricochet" or kind == "TenRings" or kind == "FireTornado" then
		return `{hits} hits of {power}x attack along the enemies' line`
	elseif kind == "ThornLash" then
		return `{power}x attack to the enemy at the back and stuns it for {seconds}s`
	elseif kind == "ArrowRain" or kind == "DaggerVolley" or kind == "PumpkinBombs" or kind == "ThunderSquall" then
		return `{number(ultimate.hits or 0)} hits of {power}x attack on random enemies`
	elseif kind == "FieldOrders" then
		return `The team attacks {number(ultimate.attackSpeed or 1)}x as fast for {seconds}s; the other heroes get {number(
			ultimate.energy or 0
		)} energy`
	elseif kind == "EmpathicBloom" then
		return `Heals every hero {percent(ultimate.heal)}% of their max HP`
	elseif kind == "TimeLoop" then
		return `Heals every hero {percent(ultimate.heal)}% of their max HP and brings back the fallen`
	elseif kind == "PulseOverdrive" then
		return `The team deals {number(ultimate.damageDealt or 1)}x damage for {seconds}s`
	elseif kind == "RadiantAegis" then
		local cut = math.round((1 - (ultimate.damageTaken or 1)) * 100)
		return `The team deals {number(ultimate.damageDealt or 1)}x damage and takes {cut}% less for {seconds}s`
	end
	return ""
end

-- What the ultimate does, in a few words, for the Heroes menu.
function HeroStats.describeUltimate(ultimate: Ultimate): string
	local lines = { describeKind(ultimate) }
	for _, given in ultimate.statuses or {} do
		table.insert(lines, describeStatus(given))
	end
	return table.concat(lines, ". ")
end

return HeroStats
