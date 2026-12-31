--!strict
-- What a hero's level and grade do, for the server's battle and the Heroes menu alike: the hero's
-- stats and power, and the XP scrolls that levelling takes. The base stats are in HeroDefinitions;
-- at level L with grade G a hero's HP and attack are
--   base Ãƒâ€” (1 + LEVEL_GROWTH Ãƒâ€” (L - 1)) Ãƒâ€” (1 + GRADE_BONUS Ãƒâ€” G)
-- and its attack speed, range and crit chance stay as they are. Starting values: balancing is
-- left for later (owner, 2026-12-08). Gear and the pet add to every stat, each stat has a cap,
-- and a stat past its cap gives some ATK or HP instead (HeroStats.sheet, the STATS panel).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local PowerConfig = require(ReplicatedStorage.Features.Heroes.PowerConfig)
local Passives = require(ReplicatedStorage.Features.Heroes.Passives)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local TeamUps = require(ReplicatedStorage.Features.TeamUps.TeamUps)

type FighterStats = BattleTypes.FighterStats
type GearBonus = GearTypes.Bonus
type Ultimate = HeroDefinitions.Ultimate
type UltimateStatus = HeroDefinitions.UltimateStatus

export type ScrollKind = "small" | "medium" | "large"

-- A hero's level and grade, and whether it ascended (a saved hero has these, and more).
export type Progress = { level: number, grade: number, ascended: boolean? }

local HeroStats = {
	MAX_LEVEL = 100,
	-- Each level after the first adds this share of the base HP and attack.
	LEVEL_GROWTH = 0.1,
	-- Each grade (+1 to +5, from duplicates in summoning) adds this share on top, by rarity. Less for
	-- the rarer ones, so duplicates don't lift a hero past the next rarity (RARITY_STATS).
	GRADE_BONUS = {
		Rare = 0.05,
		Epic = 0.05,
		Legendary = 0.03,
		Mythic = 0.02,
		Secret = 0.02,
		Divine = 0.02,
	} :: { [string]: number },
	-- Hero XP from one scroll of each size.
	SCROLL_XP = { small = 100, medium = 1000, large = 10000 } :: { [string]: number },
	-- The order scrolls get used in when a hero levels up: smallest first, so little goes to waste
	-- (what's left over stays with the hero for its next level).
	SCROLL_ORDER = { "small", "medium", "large" } :: { ScrollKind },
	-- Hero XP from level n to n + 1: this many times n.
	XP_PER_LEVEL = 100,
	-- Stars shown for each rarity: Secret uses 7 neon-purple stars; Divine uses 1 galaxy emblem.
	STARS = { Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Secret = 7, Limited = 7, Divine = 1 } :: { [string]: number },
	-- The most stars any rarity has: star rows are built with this many.
	MAX_STARS = 7,
	-- The rarities whose heroes ascend (KIT_PLAN.md): Secret and Divine heroes don't, so the menus show
	-- no ascended form or ASCEND button for them (HeroStats.canAscend).
	ASCENDS = { Rare = true, Epic = true, Legendary = true, Mythic = true } :: { [string]: boolean },
	-- Ascending (docs/ASCENSION.md, owner 2026-12-15): the level a hero needs, the gems it costs (the
	-- same for every rarity, no medals), and how many times its HP and attack an ascended hero has.
	-- The level cap stays MAX_LEVEL.
	ASCEND_LEVEL = 60,
	ASCEND_COST = 10000,
	ASCENDED_STATS = 1.1,
	-- How many times its base HP and attack a player's hero has, by rarity (owner, 2026-12-22: whoever
	-- pulls a higher rarity should want to equip it). Set with GRADE_BONUS so that within a class a new
	-- Mythic (+0, not ascended) beats a Legendary at +5 and ascended, a new Secret a Mythic at +5 and
	-- ascended, and a new Divine a Secret at +5. A +5 ascended Legendary is as strong as before it. It
	-- isn't in the base stats, so the same heroes fighting as enemies (EnemyDefinitions) stay as they
	-- were. tools/kits/kits.py has the same numbers (PLAYER_STATS).
	RARITY_STATS = { Legendary = 1.087, Mythic = 1.35, Secret = 1.75, Divine = 1.85 } :: { [string]: number },
	-- The stand-in ascended ultimate's damage, until each hero's own (HeroStats.ultimateOf): its
	-- rarity's ascended ultimate budget over its base budget (docs/KIT_PLAN.md, the ladder).
	ASCENDED_ULTIMATE = { Rare = 14 / 12, Epic = 16.5 / 14, Legendary = 18.5 / 16.5, Mythic = 24.5 / 21 } :: {
		[string]: number,
	},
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
	-- The power number started on the owner's reference game's scale (owner, 2026-12-13): a new team
	-- (the best 4 of the free recruits, level 1) shows about 2,000. It has no ceiling (owner,
	-- 2026-12-22): it counts everything the team has built up (PowerConfig), so a team maxed on today's
	-- game shows about 3,650,000. A hero's power is POWER_SCALE x (its strength)^POWER_CURVE
	-- (HeroStats.strength). Fights don't use it, but bosses are scaled by it (BossScaling).
	POWER_SCALE = 0.38,
	POWER_CURVE = 1.3,
}

-- Hero XP it takes to go from `level` to the next level.
function HeroStats.xpToNext(level: number): number
	return HeroStats.XP_PER_LEVEL * level
end

-- Whether the hero has an ascended form: Rare to Mythic heroes do, Secret and Divine heroes don't.
function HeroStats.canAscend(heroId: string): boolean
	local definition = HeroDefinitions[heroId]
	return definition ~= nil and HeroStats.ASCENDS[definition.rarity] == true
end

-- How many times the base HP and attack a hero of this rarity has at this level and grade (and
-- ascended or not).
function HeroStats.multiplier(rarity: string, level: number, grade: number, ascended: boolean?): number
	return (1 + HeroStats.LEVEL_GROWTH * (level - 1))
		* (1 + (HeroStats.GRADE_BONUS[rarity] or 0) * grade)
		* (if ascended then HeroStats.ASCENDED_STATS else 1)
		* (HeroStats.RARITY_STATS[rarity] or 1)
end

-- Why the hero can't ascend now, as the ASCEND button says it, or nil if it can: the server checks
-- the same (Progress.ascendHero). `hero` is the saved hero (nil if not owned).
function HeroStats.ascendProblem(heroId: string, hero: Progress?, gems: number): string?
	if not HeroStats.canAscend(heroId) then
		return "CAN'T ASCEND"
	elseif hero == nil then
		return "NOT OWNED"
	elseif hero.ascended then
		return "ASCENDED"
	elseif hero.level < HeroStats.ASCEND_LEVEL then
		return `LEVEL {HeroStats.ASCEND_LEVEL} NEEDED`
	elseif gems < HeroStats.ASCEND_COST then
		return "NOT ENOUGH GEMS"
	end
	return nil
end

-- The hero's name as the game shows it: its ascended name once it ascends (owner, 2026-12-15).
function HeroStats.displayName(heroId: string, ascended: boolean?): string
	local definition = HeroDefinitions[heroId]
	if definition == nil then
		return heroId
	end
	return if ascended and definition.ascendedName then definition.ascendedName else definition.name
end

local DAMAGE_FIELDS = { "power", "splash", "returnPower", "burstPower" }

-- The ultimate the hero fights with: its ascended one once it ascends. A hero without its own yet
-- (docs/ASCENSION.md's build batches) gets a stand-in: the base ultimate, its damage raised to the
-- next rarity's budget (ASCENDED_ULTIMATE). Ultimates without damage stay as they are.
local standIns: { [HeroDefinitions.HeroDefinition]: Ultimate } = {}
function HeroStats.ascendedUltimate(definition: HeroDefinitions.HeroDefinition): Ultimate
	if not HeroStats.ASCENDS[definition.rarity] then
		return definition.ultimate
	end
	if definition.ascendedUltimate then
		return definition.ascendedUltimate
	end
	local cached = standIns[definition]
	if cached then
		return cached
	end
	local scale = HeroStats.ASCENDED_ULTIMATE[definition.rarity] or 1
	local ultimate = table.clone(definition.ultimate) :: any
	for _, field in DAMAGE_FIELDS do
		if typeof(ultimate[field]) == "number" then
			ultimate[field] = math.round(ultimate[field] * scale * 100) / 100
		end
	end
	for _, field in { "finisher", "delayedBlast" } do
		local part = ultimate[field]
		if part and typeof(part.power) == "number" then
			part = table.clone(part)
			part.power = math.round(part.power * scale * 100) / 100
			ultimate[field] = part
		end
	end
	standIns[definition] = ultimate
	return ultimate
end

function HeroStats.ultimateOf(heroId: string, ascended: boolean?): Ultimate
	local definition = HeroDefinitions[heroId]
	return if ascended then HeroStats.ascendedUltimate(definition) else definition.ultimate
end

-- One stat on the stat sheet: the hero's own value, what gear and the pet add, the most it can
-- reach (nil for no cap), the value it fights with (capped), and how far past its cap it is.
export type StatLine = { base: number, bonus: number, cap: number?, value: number, over: number }

-- Everything a hero fights with (the STATS panel shows it). HP and attack include the overcap.
export type Sheet = {
	maxHp: number,
	attack: number,
	-- What gear, the pet, overcap and the skin add to HP and attack.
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

-- Adds bonuses together (gear, the pet's passive and a team-up's, whose stats may be missing).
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
		abilities = 0,
		skin = 0,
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
function HeroStats.sheet(heroId: string, level: number, grade: number, bonus: GearBonus?, ascended: boolean?): Sheet
	local definition = HeroDefinitions[heroId]
	local base = definition.stats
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
	local multiplier = HeroStats.multiplier(definition.rarity, level, grade, ascended)
	local plainHp = math.round(base.maxHp * multiplier)
	local plainAttack = math.round(base.attack * multiplier * 10) / 10
	-- The skin multiplies last, so its share is exactly how much stronger the hero is. (Bonuses made by
	-- hand, in tests and tools, may leave it out.)
	local skin = 1 + (b.skin or 0)
	local maxHp = math.round(base.maxHp * multiplier * (1 + b.maxHp + overHp) * skin)
	local attack = math.round(base.attack * multiplier * (1 + b.attack + overAttack) * skin * 10) / 10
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
function HeroStats.stats(
	heroId: string,
	level: number,
	grade: number,
	bonus: GearBonus?,
	ascended: boolean?
): FighterStats
	local sheet = HeroStats.sheet(heroId, level, grade, bonus, ascended)
	return {
		maxHp = sheet.maxHp,
		attack = sheet.attack,
		attackInterval = sheet.attackInterval,
		range = sheet.range,
		moveSpeed = sheet.moveSpeed,
		critChance = sheet.critChance.value,
	}
end

-- How strong the hero is: a tenth of its HP (more with defense, dodge and lifesteal) plus twice its
-- damage per second, crits counted in. The damage is its attacks and what everything else it brings
-- is worth in attacks (PowerConfig): its ultimate and passive, its gear's passives and abilities, and
-- its share of the pet's skill. Twice as strong is twice this.
function HeroStats.strength(heroId: string, level: number, grade: number, bonus: GearBonus?, ascended: boolean?): number
	local sheet = HeroStats.sheet(heroId, level, grade, bonus, ascended)
	local critBonus = 1 + sheet.critChance.value * (sheet.critDamage.value - 1)
	local definition = HeroDefinitions[heroId]
	local worth = PowerConfig.kit(
		definition.rarity,
		definition.role,
		ascended,
		sheet.special.value,
		sheet.energyGain.value
	) + (if bonus then bonus.abilities or 0 else 0)
	local damagePerSecond = sheet.attack * critBonus * PowerConfig.hitsPerSecond(1 / sheet.attackInterval, worth)
	local toughness = 1 / ((1 - sheet.defense.value) * (1 - sheet.dodge.value)) * (1 + sheet.lifesteal.value)
	return sheet.maxHp * toughness / 10 + damagePerSecond * 2
end

-- The power number for a strength (HeroStats.strength), on the reference game's scale.
function HeroStats.powerOf(strength: number): number
	return math.round(HeroStats.POWER_SCALE * math.max(strength, 0) ^ HeroStats.POWER_CURVE)
end

-- The hero's power number (POWER_SCALE, POWER_CURVE).
function HeroStats.power(heroId: string, level: number, grade: number, bonus: GearBonus?, ascended: boolean?): number
	return HeroStats.powerOf(HeroStats.strength(heroId, level, grade, bonus, ascended))
end
-- The team's power: the sum of its heroes' power, each with its gear, emblem, Bond and pet in `gear`
-- (by hero id, from EmblemStats.heroBonuses) if given, and its team-up when its partner is on `team`
-- too (TeamUps). Heroes without an entry in `heroes` count at level 1.
function HeroStats.teamPower(team: { string }, heroes: { [string]: Progress }, gear: { [string]: GearBonus }?): number
	local total = 0
	for _, heroId in team do
		if HeroDefinitions[heroId] then
			local hero = heroes[heroId]
			local bonus = if gear then gear[heroId] else nil
			local teamUp = TeamUps.bonus(team, heroId)
			if teamUp then
				bonus = HeroStats.addBonuses(bonus :: any, teamUp)
			end
			total += HeroStats.power(
				heroId,
				if hero then hero.level else 1,
				if hero then hero.grade else 0,
				bonus,
				hero ~= nil and hero.ascended == true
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
	FirstHit = "The first target",
	Return = "Each enemy hit on the return",
	Finisher = "The final target",
	Burst = "Each enemy the burst hits",
	OtherHits = "The others",
	Self = "The hero",
	Team = "Every hero",
	Screen = "Every enemy on the screen",
	InPlace = "Every enemy in place",
	OpeningHit = "Each enemy hit by the opening strikes",
	OddHit = "Each enemy hit by a black strike",
}

-- One of the ultimate's status effects, as its text says it ("Each enemy hit gets Burn for 5s (5% of
-- attack a second)").
local function describeStatus(given: UltimateStatus, ultimate: Ultimate): string
	local definition = StatusEffects.DEFINITIONS[given.effect]
	local seconds = number(given.seconds or definition.seconds)
	local brief = StatusEffects.brief(given.effect, given.strength, given.to ~= "Self" and given.to ~= "Team")
	local verb = if given.to == "OtherHits" then "get" else "gets"
	local who = if given.to == "Often" then `An enemy hit {ultimate.often} times or more` else STATUS_WHO[given.to]
	if given.to == "FirstHit" and ultimate.shape == "One" then
		who = if ultimate.pick == "MostHp"
			then "The enemy with the most HP"
			elseif ultimate.pick == "Front" then "The front enemy"
			else who
	end
	return `{who} {verb} {definition.name} for {seconds}s ({brief})`
end

-- Which enemy a "One" or "Focus" ultimate picks (UltimatePick), in its text.
local PICK_TEXT: { [string]: string } = {
	Front = "the enemy at the front",
	Back = "the enemy at the back",
	MostHp = "the enemy with the most HP",
	LeastHp = "the enemy with the least HP",
}

-- The enemies a shape that reaches several at once reaches, in its text.
local REACH_TEXT: { [string]: string } = {
	Front = "the enemies at the front",
	InPlace = "every enemy",
	Screen = "every enemy on the screen",
	Ends = "the enemy at the back and to the one at the front",
	FirstTwo = "each of the two enemies at the front (a lone enemy takes both)",
}

-- What the ultimate does to the enemies its shape reaches, in a few words ("" if it reaches none).
local function carried(later: { carries: boolean? }): string
	return if later.carries then ". If the wave ends first, it lands on the next one" else ""
end

local function describeShape(ultimate: Ultimate): string
	local shape = ultimate.shape
	local wingmen = ultimate.wingmen
	if wingmen then
		return `{wingmen.birds} birds each pick an enemy and dive at it every second for {number(wingmen.seconds)}s: {number(
			wingmen.power
		)}x attack a dive. Then they all fly through the line behind him: {number(wingmen.finish)}x to every enemy in place`
	end
	local later = ultimate.delayedBlast
	local swell = if later then later.swell else nil
	if later and swell then
		return `Raises a fist of light. {number(later.seconds)}s later it comes down: {number(later.power)}x attack to every enemy in place, plus {number(
			swell.perHit
		)}x for each hit the team landed meanwhile (up to {number(swell.max)}x more){carried(later)}`
	end
	local escort = ultimate.escort
	if later and escort then
		return `For {number(escort.seconds)}s each attack a hero lands comes with a fist of light: {number(escort.power)}x attack to the same enemy. Then all the fists join: {number(
			later.power
		)}x to every enemy in place{carried(later)}`
	end
	local swat = ultimate.swat
	if swat then
		return `Shrinks and buzzes around the enemies for {number(swat.seconds)}s: each attack they miss gets stung for {number(
			swat.power
		)}x attack`
	end
	local inside = ultimate.inside
	if inside then
		return `Slips inside the enemy with the most HP for {number(inside.seconds)}s, where no enemy can attack the hero: {inside.stings} stings of {number(
			inside.power
		)}x attack. Then bursts out: {number(inside.burst)}x to it and {number(inside.splash)}x to every other enemy in place. If it falls first, the hero is out at once: the stings that were left and the big hit go at the enemy with the most HP`
	end
	local solos = ultimate.solos
	if later and solos then
		return `Each hero in turn makes an extra attack at once for {percent(solos.power)}% of its damage. Then the finale: {number(
			later.power
		)}x attack to every enemy in place{carried(later)}`
	end
	local double = ultimate.double
	if later and double then
		return `For {number(double.seconds)}s a second one of the hero, whom no enemy can attack, repeats each attack on the enemy at the back for the same damage. Then both cross the line: {number(
			later.power
		)}x attack to every enemy in place{carried(later)}`
	end
	local grab = ultimate.grab
	if grab then
		return `Holds the enemy with the most HP in front of the hero for {number(grab.seconds)}s: it can't act, and every hit meant for the hero lands on it. Then {number(
			grab.power
		)}x attack to it and {number(grab.splash)}x to every other enemy in place. A Boss is too heavy: {percent(
			grab.guard
		)}% Guard for {number(grab.seconds)}s instead`
	end
	local fall = ultimate.landfall
	if fall then
		return `Pulls every enemy still walking in to its place. {fall.cuts} hits in {number(fall.cuts * fall.every)}s, {number(
			fall.power
		)}x attack each, to every enemy in place, then a crash: {number(fall.crash)}x, plus {number(fall.each)}x for every other enemy in place (up to {number(
			fall.max
		)}x more)`
	end
	local shots = ultimate.firstShots
	if later and shots then
		return `For {number(shots.seconds)}s every enemy that attacks gets hit first, for {number(shots.power)}x attack. If it falls, its attack never comes. Then {number(
			later.power
		)}x to every enemy in place{carried(later)}`
	end
	if later and later.calls then
		return `{number(later.seconds)}s later everything lands at once: {number(later.power)}x attack to every enemy in place, and each missile already in the air hits for {percent(
			later.calls - 1
		)}% more{carried(later)}`
	end
	local song = ultimate.beats
	if later and song then
		return `{song.count} beats, each a little sooner, of {number(song.power)}x attack to every enemy in place. The last Stuns them for {number(
			song.hold
		)}s, then the drop: {number(later.power)}x to every enemy in place{carried(later)}`
	end
	local dark = ultimate.blackout
	if later and dark then
		return `Switches the enemies off one after another down the line, {dark.count} times: {number(dark.power)}x attack, and that enemy is Stunned for {number(
			dark.every
		)}s. Then the power is back: {number(later.power)}x to every enemy in place{carried(later)}`
	end
	local wheel = ultimate.wheel
	if wheel then
		return `A wheel of lightning rolls through the line and back, {wheel.passes} passes in all, each faster than the last: {number(
			wheel.power
		)}x attack to every enemy in place on each. It rolls on in the next wave`
	end
	local flop = ultimate.flop
	if flop then
		return `Takes off, where no enemy can attack the hero, and lands flat on the line {number(flop.seconds)}s later: {percent(
			flop.share
		)}% of his max HP as damage to every enemy in place, Stunned for {number(flop.stun)}s. Then he Taunts for {number(
			flop.taunt
		)}s`
	end
	local wall = ultimate.wall
	if wall then
		return `A wall of light in front of the team for {number(wall.seconds)}s: ranged enemies' attacks burn up in it, and a melee enemy takes {number(
			wall.power
		)}x attack each time it attacks. Then the hero shoves it through the line: {percent(wall.share)}% of his max HP as damage to every enemy in place`
	end
	local loan = ultimate.loan
	if loan then
		return `Lends the team {loan.rings} rings. Each one catches an enemy's hit on a hero, who takes {percent(
			loan.cut
		)}% less damage from it, then flies into whoever dealt it for {number(loan.power)}x attack. They stay until all {loan.rings} are used`
	end
	local hands = ultimate.giveTake
	if later and hands then
		return `Five rings take: every enemy on the screen deals {percent(hands.weaken)}% less damage for {number(
			hands.seconds
		)}s (Weaken) and its special comes {number(hands.delay)}s later. Five give: every hero deals {percent(
			hands.might
		)}% more damage for {number(hands.seconds)}s (Might) and every other hero gets {hands.energy} energy. Then both hands: {number(
			later.power
		)}x attack to every enemy on the screen{carried(later)}`
	end
	local pierce = ultimate.pierce
	if pierce then
		return `One beam with {number(pierce.power)}x attack in it hits the front enemy. Whatever it didn't need to fell it goes on into the next one, until the beam is spent`
	end
	local rows = ultimate.rows
	if later and rows then
		return `A low wall of beams hits every second enemy on the screen and a high one hits the others: {number(
			rows.power
		)}x attack. Then a grid from the floor to the sky hits them all: {number(later.power)}x attack, split evenly between them{carried(
			later
		)}`
	end
	if later and later.noon then
		return `The sun goes dark for {number(later.seconds)}s. Then it comes back all at once: {number(later.power)}x attack to every enemy on the screen, and it's at its highest step{carried(
			later
		)}`
	end
	local network, exploit = ultimate.network, ultimate.exploit
	if network then
		local crits = if exploit
			then `. For {number(exploit.seconds)}s after that, every attack and ultimate hit the team lands is a crit`
			else ""
		return `Hits every enemy in place for {number(ultimate.power)}x attack{crits}. Wires the heroes together for {number(
			network.seconds
		)}s: every hit on one of them is split evenly between them all`
	end
	if later and later.snap then
		return `Every enemy in place shrinks and every hero grows for {number(later.seconds)}s. Then the enemies snap back: {number(
			later.power
		)}x attack to each`
	end
	local accuse = ultimate.accuse
	if accuse and accuse.at == "MostHp" then
		return `Every other enemy in place spends its next attack on the one with the most HP: {number(accuse.power)}x attack each. Then the hero kicks that one for {number(
			ultimate.power
		)}x, {if accuse.alone == 2 then "twice" else `{accuse.alone} times`} if it stands alone`
	elseif accuse then
		return `Every enemy in place spends its next attack on the one beside it: {number(accuse.power)}x attack. Then {ultimate.hits} shots of {number(
			ultimate.power
		)}x at the enemy with the most HP, {accuse.alone} times as many if it stands alone`
	end
	local spikes = ultimate.crystals
	if spikes then
		return `Hits every enemy in place for {number(ultimate.power)}x attack, plus {number(spikes.each)}x for every splinter in the ground (up to {number(
			spikes.max
		)}x more). That uses the splinters up`
	end
	local crystal = ultimate.monolith
	if crystal then
		return `A crystal in front of the team takes every hit meant for a hero until it has taken {percent(
			crystal.share
		)}% of the hero's max HP. If they break it, it goes off: {number(crystal.burst)}x attack to every enemy in place. If it still stands after {number(
			crystal.seconds
		)}s, or as the wave ends, the hero heals {percent(crystal.heal)}% of max HP`
	end
	if later and later.fells then
		return `Hits every enemy in place for {number(ultimate.power)}x attack. {number(later.seconds)}s later each of them that is below {percent(
			later.fells
		)}% HP falls and the others take {number(later.power)}x (a Boss always takes the hit)`
	end
	local level = ultimate.equalize
	if level then
		return `{ultimate.hits} hits of {number(ultimate.power)}x attack on every enemy in place, then {number(
			level.strike
		)}x on the one with the lowest percentage of HP. Every other one drops to the percentage that one has left, for up to {number(
			level.max
		)}x attack each. If it falls they all take the {number(level.max)}x, and so does an enemy that stands alone`
	end
	if later and ultimate.busy then
		return `Becomes the floor for {number(ultimate.busy)}s and doesn't attack. Then the floor gets up: {number(
			later.power
		)}x attack to every enemy in place{carried(later)}`
	end
	local lava = ultimate.pool
	if later and lava then
		return `For {number(lava.ticks * lava.every)}s the ground under the enemies is lava: {number(lava.power)}x attack a second to every enemy in it, also those that walk in, and Slow ({StatusEffects.brief(
			"Slow",
			lava.strength,
			true
		)}). Then the ball comes down: {number(later.power)}x to every enemy in place`
	end
	local policy = ultimate.insure
	if policy then
		return `Insures every hero for {number(policy.seconds)}s: the first time its HP is below {percent(policy.below)}% it heals {percent(
			policy.heal
		)}% of max HP. A hero that never needed it gets {policy.energy} energy at the end`
	end
	local fleet = ultimate.fleet
	if fleet then
		return `{fleet.ships} ships fly over the team for {number(fleet.seconds)}s and each fires once a second: {number(
			fleet.power
		)}x attack to a random enemy, and the hero with the least HP heals {percent(fleet.heal)}% of max HP`
	end
	if shape == "None" then
		return ""
	end
	if shape == "CountIn" then
		return `{ultimate.hits} volleys, {number(ultimate.power)}x attack a bolt: one at the front enemy, one at each of the first two, one at each of the first three, then four at the enemy with the most HP`
	end
	if shape == "Doubling" then
		return `Hits random enemies, each round twice as often: 1, 2, 4, then 8 hits of {number(ultimate.power)}x attack{if ultimate.doses
			then ". Each hit gives a dose"
			else ""}`
	end
	local fuel = ultimate.fuel
	if fuel then
		return `Burns {percent(fuel.cost)}% of the HP the hero has left and hits every enemy in place for {number(
			ultimate.power
		)}x attack, plus {number(fuel.each)}x for every 10% of max HP before that (up to {number(fuel.max)}x more)`
	end
	local blaze = ultimate.blaze
	if blaze then
		return `Hits every enemy in place for {number(ultimate.power)}x attack. For {number(blaze.seconds)}s the hero is only fire: no enemy can attack him, and he runs through the line {blaze.runs} times for {number(
			blaze.power
		)}x. Then he's back and heals {percent(blaze.heal)}% of max HP`
	end
	local replay = ultimate.replay
	if replay then
		return `Plays the {replay.hits} hardest hits the team has landed in this battle on the enemy with the most HP, the hardest last (up to {number(
			replay.max
		)}x attack each). Then {number(ultimate.power)}x to every enemy in place`
	end
	local decay = ultimate.pool
	if decay and decay.halves then
		local steps = {}
		for i = 1, decay.ticks - 1 do
			table.insert(steps, `{number(decay.power / 2 ^ (i - 1))}x`)
		end
		return `Hits every enemy in place for {number(ultimate.power)}x attack, then every {if decay.every == 1
			then "second"
			else `{number(decay.every)}s`} for {table.concat(steps, ", ")}. If the wave ends first, it goes on in the next one`
	end
	local crowd = ultimate.crowd
	if crowd then
		return `Hits every enemy in place for {number(ultimate.power)}x attack, plus {number(crowd.each)}x for every other enemy in place (up to {number(
			crowd.max
		)}x more), and Stuns them for {number(ultimate.seconds or 0)}s`
	end
	local duds = ultimate.duds
	if duds then
		return `Hits every enemy in place for {number(ultimate.power)}x attack. Three missiles stay in the ground, also into later waves, until any hero uses its next ultimate: {number(
			duds.power
		)}x attack to every enemy in place then`
	end
	local doors = ultimate.doors
	if doors then
		return `Hits every enemy in place for {number(ultimate.power)}x attack. For {number(doors.seconds)}s the next attack of each of them never lands, and it takes {number(
			doors.power
		)}x attack instead`
	end
	local places = ultimate.placePower
	if places then
		local steps = {}
		for place, times in places do
			local whom = if place == 1
				then " attack to the first enemy"
				elseif place == #places then " to every enemy behind"
				else " to the next"
			table.insert(steps, `{number(times)}x{whom}`)
		end
		return table.concat(steps, ", ")
	end
	local rising = ultimate.pulses
	if shape == "Passes" and rising then
		local steps = {}
		for _, times in rising do
			table.insert(steps, `{number(times)}x`)
		end
		steps[#steps] = "then " .. steps[#steps]
		if ultimate.match then
			return `Uses the highest attack in the team (up to {percent(ultimate.match)}% more than the hero's own). {#rising} hits on every enemy in place: {table.concat(
				steps,
				", "
			)} attack`
		end
		return `{#rising} passes through the line, each better than the last: {table.concat(steps, ", ")} attack to every enemy`
	end
	local power = number(ultimate.power)
	local seconds = number(ultimate.seconds or 0)
	local hits = number(ultimate.hits or 0)
	local pick = ultimate.pick or "Front"
	-- What its hold does to the enemies: stun them, or Conqueror's Time stop.
	local holdEffect = ultimate.hold
	local hold = if holdEffect == nil
		then nil
		elseif holdEffect == "Stun" then "Stuns"
		else `puts {StatusEffects.DEFINITIONS[holdEffect].name} ({StatusEffects.brief(holdEffect)}) on`
	local whom: string? = if shape == "One" then PICK_TEXT[pick] else REACH_TEXT[shape]
	-- Who the hold goes to (holdTo): every enemy hit, or only the first one or the others.
	local holdTo = ultimate.holdTo or "Hit"
	local held = if holdTo == "FirstHit"
		then (if shape == "Ends" then "the one at the back" else "the front one")
		elseif holdTo == "OtherHits" then "the others"
		elseif shape == "One" and not ultimate.splash then "it"
		else "them"
	if ultimate.ringBreak then
		local armor = ultimate.ringBreak
		return `Each of {hits} rings reaches one more enemy from the front. Each hit deals {power}x attack and adds {percent(
			armor.strength
		)}% Armor break for {number(armor.seconds)}s`
	end
	if ultimate.growth then
		local pulses = {}
		for i = 1, ultimate.hits or 1 do
			table.insert(pulses, number(ultimate.power + ultimate.growth * (i - 1)) .. "x")
		end
		return `Hits every enemy on screen for {table.concat(pulses, ", ")} attack. The last hit Stuns for {seconds}s`
	end
	local zone = ultimate.zone
	if zone and zone.growth then
		local pulses = {}
		for i = 1, zone.seconds do
			table.insert(pulses, number(ultimate.power + zone.growth * (i - 1)) .. "x")
		end
		return `For {zone.seconds}s, Slows enemies in place by {percent(zone.slow)}% and hits them every second for {table.concat(
			pulses,
			", "
		)} attack`
	end
	local limbo = ultimate.limbo
	if limbo then
		return `Holds {PICK_TEXT[pick]} for {number(limbo.seconds)}s, then cuts it for {power}x attack and Seals it for {number(
			limbo.seal
		)}s (no specials). Bosses resist the hold but still take the cut. Other enemies in place take {number(
			ultimate.splash or 0
		)}x attack`
	end
	local pool = ultimate.pool
	if pool then
		-- The cast is the pool's first second (Acid Mire).
		local lasts = number(pool.ticks * pool.every)
		local finish = pool.finish
		if pool.whirl and finish then
			return `A tornado wanders through the line for {lasts}s: {number(pool.power)}x attack to every enemy in place, {pool.ticks} times. Then the ice closes in and puts {StatusEffects.DEFINITIONS[finish.effect].name} on them for {number(
				finish.seconds
			)}s`
		end
		local text =
			`A pool spreads under the enemy line for {lasts}s: every enemy in it, also those that walk in, takes {number(
				pool.power
			)}x attack every {if pool.every == 1 then "second" else `{number(pool.every)}s`}`
		local effect = pool.effect
		if effect then
			text ..= ` and gets {StatusEffects.DEFINITIONS[effect].name} ({StatusEffects.brief(
				effect,
				pool.strength,
				true
			)})`
		end
		return text
	end
	local loss = ultimate.hpLoss
	if loss then
		return `Half the enemies on screen (rounded up, highest HP first) lose {percent(loss.normal)}% of current HP ({percent(
			loss.elite
		)}% for Elites, {percent(loss.boss)}% for Bosses). Leaves at least 1 HP. A World Boss takes {number(
			loss.worldBoss
		)}x attack instead`
	end
	if ultimate.power <= 0 then
		-- It only holds the enemies it reaches.
		if hold == nil or whom == nil then
			return ""
		end
		local heldWhom = if holdTo == "Hit" then whom else `{held} of {whom}`
		return `{string.upper(string.sub(hold, 1, 1))}{string.sub(hold, 2)} {heldWhom} for {seconds}s (no damage)`
	end
	local text
	local even = ultimate.evenStrike
	if even then
		return `{hits} alternating strikes along the line. Black strikes deal {power}x attack. White strikes deal {number(
			even.power
		)}x and heal the hero with the least HP for {percent(even.heal)}% of their max HP`
	end
	if whom then
		text = `{power}x attack to {whom}`
		if shape == "Screen" and ultimate.hits then
			text = `{hits} hits of {power}x attack to each enemy on the screen`
		end
		if shape == "One" and ultimate.splash then
			local others = if pick == "Front" then "the ones behind it" else "every other enemy"
			text ..= `, {number(ultimate.splash)}x to {others}`
		end
		local blast = ultimate.delayedBlast
		if blast and ultimate.kind == "ObsidianEruption" then
			text ..= `. After {number(blast.seconds)}s the ground erupts for {number(blast.power)}x attack to every enemy in place`
		elseif blast then
			text ..= `. After {number(blast.seconds)}s the charge deals {number(blast.power)}x attack to every enemy in place, even if the target fell`
		end
	elseif shape == "Passes" then
		text = `{power}x attack to every enemy, {hits} times`
	elseif shape == "Focus" then
		text = `{hits} hits of {power}x attack on {PICK_TEXT[pick]}`
		if ultimate.shatter then
			text =
				`{hits} throws at {PICK_TEXT[pick]}: {power}x attack each, and each time the shield shatters for {number(
					ultimate.shatter
				)}x to every enemy in place`
		end
	elseif shape == "Weakest" then
		text = `{hits} hits of {power}x attack, each on the enemy with the least HP`
	elseif shape == "Random" then
		text = `{hits} hits of {power}x attack on random enemies`
	else
		text = `{hits} hits of {power}x attack along the enemies' line`
	end
	if ultimate.returnPower then
		text ..= `, then {number(ultimate.returnPower)}x on the way back`
	end
	local lowHp = ultimate.lowHp
	if lowHp then
		local times = if lowHp.times == 2 then "double" else `{number(lowHp.times)}x`
		text ..= `. A hit on an enemy below {percent(lowHp.below)}% HP deals {times}`
	end
	local suits = ultimate.suits
	if suits then
		local spades = if suits.spades == 2 then "double" else `{number(suits.spades)}x`
		text ..= `. Each hit is a random suit: hearts heal the hero with the least HP {percent(suits.heal)}%` .. ` of its max HP, diamonds give Armor break for {number(
			suits.diamonds.seconds
		)}s` .. ` ({StatusEffects.brief("ArmorBreak", suits.diamonds.strength, true)}), clubs Burn for` .. ` {number(
			suits.clubs.seconds
		)}s ({StatusEffects.brief("Burn", suits.clubs.strength, true)}),` .. ` spades deal {spades}`
	end
	local follow = ultimate.followUp
	if follow and follow.whileKills then
		text ..= `, then {number(follow.power)}x to {PICK_TEXT[follow.pick]}. If it falls, strikes the next one, up to {follow.hits} in all`
	end
	if ultimate.burstPower then
		text ..= `, then a burst of {number(ultimate.burstPower)}x attack on every enemy in place`
		if ultimate.burstPerHit then
			text ..= `, plus {number(ultimate.burstPerHit)}x for each hit it took before`
		end
		if ultimate.burstDoubleOn then
			text ..= `. The burst deals double damage to enemies with {StatusEffects.DEFINITIONS[ultimate.burstDoubleOn].name}`
		end
	end
	local closing = ultimate.cashOut
	if closing then
		text ..= `. Then every enemy in place takes {percent(closing.share)}% of all the damage the hero has dealt to it so far (up to {number(
			closing.max
		)}x attack)`
	end
	local finish = ultimate.finisher
	if finish then
		text ..= `, then {number(finish.power)}x to {PICK_TEXT[finish.pick]}`
		if finish.stun then
			text ..= ` and Stuns it for {number(finish.stun)}s`
		end
		if finish.energyOnKill then
			text ..= `. If that hit defeats it, the hero gets {number(finish.energyOnKill)} energy back`
		end
	end
	if zone and zone.eruption then
		text ..= `. Slows enemies in place and new arrivals by {percent(zone.slow)}% for {zone.seconds}s, then erupts for {number(
			zone.eruption
		)}x attack`
	end
	local bite = ultimate.devour
	if bite then
		text ..= `. If the enemy with the least HP is below {percent(bite.below)}% HP, it falls instantly. A boss takes {number(
			bite.bossPower
		)}x attack instead`
	end
	if ultimate.randomStones then
		text ..= ". Activates a random Infinity Stone for the rest of the wave"
	end
	if hold then
		text ..= ` and {hold} {held} for {seconds}s`
	end
	return text
end

-- One of the hero's own stat buffs from its ultimate (Ultimate.selfBuffs), as its text says it.
local function describeBuff(buff: HeroDefinitions.UltimateBuff): string
	local amount = percent(math.abs(buff.value))
	local seconds = number(buff.seconds)
	local stat = buff.stat
	local what = if stat == "dodge"
		then `dodges {amount}% of attacks`
		elseif stat == "lifesteal" then `heals for {amount}% of damage dealt`
		elseif stat == "critChance" then `has {amount}% more crit chance`
		elseif stat == "damage" then `deals {amount}% more damage`
		elseif stat == "damageTaken" then `takes {amount}% {if buff.value < 0 then "less" else "more"} damage`
		else `attacks {amount}% faster`
	return `The hero {what} for {seconds}s`
end

-- What the ultimate does, from its shape and numbers, in a few words (describeUltimate adds its
-- status effects).
local function describeEffects(ultimate: Ultimate): string
	local parts = {}
	local seconds = number(ultimate.seconds or 0)
	local main = describeShape(ultimate)
	local selfHeal = ultimate.selfHeal
	if selfHeal then
		main = if ultimate.devour
			then main .. `. The caster heals {percent(selfHeal)}% of his max HP`
			elseif main == "" then `Heals {percent(selfHeal)}% of his HP`
			else `{main}, then heals {percent(selfHeal)}% of his HP`
	end
	if main ~= "" then
		table.insert(parts, main)
	end
	-- The team's boost, cut and haste are Might, Guard and Haste on every hero (BattleSim).
	local dealt, taken = ultimate.damageDealt, ultimate.damageTaken
	local more = if dealt then percent(dealt - 1) else "0"
	local cut = if taken then percent(1 - taken) else "0"
	if dealt and taken then
		table.insert(
			parts,
			`Every hero gets Might and Guard for {seconds}s ({more}% more damage, {cut}% less damage taken)`
		)
	elseif dealt then
		table.insert(parts, `Every hero gets Might for {seconds}s ({more}% more damage)`)
	elseif taken then
		table.insert(parts, `Every hero gets Guard for {seconds}s ({cut}% less damage taken)`)
	end
	if ultimate.attackSpeed then
		table.insert(
			parts,
			`Every hero gets Haste for {seconds}s ({percent(ultimate.attackSpeed - 1)}% faster attacks)`
		)
	end
	local charged = ultimate.discharge
	if charged then
		table.insert(
			parts,
			`Each enemy hit stays charged for {number(charged.seconds)}s: if it falls, it deals {number(charged.power)}x attack to every other enemy in place`
		)
	end
	local wire = ultimate.wire
	if wire then
		table.insert(
			parts,
			`The two stay wired together for {number(wire.seconds)}s: {percent(wire.share)}% of the damage one takes hits the other too`
		)
	end
	local plant = ultimate.plant
	if plant then
		table.insert(parts, `A planted shield blocks the next {plant.hits} enemy hits on any hero this wave`)
	end
	local vanish = ultimate.vanish
	if vanish then
		table.insert(parts, `Nothing can touch the hero for {number(vanish)}s`)
	end
	local light = ultimate.classLight
	if light then
		table.insert(
			parts,
			`For {number(light.seconds)}s Tanks take {percent(light.guard)}% less damage, Fighters deal {percent(
				light.might
			)}% more and Range heroes attack {percent(light.haste)}% faster. Supports get {number(light.energy)} energy`
		)
	end
	if ultimate.decoys then
		table.insert(parts, `Every hero gets a decoy for {seconds}s`)
	end
	if ultimate.absorb then
		table.insert(
			parts,
			`Every hero gets a Shield bubble that soaks up {percent(ultimate.absorb)}% of their max HP in damage, for up to {seconds}s`
		)
	end
	if ultimate.cleanse then
		table.insert(parts, "Removes all debuffs from every living hero")
	end
	if ultimate.heal then
		table.insert(parts, `Heals every hero {percent(ultimate.heal)}% of their max HP`)
	end
	if ultimate.reviveFirst then
		table.insert(parts, `The first fallen hero returns with {percent(ultimate.reviveFirst)}% of max HP`)
	end
	if ultimate.rewind then
		table.insert(
			parts,
			`Restores each hero's HP from {number(ultimate.rewind)}s ago if higher, up to the start of this wave. Revives heroes who fell in that time`
		)
	end
	local bounty = ultimate.bounty
	if bounty then
		table.insert(
			parts,
			`Marks the enemy with the most HP. If it falls within {number(bounty.seconds)}s, every other hero gets {number(
				bounty.energy
			)} energy`
		)
	end
	if ultimate.forceEvery then
		local passive = if ultimate.kind == "WinterProtocol" then "Bionic Arm" else "Widow's Bite"
		table.insert(parts, `The next {ultimate.forceEvery} attacks each trigger {passive}`)
	end
	if ultimate.hpCost then
		table.insert(parts, `Costs {percent(ultimate.hpCost)}% of max HP, leaving at least 1 HP`)
	end
	local charge = ultimate.teamEmpower
	if charge then
		table.insert(
			parts,
			`Each hero deals {percent(charge.value)}% more damage on their next {charge.attacks} attacks`
		)
	end
	local giant = ultimate.giant
	if giant then
		table.insert(parts, `The hero grows into a giant for {number(giant)}s: his attacks hit every enemy`)
	end
	for _, buff in ultimate.selfBuffs or {} do
		table.insert(parts, describeBuff(buff))
	end
	local energy = ultimate.energy
	if energy then
		if #parts > 0 then
			parts[#parts] ..= `; the other heroes get {number(energy)} energy`
		else
			table.insert(parts, `The other heroes get {number(energy)} energy`)
		end
	end
	return table.concat(parts, ". ")
end

-- What each ultimate of Story Act 3's Legendaries and Mythics does (docs/ACT3_HEROES.md), in the words of its
-- design and with its own numbers.
local function lasts(ultimate: any, effect: string): string
	for _, given in ultimate.statuses or {} do
		if given.effect == effect then
			return number(given.seconds)
		end
	end
	return "0"
end
local function strongBy(ultimate: any, effect: string): string
	for _, given in ultimate.statuses or {} do
		if given.effect == effect then
			return percent(given.strength)
		end
	end
	return "0"
end
local TOLD: { [string]: (any) -> string } = {
	ManyHappyReturns = function(u)
		return `Claws through every enemy in place for {number(u.power)}x attack, and is gone: for {number(u.vanish)}s nobody can reach the hero. Then back from behind: {number(
			u.delayedBlast.power
		)}x to every enemy in place`
	end,
	NineLives = function(u)
		return `{u.hits} pounces of {number(u.power)}x attack, each on the enemy with the least HP. For {lasts(
			u,
			"Undying"
		)}s the hero can't fall (Undying)`
	end,
	PickUpTheSpare = function(u)
		return `Bowls himself through the line: {number(u.power)}x attack to every enemy in place, and {number(
			u.returnPower
		)}x on the way back to those that still stand. Taunts for {lasts(u, "Taunt")}s`
	end,
	ContentsUnderPressure = function(u)
		local later = u.delayedBlast
		return `Taunts for {lasts(u, "Taunt")}s and holds it in. Then lets go: {number(later.power)}x attack to every enemy in place, plus {number(
			later.swell.perHit
		)}x for each hit the hero took meanwhile (up to {number(later.swell.max)}x more){carried(later)}`
	end,
	KnockKnock = function(u)
		return `Closes a force field round the enemies and knocks once, right through it: {number(u.power)}x attack to every enemy in place, and they take {strongBy(
			u,
			"ArmorBreak"
		)}% more damage for {lasts(u, "ArmorBreak")}s (Armor break). The next {u.teamEmpower.attacks} attacks of every hero deal {percent(
			u.teamEmpower.value
		)}% more`
	end,
	FistSalute = function(u)
		return `Seven volleys of three fists, {u.hits} in all, each at a random enemy: {number(u.power)}x attack. Every hero deals {strongBy(
			u,
			"Might"
		)}% more damage for {lasts(u, "Might")}s (Might)`
	end,
	GroupHug = function(u)
		return `Winds its tentacles round every enemy in place and squeezes: {number(u.power)}x attack. For {number(
			u.wire.seconds
		)}s they are tied together: {percent(u.wire.share)}% of the damage one of them takes hits each of the others too`
	end,
	HeartToHeart = function(u)
		local beats = u.pulses
		return `Throws its own heart into the line. It beats {#beats} times, harder each time: {number(beats[1])}x, {number(
			beats[2]
		)}x and {number(beats[3])}x attack to every enemy in place. Then it comes home and the hero heals {percent(
			u.selfHeal
		)}% of max HP`
	end,
	Undermined = function(u)
		return `The ground gives way under every enemy in place: {number(u.power)}x attack, and they're in the hole for {number(
			u.seconds
		)}s (Stun). They climb out {strongBy(u, "Slow")}% slower for {lasts(u, "Slow")}s (Slow)`
	end,
	FountainOfYouth = function(u)
		return `Geysers under every enemy in place: {number(u.power)}x attack. It rains on the heroes: each heals {percent(
			u.heal
		)}% of max HP, what it doesn't need becomes a Shield, and it attacks {strongBy(u, "Haste")}% faster for {lasts(
			u,
			"Haste"
		)}s (Haste)`
	end,
	FiveMinutesAgo = function(u)
		return `Arrows from five minutes ago arrive from behind: {number(u.power)}x attack to every enemy in place. The attack each of them was about to make never happened: it has to start over`
	end,
	TimesUp = function(u)
		return `The hand of a giant clock goes round {u.hits} times: {number(u.power)}x attack to every enemy in place each time. Then it stops, and so do they, for {lasts(
			u,
			"TimeStop"
		)}s (Time stop)`
	end,
	KnuckleSandwich = function(u)
		return `Both fists, one from each side: {number(u.power)}x attack to every enemy in place from the front and {number(
			u.returnPower
		)}x from behind. That leaves them Flattened for {lasts(u, "Flattened")}s: they take {strongBy(u, "Flattened")}% more damage and attack {strongBy(
			u,
			"Flattened"
		)}% slower`
	end,
	FourAgainstOne = function(u)
		local four = u.pulses
		return `All four powers on every enemy in place. The arm: {number(four[1])}x attack. The fire: {number(four[2])}x. Then the force field closes over them, and the rock fist hits them twice in there: {number(
			four[3]
		)}x each time`
	end,
	TemperTantrum = function(u)
		local fit = u.tantrum
		return `Taunts, and pounds the ground {fit.blows} times in {number(fit.seconds)}s: {number(fit.power)}x attack to every enemy in place each time. Every hit he takes meanwhile sets him off again: one more blow (up to {fit.more} more)`
	end,
	TableFlip = function(u)
		return `Turns over the ground the enemies stand on: {number(u.power)}x attack to every enemy in place, and they lie there for {number(
			u.seconds
		)}s (Stun). Then the rest of it comes down on them: {number(u.delayedBlast.power)}x`
	end,
	GiveMeTwenty = function(u)
		return `{u.hits} punches of {number(u.power)}x attack down the line, one enemy after the other and over again`
	end,
	ShockAndAwe = function(u)
		return `Shock: {number(u.power)}x attack to every enemy in place, {u.alone} times if it stands alone. Awe: they stand there for {number(
			u.seconds
		)}s (Stun) and deal {strongBy(u, "Weaken")}% less damage for {lasts(u, "Weaken")}s (Weaken)`
	end,
	HigherGround = function(u)
		return `Lifts every hero off the ground for {number(u.lift)}s, where melee enemies can't reach them. They deal {strongBy(
			u,
			"Might"
		)}% more damage for {lasts(u, "Might")}s (Might)`
	end,
	RoundTable = function(u)
		return `A round shield for every hero takes damage worth {percent(u.absorb)}% of its max HP, and the hero deals {strongBy(
			u,
			"Might"
		)}% more damage (Might), for {number(u.seconds)}s. Then the shields come together as one table and it falls on the enemies: {number(
			u.delayedBlast.power
		)}x attack to every enemy in place{carried(u.delayedBlast)}`
	end,
	FindersKeepers = function(u)
		return `Emeralds burst out under every enemy in place: {number(u.power)}x attack. Taunts for {lasts(u, "Taunt")}s. For every enemy hit, every hero gets a Shield worth {percent(
			u.hoard
		)}% of its max HP`
	end,
	MillionYearNap = function(u)
		return `Amber closes over every enemy in place: {number(u.power)}x attack, and they're stuck in it for {number(
			u.seconds
		)}s (Stun). Then Gaginto smashes all of it: {number(u.delayedBlast.power)}x`
	end,
	-- The two Secrets of 2026-12-30.
	OneWord = function(u)
		return `Says one word: {number(u.power)}x attack to every enemy on the screen. It echoes {u.pool.ticks - 1} times, {number(
			u.pool.every
		)}s apart, each half as strong as the one before. If another hero uses its ultimate meanwhile, the next echo is as strong as the word was`
	end,
	UntilSomethingBreaks = function(u)
		return `Slams both fists into the ground up to {u.hits} times, {number(u.power)}x attack to every enemy in place each time, and stops when an enemy falls: every slam it didn't need gives it {number(
			u.untilFall.energy
		)} energy back. Taunts for {lasts(u, "Taunt")}s and takes {strongBy(u, "Guard")}% less damage for {lasts(
			u,
			"Guard"
		)}s (Guard)`
	end,
	LunchIsOnMe = function(u)
		local box = u.crate
		return `Throws burgers at every enemy in place, {u.hits} times: {number(u.power)}x attack each. Every hero gets a burger: it heals {percent(
			u.heal
		)}% of max HP and gives {strongBy(u, "Might")}% more damage for {lasts(u, "Might")}s (Might). A box of {box.burgers} more stays with the team, in the next waves too. Every {number(
			box.every
		)}s the hero with the least HP eats one if it's below {percent(box.below)}% and heals {percent(box.heal)}%. If nobody is, it's thrown at an enemy for {number(
			box.power
		)}x attack`
	end,
}

-- What the ultimate does, in a few words, for the Heroes menu.
function HeroStats.describeUltimate(ultimate: Ultimate): string
	local told = TOLD[ultimate.kind]
	if told then
		return told(ultimate)
	end
	if ultimate.kind == "GhostIaido" then
		return "Draws a golden crescent through the line for 2x attack and Bleed (8% per second for 4s). After 1s, the cuts reopen for 2.5x on survivors."
	elseif ultimate.kind == "NovaOutlaw" then
		return "Fires six shots for 1.7x attack each at the front enemy, moving on if it falls. A nova hits the line for 1.3x."
	elseif ultimate.kind == "MissileSwarm" then
		return "Nine missiles strike random enemies for 1.3x attack each, giving 15% Armor break for 4s."
	elseif ultimate.kind == "TesseractCage" then
		return "Cages the highest-HP enemy for 2s and gives it 25% Armor break for 4s. Two beams hit for 2x attack each. The team gains 15% Might for 4s."
	elseif ultimate.kind == "TrickShot" then
		return "A card bounces six times, from 1.4x to 2.45x attack in steps of 0.21x. Hits double below 30% HP."
	elseif ultimate.kind == "Resonance" then
		return "Hits the line for 1.5x attack and Slows by 25% for 4s. During that time, each hit echoes 10% of its damage to adjacent enemies."
	elseif ultimate.kind == "Warforge" then
		return "Three sweeps hit for 1.1x attack each and give 15% Armor break for 4s. A 3x salvo finishes on the enemy with the most HP."
	elseif ultimate.kind == "AllIn" then
		return "Five cards hit random enemies for 1x each. The hand hits the line for 2.5x (30%), 3.5x (35%), 4x (18%), 5x (10%), 6.5x (5%), 8x (1.5%) or 12x (0.5%)."
	elseif ultimate.kind == "ShieldDive" then
		return "Dives on the front enemy for 6.5x attack and Stuns for 1s. The rest take 3x and Slow by 25% for 3s. Gains 25% Guard for 4s."
	elseif ultimate.kind == "CrimsonGaze" then
		return "Three pulses hit the line for 1x, 1.5x and 2.2x attack. The last Stuns the front enemy for 1s and gives it 15% Armor break for 3s."
	elseif ultimate.kind == "NanoArsenal" then
		return "Five beams hit the highest-HP enemy for 1.8x attack each and give it 15% Armor break for 4s. Blades hit the others for 1.5x. The unibeam hits for 4x, switching if the target fell."
	elseif ultimate.kind == "VoidWhisper" then
		return "Turns the highest-HP enemy against its allies for 3s, then hits it for 4.5x attack. Bosses get 40% Despair for 3s and take 9x instead, or 14x if alone in place. Other enemies in place take 2.5x and 20% Despair for 3s."
	elseif ultimate.kind == "SovereignStorm" then
		return "Slows the line by 20% for 3s. Six random bolts deal 2x attack each, plus one per Static Charge up to five more."
	elseif ultimate.kind == "Firestorm" then
		return "Three touches over 2s each hit the line for 1.1x attack and Burn for 15% per second for 5s. The merged tornado hits the line for 2.4x."
	elseif ultimate.kind == "HallowOverlord" then
		return "Drops 15 bombs in five growing volleys for 1.15x attack each. For 4s even new arrivals are Poisoned for 1.5% max HP per second."
	elseif ultimate.kind == "TemporalEcho" then
		return "Hits the screen for 2.5x attack and puts every enemy in Time stop for 1s (+20% damage taken). After 4s each hit the team landed in the loop repeats at 35%."
	elseif ultimate.kind == "ArmyOfHel" then
		return "Hits the screen for 3.5x attack and applies Moonless for 4s (+20% damage taken, no healing). For 6s fallen non-boss enemies fight for her for 4s. The sword hits the highest-HP foe for 3x."
	elseif ultimate.kind == "DominionOmega" then
		return "Fires 12 random rays for 1.3x attack each. The portal blasts the highest-HP enemy for 8x and gives it 25% Armor break for 5s."
	elseif ultimate.kind == "Tempest" then
		return "Eleven random lightning strikes deal 1.2x attack each over 5s. Slows the screen by 15% and grants the team 25% Haste for 5s."
	elseif ultimate.kind == "CometRun" then
		return "Three dives hit the line for 1.3x attack each and Slow by 25% for 3s. The board crosses the screen twice for 1.2x each way."
	elseif ultimate.kind == "ContainmentGrid" then
		return "For 4s the grid Seals enemies and gives them 15% Armor break, including new arrivals. Two beam sweeps hit the line for 2.8x attack each."
	elseif ultimate.kind == "HellfireJudgment" then
		return "Chains Stun the screen for 1s and Burn for 15% of attack per second for 5s. Ten random bullets deal 1.4x each, plus 0.5x against Burning targets."
	elseif ultimate.kind == "Overmind" then
		return "Hits the screen for 2x attack and inflicts 20% Despair for 4s. Grants the team 20% dodge for 5s."
	elseif ultimate.kind == "DirectorsStrike" then
		return "Marks the highest-HP enemy with 25% Armor Break for 5s before three drone hits for 1.5x attack each. Other heroes gain 18 energy."
	elseif ultimate.kind == "SlingRingSanctuary" then
		return "Protects the lowest-health hero from attacks for 2s and restores 20% max HP. Cleanses the team, heals 5% max HP and grants 20% Guard for 4s."
	elseif ultimate.kind == "EdenLullaby" then
		return "Lulls the enemy line to sleep (Stun) for 1.5s, delaying boss specials. Heals the team for 10% max HP, then Regen of 2% per second for 3s."
	elseif ultimate.kind == "IllusionDome" then
		return "Confuses the line for 4s. Enemies have a 30% chance to hit a neighbor instead of a hero. Four drone beams each deal 1.5x attack to a random enemy."
	elseif ultimate.kind == "SpiritOfBast" then
		return "The panther strikes the line for 1.5x attack. The team gains 20% Might for 5s and other heroes gain 17 energy."
	elseif ultimate.kind == "Yggdrasil" then
		return "Illusions grant 20% Might while the tree gives each hero Regen of 2% max HP per second for 5s. Roots Slow all enemies on screen by 25% for 4s."
	elseif ultimate.kind == "BoundlessDome" then
		return "Heals the team for 4% max HP. Grants 35% Guard and 30% Reflect for 5s, then snaps back for 1x attack to the enemy line."
	elseif ultimate.kind == "DreadPact" then
		return "Weakens all enemies on screen by 25% for 5s and Stuns the first for 1.5s. Grants the team 35% Might and 15% lifesteal for 5s. Other heroes gain 12 energy. Costs 15% max HP, leaving at least 1."
	elseif ultimate.kind == "PhoenixEternal" then
		return "Cleanses the team, heals standing heroes for 18% max HP and revives every fallen ally at 30%. Hits the screen for 2x attack and Burns for 15% per second for 5s."
	elseif ultimate.kind == "BerserkerFrenzy" then
		return "Slashes back and forth 8 times for 1.5x attack each, plus one slash per 10% missing HP (up to 5 extra). Each slash causes Bleed for 4s at 8% attack per second. Finishes the enemy with the most HP for 5x attack."
	elseif ultimate.kind == "Shatterweb" then
		return "Hits the line for 1x attack and Stuns for 1s. The web then shatters on those enemies for 3.2x attack and gives them 10% Armor break for 4s."
	elseif ultimate.kind == "PhotonCaptain" then
		return "Sweeps the line and back for 2.4x attack each way. Enemies Burn for 10% attack per second for 5s. Gains 30% Haste for 4s."
	elseif ultimate.kind == "VibraniumAbsorption" then
		return "Taunts and absorbs all hits for 3s. Releases 2x attack to every enemy in place plus 0.4x per hit absorbed. Other heroes gain 12 energy on release."
	elseif ultimate.kind == "DevouringVortex" then
		return "Drains the line for 1x attack each second for 3s and Weakens them by 25%. Heals the team for 5% max HP once and gains 10% damage per enemy drained for 6s."
	elseif ultimate.kind == "KrakenProtocol" then
		return "Stuns the enemy with the most HP for 1.5s and gives it 20% Armor break for 4s. Hits the line for 2.4x attack, then hits the weakest enemy three times for 1.5x each. Gains 30% Guard for 4s."
	elseif ultimate.kind == "LimboGates" then
		return "Fires volleys of 1, 2 and 3 swords at random enemies, then 5 at the enemy with the most HP. Each deals 1.5x attack. The final volley Stuns for 1s and Seals specials for 4s."
	elseif ultimate.kind == "RingDominion" then
		return "Grants the team 20% Guard for 4s. Sweeps every enemy on screen three times for 1.65x attack each and Slows them by 30% for 3s."
	elseif ultimate.kind == "Ragnarok" then
		return "Strikes every enemy on screen twice for 2.2x attack each and Stuns for 0.5s. Three hammers each hit a different enemy with the most HP for 1.5x attack. Gains 25% Might for 5s."
	elseif ultimate.kind == "Mimic" then
		return "Copies the last ultimate another hero used this battle. Its damage and enemy effects scale to his budget. He skips heals and buffs. With nothing to copy, he uses Copycat Combo."
	elseif ultimate.kind == "ConvergingSpears" then
		return "Four spears hit the enemy with the least HP for 2.8x attack each, switching when it falls. Each spear deals double below 30% HP. A final burst hits every enemy in place for 1.5x attack."
	end
	local lines = { describeEffects(ultimate) }
	local curse = ultimate.curse
	if curse then
		table.insert(
			lines,
			"Each enemy hit gets a random curse for "
				.. number(curse.seconds)
				.. "s ("
				.. Passives.describeCurses(curse.pool)
				.. ")"
		)
	end
	for _, given in ultimate.statuses or {} do
		if given.before then
			table.insert(lines, 1, describeStatus(given, ultimate))
		else
			table.insert(lines, describeStatus(given, ultimate))
		end
	end
	-- The blocks that come with it, for their seconds after it ("For 5s, after it dodges: ...").
	if ultimate.burstPoison then
		table.insert(lines, "The last target takes all remaining Poison damage at once, consuming the Poison")
	end
	for _, block in ultimate.blocks or {} do
		local copy = table.clone(block)
		local seconds = copy.when and copy.when.afterUltimate
		if copy.when then
			local when = table.clone(copy.when)
			when.afterUltimate = nil
			copy.when = when
		end
		local text = Passives.describeBlock(copy)
		if seconds then
			text = `For {number(seconds)}s, {string.lower(string.sub(text, 1, 1))}{string.sub(text, 2)}`
		end
		table.insert(lines, text)
	end
	return table.concat(lines, ". ")
end

return HeroStats
