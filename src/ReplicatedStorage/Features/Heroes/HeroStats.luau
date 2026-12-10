--!strict
-- What a hero's level and grade do, for the server's battle and the Heroes menu alike: the hero's
-- stats and power, and the XP scrolls that levelling takes. The base stats are in HeroDefinitions;
-- at level L with grade G a hero's HP and attack are
--   base × (1 + LEVEL_GROWTH × (L - 1)) × (1 + GRADE_BONUS × G)
-- and its attack speed, range and crit chance stay as they are. Starting values: balancing is
-- left for later (owner, 2026-12-08).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)

type FighterStats = BattleTypes.FighterStats
type Ultimate = HeroDefinitions.Ultimate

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
	-- Stars shown for each rarity. Divine's 7 are its own galaxy star (UiIcons.DivineStar).
	STARS = { Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Secret = 7, Divine = 7 } :: { [string]: number },
	-- The most stars any rarity has: star rows are built with this many.
	MAX_STARS = 7,
}

-- Hero XP it takes to go from `level` to the next level.
function HeroStats.xpToNext(level: number): number
	return HeroStats.XP_PER_LEVEL * level
end

-- How many times the base HP and attack a hero has at this level and grade.
function HeroStats.multiplier(level: number, grade: number): number
	return (1 + HeroStats.LEVEL_GROWTH * (level - 1)) * (1 + HeroStats.GRADE_BONUS * grade)
end

-- The hero's stats at this level and grade.
function HeroStats.stats(heroId: string, level: number, grade: number): FighterStats
	local base = HeroDefinitions[heroId].stats
	local multiplier = HeroStats.multiplier(level, grade)
	return {
		maxHp = math.round(base.maxHp * multiplier),
		attack = math.round(base.attack * multiplier * 10) / 10,
		attackInterval = base.attackInterval,
		range = base.range,
		moveSpeed = base.moveSpeed,
		critChance = base.critChance,
	}
end

-- One number for how strong the hero is: a tenth of its HP plus twice its damage per second
-- (crits counted in).
function HeroStats.power(heroId: string, level: number, grade: number): number
	local stats = HeroStats.stats(heroId, level, grade)
	local critBonus = 1 + stats.critChance * (BattleConfig.CRIT_MULTIPLIER - 1)
	local damagePerSecond = stats.attack * critBonus / stats.attackInterval
	return math.round(stats.maxHp / 10 + damagePerSecond * 2)
end

-- The team's power: the sum of its heroes' power. Heroes without an entry in `heroes` count at
-- level 1.
function HeroStats.teamPower(team: { string }, heroes: { [string]: Progress }): number
	local total = 0
	for _, heroId in team do
		if HeroDefinitions[heroId] then
			local hero = heroes[heroId]
			total += HeroStats.power(heroId, if hero then hero.level else 1, if hero then hero.grade else 0)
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

-- What the ultimate does, in a few words, for the Heroes menu.
function HeroStats.describeUltimate(ultimate: Ultimate): string
	local kind = ultimate.kind
	local power = number(ultimate.power)
	local seconds = number(ultimate.seconds or 0)
	local hits = number(ultimate.hits or 0)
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
		return `{power}x attack to the enemies at the front and stuns them for {seconds}s`
	elseif kind == "TendrilEruption" or kind == "TimeRift" or kind == "ChaosPortal" then
		return `{power}x attack to every enemy on the screen and stuns them for {seconds}s`
	elseif kind == "QuantumQuake" then
		return `Stuns every enemy on the screen for {seconds}s (no damage)`
	elseif kind == "WebTrap" then
		return `Every enemy is stuck for {seconds}s`
	elseif kind == "ForceBubbles" then
		return `Every hero gets a bubble that soaks up {percent(ultimate.absorb)}% of their max HP in damage, for up to {seconds}s`
	elseif kind == "Mirage" then
		return `For {seconds}s, enemy attacks on the team miss {percent(ultimate.dodge)}% of the time`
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
		return `{power}x attack to every enemy and stuns them for {seconds}s`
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

return HeroStats
