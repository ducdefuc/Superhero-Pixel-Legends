--!strict
-- Runs the heroes' passives (HeroDefinitions' passive, and the passives of the gear pieces each wears,
-- GearDefinitions, and the status effect of its team-up, TeamUps; what a passive is made of is in
-- Features/Heroes/Passives) inside a battle. BattleSim calls it at the moments that matter: a hero
-- joining a battle (setup), a wave starting, an attack (before and after it lands), a hit landing
-- on a hero, a dodge, a hero hurt, a hero about to fall, anyone falling, an ultimate, and each
-- tick. It asks it for what passives change: damage, attack speed, energy, dodge, targets, which
-- effects a hero shrugs off.
--
-- Each hero keeps its passives' state on its fighter (`passive`): its own blocks and its pieces' (at
-- their grades) in one list, each block with its own state, and the hero's counters (attacks, hits
-- taken: "every 4th attack" counts the hero's attacks, whichever passive the block is from), timers,
-- stacks, buffs and charges. It gives
-- effects through the battle's own status effects (BattleSim binds its functions: bind). A passive
-- that fires says so on the screen (a Passive event) when its trigger is a rare one (loud).
--
-- Fighters and battles are BattleSim's; they're `any` here so this module doesn't need its types.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local EnemyDefinitions = require(ReplicatedStorage.Features.Enemies.EnemyDefinitions)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local Passives = require(ReplicatedStorage.Features.Heroes.Passives)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local TeamUpDefinitions = require(ReplicatedStorage.Features.TeamUps.TeamUpDefinitions)
local TeamUps = require(ReplicatedStorage.Features.TeamUps.TeamUps)
local WorldBossConfig = require(ReplicatedStorage.Features.WorldBoss.WorldBossConfig)

type TeamUp = TeamUpDefinitions.TeamUp
type Block = Passives.Block
type Effect = Passives.Effect
type Condition = Passives.Condition
type StatusEffect = StatusEffects.Effect
type Fighter = any
type Battle = any
type Events = { any }

-- A hit on its way to a hero whose damage comes late (Late): the seconds left, and what the hit was.
export type Blow = {
	left: number,
	damage: number,
	source: number,
	crit: boolean,
	ultimate: boolean,
	matchup: any,
	pet: boolean?,
	status: StatusEffect?,
	passive: boolean?,
}

-- What BattleSim gives this module to act with (bind).
export type Api = {
	emit: (events: Events, event: any) -> (),
	applyStatus: (target: Fighter, effect: StatusEffect, events: Events, options: any) -> boolean,
	endStatus: (fighter: Fighter, effect: StatusEffect, events: Events) -> (),
	-- A passive's hit: `power` times the hero's attack on the target, which can't miss or crit.
	strike: (battle: Battle, hero: Fighter, target: Fighter, power: number, events: Events) -> (),
	-- `amount` HP off the target, for the fallen enemy it was earned on (Payout).
	payOut: (
		battle: Battle,
		hero: Fighter,
		fallen: Fighter,
		target: Fighter,
		amount: number,
		events: Events,
		cue: string?
	) -> (),
	-- Damage that was on its way to a hero (Late) lands now.
	arrive: (battle: Battle, hero: Fighter, blow: Blow, events: Events) -> (),
	-- The fighter is drawn at `scale` while `effect` lasts, `seconds` at most.
	resize: (fighter: Fighter, effect: StatusEffect, scale: number, seconds: number, events: Events) -> (),
	-- `value` more max HP, and HP with it, until the battle ends, up to `max` in all (Grow).
	grow: (fighter: Fighter, value: number, max: number, events: Events) -> (),
	gainEnergy: (fighter: Fighter, amount: number, events: Events) -> (),
	canHeal: (fighter: Fighter) -> boolean,
	-- Hex: what healing and Shields the fighter gets are multiplied by.
	healScale: (fighter: Fighter) -> number,
	-- Living enemies that have taken their place, and every living hero.
	enemiesInReach: (battle: Battle) -> { Fighter },
	nearestOpponent: (battle: Battle, fighter: Fighter) -> Fighter?,
	livingHeroes: (battle: Battle) -> { Fighter },
	isBoss: (fighter: Fighter) -> boolean,
}

-- How close (studs) to the target another enemy must stand for a "Near" strike.
local NEAR_REACH = 14
-- A hero's own healing passives (Regen effects, regen auras) heal once every this many seconds.
-- Match BattleSim when a timer leaves a tiny remainder at a fixed-step boundary.
local TIMER_DONE = 1e-9
local REGEN_TICK = 1

-- Cues shown at each enemy a Strike hits, and ones their effects show themselves. The others show once,
-- at the fighter the block is about.
local STRIKE_CUES: { [string]: boolean } = {
	Cover = true,
	Swoop = true,
	SpareHand = true,
	SentBack = true,
	BugBounty = true,
	Prism = true,
	CurtainCall = true,
	Bite = true,
	Stomp = true,
}
local OWN_CUES: { [string]: boolean } = {
	Herald = true,
	TimeSlip = true,
	DroneMark = true,
	ThreatLock = true,
	Soothe = true,
	TakeIn = true,
	LetOut = true,
	Downbeat = true,
	Exfoliate = true,
}
-- Tools: the numbers the screen knows them by.
local TOOLS = { Rock = 1, Fire = 2, Field = 3 }
-- Aura with a `spill`: how long that Shield lasts once it's no longer kept up.
local SPILL_SECONDS = 4
-- Saw: the seconds between its cuts.
local SAW_GAP = 1
-- Missile: it picks its enemy and shows on the screen this many seconds before it hits, and a wave's
-- first one (Standing Order) was sent up before the wave, so only the longer ones show going up.
local MISSILE_FALL = 0.35
local MISSILE_SHOWN = 2
-- TeamCrit: its effects come this many seconds after the crit that set them off.
local CRIT_DELAY = 0.15
-- Dynamo: the screen shows how full it is in this many steps.
local DYNAMO_STEPS = 6

-- One block's own state.
type BlockState = {
	-- A block that fires once a wave or once a battle has fired.
	fired: boolean,
	-- Seconds until it may fire again (a cooldown).
	cooldown: number,
	-- Fall: the revives it has given this battle.
	used: number,
	-- Timer blocks: seconds until the next firing.
	timer: number,
	-- AllyBelow: for each hero (by id), when it may fire for it again (battle seconds), or true once
	-- it fired for it this wave.
	allies: { [number]: number | boolean },
	-- Options in turn (Block.inTurn): how many times it has fired this battle.
	turns: number,
	-- Kill with `every`: the enemies since it last fired (Nightshift Patriot's stamps). TeamCrit: the crits.
	kills: number,
}

type Buff = { stat: Passives.Stat, value: number, timer: number }
type Empower = { attacks: number, value: number, origin: Effect? }

type State = {
	blocks: { Block },
	per: { BlockState },
	-- For a gear piece's block, the piece's passive's name, and for its team-up's, the team-up's (the
	-- screen says it when it fires); nil for the hero's own.
	names: { [number]: string },
	-- Normal attacks: in the battle, and in this wave.
	attacks: number,
	waveAttacks: number,
	crits: number,
	hiddenUntil: number,
	heat: number,
	vent: { remaining: number, power: number, target: Fighter? }?,
	delayed: { { remaining: number, effects: { Effect }, target: Fighter? } },
	forcedAttacks: number,
	jetReady: boolean?,
	afterimage: boolean,
	-- Enemy hits that landed on it in the battle.
	hits: number,
	-- Stack effects' values now.
	stacks: { [Effect]: number },
	buffs: { Buff },
	empowered: { Empower },
	-- Effects its next attack that lands also has (Charge).
	charges: { { Effect } },
	-- Effects its next few attacks that land each have (a Charge with `attacks`), by the Charge.
	encores: { [Effect]: number },
	-- The blocks firing on the attack under way (beforeAttack picks them, afterAttack runs them), and
	-- on the hit under way (beforeHit, afterHit).
	attackBlocks: { number },
	hitBlocks: { number },
	lastTarget: Fighter?,
	-- Enemies it hit this wave (firstHit, Kill by "Hit").
	hitTargets: { [Fighter]: boolean },
	-- Seconds: since it was last hit, since its own ultimate, since the wave started.
	unhit: number,
	sinceUltimate: number,
	waveTime: number,
	-- A Revive under way: seconds left, the HP share it comes back with, its block.
	revive: { timer: number, share: number, block: number }?,
	-- The effects of the stone glowing this wave (Stones).
	stone: { Effect }?,
	-- What its "Always" blocks without conditions say (setup reads them once).
	immune: { [StatusEffect]: boolean },
	immuneDebuffs: boolean,
	shieldReflect: number,
	firstHitAt: number?,
	holdScale: { [StatusEffect]: number },
	shieldPower: number,
	ultimateCrits: boolean,
	pick: ("LeastHp" | "MostHp")?,
	untargetable: boolean,
	-- Execute: the HP share below which an enemy it hits falls (0 for none), and the name the screen
	-- says when it does.
	execute: number,
	executeName: string?,
	-- DespairStops: while it stands, Despair stops enemy specials.
	despairStops: boolean,
	-- TakeShare: the share of the damage of enemies' hits on the other heroes it takes.
	takeShare: number,
	-- Whether a block of its goes by a link, and the hero (by id) the screen last saw it linked to.
	links: boolean,
	linkedId: number?,
	-- Reload: the shots fired since the last one, and the seconds left of the one going on (0: none).
	clip: { effect: Effect, shots: number, left: number }?,
	-- Late: how many seconds late damage reaches it, and what's on its way.
	late: number,
	blows: { Blow },
	-- Saw: the enemy it's stuck in, and the seconds to its next cut.
	saw: { effect: Effect, target: Fighter?, timer: number }?,
	-- RunHot: whether the fire burns, and the seconds to the next bit of HP while it's out.
	fire: { effect: Effect, hot: boolean, timer: number }?,
	-- Missile: the ones in the air: the seconds left, the enemy it comes down on once it has picked one,
	-- and whether an ultimate called it (delayedBlast.calls): then it lands with that.
	missiles: { { power: number, left: number, target: Fighter?, called: boolean? } },
	-- Dose: the effect, and the doses that found no enemy left to pass to.
	dose: Effect?,
	doses: number,
	-- ShareCrit: the share of each other hero's crit chance every hero gets while it stands.
	shareCrit: number,
	-- Dynamo: its turns so far, the step the screen shows, and whether it's discharging right now.
	dynamo: { effect: Effect, turns: number, shown: number, busy: boolean }?,
	-- HitCap: the most one hit can take, as a share of its max HP (1: no limit).
	hitCap: number,
	-- Bow: how enemies bow to it. Focus: the effect, and the enemies beyond the first the screen last saw
	-- it with. Sunrise: the step the sun is on, and the seconds to the next.
	bow: Effect?,
	focus: { effect: Effect, shown: number? }?,
	sun: { effect: Effect, step: number, timer: number }?,
	-- Face: the hero whose face it wears this wave, and that one's class.
	face: { effect: Effect, hero: Fighter?, role: string? }?,
	-- Splinter: how many of its splinters are in the ground.
	splinters: { effect: Effect, count: number }?,
	-- Feather: its feathers in each enemy, and those that found no other enemy in place yet.
	feathers: { effect: Effect, stuck: { [Fighter]: number }, loose: number }?,
	-- MadeOf: the enemy it's made of.
	madeOf: { effect: Effect, target: Fighter? }?,
	-- Promote. Spoiler: the enemy it named. Tools: the tool the screen last saw (TOOLS). Misery. Grudge: the
	-- enemy that asked. Faith: the effect and its block (while that hasn't fired, every hero hits harder).
	promote: Effect?,
	spoiler: { effect: Effect, target: Fighter? }?,
	-- Quiet: the seconds since its last ultimate. Hush: the seconds until it can stop the next special.
	-- Trophy: the origins on its wall.
	quiet: { effect: Effect, seconds: number }?,
	hush: { effect: Effect, left: number }?,
	trophies: { effect: Effect, won: { [string]: boolean } }?,
	tools: { effect: Effect, shown: number? }?,
	misery: Effect?,
	grudge: { effect: Effect, target: Fighter? }?,
	faith: { effect: Effect, block: number }?,
	-- Whether the block running now is a gear piece's (its strikes don't execute).
	gearFiring: boolean,
}

-- What a block or effect is about when it fires.
type Context = {
	target: Fighter?,
	attacker: Fighter?,
	specialHit: boolean?,
	ally: Fighter?,
	caster: Fighter?,
	had: { [StatusEffect]: any }?,
}

local PassiveRunner = {}

local api: Api = nil :: any
-- Each battle's clock for the passives' healing (Regen effects and regen auras): seconds until the
-- next heal.
local regenClocks: { [Battle]: number } = setmetatable({}, { __mode = "k" }) :: any

-- BattleSim hands over its functions once, as it loads.
function PassiveRunner.bind(given: Api)
	api = given
end

local function stateOf(fighter: Fighter?): State?
	if fighter == nil or fighter.side ~= "Hero" or fighter.dust then
		return nil
	end
	return fighter.passive
end

local function hpShare(fighter: Fighter): number
	return if fighter.maxHp > 0 then fighter.hp / fighter.maxHp else 0
end

local function isTough(fighter: Fighter): boolean
	if fighter.side ~= "Enemy" then
		return false
	end
	local definition = EnemyDefinitions[fighter.defId]
	return definition ~= nil and (definition.boss == true or definition.elite == true)
end

local function debuffCount(fighter: Fighter): number
	local count = 0
	for effect in fighter.statuses do
		if not StatusEffects.DEFINITIONS[effect :: StatusEffect].buff then
			count += 1
		end
	end
	return count
end

-- The hero `owner` is linked to: the other living hero with the most attack, the first in line on a
-- tie (Quantum Light's Entangled Light).
local function linkedHero(battle: Battle, owner: Fighter): Fighter?
	local chosen: Fighter? = nil
	for _, hero in api.livingHeroes(battle) do
		if hero ~= owner and (chosen == nil or hero.attack > chosen.attack) then
			chosen = hero
		end
	end
	return chosen
end

-- Whether a condition holds for its hero now.
local function holds(battle: Battle, owner: Fighter, state: State, when: Condition?, context: Context): boolean
	if when == nil then
		return true
	end
	local target = context.target
	if when.targetHas then
		if target == nil then
			return false
		end
		local found = false
		for _, effect in when.targetHas do
			if target.statuses[effect] then
				found = true
				break
			end
		end
		if not found then
			return false
		end
	end
	if when.targetDebuffs and (target == nil or debuffCount(target) < when.targetDebuffs) then
		return false
	end
	if when.targetDoses and (target == nil or (target.doses or 0) < when.targetDoses) then
		return false
	end
	if when.targetBelow and (target == nil or hpShare(target) >= when.targetBelow) then
		return false
	end
	if when.targetTough and (target == nil or not isTough(target)) then
		return false
	end
	if when.targetBigger and (target == nil or target.maxHp <= owner.maxHp) then
		return false
	end
	if when.firstHit and (target == nil or state.hitTargets[target]) then
		return false
	end
	if when.targetBusy then
		-- Who the enemy goes for right now, dash or not (a Taunt counts).
		local prey = if target and target.alive then api.nearestOpponent(battle, target) else nil
		if prey == nil or prey == owner then
			return false
		end
	end
	if when.selfAbove and hpShare(owner) <= when.selfAbove then
		return false
	end
	if when.selfBelow and hpShare(owner) >= when.selfBelow then
		return false
	end
	if when.selfHas then
		local found = false
		for _, effect in when.selfHas do
			if owner.statuses[effect] then
				found = true
				break
			end
		end
		if not found then
			return false
		end
	end
	if when.selfLacks then
		for _, effect in when.selfLacks do
			if owner.statuses[effect] then
				return false
			end
		end
	end
	if when.specialHit and not context.specialHit then
		return false
	end
	if when.attackerRanged and not (context.attacker and context.attacker.ranged) then
		return false
	end
	if when.ownStatus and when.fallenHad then
		local status = context.had and context.had[when.fallenHad]
		if not status or status.source ~= owner then
			return false
		end
	end
	if when.fallenHad and not (context.had and context.had[when.fallenHad]) then
		return false
	end
	if when.madeOf and (target == nil or state.madeOf == nil or state.madeOf.target ~= target) then
		return false
	end
	if
		when.afterFirstHit
		and (not state.firstHitAt or state.waveTime - state.firstHitAt + TIMER_DONE >= when.afterFirstHit)
	then
		return false
	end
	if when.afterUltimate and state.sinceUltimate > when.afterUltimate then
		return false
	end
	if when.waveTime and state.waveTime > when.waveTime then
		return false
	end
	if when.chance and battle.rng:NextNumber() >= when.chance then
		return false
	end
	return true
end

-- Living enemies in place, front to back.
local function enemiesFrontToBack(battle: Battle): { Fighter }
	local enemies = api.enemiesInReach(battle)
	table.sort(enemies, function(a, b)
		return a.homeX < b.homeX
	end)
	return enemies
end

local function randomOf(battle: Battle, list: { Fighter }): Fighter?
	if #list == 0 then
		return nil
	end
	return list[battle.rng:NextInteger(1, #list)]
end

-- Of `list`, the one `better` picks over all others.
local function best(list: { Fighter }, better: (Fighter, Fighter) -> boolean): Fighter?
	local chosen: Fighter? = nil
	for _, fighter in list do
		if chosen == nil or better(fighter, chosen) then
			chosen = fighter
		end
	end
	return chosen
end

-- The enemy in place with the most HP, of those it can reach (a rival in a duel can be out of reach).
local function richestInReach(battle: Battle): Fighter?
	local reachable = {}
	for _, enemy in enemiesFrontToBack(battle) do
		if not enemy.sanctuary and not enemy.dust then
			table.insert(reachable, enemy)
		end
	end
	return best(reachable, function(a, b)
		return a.hp > b.hp
	end)
end

local function leastHpHero(battle: Battle): Fighter?
	return best(api.livingHeroes(battle), function(a, b)
		return hpShare(a) < hpShare(b)
	end)
end

local function strongestHero(battle: Battle): Fighter?
	return best(api.livingHeroes(battle), function(a, b)
		return a.attack > b.attack
	end)
end

-- The enemies a Strike goes to.
local function strikeTargets(battle: Battle, to: Passives.Who, context: Context): { Fighter }
	local enemies = enemiesFrontToBack(battle)
	local target = context.target
	local function others(): { Fighter }
		local list = {}
		for _, enemy in enemies do
			if enemy ~= target then
				table.insert(list, enemy)
			end
		end
		return list
	end
	if to == "Target" then
		return if target and target.alive then { target } else {}
	elseif to == "AllInPlace" then
		return enemies
	elseif to == "OthersInPlace" then
		return others()
	elseif to == "Behind" then
		if target == nil then
			return {}
		end
		for _, enemy in enemies do
			if enemy ~= target and enemy.homeX > target.homeX then
				return { enemy }
			end
		end
		return {}
	elseif to == "Second" or to == "SecondOrTarget" then
		if target == nil then
			return {}
		end
		local nearest = best(others(), function(a, b)
			return math.abs(a.x - target.x) < math.abs(b.x - target.x)
		end)
		if not nearest and to == "SecondOrTarget" and target.alive then
			return { target }
		end
		return if nearest then { nearest } else {}
	elseif to == "TwoNear" then
		if not target then
			return {}
		end
		local list = others()
		table.sort(list, function(a, b)
			local da, db = math.abs(a.x - target.x), math.abs(b.x - target.x)
			return if da == db then a.id < b.id else da < db
		end)
		return { table.unpack(list, 1, math.min(2, #list)) }
	elseif to == "Near" then
		if target == nil then
			return {}
		end
		local list = {}
		for _, enemy in others() do
			if math.abs(enemy.x - target.x) <= NEAR_REACH then
				table.insert(list, enemy)
			end
		end
		return list
	elseif to == "Random" then
		local chosen = randomOf(battle, enemies)
		return if chosen then { chosen } else {}
	elseif to == "RandomOther" then
		local chosen = randomOf(battle, others())
		return if chosen then { chosen } else {}
	elseif to == "LeastHp" or to == "MostHp" then
		local chosen = best(enemies, function(a, b)
			return if to == "LeastHp" then a.hp < b.hp else a.hp > b.hp
		end)
		return if chosen then { chosen } else {}
	elseif to == "Front" then
		return if #enemies > 0 then { enemies[1] } else {}
	elseif to == "Back" then
		return if #enemies > 0 then { enemies[#enemies] } else {}
	elseif to == "AllBehind" then
		if target == nil then
			return {}
		end
		local list = {}
		for _, enemy in enemies do
			if enemy ~= target and enemy.homeX > target.homeX then
				table.insert(list, enemy)
			end
		end
		return list
	elseif to == "Attacker" then
		local attacker = context.attacker
		return if attacker and attacker.alive then { attacker } else {}
	elseif to == "AllEnemies" then
		-- Every enemy on the screen, also those still walking in, front to back by place.
		local list = {}
		for _, fighter in battle.fighters do
			if fighter.side == "Enemy" and fighter.alive and fighter.x <= BattleConfig.ARENA_WIDTH then
				table.insert(list, fighter)
			end
		end
		table.sort(list, function(a, b)
			return a.homeX < b.homeX
		end)
		return list
	end
	return {}
end

-- The fighters a Status, Heal, Energy or Cleanse goes to.
local function receivers(battle: Battle, owner: Fighter, to: Passives.Who, context: Context): { Fighter }
	local function one(fighter: Fighter?): { Fighter }
		return if fighter and fighter.alive then { fighter } else {}
	end
	if to == "Self" then
		return one(owner)
	elseif to == "Target" then
		return one(context.target)
	elseif to == "Team" then
		return api.livingHeroes(battle)
	elseif to == "Others" or to == "NotCaster" then
		local skip = if to == "Others" then owner else context.caster
		local list = {}
		for _, hero in api.livingHeroes(battle) do
			if hero ~= skip then
				table.insert(list, hero)
			end
		end
		return list
	elseif to == "Pair" then
		-- The owner and its team-up partner, whichever of them stand.
		local list = {}
		for _, hero in api.livingHeroes(battle) do
			if hero == owner or (owner.teamUp ~= nil and hero.teamUp == owner.teamUp) then
				table.insert(list, hero)
			end
		end
		return list
	elseif to == "LeastHpHero" then
		return one(leastHpHero(battle))
	elseif to == "Strongest" then
		return one(strongestHero(battle))
	elseif to == "Linked" then
		return one(linkedHero(battle, owner))
	elseif to == "Ally" then
		return one(context.ally)
	elseif to == "Attacker" then
		return one(context.attacker)
	elseif to == "Caster" then
		return one(context.caster)
	elseif to == "RandomEnemy" then
		return one(randomOf(battle, api.enemiesInReach(battle)))
	elseif to == "AllEnemies" then
		local list = {}
		for _, fighter in battle.fighters do
			if fighter.side == "Enemy" and fighter.alive then
				table.insert(list, fighter)
			end
		end
		return list
	end
	-- The Strike's enemies (the one with the most HP, every enemy in place...).
	return strikeTargets(battle, to, context)
end

local function heal(fighter: Fighter, amount: number, events: Events)
	if not fighter.alive or fighter.hp >= fighter.maxHp or not api.canHeal(fighter) then
		return
	end
	fighter.hp = math.min(fighter.maxHp, fighter.hp + math.max(1, math.round(amount * api.healScale(fighter))))
	api.emit(events, { kind = "Heal", id = fighter.id, hp = fighter.hp, revived = false, x = fighter.x })
end

-- The screen says the hero's passive (or `text`, a stone's name) over it.
local function announce(owner: Fighter, events: Events, text: string?)
	api.emit(events, { kind = "Passive", id = owner.id, text = text })
end

-- Whether a firing block says so on the screen: its `loud`, or by its trigger (rare triggers do;
-- each-attack, each-hit and quick ones don't).
local function isLoud(block: Block): boolean
	if block.loud ~= nil then
		return block.loud
	end
	local on = block.on
	if on == "Attack" then
		return block.first == true or (block.every or 1) >= 3
	elseif on == "Hit" then
		return (block.every or 1) >= 3 or block.once ~= nil
	elseif on == "Timer" then
		return (block.seconds or 0) >= 5
	end
	return on == "HpBelow"
		or on == "AllyBelow"
		or on == "WaveStart"
		or on == "Dodge"
		or on == "WouldFall"
		or on == "Fall"
		or on == "Revived"
end

-- A ward removes a limited number. A full team cleanse removes all debuffs.
function PassiveRunner.cleanse(fighter: Fighter, events: Events, count: number?)
	local left = count or #StatusEffects.ORDER
	for _, status in StatusEffects.ORDER do
		if left <= 0 then
			break
		end
		if fighter.statuses[status] and not StatusEffects.DEFINITIONS[status].buff then
			api.endStatus(fighter, status, events)
			left -= 1
		end
	end
end

-- Ultimate and passive curses draw from the same pool on the battle RNG.
function PassiveRunner.curse(
	battle: Battle,
	owner: Fighter,
	target: Fighter,
	pool: { Passives.CurseOption },
	seconds: number?,
	events: Events
)
	if not target.alive or #pool == 0 then
		return
	end
	local option = pool[battle.rng:NextInteger(1, #pool)]
	api.applyStatus(target, option.effect, events, { seconds = seconds, strength = option.strength, source = owner })
end

-- `count` doses for the enemy (Dose), and what each takes off its damage.
local function giveDoses(owner: Fighter, target: Fighter, effect: Effect, count: number, events: Events)
	local before = target.doses or 0
	local doses = math.min(effect.count or 1, before + count)
	if not target.alive or doses <= before then
		return
	end
	target.doses = doses
	target.doseCut = effect.value or 0
	api.emit(events, { kind = "FighterProc", source = owner.id, target = target.id, cue = "Dose", count = doses })
end

-- The next enemy of the line in place once `fallen` is gone: the nearest one behind it, or if it was the last
-- the nearest in front.
local function nextInLine(battle: Battle, fallen: Fighter): Fighter?
	local ahead: Fighter? = nil
	for _, enemy in enemiesFrontToBack(battle) do
		if enemy ~= fallen and enemy.alive and not enemy.sanctuary and not enemy.dust then
			if enemy.homeX > fallen.homeX then
				return enemy
			end
			ahead = enemy
		end
	end
	return ahead
end

-- Every feather that moved on flies into `enemy` in one hit, and stays in it (Next of Kin).
local function moveFeathers(battle: Battle, hero: Fighter, state: State, enemy: Fighter, from: Fighter?, events: Events)
	local feathers = state.feathers
	if feathers == nil or feathers.loose <= 0 then
		return
	end
	local count = feathers.loose
	feathers.loose = 0
	-- (Before the hit: if it fells this one too, they all go on.)
	feathers.stuck[enemy] = math.min(feathers.effect.count or 1, (feathers.stuck[enemy] or 0) + count)
	api.emit(events, {
		kind = "FighterProc",
		source = hero.id,
		target = enemy.id,
		cue = "NextOfKin",
		count = count,
		origin = if from then from.id else nil,
	})
	api.strike(battle, hero, enemy, count * (feathers.effect.power or 0), events)
end

-- A splinter is on its way (Splinter): what it hits breaks no new one off, or two of them in a duel would go on
-- until one falls.
local splintering = false

-- Carries out effects (the ones that act now: Mods and the always-on kinds are read by the queries
-- below instead). `onEffect`, if given, runs before each effect that acts, with its number in the
-- list (a gear ability marks its steps with it for its scene).
local function run(
	battle: Battle,
	owner: Fighter,
	state: State,
	effects: { Effect },
	context: Context,
	events: Events,
	onEffect: ((index: number) -> ())?
)
	-- The enemies the last Strike hit ("Struck": Hellene's wound goes on the enemy her blade hit,
	-- even if the blade changed which enemy has the least HP).
	local struck: { Fighter } = {}
	for index, effect in effects do
		if not holds(battle, owner, state, effect.when, context) then
			continue
		end
		if onEffect then
			onEffect(index)
		end
		local kind = effect.kind
		if effect.cue and not STRIKE_CUES[effect.cue] and not OWN_CUES[effect.cue] then
			local recipient = if effect.to == "Struck"
				then struck[1]
				else context.ally or context.target or context.attacker or owner
			if recipient then
				api.emit(events, { kind = "FighterProc", source = owner.id, target = recipient.id, cue = effect.cue })
			end
		end
		if kind == "Grow" then
			api.grow(owner, effect.value or 0, effect.max or 0, events)
		elseif kind == "MirageGuard" then
			local recipient = leastHpHero(battle)
			if recipient then
				recipient.mirageGuard = owner
				api.emit(
					events,
					{ kind = "FighterProc", source = owner.id, target = recipient.id, cue = "MirageGuard" }
				)
			end
		elseif kind == "Duck" then
			owner.mirageGuard = owner
		elseif kind == "Shelter" then
			local ally = context.ally
			if ally and ally.alive then
				ally.shelter = { by = owner, remaining = effect.seconds or 0, less = effect.value or 0 }
				api.emit(events, { kind = "FighterProc", source = owner.id, target = ally.id, cue = "Shelter" })
			end
		elseif kind == "AllyDodge" then
			if context.ally then
				PassiveRunner.buff(context.ally, "dodge", effect.value or 0, effect.seconds or 0)
			end
		elseif kind == "BounceBack" or kind == "MirrorSigil" then
			-- All allies share exactly one interception per caster per wave.
			local ward = { owner = owner, spent = false, share = effect.value }
			for _, ally in battle.fighters do
				if ally.side == "Hero" then
					if kind == "BounceBack" then
						ally.bounceBack = ward
					else
						ally.mirrorSigil = ward
					end
				end
			end
		elseif kind == "Wildfire" then
			local line = api.enemiesInReach(battle)
			table.sort(line, function(a, b)
				return a.homeX < b.homeX
			end)
			-- Walk backwards so a new flame never spreads again on the same tick.
			for i = #line, 2, -1 do
				if line[i - 1].statuses.Burn then
					api.applyStatus(
						line[i],
						"Burn",
						events,
						{ source = owner, seconds = effect.seconds, strength = effect.strength }
					)
					api.emit(events, {
						kind = "FighterProc",
						source = owner.id,
						target = line[i].id,
						cue = "Wildfire",
						origin = line[i - 1].id,
					})
				end
			end
		elseif kind == "StormFront" then
			local enemy = randomOf(battle, strikeTargets(battle, "AllEnemies", context))
			if enemy then
				api.emit(events, { kind = "FighterProc", source = owner.id, target = enemy.id, cue = "StormFront" })
				api.strike(battle, owner, enemy, effect.power or 0, events)
			end
		elseif kind == "Foresight" then
			local first: Fighter? = nil
			for _, enemy in api.enemiesInReach(battle) do
				local def = EnemyDefinitions[enemy.defId]
				if def and def.special and (not first or enemy.specialTimer < first.specialTimer) then
					first = enemy
				end
			end
			if first then
				first.specialTimer += effect.seconds or 0
				api.emit(events, { kind = "FighterProc", source = owner.id, target = first.id, cue = "Foresight" })
			end
		elseif kind == "JetDodge" then
			state.jetReady = true
		elseif kind == "Mark" then
			local target = context.target
			if target and target.alive then
				target.bifrost = effect.value
				api.emit(events, { kind = "FighterProc", source = owner.id, target = target.id, cue = "Mark" })
			end
		elseif kind == "Strike" then
			struck = {}
			for _, enemy in strikeTargets(battle, effect.to or "Target", context) do
				if owner.alive then
					if effect.cue and STRIKE_CUES[effect.cue] then
						api.emit(events, {
							kind = "FighterProc",
							source = owner.id,
							target = enemy.id,
							cue = effect.cue,
							origin = if context.target then context.target.id else nil,
						})
					end
					api.strike(battle, owner, enemy, effect.power or 0, events)
					table.insert(struck, enemy)
				end
			end
		elseif kind == "Delay" then
			-- A pillar locks its target at cast time. Area hits pick whoever is there on impact.
			local target = if effect.to then strikeTargets(battle, effect.to, context)[1] else nil
			table.insert(
				state.delayed,
				{ remaining = effect.seconds or 0, effects = effect.effects or {}, target = target }
			)
		elseif kind == "BreakShield" then
			for _, enemy in strikeTargets(battle, effect.to or "AllEnemies", context) do
				api.endStatus(enemy, "Shield", events)
			end
		elseif kind == "Hide" then
			state.hiddenUntil = battle.elapsed + (effect.seconds or 0)
		elseif kind == "SpendHp" then
			local floor = math.ceil(owner.maxHp * (effect.value or 0))
			local cost = math.min(owner.hp - floor, math.round(owner.maxHp * (effect.share or 0)))
			if cost > 0 then
				owner.hp -= cost
				api.emit(events, { kind = "HpCost", id = owner.id, hp = owner.hp, damage = cost })
				PassiveRunner.hurt(battle, owner, events)
			end
		elseif kind == "Overheat" then
			state.heat += effect.value or 0
			if state.heat + TIMER_DONE >= (effect.max or 0) then
				state.vent = { remaining = effect.seconds or 0, power = effect.power or 0, target = context.target }
			end
		elseif kind == "Stars" then
			-- Infinity Edge marks the enemy, so swapping targets preserves each constellation.
			local target = context.target
			if target and target.alive then
				local count = (target.gearStars or 0) + 1
				local burst = count >= (effect.count or 4)
				target.gearStars = if burst then 0 else count
				api.emit(events, { kind = "Stars", id = target.id, count = target.gearStars })
				if burst and owner.alive then
					api.strike(battle, owner, target, effect.power or 0, events)
				end
			end
		elseif kind == "Titan" then
			owner.titan = { timer = effect.seconds or 0, power = effect.power or 0 }
			api.emit(events, { kind = "Grow", id = owner.id, scale = WorldBossConfig.TITAN_SCALE })
		elseif kind == "Status" then
			local status = effect.effect :: StatusEffect
			local list = if effect.to == "Struck" then {} else receivers(battle, owner, effect.to or "Target", context)
			if effect.to == "Struck" then
				for _, enemy in struck do
					if enemy.alive then
						table.insert(list, enemy)
					end
				end
			end
			for _, fighter in list do
				if
					effect.cue == "Herald"
					or effect.cue == "TimeSlip"
					or effect.cue == "DroneMark"
					or effect.cue == "ThreatLock"
					or effect.cue == "Soothe"
					or effect.cue == "TakeIn"
					or effect.cue == "LetOut"
				then
					api.emit(events, { kind = "FighterProc", source = owner.id, target = fighter.id, cue = effect.cue })
				end
				local applied = api.applyStatus(
					fighter,
					status,
					events,
					{ seconds = effect.seconds, strength = effect.strength, source = owner }
				)
				if applied and effect.size then
					local seconds = effect.seconds or StatusEffects.DEFINITIONS[status].seconds
					api.resize(fighter, status, effect.size, seconds, events)
				end
				if applied and effect.wake then
					fighter.statuses[status].wake =
						{ owner = owner, strength = effect.wake.strength, seconds = effect.wake.seconds }
				end
			end
		elseif kind == "Heal" then
			for _, fighter in receivers(battle, owner, effect.to or "Self", context) do
				heal(fighter, fighter.maxHp * (effect.share or 0), events)
			end
		elseif kind == "Energy" then
			for _, fighter in receivers(battle, owner, effect.to or "Self", context) do
				api.gainEnergy(fighter, effect.amount or 0, events)
			end
		elseif kind == "Stack" then
			local value = effect.value or 0
			local total = (state.stacks[effect] or 0) + value
			-- A negative stack (less damage taken) runs down to its max.
			state.stacks[effect] = if value < 0
				then math.max(effect.max or -math.huge, total)
				else math.min(effect.max or math.huge, total)
		elseif kind == "Buff" then
			table.insert(
				state.buffs,
				{ stat = effect.stat :: Passives.Stat, value = effect.value or 0, timer = effect.seconds or 0 }
			)
		elseif kind == "Afterimage" then
			-- A fresh copy replaces the old one. Never bank multiple dodges.
			if not state.afterimage then
				state.afterimage = true
				api.emit(events, { kind = "Afterimage", id = owner.id, active = true, decoy = effect.decoy })
			end
		elseif kind == "Empower" then
			local to = effect.to or "Self"
			for _, fighter in receivers(battle, owner, to, context) do
				PassiveRunner.empower(fighter, effect.attacks or 1, effect.value or 0, effect, effect.refresh)
				if to ~= "Self" and effect.cue then
					api.emit(events, { kind = "FighterProc", source = owner.id, target = fighter.id, cue = effect.cue })
				end
			end
		elseif kind == "Charge" then
			local charge = effect.effects or {}
			if (effect.attacks or 1) > 1 then
				state.encores[effect] = effect.attacks
			elseif not effect.refresh or not table.find(state.charges, charge) then
				table.insert(state.charges, charge)
			end
		elseif kind == "Trim" then
			local target = context.target
			local most = effect.max or 0
			local cut = if target then target.trim or 0 else most
			if target and target.alive and cut < most then
				target.trim = math.min(most, cut + (effect.value or 0))
				api.emit(events, {
					kind = "FighterProc",
					source = owner.id,
					target = target.id,
					cue = "Trim",
					count = math.round(target.trim * 100),
				})
			end
		elseif kind == "Chill" then
			local target = context.target
			if target and target.alive then
				local count = (target.chills or 0) + 1
				local full = count >= (effect.count or 1)
				target.chills = if full then 0 else count
				api.emit(
					events,
					{ kind = "FighterProc", source = owner.id, target = target.id, cue = "Chill", count = count }
				)
				if full and api.isBoss(target) then
					api.strike(battle, owner, target, effect.power or 0, events)
				elseif full then
					api.applyStatus(target, "Freeze", events, { seconds = effect.seconds, source = owner })
				end
			end
		elseif kind == "Hinder" then
			-- Like a hold a boss resists: never more than one full cooldown away.
			local target = context.target
			local def = if target and target.alive then EnemyDefinitions[target.defId] else nil
			local special = if def then def.special else nil
			if target and special then
				local cooldown = if target.emperor then target.emperor.cooldown else special.cooldown
				target.specialTimer =
					math.max(target.specialTimer, math.min(target.specialTimer + (effect.seconds or 0), cooldown))
				api.emit(events, { kind = "FighterProc", source = owner.id, target = target.id, cue = "Tug" })
			end
		elseif kind == "Payout" then
			local fallen = context.target
			local taken = if fallen and fallen.takenFrom then fallen.takenFrom[owner.id] else nil
			local amount = math.round((taken or 0) * (effect.share or 0)) + (owner.unpaid or 0)
			owner.unpaid = nil
			if amount > 0 then
				local richest = richestInReach(battle)
				if richest then
					api.payOut(battle, owner, fallen, richest, amount, events)
				else
					owner.unpaid = amount
				end
			end
		elseif kind == "Missile" then
			local seconds = effect.seconds or 0
			table.insert(state.missiles, { power = effect.power or 0, left = seconds })
			if seconds >= MISSILE_SHOWN then
				api.emit(events, { kind = "FighterProc", source = owner.id, target = owner.id, cue = "MissileUp" })
			end
		elseif kind == "Dose" then
			local target = context.attacker
			if target then
				giveDoses(owner, target, effect, 1, events)
			end
		elseif kind == "Playback" then
			local hardest = battle.records[1]
			local richest = richestInReach(battle)
			if hardest and richest then
				local amount = math.round(math.min(hardest, (effect.value or 0) * owner.attack))
				local share = effect.share
				local others = if share then enemiesFrontToBack(battle) else {}
				api.payOut(battle, owner, owner, richest, amount, events, "Playback")
				for _, enemy in others do
					if enemy ~= richest and enemy.alive and not enemy.sanctuary and not enemy.dust then
						local part = math.max(1, math.round(amount * (share or 0)))
						api.payOut(battle, owner, owner, enemy, part, events, "BSide")
					end
				end
			end
		elseif kind == "Forget" then
			local total = 0
			for _, blow in state.blows do
				total += blow.damage
			end
			if total > 0 then
				table.clear(state.blows)
				api.emit(events, {
					kind = "FighterProc",
					source = owner.id,
					target = owner.id,
					cue = "LateGone",
					count = total,
				})
				run(battle, owner, state, effect.effects or {}, context, events)
			end
		elseif kind == "CarryOver" then
			local fallen = context.target
			local left = if fallen then fallen.overkill or 0 else 0
			if fallen and left > 0 then
				local next = nextInLine(battle, fallen)
				if next then
					api.payOut(battle, owner, fallen, next, left, events, "CarriedAway")
				end
			end
		elseif kind == "Splinter" then
			local splinters = state.splinters
			if splinters and owner.alive and not splintering then
				splinters.count = math.min(effect.count or 1, splinters.count + 1)
				local enemy = strikeTargets(battle, "Random", context)[1]
				api.emit(events, {
					kind = "FighterProc",
					source = owner.id,
					target = if enemy then enemy.id else owner.id,
					cue = "Splinter",
					count = splinters.count,
				})
				if enemy then
					splintering = true
					api.strike(battle, owner, enemy, effect.power or 0, events)
					splintering = false
				end
			end
		elseif kind == "Conduct" then
			local count = if state.splinters then state.splinters.count else 0
			local richest = if count > 0 then richestInReach(battle) else nil
			if richest and owner.alive then
				api.emit(events, {
					kind = "FighterProc",
					source = owner.id,
					target = richest.id,
					cue = "Conductor",
					count = count,
				})
				api.strike(battle, owner, richest, count * (effect.power or 0), events)
			end
		elseif kind == "Feather" then
			local feathers = state.feathers
			local target = context.target
			if effect.to == "Front" then
				-- (As the wave starts they are still on their way to their places.)
				target = nil
				for _, enemy in battle.fighters do
					if enemy.side == "Enemy" and enemy.alive and (target == nil or enemy.homeX < target.homeX) then
						target = enemy
					end
				end
			end
			if feathers and target and target.alive then
				local count = math.min(effect.count or 1, (feathers.stuck[target] or 0) + (effect.amount or 1))
				feathers.stuck[target] = count
				api.emit(
					events,
					{ kind = "FighterProc", source = owner.id, target = target.id, cue = "Feather", count = count }
				)
			end
		elseif kind == "Scheme" then
			-- Whoever has its ultimate already keeps it: it neither pays nor gets the money.
			local payers = {}
			local closest: Fighter? = nil
			for _, ally in api.livingHeroes(battle) do
				if ally ~= owner and not ally.idle and ally.energy < BattleConfig.ENERGY_MAX then
					table.insert(payers, ally)
					if closest == nil or ally.energy > closest.energy then
						closest = ally
					end
				end
			end
			if closest then
				for _, ally in payers do
					ally.energy = math.max(0, ally.energy - (effect.amount or 0))
					api.emit(events, { kind = "Energy", id = ally.id, energy = math.floor(ally.energy) })
				end
				api.emit(events, { kind = "FighterProc", source = owner.id, target = closest.id, cue = "Payday" })
				api.gainEnergy(closest, effect.value or 0, events)
				if effect.strength then
					PassiveRunner.buff(closest, "damage", effect.strength, effect.seconds or 0)
				end
			end
		elseif kind == "Feed" then
			local hungry = leastHpHero(battle)
			if hungry == nil or hungry.hp >= hungry.maxHp then
				hungry = strongestHero(battle)
			end
			if hungry then
				api.emit(events, { kind = "FighterProc", source = owner.id, target = hungry.id, cue = "OrderUp" })
				heal(hungry, hungry.maxHp * (effect.share or 0), events)
				api.applyStatus(
					hungry,
					"Might",
					events,
					{ seconds = effect.seconds, strength = effect.strength, source = owner }
				)
			end
		elseif kind == "Curse" then
			-- A Dodge's context has no target: its curse goes on the attacker. With "Struck", each enemy
			-- the Strike before it hit rolls its own (The Prime Genome's Helix Curse).
			local targets: { Fighter } = {}
			if effect.to == "Struck" then
				targets = struck
			else
				local target = if effect.to == "Attacker" then context.attacker else context.target
				if target then
					targets = { target }
				end
			end
			for _, target in targets do
				if effect.pool then
					PassiveRunner.curse(battle, owner, target, effect.pool, effect.seconds, events)
				end
			end
		elseif kind == "Cleanse" then
			for _, fighter in receivers(battle, owner, effect.to or "Self", context) do
				if effect.cue and OWN_CUES[effect.cue] and debuffCount(fighter) > 0 then
					api.emit(events, { kind = "FighterProc", source = owner.id, target = fighter.id, cue = effect.cue })
				end
				PassiveRunner.cleanse(fighter, events, effect.count or 1)
			end
		end
	end
end

-- The name the screen says for a block: a gear piece's passive's, or nil for the hero's own.
local function blockName(state: State, block: Block): string?
	local index = table.find(state.blocks, block)
	return if index then state.names[index] else nil
end

-- The options of `block` that can still do something: not the Stacks that are at their most.
local function openOptions(state: State, block: Block): { Passives.Option }
	local open = {}
	for _, option in block.options or {} do
		local room = false
		for _, effect in option.effects do
			local most = effect.max or math.huge
			local now = state.stacks[effect] or 0
			room = room or effect.kind ~= "Stack" or math.abs(now) < math.abs(most) - TIMER_DONE
		end
		if room then
			table.insert(open, option)
		end
	end
	return open
end

-- A block fires: its effects, and its name on the screen if it's loud.
local function fire(battle: Battle, owner: Fighter, state: State, block: Block, context: Context, events: Events)
	local name = blockName(state, block)
	local option: Passives.Option? = nil
	local options = block.options
	if options and #options > 0 then
		local per = state.per[table.find(state.blocks, block) or 0]
		local index = 1
		if block.inTurn and per then
			index = per.turns % #options + 1
			per.turns += 1
		else
			options = openOptions(state, block)
			if #options == 0 then
				return
			end
			index = battle.rng:NextInteger(1, #options)
		end
		option = options[index]
	end
	if isLoud(block) then
		announce(owner, events, if option then option.name else block.label or name)
	end
	local before = state.gearFiring
	state.gearFiring = name ~= nil
	if option then
		run(battle, owner, state, option.effects, context, events)
	end
	run(battle, owner, state, block.effects, context, events)
	state.gearFiring = before
end

-- The value of a Mod (scaling with seconds unhit or HP missing, up to its max).
local function modValue(owner: Fighter, state: State, effect: Effect, target: Fighter?): number
	local value = effect.value or 0
	local scaling = effect.scaling
	if scaling == "Unhit" then
		value *= math.floor(state.unhit)
	elseif scaling == "Debuffs" then
		value *= if target then math.min(effect.count or 0, debuffCount(target)) else 0
	elseif scaling == "MissingSteps" then
		value *= math.floor((1 - hpShare(owner)) / (effect.share or 1) + TIMER_DONE)
	elseif scaling == "MissingHp" then
		value *= 1 - hpShare(owner)
	end
	if effect.max then
		value = if effect.max < 0 then math.max(value, effect.max) else math.min(value, effect.max)
	end
	return value
end

-- The enemies in place beyond the first, for a Focus.
local function crowd(battle: Battle): number
	return math.max(0, #api.enemiesInReach(battle) - 1)
end

-- The hero's own change to `stat` now: its Focus, its "Always" Mods whose conditions hold, its Buffs and its
-- own Stacks.
local function ownChange(battle: Battle, owner: Fighter, state: State, stat: Passives.Stat, context: Context): number
	local total = 0
	for _, block in state.blocks do
		if block.on ~= "Always" then
			continue
		end
		local blockHolds: boolean? = nil
		for _, effect in block.effects do
			if effect.kind == "Mod" and effect.stat == stat then
				if blockHolds == nil then
					blockHolds = holds(battle, owner, state, block.when, context)
				end
				if blockHolds and holds(battle, owner, state, effect.when, context) then
					total += modValue(owner, state, effect, context.target)
				end
			end
		end
	end
	for _, buff in state.buffs do
		if buff.stat == stat then
			total += buff.value
		end
	end
	local focus = state.focus
	if focus and stat == "damage" then
		total += math.max(0, (focus.effect.value or 0) - (focus.effect.less or 0) * crowd(battle))
	end
	local face = state.face
	if face and face.role then
		local value = (face.effect.faces or {})[face.role] or 0
		if stat == "damageTaken" and face.role == "Tank" then
			total -= value
		elseif (stat == "damage" and face.role == "Fighter") or (stat == "attackSpeed" and face.role == "Range") then
			total += value
		end
	end
	local grudge = state.grudge
	if grudge and stat == "damage" and context.target and context.target == grudge.target then
		total += grudge.effect.value or 0
	end
	local tools = state.tools
	if tools and stat == "damageTaken" and hpShare(owner) < 0.5 then
		total -= tools.effect.share or 0
	elseif tools and stat == "damage" and #api.enemiesInReach(battle) == 1 then
		total += tools.effect.value or 0
	end
	local madeOf = state.madeOf
	if madeOf and stat == "damageTaken" and context.attacker and context.attacker == madeOf.target then
		total -= (if api.isBoss(context.attacker) then madeOf.effect.share else madeOf.effect.value) or 0
	end
	local clip = state.clip
	if clip and clip.left > 0 and stat == "damageTaken" then
		total -= clip.effect.share or 0
	elseif clip and clip.left <= 0 and stat == "attackSpeed" then
		total += clip.effect.value or 0
	end
	for effect, value in state.stacks do
		-- A Target stack counts only on the enemy it was built on (Corve Glavius). A stat that isn't
		-- against anyone (attack speed: Hunter Rifle) counts it until the hero changes targets.
		local onTarget = effect.scope ~= "Target"
			or context.target == state.lastTarget
			or (stat ~= "damage" and context.target == nil)
		if effect.stat == stat and not effect.team and onTarget then
			total += value
		end
	end
	return total
end

-- The hero's own passive's change to `stat` (0 without a passive).
local function ownOf(battle: Battle, fighter: Fighter, stat: Passives.Stat, context: Context): number
	local state = stateOf(fighter)
	return if state then ownChange(battle, fighter, state, stat, context) else 0
end

-- Whether an aura of `owner` reaches `subject` (a hero).
local function auraReaches(battle: Battle, owner: Fighter, effect: Effect, subject: Fighter): boolean
	local to = effect.to or "Team"
	if to == "LeastHpHero" then
		return leastHpHero(battle) == subject
	elseif to == "Linked" then
		return linkedHero(battle, owner) == subject
	elseif to == "Below" then
		return hpShare(subject) < (effect.share or 0)
	end
	return true
end

-- What one aura of `hero` adds to `stat` for `subject` (0 if it isn't that stat or doesn't reach).
local function auraValue(
	battle: Battle,
	hero: Fighter,
	state: State,
	effect: Effect,
	stat: Passives.Stat,
	subject: Fighter,
	forHeroes: boolean,
	context: Context
): number
	if
		effect.kind == "Aura"
		and effect.stat == stat
		and (not forHeroes or auraReaches(battle, hero, effect, subject))
		and holds(battle, hero, state, effect.when, context)
	then
		return effect.value or 0
	end
	return 0
end

-- What every standing hero's auras (and team Stacks, stones and suns) add to `stat` for `subject`.
local function auraChange(battle: Battle, stat: Passives.Stat, subject: Fighter, context: Context): number
	local total = 0
	local forHeroes = stat ~= "enemyDamage" and stat ~= "enemyDamageTaken"
	for _, hero in battle.fighters do
		local state = stateOf(hero)
		if state == nil or not hero.alive then
			continue
		end
		for _, block in state.blocks do
			if block.on == "Always" then
				for _, effect in block.effects do
					total += auraValue(battle, hero, state, effect, stat, subject, forHeroes, context)
				end
			end
		end
		local sun = state.sun
		if sun and stat == "damageTaken" then
			total -= sun.step * (sun.effect.value or 0)
		end
		local faith = state.faith
		if faith and stat == "damage" and not state.per[faith.block].fired then
			total += faith.effect.value or 0
		end
		local spoiler = state.spoiler
		if spoiler and stat == "enemyDamageTaken" and spoiler.target == subject then
			total += spoiler.effect.value or 0
		end
		local trophies = state.trophies
		if trophies and stat == "enemyDamageTaken" and subject.origin and trophies.won[subject.origin] then
			total += trophies.effect.value or 0
		end
		for _, effect in state.stone or {} do
			total += auraValue(battle, hero, state, effect, stat, subject, forHeroes, context)
		end
		if forHeroes then
			for effect, value in state.stacks do
				if effect.team and effect.stat == stat then
					total += value
				end
			end
		end
	end
	return total
end

-- A gear piece the hero wears, for its passive: which piece, and its quality (its grade).
export type Piece = { gearId: string, quality: number }

-- A hero's passive state with these blocks (and for each block from a gear piece, its passive's
-- name), with every counter at its start.
local function newState(blocks: { Block }, names: { [number]: string }): State
	local state: State = {
		blocks = blocks,
		per = {},
		names = names,
		attacks = 0,
		waveAttacks = 0,
		crits = 0,
		hiddenUntil = 0,
		heat = 0,
		delayed = {},
		forcedAttacks = 0,
		afterimage = false,
		hits = 0,
		stacks = {},
		buffs = {},
		empowered = {},
		charges = {},
		encores = {},
		attackBlocks = {},
		hitBlocks = {},
		lastTarget = nil,
		hitTargets = {},
		unhit = 0,
		sinceUltimate = math.huge,
		waveTime = 0,
		revive = nil,
		stone = nil,
		immune = {},
		immuneDebuffs = false,
		shieldReflect = 0,
		holdScale = {},
		shieldPower = 0,
		ultimateCrits = false,
		pick = nil,
		untargetable = false,
		execute = 0,
		executeName = nil,
		despairStops = false,
		takeShare = 0,
		links = false,
		late = 0,
		blows = {},
		missiles = {},
		doses = 0,
		shareCrit = 0,
		hitCap = 1,
		gearFiring = false,
	}
	for index, block in blocks do
		state.per[index] =
			{ fired = false, cooldown = 0, used = 0, timer = block.seconds or 0, allies = {}, turns = 0, kills = 0 }
		state.links = state.links or block.linked == true
	end
	return state
end

-- A worn piece's ability fires (BattleSim: GearDefinitions.Ability): its effects, already at the
-- piece's grade, as the gear's own (its strikes don't execute). It has no target: its Strikes pick
-- theirs (the front enemy, every enemy in place...), and "Struck" is the enemies the Strike before
-- it hit.
function PassiveRunner.ability(battle: Battle, hero: Fighter, effects: { Effect }, events: Events)
	local state = stateOf(hero) or newState({}, {})
	local before = state.gearFiring
	state.gearFiring = true
	-- Each effect's events come after an AbilityStep with its number, so the ability's scene can
	-- show each part where it lands.
	run(battle, hero, state, effects, {}, events, function(index: number)
		api.emit(events, { kind = "AbilityStep", id = hero.id, step = index })
	end)
	state.gearFiring = before
end

-- Sets up the hero's passives as it joins a battle: its own, then each worn piece's at the piece's
-- grade (and with an Origin Boss piece's origin bonus on a hero of its origin, GearStats), with the
-- stats their "Always" blocks give, then its team-up's status effect (TeamUps) if its partner is on
-- the team.
function PassiveRunner.setup(hero: Fighter, pieces: { Piece }?, teamUp: TeamUp?)
	local definition = HeroDefinitions[hero.defId]
	local blocks: { Block } = {}
	local names: { [number]: string } = {}
	local own = if definition then definition.passive else nil
	if own then
		-- An ascended hero fights with its ascended blocks (docs/ASCENSION.md).
		local ownBlocks = if hero.ascended and own.ascended then own.ascended else own.blocks
		table.move(ownBlocks, 1, #ownBlocks, 1, blocks)
	end
	-- The blocks that come with its ultimate (Ultimate.blocks: Wildheart Alpha's claw on each dodge),
	-- as its own.
	local ultimateBlocks = if definition then HeroStats.ultimateOf(hero.defId, hero.ascended).blocks else nil
	for _, block in ultimateBlocks or {} do
		table.insert(blocks, block)
	end
	for _, piece in pieces or {} do
		local gear = GearDefinitions[piece.gearId]
		local passive = if gear then gear.passive else nil
		if passive then
			local strength = GearStats.passiveStrength(piece.gearId, piece.quality, hero.origin)
			for _, block in Passives.scaled(passive, strength).blocks do
				table.insert(blocks, block)
				names[#blocks] = passive.name
			end
		end
	end
	if teamUp then
		table.insert(blocks, TeamUps.block(teamUp))
		names[#blocks] = teamUp.name
	end
	if #blocks == 0 then
		hero.passive = nil
		return
	end
	local state = newState(blocks, names)
	for index, block in blocks do
		for _, effect in block.effects do
			if effect.kind == "Dose" then
				state.dose = effect
			elseif effect.kind == "Splinter" then
				state.splinters = { effect = effect, count = 0 }
			elseif effect.kind == "Feather" and state.feathers == nil then
				state.feathers = { effect = effect, stuck = {}, loose = 0 }
			elseif effect.kind == "Faith" then
				state.faith = { effect = effect, block = index }
			end
		end
		if block.on ~= "Always" or block.when ~= nil then
			continue
		end
		for _, effect in block.effects do
			local kind = effect.kind
			local value = effect.value or 0
			if kind == "Stat" then
				local stat = effect.stat
				if stat == "maxHp" then
					hero.maxHp = math.round(hero.maxHp * (1 + value))
					hero.hp = hero.maxHp
				elseif stat == "attack" then
					hero.attack *= 1 + value
				elseif stat == "critChance" then
					hero.critChance += value
				elseif stat == "critDamage" then
					hero.critDamage *= 1 + value
				elseif stat == "lifesteal" then
					hero.lifesteal += value
				elseif stat == "dodge" then
					hero.dodge = 1 - (1 - hero.dodge) * (1 - value)
				elseif stat == "energy" then
					hero.energyRate *= 1 + value
				elseif stat == "special" then
					hero.special *= 1 + value
				elseif stat == "attackSpeed" then
					hero.attackInterval /= 1 + value
				end
			elseif kind == "ShieldReflect" then
				state.shieldReflect = value
			elseif kind == "Immune" then
				if effect.debuffs then
					state.immuneDebuffs = true
				end
				for _, status in effect.list or {} do
					state.immune[status] = true
				end
			elseif kind == "HoldTime" then
				for _, status in effect.list or {} do
					state.holdScale[status] = value
				end
			elseif kind == "ShieldPower" then
				state.shieldPower += value
			elseif kind == "UltimateCrits" then
				state.ultimateCrits = true
			elseif kind == "Target" then
				state.pick = effect.pick
			elseif kind == "Untargetable" then
				state.untargetable = true
			elseif kind == "Reload" then
				state.clip = { effect = effect, shots = 0, left = 0 }
			elseif kind == "Late" then
				state.late = math.max(state.late, effect.seconds or 0)
			elseif kind == "Saw" then
				state.saw = { effect = effect, target = nil, timer = 0 }
			elseif kind == "RunHot" then
				state.fire = { effect = effect, hot = true, timer = 0 }
			elseif kind == "Execute" and (effect.share or 0) > state.execute then
				state.execute = effect.share or 0
				-- A piece of gear's has the passive's name.
				state.executeName = names[index] or block.label
			elseif kind == "DespairStops" then
				state.despairStops = true
			elseif kind == "TakeShare" then
				state.takeShare = math.max(state.takeShare, value)
			elseif kind == "ShareCrit" then
				state.shareCrit = math.max(state.shareCrit, value)
			elseif kind == "Dynamo" then
				state.dynamo = { effect = effect, turns = 0, shown = 0, busy = false }
			elseif kind == "HitCap" then
				state.hitCap = math.min(state.hitCap, effect.share or 1)
			elseif kind == "Bow" then
				state.bow = effect
			elseif kind == "Focus" then
				state.focus = { effect = effect }
			elseif kind == "Sunrise" then
				state.sun = { effect = effect, step = 0, timer = effect.seconds or 1 }
			elseif kind == "Face" then
				state.face = { effect = effect }
			elseif kind == "MadeOf" then
				state.madeOf = { effect = effect }
			elseif kind == "Promote" then
				state.promote = effect
			elseif kind == "Spoiler" then
				state.spoiler = { effect = effect }
			elseif kind == "Tools" then
				state.tools = { effect = effect }
			elseif kind == "Misery" then
				state.misery = effect
			elseif kind == "Grudge" then
				state.grudge = { effect = effect }
			elseif kind == "Quiet" then
				state.quiet = { effect = effect, seconds = 0 }
			elseif kind == "Hush" then
				state.hush = { effect = effect, left = 0 }
			elseif kind == "Trophy" then
				state.trophies = { effect = effect, won = {} }
			end
		end
	end
	hero.passive = state
end

-- The start of a battle, once every hero is set up: the energy BattleStart blocks give (the battle's
-- first snapshot carries it, so there are no events), and the Stacks a hero starts with (Block.startWith).
function PassiveRunner.battleStart(battle: Battle)
	for _, hero in battle.fighters do
		local state = stateOf(hero)
		if state == nil then
			continue
		end
		for _, block in state.blocks do
			for _ = 1, block.startWith or 0 do
				local open = openOptions(state, block)
				if #open > 0 then
					run(battle, hero, state, open[battle.rng:NextInteger(1, #open)].effects, {}, {})
				end
			end
			if block.on ~= "BattleStart" then
				continue
			end
			for _, effect in block.effects do
				if effect.kind == "Energy" then
					for _, fighter in receivers(battle, hero, effect.to or "Self", {}) do
						fighter.energy = math.min(BattleConfig.ENERGY_MAX, fighter.energy + (effect.amount or 0))
					end
				end
			end
		end
	end
end

-- The hero's sun is on this step from now on (Sunrise).
local function setSun(hero: Fighter, sun: any, step: number, events: Events)
	sun.step = step
	sun.timer = sun.effect.seconds or 1
	api.emit(events, { kind = "FighterProc", source = hero.id, target = hero.id, cue = "SunStep", count = step })
end

-- The hero's sun is at its highest at once (delayedBlast.noon).
function PassiveRunner.noon(hero: Fighter, events: Events)
	local state = stateOf(hero)
	if state and state.sun and hero.alive then
		setSun(hero, state.sun, state.sun.effect.count or 1, events)
	end
end

-- She puts on the next face: the next living hero in the team after the one she wears, or her own if she's
-- alone (Borrowed Face).
local function nextFace(battle: Battle, hero: Fighter, face: any, events: Events)
	local from = if face.hero then face.hero.slot else hero.slot
	local after: Fighter? = nil
	local first: Fighter? = nil
	for _, ally in api.livingHeroes(battle) do
		if ally ~= hero then
			if first == nil or ally.slot < first.slot then
				first = ally
			end
			if ally.slot > from and (after == nil or ally.slot < after.slot) then
				after = ally
			end
		end
	end
	local worn = after or first or hero
	face.hero = worn
	face.role = HeroDefinitions[worn.defId].role
	api.emit(events, { kind = "FighterProc", source = hero.id, target = worn.id, cue = "Face" })
end

-- The hero's splinters all come out of the ground (Ultimate.crystals). Returns how many there were.
function PassiveRunner.takeSplinters(hero: Fighter): number
	local state = stateOf(hero)
	local splinters = if state then state.splinters else nil
	if splinters == nil then
		return 0
	end
	local count = splinters.count
	splinters.count = 0
	return count
end

-- One active stone per owner. The next roll replaces the aura, while applied
-- statuses follow the usual refresh rules. waveStart clears the selection.
function PassiveRunner.activateStone(battle: Battle, hero: Fighter, stone: Passives.Stone, events: Events)
	local state = stateOf(hero)
	if not state then
		return
	end
	state.stone = stone.effects
	announce(hero, events, stone.name)
	run(battle, hero, state, stone.effects, {}, events)
end

-- A wave starts (its enemies are already there): what lasts a wave starts over, then WaveStart
-- blocks fire.
function PassiveRunner.waveStart(battle: Battle, events: Events)
	for _, hero in battle.fighters do
		if hero.side == "Hero" then
			hero.promoted = nil
			hero.shelter = nil
		end
		local state = stateOf(hero)
		if state == nil then
			continue
		end
		state.waveAttacks = 0
		state.hiddenUntil = 0
		state.heat, state.vent = 0, nil
		table.clear(state.delayed)
		state.waveTime = 0
		state.firstHitAt = nil
		state.unhit = 0
		state.lastTarget = nil
		table.clear(state.hitTargets)
		state.linkedId = nil
		state.stone = nil
		if state.focus then
			state.focus.shown = nil
		end
		if state.sun then
			setSun(hero, state.sun, 0, events)
		end
		if state.feathers then
			table.clear(state.feathers.stuck)
			state.feathers.loose = 0
		end
		if state.madeOf then
			state.madeOf.target = nil
		end
		if state.spoiler then
			state.spoiler.target = nil
		end
		if state.grudge then
			state.grudge.target = nil
		end
		for effect in state.stacks do
			if effect.scope ~= "Battle" and not effect.retain then
				state.stacks[effect] = nil
			end
		end
		for index, block in state.blocks do
			local per = state.per[index]
			if block.waveTicks then
				per.timer = block.seconds or 1
				per.used = 0
			end
			if block.once ~= "Battle" then
				per.fired = false
			end
			if block.on == "AllyBelow" then
				for id, value in per.allies do
					if value == true then
						per.allies[id] = nil
					end
				end
			end
			-- A Timer block keeps its count across waves: it counts the battle's fighting time (short
			-- early waves would never reach it otherwise).
		end
	end
	for _, hero in battle.fighters do
		local state = stateOf(hero)
		if state == nil or not hero.alive then
			continue
		end
		if state.face then
			nextFace(battle, hero, state.face, events)
		end
		for _, block in state.blocks do
			if block.on ~= "WaveStart" then
				continue
			end
			if block.laterWaves then
				local per = state.per[table.find(state.blocks, block) or 0]
				per.turns += 1
				if per.turns == 1 then
					continue
				end
			end
			local stones: { Passives.Stone }? = nil
			for _, effect in block.effects do
				if effect.kind == "Stones" then
					stones = effect.stones
				end
			end
			if stones and #stones > 0 then
				-- The next stone, in turn: wave 1 the first, wave 2 the second...
				local stone = stones[(battle.wave - 1) % #stones + 1]
				PassiveRunner.activateStone(battle, hero, stone, events)
			else
				fire(battle, hero, state, block, {}, events)
			end
		end
	end
end

-- Whether a block fires on the hero's attack now (its count is already up).
local function attackMatches(block: Block, state: State): boolean
	if block.alsoFirst and state.waveAttacks == 1 then
		return true
	end
	if block.first then
		return state.waveAttacks == 1
	end
	local every = block.every or 1
	local offset = block.offset or every
	return state.attacks >= offset and (state.attacks - offset) % every == 0
end

-- A hero's normal attack is about to roll its damage: what the attack's damage is multiplied by,
-- and whether it's a sure crit.
function PassiveRunner.beforeAttack(
	battle: Battle,
	attacker: Fighter,
	target: Fighter,
	events: Events?
): (number, boolean)
	local state = stateOf(attacker)
	if state == nil then
		return 1, false
	end
	if target ~= state.lastTarget then
		state.lastTarget = target
		for effect in state.stacks do
			if effect.scope == "Target" then
				state.stacks[effect] = if effect.retain then state.stacks[effect] * effect.retain else nil
			end
		end
	end
	state.attacks += 1
	state.waveAttacks += 1
	table.clear(state.attackBlocks)
	local bonus = 0
	local crit = false
	for _, effects in state.charges do
		for _, effect in effects do
			if effect.kind == "Crit" then
				crit = true
			end
		end
	end
	local context: Context = { target = target }
	for index, block in state.blocks do
		-- A forced strike cannot fire a gear passive or double a natural proc.
		local forced = state.forcedAttacks > 0 and state.names[index] == nil and (block.every or 1) > 1
		if block.on ~= "Attack" or not (forced or attackMatches(block, state)) then
			continue
		end
		if not holds(battle, attacker, state, block.when, context) then
			continue
		end
		table.insert(state.attackBlocks, index)
		for _, effect in block.effects do
			if
				effect.kind == "Mod"
				and effect.stat == "damage"
				and holds(battle, attacker, state, effect.when, context)
			then
				bonus += effect.value or 0
			elseif effect.kind == "Crit" and holds(battle, attacker, state, effect.when, context) then
				crit = true
			end
		end
	end
	if state.forcedAttacks > 0 then
		state.forcedAttacks -= 1
		if events then
			api.emit(events, { kind = "AttackCharge", id = attacker.id, remaining = state.forcedAttacks })
		end
	end
	for index = #state.empowered, 1, -1 do
		local empower = state.empowered[index]
		bonus += empower.value
		empower.attacks -= 1
		if empower.attacks <= 0 then
			table.remove(state.empowered, index)
		end
	end
	local burning = state.fire
	if burning and burning.hot then
		bonus += burning.effect.value or 0
	end
	return 1 + bonus, crit
end

-- Whether a charge is kept for the next attack: this one's target fell, and all it does is for the
-- target.
local function waits(effects: { Effect }, target: Fighter): boolean
	if target.alive then
		return false
	end
	for _, effect in effects do
		if effect.to ~= "Target" then
			return false
		end
	end
	return true
end

-- The screen shows a Reload starting or done.
local function reloadCue(hero: Fighter, starts: boolean, events: Events)
	api.emit(events, {
		kind = "FighterProc",
		source = hero.id,
		target = hero.id,
		cue = "Reload",
		count = if starts then 1 else 0,
	})
end

-- The hero's normal attack is done (`landed`: it didn't miss): the firing blocks' effects, its
-- charges, and Crit blocks.
function PassiveRunner.afterAttack(
	battle: Battle,
	attacker: Fighter,
	target: Fighter,
	crit: boolean,
	landed: boolean,
	events: Events
)
	local state = stateOf(attacker)
	if state == nil then
		return
	end
	local context: Context = { target = target }
	-- What the swing burned (Runs Hot), a miss too. It never fells him.
	local burning = state.fire
	if burning and burning.hot and attacker.alive then
		local cost = math.min(attacker.hp - 1, math.round(attacker.maxHp * (burning.effect.share or 0)))
		if cost > 0 then
			attacker.hp -= cost
			local hp = attacker.hp
			api.emit(events, { kind = "HpCost", id = attacker.id, hp = hp, damage = cost, quiet = true })
			PassiveRunner.hurt(battle, attacker, events)
		end
	end
	local clip = state.clip
	if clip and clip.left <= 0 then
		clip.shots += 1
		if clip.shots >= (clip.effect.count or 1) then
			clip.shots = 0
			clip.left = clip.effect.seconds or 0
			reloadCue(attacker, true, events)
			run(battle, attacker, state, clip.effect.effects or {}, context, events)
		end
	end
	for _, index in table.clone(state.attackBlocks) do
		local block = state.blocks[index]
		if landed or block.evenOnMiss then
			fire(battle, attacker, state, block, context, events)
		end
	end
	if not landed then
		return
	end
	local tools = state.tools
	if tools then
		-- Fire, whenever there are others in place.
		local others = strikeTargets(battle, "OthersInPlace", context)
		if #others > 0 then
			api.emit(
				events,
				{ kind = "FighterProc", source = attacker.id, target = target.id, cue = "ToolFire", count = #others }
			)
		end
		for _, other in others do
			if attacker.alive then
				api.strike(battle, attacker, other, tools.effect.power or 0, events)
			end
		end
	end
	local madeOf = state.madeOf
	if madeOf and target.alive and madeOf.target ~= target then
		madeOf.target = target
		api.emit(events, { kind = "FighterProc", source = attacker.id, target = target.id, cue = "MadeOf" })
	end
	-- Titan's Stand adds a gear strike on a landed normal attack, independent
	-- of the below-half passive and of any giant form from the hero's own kit.
	local titan = attacker.titan
	if titan then
		local before = state.gearFiring
		state.gearFiring = true
		for _, other in strikeTargets(battle, "OthersInPlace", context) do
			if attacker.alive then
				api.strike(battle, attacker, other, titan.power, events)
			end
		end
		state.gearFiring = before
	end
	if #state.charges > 0 then
		local charges = state.charges
		state.charges = {}
		for _, effects in charges do
			if waits(effects, target) then
				table.insert(state.charges, effects)
			else
				run(battle, attacker, state, effects, context, events)
			end
		end
	end
	for charge, left in table.clone(state.encores) do
		if waits(charge.effects or {}, target) then
			continue
		end
		state.encores[charge] = if left > 1 then left - 1 else nil
		run(battle, attacker, state, charge.effects or {}, context, events)
	end
	if crit then
		state.crits += 1
		for index, block in state.blocks do
			local per = state.per[index]
			if
				block.on == "Crit"
				and state.crits % (block.every or 1) == 0
				and not (block.once and per.fired)
				and holds(battle, attacker, state, block.when, context)
			then
				per.fired = true
				fire(battle, attacker, state, block, context, events)
			end
		end
	end
end

-- What the damage `attacker` deals to `target` is multiplied by: the attacker's own Mods, Buffs and
-- Stacks, the heroes' auras (on the heroes' damage, their ultimates, or the enemies' damage), and
-- the target's own and the auras on what it takes.
function PassiveRunner.damageScale(battle: Battle, attacker: Fighter, target: Fighter, ultimate: boolean): number
	local scale = 1
	-- Every hero gets the team's auras, with or without a passive of its own.
	if attacker.side == "Hero" then
		local context: Context = { target = target }
		scale *= math.max(
			0,
			1
				+ ownOf(battle, attacker, "damage", context)
				+ auraChange(battle, "damage", attacker, context)
				+ (attacker.promoted or 0)
		)
		if ultimate then
			scale *= 1 + auraChange(battle, "special", attacker, context)
		end
	else
		scale *= math.max(
			0,
			1 + auraChange(battle, "enemyDamage", attacker, { attacker = attacker, specialHit = ultimate })
		)
	end
	if target.side == "Hero" then
		local context: Context = { attacker = attacker, specialHit = ultimate }
		scale *= math.max(
			0,
			1 + ownOf(battle, target, "damageTaken", context) + auraChange(battle, "damageTaken", target, context)
		)
	else
		scale *= math.max(0, 1 + auraChange(battle, "enemyDamageTaken", target, { target = target }))
	end
	return scale
end

-- How fast the fighter's attack timer runs, from passives (1 for enemies).
function PassiveRunner.speedScale(battle: Battle, fighter: Fighter): number
	if fighter.side ~= "Hero" then
		return 1
	end
	local state = stateOf(fighter)
	if state and (state.vent or (state.clip and state.clip.left > 0)) then
		return 0
	end
	return math.max(
		0.1,
		1
			+ (if state then state.heat else 0)
			+ ownOf(battle, fighter, "attackSpeed", {})
			+ auraChange(battle, "attackSpeed", fighter, {})
	)
end

-- What the energy the hero charges (attacks and hits) is multiplied by, from its own Stacks and
-- Buffs and the auras.
function PassiveRunner.energyScale(battle: Battle, fighter: Fighter): number
	if fighter.side ~= "Hero" then
		return 1
	end
	return 1 + ownOf(battle, fighter, "energy", {}) + auraChange(battle, "energy", fighter, {})
end

-- The lifesteal the standing heroes' auras give the hero (The Prime Genome's Prime Strain), on top of
-- its own (its stats and its passives' "Stat" blocks).
function PassiveRunner.lifesteal(battle: Battle, fighter: Fighter): number
	if fighter.side ~= "Hero" then
		return 0
	end
	return math.max(0, ownOf(battle, fighter, "lifesteal", {}) + auraChange(battle, "lifesteal", fighter, {}))
end

-- The crit chance the hero's passives add to its attack on `target` right now (Mods while a condition
-- holds, Buffs).
function PassiveRunner.critChance(battle: Battle, fighter: Fighter, target: Fighter): number
	local state = stateOf(fighter)
	if state == nil then
		return 0
	end
	return ownChange(battle, fighter, state, "critChance", { target = target })
end

-- The crit chance the other heroes lend the hero (ShareCrit), on top of its own.
function PassiveRunner.borrowedCrit(battle: Battle, fighter: Fighter): number
	if fighter.side ~= "Hero" then
		return 0
	end
	local share, others = 0, 0
	for _, hero in api.livingHeroes(battle) do
		local state = stateOf(hero)
		if state then
			share = math.max(share, state.shareCrit)
		end
		if hero ~= fighter then
			others += hero.critChance
		end
	end
	return share * others
end

-- The most one hit can take off the hero (HitCap), times `scale`.
function PassiveRunner.hitCap(hero: Fighter, scale: number): number
	local state = stateOf(hero)
	return if state and state.hitCap < 1 then math.max(1, math.floor(hero.maxHp * state.hitCap * scale)) else math.huge
end

-- How full the hero's dynamo is, for the screen, whenever that's another step.
local function showDynamo(hero: Fighter, dynamo: any, events: Events)
	local step = math.min(DYNAMO_STEPS, math.floor(DYNAMO_STEPS * dynamo.turns / (dynamo.effect.count or 1)))
	if step ~= dynamo.shown then
		dynamo.shown = step
		api.emit(events, { kind = "FighterProc", source = hero.id, target = hero.id, cue = "DynamoTurn", count = step })
	end
end

-- A hit landed on anyone: it turns the standing heroes' dynamos (Dynamo).
function PassiveRunner.blow(battle: Battle, events: Events)
	for _, hero in api.livingHeroes(battle) do
		local state = stateOf(hero)
		local dynamo = if state then state.dynamo else nil
		if dynamo and not dynamo.busy then
			dynamo.turns += 1
			showDynamo(hero, dynamo, events)
		end
	end
end

-- The hero's dodge chance from passives right now (Mods while a condition holds, Buffs).
function PassiveRunner.dodge(battle: Battle, fighter: Fighter): number
	local state = stateOf(fighter)
	if state == nil then
		return 0
	end
	-- Guaranteed dodge windows bypass the cap on stacked chance.
	for _, buff in state.buffs do
		if buff.stat == "dodge" and buff.value >= 1 then
			return 1
		end
	end
	return math.clamp(ownChange(battle, fighter, state, "dodge", {}), 0, 0.9)
end

function PassiveRunner.staticCharges(hero: Fighter): number
	local state = stateOf(hero)
	if state then
		for effect, value in state.stacks do
			if effect.staticCharge then
				return math.clamp(math.round(value / (effect.value or 1)), 0, 5)
			end
		end
	end
	return 0
end

-- Consume the charge only for a special that reaches this hero.
function PassiveRunner.jetDodge(target: Fighter): boolean
	local state = stateOf(target)
	if not state or not state.jetReady then
		return false
	end
	state.jetReady = false
	return true
end

-- An enemy's attack or special is landing on the hero: counts the hit, picks the Hit blocks that
-- fire, and says what the hit is multiplied by (Halve).
function PassiveRunner.beforeHit(battle: Battle, target: Fighter, attacker: Fighter, specialHit: boolean?): number
	local state = stateOf(target)
	if state == nil then
		return 1
	end
	state.hits += 1
	state.firstHitAt = state.firstHitAt or state.waveTime
	table.clear(state.hitBlocks)
	local scale = 1
	local context: Context = { attacker = attacker, specialHit = specialHit }
	for index, block in state.blocks do
		if block.on ~= "Hit" then
			continue
		end
		local per = state.per[index]
		local every = block.every or 1
		if
			state.hits % every ~= 0
			or per.cooldown > TIMER_DONE
			or (block.once and per.fired)
			or not holds(battle, target, state, block.when, context)
		then
			continue
		end
		per.cooldown = block.cooldown or 0
		per.fired = true
		table.insert(state.hitBlocks, index)
		for _, effect in block.effects do
			if effect.kind == "Halve" then
				-- Half, or the share given (0: Null Specter's hit that passes through him).
				scale *= effect.share or 0.5
			end
		end
	end
	return scale
end

-- The enemy's hit landed on the hero: the Hit blocks' effects (a hit back, a charge...).
function PassiveRunner.afterHit(battle: Battle, target: Fighter, attacker: Fighter, events: Events)
	local state = stateOf(target)
	if state == nil then
		return
	end
	state.unhit = 0
	local grudge = state.grudge
	if grudge and target.alive and attacker.alive and not (grudge.target and grudge.target.alive) then
		grudge.target = attacker
		api.emit(events, { kind = "FighterProc", source = target.id, target = attacker.id, cue = "Grudge" })
	end
	local context: Context = { attacker = attacker, target = attacker }
	for _, index in table.clone(state.hitBlocks) do
		fire(battle, target, state, state.blocks[index], context, events)
	end
	table.clear(state.hitBlocks)
end

-- The hero dodged an enemy's attack.
function PassiveRunner.dodged(battle: Battle, hero: Fighter, attacker: Fighter, events: Events)
	local state = stateOf(hero)
	if state == nil then
		return
	end
	local context: Context = { attacker = attacker }
	for _, block in state.blocks do
		if block.on == "Dodge" and holds(battle, hero, state, block.when, context) then
			fire(battle, hero, state, block, context, events)
		end
	end
end

-- An enemy `hero` froze thaws (BattleSim: its Freeze ran out).
function PassiveRunner.thawed(battle: Battle, hero: Fighter, target: Fighter, events: Events)
	local state = stateOf(hero)
	if state == nil then
		return
	end
	local context: Context = { target = target }
	for _, block in state.blocks do
		if block.on == "Thaw" and target.alive and holds(battle, hero, state, block.when, context) then
			fire(battle, hero, state, block, context, events)
		end
	end
end

-- The hero's damage landed on `target` (firstHit, Kill by "Hit").
function PassiveRunner.dealt(battle: Battle, attacker: Fighter, target: Fighter, events: Events)
	local state = stateOf(attacker)
	if state and not state.hitTargets[target] then
		state.hitTargets[target] = true
		for _, block in state.blocks do
			if block.on == "FirstContact" then
				fire(battle, attacker, state, block, { target = target }, events)
			end
		end
	end
end

-- A hero's hit crit: the other heroes' AllyCrit blocks (Ms. Wonder's Fangirl), and every hero's TeamCrit.
function PassiveRunner.allyCrit(battle: Battle, ally: Fighter, events: Events)
	for _, hero in api.livingHeroes(battle) do
		local state = stateOf(hero)
		if state == nil then
			continue
		end
		local context: Context = { ally = ally }
		for index, block in state.blocks do
			local per = state.per[index]
			if block.on == "TeamCrit" then
				per.kills += 1
				if per.kills >= (block.every or 1) then
					-- (Not at once: the hit that crit hasn't taken its HP yet.)
					per.kills = 0
					announce(hero, events, block.label or state.names[index])
					table.insert(state.delayed, { remaining = CRIT_DELAY, effects = block.effects })
				end
				continue
			end
			if
				block.on == "AllyCrit"
				and hero ~= ally
				and per.cooldown <= TIMER_DONE
				and holds(battle, hero, state, block.when, context)
			then
				per.cooldown = block.cooldown or 0
				fire(battle, hero, state, block, context, events)
			end
		end
	end
end

-- A fighter lost HP and is still standing: HpBelow blocks for a hero, and every hero's AllyBelow.
function PassiveRunner.hurt(battle: Battle, fighter: Fighter, events: Events)
	if fighter.side ~= "Hero" or not fighter.alive then
		return
	end
	local share = hpShare(fighter)
	local state = stateOf(fighter)
	if state then
		for index, block in state.blocks do
			local per = state.per[index]
			if block.on == "HpBelow" and not per.fired and share < (block.share or 0) then
				if holds(battle, fighter, state, block.when, {}) then
					per.fired = true
					fire(battle, fighter, state, block, {}, events)
				end
			end
		end
	end
	for _, hero in api.livingHeroes(battle) do
		local heroState = stateOf(hero)
		if heroState == nil then
			continue
		end
		for index, block in heroState.blocks do
			if block.on ~= "AllyBelow" or share >= (block.share or 0) or (block.others and hero == fighter) then
				continue
			end
			local per = heroState.per[index]
			if block.once and per.fired then
				continue
			end
			local allies = per.allies
			local mark = allies[fighter.id]
			local free = if block.cooldown
				then mark == nil or (type(mark) == "number" and battle.elapsed >= mark)
				else mark == nil
			if free and holds(battle, hero, heroState, block.when, { ally = fighter }) then
				per.fired = true
				allies[fighter.id] = if block.cooldown then battle.elapsed + block.cooldown else true
				fire(battle, hero, heroState, block, { ally = fighter }, events)
			end
		end
	end
end

-- An enemy's trophy goes up on the wall of every hero that collects them (Trophy), if it's the first of its
-- origin there. The screen draws the enemy itself, so it hears of it before that one is gone.
local function hangTrophy(battle: Battle, enemy: Fighter, events: Events)
	local origin = enemy.origin
	if origin == nil then
		return
	end
	for _, hero in api.livingHeroes(battle) do
		local state = stateOf(hero)
		local trophies = if state then state.trophies else nil
		if trophies and not trophies.won[origin] then
			trophies.won[origin] = true
			api.emit(events, { kind = "FighterProc", source = hero.id, target = enemy.id, cue = "Trophy" })
		end
	end
end

-- Whether an enemy of this origin is on a living hero's wall (Trophy).
function PassiveRunner.hasTrophy(battle: Battle, origin: string?): boolean
	if origin then
		for _, hero in api.livingHeroes(battle) do
			local state = stateOf(hero)
			if state and state.trophies and state.trophies.won[origin] then
				return true
			end
		end
	end
	return false
end

-- How much harder the hero's ultimate hits for the time it kept quiet (Quiet), and the quiet starts over.
function PassiveRunner.breakSilence(hero: Fighter): number
	local state = stateOf(hero)
	local quiet = if state then state.quiet else nil
	if quiet == nil then
		return 1
	end
	local seconds = math.floor(quiet.seconds + 1e-6)
	quiet.seconds = 0
	return 1 + math.min(quiet.effect.max or 1, seconds * (quiet.effect.value or 0))
end

-- Whether a hero stops this enemy's special in its throat (Hush), or a rival hero's ultimate in a duel. While a
-- boss stands it waits for the boss's.
function PassiveRunner.hush(battle: Battle, enemy: Fighter, events: Events): boolean
	for _, hero in api.livingHeroes(battle) do
		local state = stateOf(hero)
		local hush = if state then state.hush else nil
		if hush == nil or hush.left > TIMER_DONE then
			continue
		end
		if not api.isBoss(enemy) then
			for _, other in battle.fighters do
				if other.alive and api.isBoss(other) then
					return false
				end
			end
		end
		hush.left = hush.effect.seconds or 1
		api.emit(events, { kind = "FighterProc", source = hero.id, target = enemy.id, cue = "Hush" })
		return true
	end
	return false
end

-- An enemy lost HP and is still standing: it bows to the first hero it has to (Bow), once until it falls.
function PassiveRunner.enemyHurt(battle: Battle, enemy: Fighter, events: Events)
	if enemy.side == "Enemy" and enemy.alive and api.isBoss(enemy) and hpShare(enemy) <= 0.75 then
		hangTrophy(battle, enemy, events)
	end
	if enemy.side ~= "Enemy" or not enemy.alive or enemy.bowed then
		return
	end
	for _, hero in api.livingHeroes(battle) do
		local state = stateOf(hero)
		local bow = if state then state.bow else nil
		if state and bow and hpShare(enemy) < (bow.share or 0) then
			enemy.bowed = bow.value or 0
			api.emit(events, { kind = "FighterProc", source = hero.id, target = enemy.id, cue = "Bow" })
			api.applyStatus(enemy, "Stun", events, { seconds = bow.seconds, source = hero })
			for _, block in state.blocks do
				if block.on == "Bowed" then
					fire(battle, hero, state, block, { target = enemy, ally = leastHpHero(battle) }, events)
				end
			end
			return
		end
	end
end

-- Every other hero gives the one that's about to fall some of its own HP (Faith), and never its last. Returns
-- how much that is in all.
function PassiveRunner.believe(battle: Battle, owner: Fighter, fighter: Fighter, effect: Effect, events: Events): number
	local total = 0
	for _, giver in api.livingHeroes(battle) do
		local part = math.min(giver.hp - 1, math.round(giver.maxHp * (effect.share or 0)))
		if giver ~= fighter and part > 0 then
			total += part
			giver.hp -= part
			api.emit(events, { kind = "HpCost", id = giver.id, hp = giver.hp, damage = part, quiet = true })
			api.emit(events, {
				kind = "FighterProc",
				source = owner.id,
				target = giver.id,
				cue = "FaithGiven",
				origin = fighter.id,
			})
		end
	end
	if total > 0 then
		api.emit(events, { kind = "FighterProc", source = owner.id, target = fighter.id, cue = "Faith" })
	end
	return math.min(fighter.maxHp, total)
end

-- A hero is about to fall: a WouldFall block (its own first, then another hero's that saves any
-- hero) leaves it standing. Returns the HP it's left with, or nil if nothing saves it.
function PassiveRunner.wouldFall(battle: Battle, fighter: Fighter, events: Events, sourceId: number?): number?
	if fighter.side ~= "Hero" then
		return nil
	end
	local savers = { fighter }
	for _, hero in api.livingHeroes(battle) do
		if hero ~= fighter then
			table.insert(savers, hero)
		end
	end
	for _, hero in savers do
		local state = stateOf(hero)
		if state == nil then
			continue
		end
		for index, block in state.blocks do
			local per = state.per[index]
			local saves = if block.linked
				then linkedHero(battle, hero) == fighter
				else hero == fighter or block.anyHero == true
			if block.on ~= "WouldFall" or per.fired or not saves then
				continue
			end
			local faith = state.faith
			if faith and faith.block == index then
				local given = PassiveRunner.believe(battle, hero, fighter, faith.effect, events)
				if given <= 0 then
					continue
				end
				per.fired = true
				announce(hero, events)
				api.gainEnergy(fighter, faith.effect.amount or 0, events)
				return given
			end
			per.fired = true
			announce(hero, events, block.label or state.names[index])
			for _, effect in block.effects do
				if effect.kind == "Restore" then
					if effect.effects and sourceId then
						for _, enemy in battle.fighters do
							if enemy.id == sourceId and enemy.side == "Enemy" then
								run(battle, hero, state, effect.effects, { attacker = enemy }, events)
								break
							end
						end
					end
					if effect.cue then
						api.emit(
							events,
							{ kind = "FighterProc", source = hero.id, target = fighter.id, cue = effect.cue }
						)
					end
					if effect.seconds then
						fighter.sanctuary = { owner = hero, remaining = effect.seconds, quiet = true }
					end
					local share = effect.share or 0
					local dynamo = state.dynamo
					if effect.turns then
						-- What the dynamo has left starts him up again (Backup Power).
						local turns = if dynamo then dynamo.turns else 0
						share = math.clamp(math.floor(turns / effect.turns) / 100, 0.01, share)
						if dynamo then
							dynamo.turns = 0
							showDynamo(hero, dynamo, events)
						end
					end
					return math.max(1, math.round(fighter.maxHp * share))
				elseif effect.kind == "Undying" then
					api.applyStatus(fighter, "Undying", events, { seconds = effect.seconds, source = hero })
					return 1
				end
			end
			return 1
		end
	end
	return nil
end

-- The hero that finished an enemy is promoted (Promote): `promoted` is what it deals more until the wave ends.
function PassiveRunner.promote(battle: Battle, owner: Fighter, effect: Effect, sourceId: number, events: Events)
	local value, most = effect.value or 0, effect.max or 0
	for _, ally in api.livingHeroes(battle) do
		local before = ally.promoted or 0
		if ally.id == sourceId and before < most - TIMER_DONE then
			ally.promoted = math.min(most, before + value)
			api.emit(events, {
				kind = "FighterProc",
				source = owner.id,
				target = ally.id,
				cue = "Promoted",
				count = math.round(ally.promoted / value),
			})
			api.gainEnergy(ally, effect.amount or 0, events)
		end
	end
end

-- A fighter fell (`sourceId`: whose damage, `had`: the effects it had). An enemy: Kill and AnyKill
-- blocks. A hero: its Fall block starts a Revive.
function PassiveRunner.fell(
	battle: Battle,
	fighter: Fighter,
	sourceId: number,
	had: { [StatusEffect]: any },
	events: Events,
	ultimate: boolean?
)
	if fighter.side == "Enemy" then
		-- (A hero that gets up again in a duel can bow again.)
		fighter.bowed = nil
		hangTrophy(battle, fighter, events)
		-- Its doses pass on, or wait for an enemy (Daily Dose).
		local doses = fighter.doses or 0
		fighter.doses = nil
		if doses > 0 then
			for _, hero in api.livingHeroes(battle) do
				local state = stateOf(hero)
				if state and state.dose then
					local next = richestInReach(battle)
					if next then
						giveDoses(hero, next, state.dose, doses, events)
					else
						state.doses = math.min(state.dose.count or 1, state.doses + doses)
					end
					break
				end
			end
		end
		for _, hero in api.livingHeroes(battle) do
			local state = stateOf(hero)
			if state == nil then
				continue
			end
			local context: Context = { target = fighter, had = had }
			for index, block in state.blocks do
				local fires = false
				if block.on == "Kill" then
					fires = if block.by == "Hit"
						then state.hitTargets[fighter] == true
						else sourceId == hero.id and (block.by ~= "Ultimate" or ultimate == true)
				elseif block.on == "AnyKill" then
					fires = true
				end
				if fires and block.on == "Kill" and block.every then
					-- Each one is a stamp on the card; the last one fills it.
					local per = state.per[index]
					per.kills += 1
					api.emit(events, {
						kind = "FighterProc",
						source = hero.id,
						target = hero.id,
						cue = "Stamp",
						count = per.kills,
						origin = fighter.id,
					})
					fires = per.kills >= block.every
					if fires then
						per.kills = 0
					end
				end
				if fires and holds(battle, hero, state, block.when, context) then
					fire(battle, hero, state, block, context, events)
				end
			end
			if state.madeOf and state.madeOf.target == fighter then
				state.madeOf.target = nil
			end
			local promote = state.promote
			if promote then
				PassiveRunner.promote(battle, hero, promote, sourceId, events)
			end
			local spoiler = state.spoiler
			if spoiler and spoiler.target == fighter then
				-- He was right (Spoiler Alert).
				spoiler.target = nil
				api.emit(events, {
					kind = "FighterProc",
					source = hero.id,
					target = hero.id,
					cue = "SpoilerRight",
					origin = fighter.id,
				})
				for _, ally in api.livingHeroes(battle) do
					local more = if ally == hero then spoiler.effect.strength else spoiler.effect.amount
					if more then
						PassiveRunner.empower(ally, 1, more, spoiler.effect, true)
					end
				end
			end
			local grudge = state.grudge
			if grudge and grudge.target == fighter then
				grudge.target = nil
				if grudge.effect.share then
					heal(hero, hero.maxHp * grudge.effect.share, events)
				end
			end
			-- Its feathers move on, or wait for an enemy to get to its place (Next of Kin).
			local feathers = state.feathers
			local moving = if feathers then feathers.stuck[fighter] or 0 else 0
			if feathers and moving > 0 then
				feathers.stuck[fighter] = nil
				feathers.loose += moving
				local heir = nextInLine(battle, fighter)
				if heir then
					moveFeathers(battle, hero, state, heir, fighter, events)
				end
			end
		end
		return
	end
	for _, ally in api.livingHeroes(battle) do
		local other = stateOf(ally)
		if other and ally ~= fighter then
			for _, block in other.blocks do
				if block.on == "AllyFall" then
					fire(battle, ally, other, block, { ally = fighter }, events)
				end
			end
		end
	end
	local state = stateOf(fighter)
	if not state then
		return
	end
	state.afterimage = false
	state.heat, state.vent, state.hiddenUntil = 0, nil, 0
	table.clear(state.delayed)
	table.clear(state.blows)
	table.clear(state.missiles)
	if state.fire then
		state.fire.hot = true
	end
	if state.clip then
		state.clip.shots, state.clip.left = 0, 0
	end
	if state.saw then
		state.saw.target = nil
	end
	if state.dynamo then
		state.dynamo.turns = 0
		showDynamo(fighter, state.dynamo, events)
	end
	if state.sun then
		setSun(fighter, state.sun, 0, events)
	end
	if state.splinters then
		state.splinters.count = 0
	end
	if state.feathers then
		table.clear(state.feathers.stuck)
		state.feathers.loose = 0
	end
	if state.madeOf then
		state.madeOf.target = nil
	end
	for _, mark in { state.spoiler, state.grudge } :: { any } do
		if mark.target then
			api.emit(events, { kind = "FighterProc", source = fighter.id, target = mark.target.id, cue = "MarkOver" })
			mark.target = nil
		end
	end
	for index, block in state.blocks do
		local per = state.per[index]
		local revive: Effect? = nil
		for _, effect in block.effects do
			if effect.kind == "Revive" then
				revive = effect
			end
		end
		-- A Revive works `uses` times a battle (once if left out); a Fall block without one (Worldroot
		-- Guardian's Sapling) each time it falls, unless `uses` says otherwise.
		local uses = block.uses or (if revive then 1 else math.huge)
		if block.on ~= "Fall" or per.used >= uses then
			continue
		end
		if revive then
			state.revive = { timer = revive.seconds or 0, share = revive.share or 0, block = index }
			return
		end
		per.used += 1
		fire(battle, fighter, state, block, {}, events)
	end
end

-- React once per enemy cast, including specials that do not deal damage.
function PassiveRunner.enemySpecial(battle: Battle, enemy: Fighter, events: Events)
	for _, hero in api.livingHeroes(battle) do
		local state = stateOf(hero)
		if state then
			for _, block in state.blocks do
				if block.on == "EnemySpecial" then
					fire(battle, hero, state, block, { attacker = enemy }, events)
				end
			end
		end
	end
end

-- A hero uses its ultimate (before its hits land): its OwnUltimate blocks, and every hero's
-- AnyUltimate.
function PassiveRunner.ultimate(battle: Battle, caster: Fighter, events: Events)
	local context: Context = { caster = caster }
	for _, hero in api.livingHeroes(battle) do
		local state = stateOf(hero)
		if state == nil then
			continue
		end
		if hero == caster then
			state.sinceUltimate = 0
		end
		for _, block in state.blocks do
			local fires = (block.on == "OwnUltimate" and hero == caster)
				or (
					block.on == "AnyUltimate"
					and not (block.others and hero == caster)
					and (not block.linked or linkedHero(battle, hero) == caster)
					and (not block.faced or (state.face ~= nil and state.face.hero == caster))
				)
			if fires and holds(battle, hero, state, block.when, context) then
				fire(battle, hero, state, block, context, events)
			end
		end
	end
end

-- Gives the hero a stat buff for `seconds` of fighting time, the same as a passive's Buff (an
-- ultimate's selfBuffs: Beasto's dodge). A hero without a passive gets an empty one to hold it.
function PassiveRunner.buff(hero: Fighter, stat: Passives.Stat, value: number, seconds: number)
	if hero.side ~= "Hero" then
		return
	end
	local state = stateOf(hero)
	if state == nil then
		state = newState({}, {})
		hero.passive = state
	end
	table.insert((state :: State).buffs, { stat = stat, value = value, timer = seconds })
end

function PassiveRunner.consumeAfterimage(hero: Fighter, events: Events): boolean
	local state = stateOf(hero)
	if not state or not state.afterimage then
		return false
	end
	state.afterimage = false
	api.emit(events, { kind = "Afterimage", id = hero.id, active = false })
	return true
end

function PassiveRunner.forceEvery(hero: Fighter, attacks: number)
	local state = stateOf(hero)
	if state then
		state.forcedAttacks = attacks
	end
end

-- Each ally spends its own charges through beforeAttack, even without a native passive.
-- (With `refresh`, unused attacks of the same `origin` are replaced, not added to.)
function PassiveRunner.empower(hero: Fighter, attacks: number, value: number, origin: Effect?, refresh: boolean?)
	local state = stateOf(hero) or newState({}, {})
	hero.passive = state
	if refresh then
		for i, charge in state.empowered do
			if charge.origin == origin then
				table.remove(state.empowered, i)
				break
			end
		end
	end
	table.insert(state.empowered, { attacks = attacks, value = value, origin = origin })
end

-- All revivals cancel a pending self-revive without spending it. Wave clears
-- retain the old energy balance. In combat a revived hero starts at zero.
function PassiveRunner.reviveHero(
	battle: Battle,
	hero: Fighter,
	share: number,
	events: Events,
	keepEnergy: boolean?,
	rebirth: boolean?
)
	local state = stateOf(hero)
	if state then
		state.revive = nil
	end
	hero.alive = true
	-- (In a duel its doses are still there if damage over time felled it: `fell` never hears of that.)
	hero.doses = nil
	hero.hp = math.max(1, math.min(math.round(hero.maxHp * share), hero.maxHp))
	hero.x = hero.homeX
	hero.action = "Home"
	hero.target = nil
	hero.cooldown = hero.attackInterval
	api.emit(events, { kind = "Heal", id = hero.id, hp = hero.hp, revived = true, x = hero.x })
	if state then
		for _, block in state.blocks do
			if
				block.on == "Revived"
				and (not block.rebirthOnly or rebirth)
				and holds(battle, hero, state, block.when, {})
			then
				fire(battle, hero, state, block, {}, events)
			end
		end
	end
	if not keepEnergy and hero.energy > 0 then
		hero.energy = 0
		api.emit(events, { kind = "Energy", id = hero.id, energy = 0 })
	end
end

-- Whether damage reaches the hero late: how many seconds (0: at once).
function PassiveRunner.lateBy(hero: Fighter): number
	local state = stateOf(hero)
	return if state then state.late else 0
end

-- A hit goes on its way to a hero whose damage comes late.
function PassiveRunner.putOff(hero: Fighter, blow: Blow)
	local state = stateOf(hero)
	if state then
		table.insert(state.blows, blow)
	end
end

-- The hits on their way to the hero come closer, and land.
local function landBlows(battle: Battle, hero: Fighter, state: State, dt: number, events: Events)
	if #state.blows == 0 then
		return
	end
	local due = {}
	for index = #state.blows, 1, -1 do
		local blow = state.blows[index]
		blow.left -= dt
		if blow.left <= TIMER_DONE then
			table.insert(due, 1, blow)
			table.remove(state.blows, index)
		end
	end
	for _, blow in due do
		if hero.alive then
			api.arrive(battle, hero, blow, events)
		end
	end
end

-- The saw cuts the enemy it's stuck in, or flies to the next one.
local function tickSaw(battle: Battle, hero: Fighter, saw: any, dt: number, events: Events)
	local target = saw.target
	if target and target.alive then
		saw.timer -= dt
		if saw.timer <= TIMER_DONE then
			saw.timer += SAW_GAP
			api.emit(events, { kind = "FighterProc", source = hero.id, target = target.id, cue = "SawCut" })
			api.strike(battle, hero, target, saw.effect.power or 0, events)
		end
		return
	end
	local next = richestInReach(battle)
	saw.target = next
	if next then
		saw.timer = SAW_GAP
		api.emit(events, {
			kind = "FighterProc",
			source = hero.id,
			target = next.id,
			cue = "SawStuck",
			origin = if target then target.id else nil,
		})
	end
end

-- Runs Hot: the fire goes out at its low mark, he heals until the high one, and it's back.
local function tickFire(battle: Battle, hero: Fighter, state: State, burning: any, dt: number, events: Events)
	-- (While there's nothing of him but fire, it can't go out: Spontaneous Combustion.)
	local refuge = hero.sanctuary
	if refuge and refuge.owner == hero then
		return
	end
	local effect: Effect = burning.effect
	local function cue(name: string)
		api.emit(events, { kind = "FighterProc", source = hero.id, target = hero.id, cue = name })
	end
	if burning.hot then
		if hpShare(hero) <= (effect.low or 0) + TIMER_DONE then
			burning.hot = false
			burning.timer = REGEN_TICK
			cue("FireOut")
			run(battle, hero, state, effect.effects or {}, {}, events)
		end
		return
	end
	burning.timer -= dt
	if burning.timer <= TIMER_DONE then
		burning.timer += REGEN_TICK
		heal(hero, hero.maxHp * (effect.regrow or 0) * REGEN_TICK, events)
	end
	if hpShare(hero) >= (effect.high or 1) - TIMER_DONE then
		burning.hot = true
		cue("FireOn")
	end
end

-- The missiles in the air come down (Missile). With nobody in place they wait, a moment above the ground.
-- (A hit thrown back at him in a duel can fell him, and the rest with him: then there's nothing at `index`.)
local function tickMissiles(battle: Battle, hero: Fighter, state: State, dt: number, events: Events)
	for index = #state.missiles, 1, -1 do
		local missile = state.missiles[index]
		if missile == nil or missile.called then
			continue
		end
		missile.left -= dt
		if missile.left > MISSILE_FALL + TIMER_DONE then
			continue
		end
		local target = missile.target
		if target == nil then
			target = richestInReach(battle)
			if target == nil then
				missile.left = MISSILE_FALL
				continue
			end
			missile.target = target
			api.emit(events, { kind = "FighterProc", source = hero.id, target = target.id, cue = "MissileDown" })
		end
		if missile.left <= TIMER_DONE then
			-- The one it was falling on may be gone: then it hits the next.
			if not target.alive or target.sanctuary or target.dust then
				target = richestInReach(battle)
			end
			if target then
				table.remove(state.missiles, index)
				api.strike(battle, hero, target, missile.power, events)
			else
				missile.target = nil
				missile.left = MISSILE_FALL
			end
		end
	end
end

-- An ultimate calls the missiles the hero has in the air (delayedBlast.calls): they wait for its blast.
function PassiveRunner.callMissiles(hero: Fighter)
	local state = stateOf(hero)
	for _, missile in if state then state.missiles else {} do
		missile.called = missile.target == nil
	end
end

-- That blast lands: the called ones with it, `times` as hard. With nobody left they wait like any other.
function PassiveRunner.landMissiles(battle: Battle, hero: Fighter, times: number, events: Events)
	local state = stateOf(hero)
	if state == nil then
		return
	end
	for index = #state.missiles, 1, -1 do
		local missile = state.missiles[index]
		if missile == nil or not missile.called then
			continue
		end
		local target = richestInReach(battle)
		if target then
			table.remove(state.missiles, index)
			api.emit(events, { kind = "FighterProc", source = hero.id, target = target.id, cue = "MissileCalled" })
			api.strike(battle, hero, target, missile.power * times, events)
		else
			missile.called = nil
			missile.left = MISSILE_FALL
		end
	end
end

-- An ultimate's hit leaves a dose (Ultimate.doses).
function PassiveRunner.dose(hero: Fighter, target: Fighter, events: Events)
	local state = stateOf(hero)
	if state and state.dose then
		giveDoses(hero, target, state.dose, 1, events)
	end
end

-- The full dynamo discharges into every enemy in place, or waits for one (Dynamo).
local function tickDynamo(battle: Battle, hero: Fighter, dynamo: any, events: Events)
	if dynamo.turns < (dynamo.effect.count or 1) then
		return
	end
	local line = strikeTargets(battle, "AllInPlace", {})
	if #line == 0 then
		return
	end
	dynamo.turns -= dynamo.effect.count or 1
	dynamo.busy = true
	showDynamo(hero, dynamo, events)
	api.emit(events, { kind = "FighterProc", source = hero.id, target = hero.id, cue = "DynamoBlast" })
	for _, enemy in line do
		if hero.alive then
			api.strike(battle, hero, enemy, dynamo.effect.power or 0, events)
		end
	end
	dynamo.busy = false
end

-- The sun climbs its next step, and its light hits the line (Sunrise).
local function tickSun(battle: Battle, hero: Fighter, sun: any, dt: number, events: Events)
	sun.timer -= dt
	if sun.timer > TIMER_DONE then
		return
	end
	setSun(hero, sun, math.min(sun.effect.count or 1, sun.step + 1), events)
	for _, enemy in strikeTargets(battle, "AllInPlace", {}) do
		if hero.alive then
			api.strike(battle, hero, enemy, sun.effect.power or 0, events)
		end
	end
end

-- He names who falls next (Spoiler): the enemy with the least HP, until that one falls.
local function nameNext(battle: Battle, hero: Fighter, spoiler: any, events: Events)
	local named = spoiler.target
	if named and named.alive then
		return
	end
	local reachable = {}
	for _, enemy in enemiesFrontToBack(battle) do
		if not enemy.sanctuary and not enemy.dust then
			table.insert(reachable, enemy)
		end
	end
	spoiler.target = best(reachable, function(a, b)
		return a.hp < b.hp
	end)
	if spoiler.target then
		api.emit(events, { kind = "FighterProc", source = hero.id, target = spoiler.target.id, cue = "Spoiler" })
	end
end

-- The tool he has in hand (Tools): the force field below half his HP, else rock for one enemy or fire for more.
-- The screen hears of every change, and it heals him if his passive says so.
local function pickTool(battle: Battle, hero: Fighter, tools: any, events: Events)
	local count = #api.enemiesInReach(battle)
	local tool = if hpShare(hero) < 0.5
		then TOOLS.Field
		elseif count == 1 then TOOLS.Rock
		elseif count > 1 then TOOLS.Fire
		else tools.shown
	if tool == tools.shown then
		return
	end
	local changed = tools.shown ~= nil
	tools.shown = tool
	api.emit(events, { kind = "FighterProc", source = hero.id, target = hero.id, cue = "Tool", count = tool })
	if changed and tools.effect.regrow then
		heal(hero, hero.maxHp * tools.effect.regrow, events)
	end
end

-- What a hero doesn't need of a healing aura becomes a Shield (Aura with a `spill`), as long as nobody gave it a
-- bigger one.
local function spillOver(battle: Battle, owner: Fighter, effect: Effect, events: Events)
	for _, hero in api.livingHeroes(battle) do
		local scale = api.healScale(hero)
		local most = hero.maxHp * (effect.spill or 0)
		local shield = hero.statuses.Shield
		local now = if shield then shield.value else 0
		local extra = hero.maxHp * (effect.value or 0) * scale - (hero.maxHp - hero.hp)
		if extra > 0 and scale > 0 and api.canHeal(hero) and now <= most + 1 then
			-- (applyStatus makes it weaker under Hex: `extra` has that already.)
			local strength = math.min(most, now + extra) / hero.maxHp / scale
			api.applyStatus(hero, "Shield", events, { seconds = SPILL_SECONDS, strength = strength, source = owner })
		end
	end
end

-- One tick of the fight (not during cut-ins or wave breaks): Revives, timers, buffs, cooldowns and
-- the passives' own healing.
function PassiveRunner.tick(battle: Battle, dt: number, events: Events)
	local enemiesThere = #api.enemiesInReach(battle) > 0
	for _, hero in battle.fighters do
		local shelter = if hero.side == "Hero" then hero.shelter else nil
		if shelter then
			shelter.remaining -= dt
			if shelter.remaining <= TIMER_DONE or not hero.alive or not shelter.by.alive then
				hero.shelter = nil
				api.emit(
					events,
					{ kind = "FighterProc", source = shelter.by.id, target = hero.id, cue = "ShelterOver" }
				)
			end
		end
		local state = stateOf(hero)
		if state == nil then
			continue
		end
		local pending = state.revive
		if pending then
			pending.timer -= dt
			-- Match the BattleSim timer tolerance. At 30 Hz five seconds can leave a tiny positive remainder.
			if pending.timer <= TIMER_DONE then
				state.revive = nil
				if not hero.alive then
					state.per[pending.block].used += 1
					announce(hero, events, state.names[pending.block])
					PassiveRunner.reviveHero(battle, hero, pending.share, events, nil, true)
				end
			end
		end
		if not hero.alive then
			continue
		end
		landBlows(battle, hero, state, dt, events)
		if not hero.alive then
			continue
		end
		local clip = state.clip
		if clip and clip.left > 0 then
			clip.left -= dt
			if clip.left <= TIMER_DONE then
				clip.left = 0
				reloadCue(hero, false, events)
			end
		end
		if state.saw then
			tickSaw(battle, hero, state.saw, dt, events)
		end
		if state.fire then
			tickFire(battle, hero, state, state.fire, dt, events)
		end
		if #state.missiles > 0 then
			tickMissiles(battle, hero, state, dt, events)
		end
		if state.dynamo then
			tickDynamo(battle, hero, state.dynamo, events)
			if not hero.alive then
				continue
			end
		end
		if state.sun then
			tickSun(battle, hero, state.sun, dt, events)
			if not hero.alive then
				continue
			end
		end
		local focus = state.focus
		if focus and enemiesThere then
			local others = crowd(battle)
			if others ~= focus.shown then
				focus.shown = others
				api.emit(
					events,
					{ kind = "FighterProc", source = hero.id, target = hero.id, cue = "Focus", count = others }
				)
			end
		end
		if state.dose and state.doses > 0 then
			local next = richestInReach(battle)
			if next then
				giveDoses(hero, next, state.dose, state.doses, events)
				state.doses = 0
			end
		end
		if state.spoiler then
			nameNext(battle, hero, state.spoiler, events)
		end
		if state.tools then
			pickTool(battle, hero, state.tools, events)
		end
		if state.feathers and state.feathers.loose > 0 then
			local front = enemiesFrontToBack(battle)[1]
			if front and not front.sanctuary and not front.dust then
				moveFeathers(battle, hero, state, front, nil, events)
				if not hero.alive then
					continue
				end
			end
		end
		local vent = state.vent
		if vent then
			vent.remaining -= dt
			if vent.remaining <= TIMER_DONE then
				state.vent, state.heat = nil, 0
				local target = vent.target
				if not target or not target.alive then
					target = api.nearestOpponent(battle, hero)
				end
				if target then
					state.gearFiring = true
					api.strike(battle, hero, target, vent.power, events)
					state.gearFiring = false
				end
			end
		end
		local i = 1
		while i <= #state.delayed do
			local delayed = state.delayed[i]
			delayed.remaining -= dt
			if delayed.remaining <= TIMER_DONE then
				table.remove(state.delayed, i)
				state.gearFiring = true
				run(battle, hero, state, delayed.effects, { target = delayed.target }, events)
				state.gearFiring = false
			else
				i += 1
			end
		end
		if state.links then
			-- The screen shows the link each wave, and again when it moves to another hero.
			local linked = linkedHero(battle, hero)
			local id = if linked then linked.id else nil
			if id ~= state.linkedId then
				state.linkedId = id
				if linked then
					api.emit(events, { kind = "FighterProc", source = hero.id, target = linked.id, cue = "Link" })
				end
			end
		end
		state.waveTime += dt
		state.unhit += dt
		state.sinceUltimate += dt
		if state.quiet then
			state.quiet.seconds += dt
		end
		if state.hush then
			state.hush.left = math.max(0, state.hush.left - dt)
		end
		for index = #state.buffs, 1, -1 do
			local buff = state.buffs[index]
			buff.timer -= dt
			if buff.timer <= 0 then
				table.remove(state.buffs, index)
			end
		end
		for index, block in state.blocks do
			local per = state.per[index]
			if per.cooldown > 0 then
				per.cooldown = math.max(0, per.cooldown - dt)
			end
			if block.on == "Timer" and (if block.waveTicks then per.used < block.waveTicks else enemiesThere) then
				per.timer -= dt
				if per.timer <= TIMER_DONE then
					if block.waveTicks then
						per.used += 1
					end
					per.timer += math.max(0.1, block.seconds or 1)
					local context: Context = {}
					-- A timer can go off between attacks. Resolve its target as a normal attack would.
					local aims = false
					for _, effect in block.effects do
						aims = aims or effect.to == "Target"
					end
					for _, option in block.options or {} do
						for _, effect in option.effects do
							aims = aims or effect.to == "Target"
						end
					end
					if aims then
						context.target = api.nearestOpponent(battle, hero)
					end
					if holds(battle, hero, state, block.when, context) then
						fire(battle, hero, state, block, context, events)
					end
				end
			end
		end
	end
	-- The passives' healing, once a REGEN_TICK: each hero's own Regen effects (while their blocks hold)
	-- and the regen auras that reach it.
	local clock = (regenClocks[battle] or REGEN_TICK) - dt
	if clock > 0 then
		regenClocks[battle] = clock
		return
	end
	regenClocks[battle] = clock + REGEN_TICK
	-- Whoever wears a Support's face looks after the hero with the least HP (Face).
	local nursed = leastHpHero(battle)
	local care = 0
	for _, hero in api.livingHeroes(battle) do
		local state = stateOf(hero)
		local face = if state then state.face else nil
		if face and face.role == "Support" then
			care += (face.effect.faces or {}).Support or 0
		end
	end
	for _, hero in api.livingHeroes(battle) do
		local state = stateOf(hero)
		for _, block in if state then state.blocks else {} do
			for _, effect in if block.on == "Always" then block.effects else {} do
				if effect.kind == "Aura" and effect.spill then
					-- (Before the healing: what they need of it is what they are missing now.)
					spillOver(battle, hero, effect, events)
				end
			end
		end
	end
	for _, hero in api.livingHeroes(battle) do
		local share = auraChange(battle, "regen", hero, {}) + (if hero == nursed then care else 0)
		local state = stateOf(hero)
		if state then
			for _, block in state.blocks do
				if block.on ~= "Always" then
					continue
				end
				for _, effect in block.effects do
					if effect.kind == "Regen" and holds(battle, hero, state, block.when, {}) then
						share += effect.share or 0
					end
				end
			end
		end
		if share > 0 then
			heal(hero, hero.maxHp * share * REGEN_TICK, events)
		end
	end
end

-- Resistance is checked before a status can enter the combat state. Only pay
-- the immunity trigger here, never a boss resisting a hold.
function PassiveRunner.resisted(target: Fighter, events: Events)
	local state = stateOf(target)
	if not state then
		return
	end
	for _, block in state.blocks do
		if block.on == "Resist" then
			for _, effect in block.effects do
				if effect.kind == "Energy" then
					api.gainEnergy(target, effect.amount or 0, events)
				end
			end
		end
	end
end

function PassiveRunner.shieldReflect(hero: Fighter): number
	local state = stateOf(hero)
	return if state then state.shieldReflect else 0
end

-- Whether the hero shrugs off the effect (Immune).
function PassiveRunner.immune(target: Fighter, effect: StatusEffect): boolean
	local state = stateOf(target)
	if state == nil then
		return false
	end
	return state.immune[effect] == true or (state.immuneDebuffs and not StatusEffects.DEFINITIONS[effect].buff)
end

-- What the effect's seconds are multiplied by on the hero (HoldTime).
function PassiveRunner.holdScale(target: Fighter, effect: StatusEffect): number
	local state = stateOf(target)
	return if state then state.holdScale[effect] or 1 else 1
end

-- How much stronger the Shields this fighter gives are (ShieldPower).
function PassiveRunner.shieldPower(source: Fighter?): number
	local state = stateOf(source)
	return if state then state.shieldPower else 0
end

-- Whether the hero's ultimate can crit.
function PassiveRunner.ultimateCrits(hero: Fighter): boolean
	local state = stateOf(hero)
	return state ~= nil and state.ultimateCrits
end

-- The enemy the hero always attacks (Target, or the one it named or that asked: Spoiler, Grudge), from those in
-- the fight; nil to pick as usual.
function PassiveRunner.pickTarget(attacker: Fighter, candidates: { Fighter }): Fighter?
	local state = stateOf(attacker)
	if state == nil then
		return nil
	end
	for _, mark in { state.spoiler, state.grudge } :: { any } do
		local marked = mark.target
		if marked and not marked.sanctuary and not marked.dust and table.find(candidates, marked) then
			return marked
		end
	end
	if state.pick == nil or #candidates == 0 then
		return nil
	end
	local most = state.pick == "MostHp"
	return best(candidates, function(a, b)
		return if most then a.hp > b.hp else a.hp < b.hp
	end)
end

-- Whether enemies can't attack the hero now (Untargetable, while another hero stands).
function PassiveRunner.hidden(battle: Battle, hero: Fighter): boolean
	-- A sanctuary, or Gauntlet Titan's Snap (a raid: the hero is dust for a while).
	if hero.sanctuary or hero.dust then
		return true
	end
	local state = stateOf(hero)
	if state and state.hiddenUntil > 0 and battle.elapsed + TIMER_DONE < state.hiddenUntil then
		return true
	end
	if state == nil or not state.untargetable then
		return false
	end
	for _, other in battle.fighters do
		if other ~= hero and other.side == "Hero" and other.alive then
			return true
		end
	end
	return false
end

-- The share of the damage the hero just took that every enemy in place takes too (Misery).
function PassiveRunner.misery(hero: Fighter): number
	local state = stateOf(hero)
	local misery = if state and hero.alive then state.misery else nil
	if misery == nil then
		return 0
	end
	return (if misery.max and hpShare(hero) < 0.5 then misery.max else misery.share) or 0
end

-- The share of the damage an enemy deals the hero that goes back at it from the heroes' reflect auras
-- (Stretchy Hero's Rubber Body).
function PassiveRunner.reflect(battle: Battle, hero: Fighter): number
	if hero.side ~= "Hero" then
		return 0
	end
	return math.max(0, auraChange(battle, "reflect", hero, {}))
end

-- The hero's hit left `target` low enough for its Execute (Azure Marvel's Annihilate): says so on the
-- screen and returns true; BattleSim fells it. Not a boss, nor a gear piece's strike.
function PassiveRunner.executes(attacker: Fighter, target: Fighter, events: Events): boolean
	local state = stateOf(attacker)
	if
		state == nil
		or state.execute <= 0
		or state.gearFiring
		or target.side ~= "Enemy"
		or not target.alive
		or api.isBoss(target)
		or hpShare(target) >= state.execute
	then
		return false
	end
	announce(attacker, events, state.executeName)
	return true
end

-- The standing hero that takes a share of what an enemy's hit would do to `target` (TakeShare: Red
-- Protector's Father Figure), and the share. Nobody for a hit on himself.
function PassiveRunner.protector(battle: Battle, target: Fighter): (Fighter?, number)
	for _, hero in api.livingHeroes(battle) do
		local state = stateOf(hero)
		if hero ~= target and state and state.takeShare > 0 and not hero.sanctuary then
			return hero, state.takeShare
		end
	end
	return nil, 0
end

-- Whether a standing hero's passive stops enemy specials in Despair (Onslay's Psionic Dread).
function PassiveRunner.despairStops(battle: Battle): boolean
	for _, hero in api.livingHeroes(battle) do
		local state = stateOf(hero)
		if state and state.despairStops then
			return true
		end
	end
	return false
end

-- Whether a fallen hero is waiting to get back up (Revive): the wave isn't lost while one is.
function PassiveRunner.reviving(battle: Battle): boolean
	for _, hero in battle.fighters do
		local state = stateOf(hero)
		if state and state.revive and not hero.alive then
			return true
		end
	end
	return false
end

return PassiveRunner
