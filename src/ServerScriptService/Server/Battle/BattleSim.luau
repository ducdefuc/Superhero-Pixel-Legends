--!strict
-- One player's wave battle, worked out one tick at a time. It holds no Roblox instances:
-- BattleService calls step() on a timer and sends the events it returns to the player's client.
--
-- Both teams stand in a line, each fighter in its own place (enemies walk in to theirs first).
-- Every fighter has its own attack timer. When it runs out, a ranged fighter shoots the nearest
-- opponent from its place; a melee fighter dashes to the nearest opponent, hits it, stays a moment
-- and dashes back to its place. So only the fighters that are attacking move, each on its own
-- rhythm. A wave is cleared when every enemy is down; the run restarts from the last checkpoint
-- when every hero is down. Every BOSS_EVERY waves the boss comes (see Waves).
--
-- The heroes' HP and attack come from their level and grade (HeroStats). When the player changes the
-- team or levels its heroes, the wave starts over with it (changeTeam).
--
-- Heroes fill their energy by attacking and by getting hit. A hero with full energy fires its
-- ultimate when the player taps its card (requestUltimate) or when AUTO is on. The fight then
-- stands still for ULTIMATE_PAUSE while the client shows the cut-in, and then the ultimate hits.
--
-- In a battle where origins count, every hit (attacks and ultimates, both ways) is worth more or
-- less by the attacker's and target's origins (see Origins). They don't count in Infinite.
--
-- The equipped pet stands with the team but isn't a fighter: it can't be hit. Its passive raises the
-- heroes' stats for the whole battle, and its skill fires by itself every cooldown without stopping
-- the fight (PetDefinitions says what skills do). The skill's timer runs only while enemies are on
-- the screen and no ultimate plays, and carries over from wave to wave. The pet's team effects and
-- shields have timers of their own, apart from the heroes' ultimates.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local EnemyDefinitions = require(ReplicatedStorage.Features.Enemies.EnemyDefinitions)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local Origins = require(ReplicatedStorage.Features.Origins.Origins)
local PetConfig = require(ReplicatedStorage.Features.Pets.PetConfig)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local Waves = require(ReplicatedStorage.Features.Battle.Waves)

type BattleEvent = BattleTypes.BattleEvent
type FighterInfo = BattleTypes.FighterInfo
type FighterStats = BattleTypes.FighterStats
type Side = BattleTypes.Side
type Snapshot = BattleTypes.Snapshot
type TeamMember = BattleTypes.TeamMember
type BattlePet = BattleTypes.BattlePet
type PetEffect = BattleTypes.PetEffect
type SkillStep = PetDefinitions.SkillStep
type SkillTarget = PetDefinitions.SkillTarget

-- Distances smaller than this count as "already there", so rounding never leaves a fighter
-- stepping a tiny bit every tick instead of attacking.
local CLOSE_ENOUGH = 0.05

-- What a fighter is doing. Enemies start out walking to their place ("Entering"); after that a
-- fighter waits in its place ("Home") until its attack is ready. A melee fighter then dashes to
-- its target ("Dashing"), hits it, stays by it for STRIKE_PAUSE ("Striking") and dashes back to
-- its place ("Returning"). Ranged fighters never leave their place.
type Action = "Entering" | "Home" | "Dashing" | "Striking" | "Returning"

-- A shield a pet gave a hero: the damage it can still soak, and the seconds it has left.
type Shield = {
	amount: number,
	timer: number,
}

type Fighter = {
	id: number,
	side: Side,
	defId: string,
	slot: number,
	x: number,
	-- The fighter's place in its team's line.
	homeX: number,
	hp: number,
	maxHp: number,
	attack: number,
	attackInterval: number,
	range: number,
	ranged: boolean,
	moveSpeed: number,
	dashSpeed: number,
	critChance: number,
	-- Seconds until the next attack is ready. It only counts down while there's an opponent to
	-- attack, so every fighter starts a wave at a different moment of its rhythm.
	cooldown: number,
	action: Action,
	-- Who a dashing fighter is going for.
	target: Fighter?,
	-- For the client, which draws the teams in rows: who the fighter last dashed at (it heads back
	-- from them afterwards), and where its last dash tick left it and how close to its strike spot
	-- that was (0 at its place, 1 there). See moveEvent.
	towardId: number?,
	leaveX: number,
	leaveCloseness: number,
	-- Seconds of STRIKE_PAUSE left.
	strikeTimer: number,
	alive: boolean,
	-- Heroes only: ultimate energy, 0 to ENERGY_MAX.
	energy: number,
	-- Seconds left stuck in a web (Web Trap): no moving, no attacking.
	stunTimer: number,
	-- Heroes only: the damage their force bubble (Force Bubbles) can still soak, what it started
	-- with, and the seconds it has left.
	barrier: number,
	barrierMax: number,
	barrierTimer: number,
	-- Heroes only: the hero's level (0 for enemies).
	level: number,
	-- From its definition; nil for enemies without one, which are even with everyone.
	origin: Origins.Origin?,
	-- Heroes only: what the pet's passive multiplies the energy they charge by (1 without one), and
	-- their attack interval before the pet's attack speed. That interval sets the energy an attack
	-- charges, so faster attacks charge ultimates faster, as with the orders' haste.
	energyRate: number,
	chargeInterval: number,
	-- Heroes only: the shields pets gave them, oldest first (the oldest soaks damage first), and when
	-- they fell (the battle's count of falls at the time, 0 if never), for Phoenix's revive.
	shields: { Shield },
	fellAt: number,
}

type Phase = "Fighting" | "WaveBreak" | "Defeated"

-- A step of the pet's skill that lands later (its `delay`).
type PendingStep = {
	index: number,
	timer: number,
	-- The enemies the skill's earlier steps hit (LeastHpHit picks from them).
	hit: { [Fighter]: boolean },
}

-- The equipped pet in a battle.
type PetRun = {
	petId: string,
	quality: number,
	-- Its passive and skill at its grade (PetStats).
	passive: PetDefinitions.Passive,
	skill: PetDefinitions.Skill,
	-- Seconds until the skill is ready.
	timer: number,
	-- The team's average attack before the passive, counting heroes who have fallen. The skill's
	-- damage multiplies it.
	attack: number,
	pending: { PendingStep },
	-- The wave Phoenix's revive was last used in (0 if never).
	revivedWave: number,
	-- The pet's team effects: the seconds each has left, and its number meanwhile.
	damageTakenTimer: number,
	damageTaken: number,
	dodgeTimer: number,
	dodge: number,
	hasteTimer: number,
	haste: number,
	-- What the screen was last told about the timer (PetTimer): its whole seconds left, and whether
	-- it was counting down (nil before the first report).
	shownSeconds: number,
	shownRunning: boolean?,
}

-- An ultimate waiting for its cut-in to finish.
type CutIn = {
	hero: Fighter,
	timer: number,
}

export type Battle = {
	team: { TeamMember },
	rng: Random,
	-- Whether origins make hits worth more or less (see Origins). Not in Infinite.
	origins: boolean,
	wave: number,
	phase: Phase,
	-- Seconds left in the current wave break or defeat pause.
	phaseTimer: number,
	fighters: { Fighter },
	nextId: number,
	-- Fire ultimates as soon as they're charged.
	auto: boolean,
	-- Heroes (by fighter id) whose card was tapped: each fires as soon as it can.
	requested: { [number]: boolean },
	cutIn: CutIn?,
	-- Seconds until the next cut-in may start, while the last ultimate's animation plays.
	ultimateGap: number,
	-- Seconds of Shield Wall left, and the share of damage heroes take meanwhile.
	shieldTimer: number,
	shieldDamage: number,
	-- Seconds of Pulse Overdrive left, and what the heroes' damage is multiplied by meanwhile.
	boostTimer: number,
	boostDamage: number,
	-- Seconds of Trickster's Mirage left, and the chance an enemy attack on a hero misses meanwhile.
	dodgeTimer: number,
	dodgeChance: number,
	-- Seconds of the orders' haste left, and how much faster the heroes' attacks come meanwhile.
	hasteTimer: number,
	hasteRate: number,
	-- The pet the battle is fought with, as chosen (changeTeam compares it), and the pet itself.
	petChoice: BattlePet?,
	pet: PetRun?,
	-- How many heroes have fallen in this battle, to tell who fell last.
	falls: number,
}

local BattleSim = {}

local function emit(events: { BattleEvent }, event: BattleEvent)
	table.insert(events, event)
end

local function info(fighter: Fighter): FighterInfo
	return {
		id = fighter.id,
		side = fighter.side,
		defId = fighter.defId,
		slot = fighter.slot,
		x = fighter.x,
		hp = fighter.hp,
		maxHp = fighter.maxHp,
		ranged = fighter.ranged,
		energy = math.floor(fighter.energy),
		level = if fighter.side == "Hero" then fighter.level else nil,
	}
end

-- A random wait of up to one attack, so fighters don't all attack in step.
local function randomCooldown(battle: Battle, fighter: Fighter): number
	return battle.rng:NextNumber() * fighter.attackInterval
end

-- Adds a fighter at x whose place in the line is homeX. A fighter that isn't in its place yet
-- walks there first.
local function addFighter(
	battle: Battle,
	side: Side,
	defId: string,
	slot: number,
	x: number,
	homeX: number,
	stats: FighterStats,
	hpScale: number,
	attackScale: number
): Fighter
	local maxHp = math.round(stats.maxHp * hpScale)
	local fighter: Fighter = {
		id = battle.nextId,
		side = side,
		defId = defId,
		slot = slot,
		x = x,
		homeX = homeX,
		hp = maxHp,
		maxHp = maxHp,
		attack = stats.attack * attackScale,
		attackInterval = stats.attackInterval,
		range = stats.range,
		ranged = stats.range > BattleConfig.MELEE_RANGE,
		moveSpeed = stats.moveSpeed,
		dashSpeed = stats.moveSpeed * BattleConfig.DASH_SPEED_MULTIPLIER,
		critChance = stats.critChance,
		cooldown = 0,
		action = if math.abs(x - homeX) <= CLOSE_ENOUGH then "Home" else "Entering",
		target = nil,
		strikeTimer = 0,
		towardId = nil,
		leaveX = x,
		leaveCloseness = 0,
		alive = true,
		energy = 0,
		stunTimer = 0,
		barrier = 0,
		barrierMax = 0,
		barrierTimer = 0,
		level = 0,
		origin = nil,
		energyRate = 1,
		chargeInterval = stats.attackInterval,
		shields = {},
		fellAt = 0,
	}
	fighter.cooldown = randomCooldown(battle, fighter)
	battle.nextId += 1
	table.insert(battle.fighters, fighter)
	return fighter
end

local function spawnTeam(battle: Battle)
	local pet = battle.pet
	local passive = if pet then pet.passive else nil
	local totalAttack = 0
	for slot, member in battle.team do
		assert(HeroDefinitions[member.id], `Unknown hero id "{member.id}" in the team`)
		local stats = HeroStats.stats(member.id, member.level, member.grade)
		-- The stand-in boost on top of the levels, until balancing (see BattleConfig).
		local power = BattleConfig.TEST_TEAM_POWER
		totalAttack += stats.attack * power
		-- The pet's passive raises the team's stats for the whole battle.
		local hpScale = power * (1 + (if passive then passive.maxHp or 0 else 0))
		local attackScale = power * (1 + (if passive then passive.attack or 0 else 0))
		local x = BattleConfig.HERO_HOME_X[slot]
		local hero = addFighter(battle, "Hero", member.id, slot, x, x, stats, hpScale, attackScale)
		hero.level = member.level
		hero.origin = HeroDefinitions[member.id].origin
		if passive then
			hero.attackInterval = stats.attackInterval / (1 + (passive.attackSpeed or 0))
			hero.critChance += passive.critChance or 0
			hero.energyRate = 1 + (passive.energyGain or 0)
		end
	end
	if pet then
		pet.attack = if #battle.team > 0 then totalAttack / #battle.team else 0
	end
end

-- The place in the enemies' line of the enemy that arrives `order`th, out of `count`.
local function enemyHomeX(order: number, count: number): number
	local spacing = BattleConfig.ENEMY_HOME_SPACING
	if count > 1 then
		local room = BattleConfig.ENEMY_LINE_BACK_X - BattleConfig.ENEMY_LINE_FRONT_X
		spacing = math.min(spacing, room / (count - 1))
	end
	return BattleConfig.ENEMY_LINE_FRONT_X + (order - 1) * spacing
end

local function startWave(battle: Battle, wave: number, events: { BattleEvent })
	-- Drop the enemies that fell in the last wave; fallen heroes stay until they're revived.
	local kept = {}
	for _, fighter in battle.fighters do
		if fighter.side == "Hero" or fighter.alive then
			table.insert(kept, fighter)
		end
	end
	battle.fighters = kept
	battle.wave = wave
	battle.phase = "Fighting"
	emit(events, { kind = "WaveStart", wave = wave })

	-- A fresh start for every hero's rhythm, so they don't all go at the first enemy together.
	for _, fighter in battle.fighters do
		fighter.cooldown = randomCooldown(battle, fighter)
	end

	local hpScale, attackScale = Waves.statScale(wave)
	local enemyIds = Waves.enemiesFor(wave)
	for order, enemyId in enemyIds do
		local definition = EnemyDefinitions[enemyId]
		assert(definition, `Unknown enemy id "{enemyId}" in wave {wave}`)
		local x = BattleConfig.ENEMY_SPAWN_X + (order - 1) * BattleConfig.ENEMY_SPAWN_SPACING
		local homeX = enemyHomeX(order, #enemyIds)
		local fighter = addFighter(battle, "Enemy", enemyId, order, x, homeX, definition.stats, hpScale, attackScale)
		fighter.origin = definition.origin
		emit(events, { kind = "Spawn", fighter = info(fighter) })
	end
end

local function anyAlive(battle: Battle, side: Side): boolean
	for _, fighter in battle.fighters do
		if fighter.alive and fighter.side == side then
			return true
		end
	end
	return false
end

-- Whether the fighter is in the fight: heroes always are, enemies once they've walked to their
-- place. Only fighters in the fight attack and can be attacked.
local function inFight(fighter: Fighter): boolean
	return fighter.alive and fighter.action ~= "Entering"
end

-- The opponent in the fight closest to the fighter. That's usually the front of the other line,
-- or an opponent that has just dashed in.
local function nearestOpponent(battle: Battle, fighter: Fighter): Fighter?
	local nearest: Fighter? = nil
	local nearestGap = math.huge
	for _, other in battle.fighters do
		if other.side ~= fighter.side and inFight(other) then
			local gap = math.abs(other.x - fighter.x)
			if gap < nearestGap then
				nearest = other
				nearestGap = gap
			end
		end
	end
	return nearest
end

-- Living enemies an ultimate can hit: the ones that have taken their place in the line.
local function enemiesInReach(battle: Battle): { Fighter }
	local enemies = {}
	for _, fighter in battle.fighters do
		if fighter.side == "Enemy" and inFight(fighter) then
			table.insert(enemies, fighter)
		end
	end
	return enemies
end

local function isAt(fighter: Fighter, x: number): boolean
	return math.abs(x - fighter.x) <= CLOSE_ENOUGH
end

-- Moves the fighter toward x, as far as `speed` allows this tick. Returns whether it moved.
local function moveToward(fighter: Fighter, x: number, speed: number, dt: number): boolean
	local offset = x - fighter.x
	if math.abs(offset) <= CLOSE_ENOUGH then
		return false
	end
	fighter.x += math.sign(offset) * math.min(speed * dt, math.abs(offset))
	return true
end

local function gainEnergy(fighter: Fighter, amount: number, events: { BattleEvent })
	if fighter.side ~= "Hero" or not fighter.alive then
		return
	end
	local before = math.floor(fighter.energy)
	fighter.energy = math.min(fighter.energy + amount, BattleConfig.ENERGY_MAX)
	local after = math.floor(fighter.energy)
	if after ~= before then
		emit(events, { kind = "Energy", id = fighter.id, energy = after })
	end
end

-- The attacker's attack times multiplier, give or take DAMAGE_SPREAD.
local function rollDamage(battle: Battle, attacker: Fighter, multiplier: number): number
	local spread = 1 + (battle.rng:NextNumber() * 2 - 1) * BattleConfig.DAMAGE_SPREAD
	return math.max(1, math.round(attacker.attack * spread * multiplier))
end

-- The damage the pet's shields on a fighter can still soak.
local function shieldTotal(fighter: Fighter): number
	local total = 0
	for _, shield in fighter.shields do
		total += shield.amount
	end
	return total
end

-- The pet's shields on the fighter soak up to `damage`, oldest first; a used-up shield is gone.
-- Returns what they soaked.
local function soakShields(fighter: Fighter, damage: number): number
	local soaked = 0
	while soaked < damage and #fighter.shields > 0 do
		local shield = fighter.shields[1]
		local taken = math.min(shield.amount, damage - soaked)
		shield.amount -= taken
		soaked += taken
		if shield.amount <= 0 then
			table.remove(fighter.shields, 1)
		end
	end
	return soaked
end

local function dealDamage(
	battle: Battle,
	attacker: Fighter,
	target: Fighter,
	damage: number,
	crit: boolean,
	ultimate: boolean,
	events: { BattleEvent }
)
	local pet = battle.pet
	-- Trickster's Mirage and the pet's dodge: the attack may hit an illusion instead. Either can make
	-- it miss.
	if target.side == "Hero" and not ultimate then
		local heroDodge = if battle.dodgeTimer > 0 then battle.dodgeChance else 0
		local petDodge = if pet and pet.dodgeTimer > 0 then pet.dodge else 0
		local missChance = 1 - (1 - heroDodge) * (1 - petDodge)
		if missChance > 0 and battle.rng:NextNumber() < missChance then
			emit(events, { kind = "Miss", source = attacker.id, target = target.id })
			return
		end
	end
	local matchup: Origins.Matchup = if battle.origins then Origins.matchup(attacker.origin, target.origin) else "Even"
	if matchup ~= "Even" then
		damage = math.max(1, math.round(damage * Origins.damageMultiplier(matchup)))
	end
	if attacker.side == "Hero" and battle.boostTimer > 0 then
		damage = math.max(1, math.round(damage * battle.boostDamage))
	end
	if target.side == "Hero" and battle.shieldTimer > 0 then
		damage = math.max(1, math.round(damage * battle.shieldDamage))
	end
	-- The pet: the damage taken while its effect lasts, and its passive's cut all the time. Apart
	-- from Shield Wall's, so both count.
	if target.side == "Hero" and pet then
		local taken = if pet.damageTakenTimer > 0 then pet.damageTaken else 1
		local cut = taken * (1 - (pet.passive.damageReduction or 0))
		if cut ~= 1 then
			damage = math.max(1, math.round(damage * cut))
		end
	end
	-- Force Bubbles, then the pet's shields: each soaks what it can. The bubble pops when it's used up.
	local bubbleSoak = math.min(target.barrier, damage)
	if bubbleSoak > 0 then
		target.barrier -= bubbleSoak
		if target.barrier <= 0 then
			target.barrier = 0
			target.barrierTimer = 0
		end
	end
	local shieldSoak = if #target.shields > 0 then soakShields(target, damage - bubbleSoak) else 0
	damage -= bubbleSoak + shieldSoak
	-- A hit they soak whole has no Hit event (blocked), so these say who attacked.
	if bubbleSoak > 0 then
		emit(events, {
			kind = "Barrier",
			id = target.id,
			amount = target.barrier,
			max = target.barrierMax,
			source = attacker.id,
			blocked = damage <= 0,
		})
	end
	if shieldSoak > 0 then
		emit(events, {
			kind = "PetShield",
			id = target.id,
			amount = shieldTotal(target),
			source = attacker.id,
			blocked = damage <= 0,
		})
	end
	if damage <= 0 then
		return
	end
	target.hp = math.max(target.hp - damage, 0)
	emit(events, {
		kind = "Hit",
		source = attacker.id,
		target = target.id,
		damage = damage,
		crit = crit,
		hp = target.hp,
		ultimate = ultimate,
		matchup = if matchup ~= "Even" then matchup else nil,
	})
	if target.hp <= 0 then
		target.alive = false
		battle.requested[target.id] = nil
		if target.side == "Hero" then
			battle.falls += 1
			target.fellAt = battle.falls
		end
		emit(events, { kind = "Death", id = target.id })
	else
		gainEnergy(target, damage / target.maxHp * BattleConfig.ENERGY_FROM_DAMAGE * target.energyRate, events)
	end
end

local function strike(battle: Battle, attacker: Fighter, target: Fighter, events: { BattleEvent })
	local crit = battle.rng:NextNumber() < attacker.critChance
	local damage = rollDamage(battle, attacker, if crit then BattleConfig.CRIT_MULTIPLIER else 1)
	dealDamage(battle, attacker, target, damage, crit, false, events)
	local energyPerAttack = attacker.chargeInterval
		/ BattleConfig.ENERGY_FILL_SECONDS
		* BattleConfig.ENERGY_MAX
		* attacker.energyRate
	gainEnergy(attacker, energyPerAttack, events)
end

-- Moves the fighter toward x at `speed` and notes it for a Move event if it moved.
local function travel(fighter: Fighter, x: number, speed: number, dt: number, moved: { Fighter })
	if moveToward(fighter, x, speed, dt) then
		table.insert(moved, fighter)
	end
end

-- One tick of a melee fighter's dash. It hits the target on the first tick it starts within range,
-- so the client has already moved it there when the hit shows. If the target falls on the way, it
-- goes for the nearest opponent instead, or back to its place when there's none.
local function dash(battle: Battle, fighter: Fighter, dt: number, events: { BattleEvent }, moved: { Fighter })
	local target = fighter.target
	if target == nil or not inFight(target) then
		target = nearestOpponent(battle, fighter)
		fighter.target = target
	end
	if target == nil then
		fighter.action = "Returning"
		return
	end
	if math.abs(target.x - fighter.x) <= fighter.range + CLOSE_ENOUGH then
		strike(battle, fighter, target, events)
		fighter.action = "Striking"
		fighter.target = nil
		fighter.strikeTimer = BattleConfig.STRIKE_PAUSE
		return
	end
	-- Heroes come at their target from the left, enemies from the right.
	local side = if fighter.side == "Hero" then -1 else 1
	travel(fighter, target.x + side * fighter.range, fighter.dashSpeed, dt, moved)
end

local function act(battle: Battle, fighter: Fighter, dt: number, events: { BattleEvent }, moved: { Fighter })
	if fighter.stunTimer > 0 then
		return
	end
	if fighter.action == "Entering" then
		travel(fighter, fighter.homeX, fighter.moveSpeed, dt, moved)
		if isAt(fighter, fighter.homeX) then
			fighter.action = "Home"
		end
		return
	end

	local opponent = nearestOpponent(battle, fighter)
	if opponent then
		-- The orders' haste and the pet's: the heroes' attack timers run faster.
		local rate = 1
		if fighter.side == "Hero" then
			local pet = battle.pet
			if battle.hasteTimer > 0 then
				rate *= battle.hasteRate
			end
			if pet and pet.hasteTimer > 0 then
				rate *= pet.haste
			end
		end
		fighter.cooldown = math.max(fighter.cooldown - dt * rate, 0)
	end
	-- The attack's timer restarts as it begins, so a dash doesn't slow a fighter's rhythm down
	-- (unless the trip takes longer than its attackInterval).
	if fighter.action == "Home" and opponent and fighter.cooldown <= 0 then
		fighter.cooldown = fighter.attackInterval
		if fighter.ranged then
			strike(battle, fighter, opponent, events)
		else
			fighter.action = "Dashing"
			fighter.target = opponent
		end
	end

	if fighter.action == "Dashing" then
		dash(battle, fighter, dt, events, moved)
	elseif fighter.action == "Striking" then
		fighter.strikeTimer -= dt
		if fighter.strikeTimer <= 0 then
			fighter.action = "Returning"
		end
	end
	if fighter.action == "Returning" then
		travel(fighter, fighter.homeX, fighter.dashSpeed, dt, moved)
		if isAt(fighter, fighter.homeX) then
			fighter.action = "Home"
		end
	end
end

-- Counts down one of the pet's team effects. Returns its new timer.
local function countDownPetEffect(timer: number, effect: PetEffect, dt: number, events: { BattleEvent }): number
	if timer <= 0 then
		return 0
	end
	timer -= dt
	if timer <= 0 then
		emit(events, { kind = "PetEffect", effect = effect, active = false })
		return 0
	end
	return timer
end

-- Counts down Shield Wall, Pulse Overdrive, Trickster's Mirage, the orders, the pet's effects and
-- shields, force bubbles and webs.
local function tickStatuses(battle: Battle, dt: number, events: { BattleEvent })
	if battle.shieldTimer > 0 then
		battle.shieldTimer -= dt
		if battle.shieldTimer <= 0 then
			battle.shieldTimer = 0
			emit(events, { kind = "TeamShield", active = false })
		end
	end
	if battle.boostTimer > 0 then
		battle.boostTimer -= dt
		if battle.boostTimer <= 0 then
			battle.boostTimer = 0
			emit(events, { kind = "TeamBoost", active = false })
		end
	end
	if battle.dodgeTimer > 0 then
		battle.dodgeTimer -= dt
		if battle.dodgeTimer <= 0 then
			battle.dodgeTimer = 0
			emit(events, { kind = "TeamDodge", active = false })
		end
	end
	if battle.hasteTimer > 0 then
		battle.hasteTimer -= dt
		if battle.hasteTimer <= 0 then
			battle.hasteTimer = 0
			emit(events, { kind = "TeamHaste", active = false })
		end
	end
	local pet = battle.pet
	if pet then
		pet.damageTakenTimer = countDownPetEffect(pet.damageTakenTimer, "DamageTaken", dt, events)
		pet.dodgeTimer = countDownPetEffect(pet.dodgeTimer, "Dodge", dt, events)
		pet.hasteTimer = countDownPetEffect(pet.hasteTimer, "Haste", dt, events)
	end
	for _, fighter in battle.fighters do
		if #fighter.shields > 0 then
			local kept = {}
			for _, shield in fighter.shields do
				shield.timer -= dt
				if shield.timer > 0 then
					table.insert(kept, shield)
				end
			end
			if #kept < #fighter.shields then
				fighter.shields = kept
				emit(events, { kind = "PetShield", id = fighter.id, amount = shieldTotal(fighter) })
			end
		end
	end
	for _, fighter in battle.fighters do
		if fighter.barrierTimer > 0 then
			fighter.barrierTimer -= dt
			if fighter.barrierTimer <= 0 then
				fighter.barrierTimer = 0
				fighter.barrier = 0
				emit(events, { kind = "Barrier", id = fighter.id, amount = 0, max = fighter.barrierMax })
			end
		end
	end
	for _, fighter in battle.fighters do
		if fighter.stunTimer > 0 then
			fighter.stunTimer -= dt
			if fighter.stunTimer <= 0 then
				fighter.stunTimer = 0
				if fighter.alive then
					emit(events, { kind = "Stun", id = fighter.id, active = false })
				end
			end
		end
	end
end

local function isCharged(fighter: Fighter): boolean
	return fighter.side == "Hero" and fighter.alive and fighter.energy >= BattleConfig.ENERGY_MAX
end

-- Starts the cut-in for the first charged hero that was tapped (or any charged hero with AUTO on),
-- front slot first, once an enemy is in reach and the last ultimate has played out.
local function startReadyUltimate(battle: Battle, events: { BattleEvent })
	if battle.ultimateGap > 0 or #enemiesInReach(battle) == 0 then
		return
	end
	local chosen: Fighter? = nil
	for _, fighter in battle.fighters do
		if isCharged(fighter) and battle.requested[fighter.id] then
			chosen = fighter
			break
		end
	end
	if chosen == nil and battle.auto then
		for _, fighter in battle.fighters do
			if isCharged(fighter) then
				chosen = fighter
				break
			end
		end
	end
	if chosen then
		battle.requested[chosen.id] = nil
		battle.cutIn = { hero = chosen, timer = BattleConfig.ULTIMATE_PAUSE }
		emit(events, { kind = "UltimateStart", id = chosen.id })
	end
end

local function useUltimate(battle: Battle, hero: Fighter, events: { BattleEvent })
	local ultimate = HeroDefinitions[hero.defId].ultimate
	hero.energy = 0
	-- The ultimate takes the hero's turn: his attack timer starts over, and doesn't run out before
	-- the ultimate has played out (ULTIMATE_GAP), so he doesn't run off to attack while the client
	-- still shows him flying to the enemies and back.
	hero.cooldown = math.max(hero.attackInterval, BattleConfig.ULTIMATE_GAP)
	if hero.action == "Dashing" then
		-- He was on his way to attack: the ultimate takes that attack's place, and he heads back.
		hero.action = "Returning"
		hero.target = nil
	end
	battle.ultimateGap = BattleConfig.ULTIMATE_GAP
	emit(events, { kind = "Energy", id = hero.id, energy = 0 })
	emit(events, { kind = "Ultimate", id = hero.id })

	-- Front to back, by places in the line, so the client can show the hits in the order they land.
	local targets = enemiesInReach(battle)
	table.sort(targets, function(a, b)
		return a.homeX < b.homeX
	end)
	local function hit(target: Fighter, multiplier: number?)
		dealDamage(battle, hero, target, rollDamage(battle, hero, multiplier or ultimate.power), false, true, events)
	end
	-- The targets still standing, front to back.
	local function standing(): { Fighter }
		local list = {}
		for _, enemy in targets do
			if enemy.alive then
				table.insert(list, enemy)
			end
		end
		return list
	end
	-- Of the targets still standing, the one `better` picks over all others.
	local function pick(better: (Fighter, Fighter) -> boolean): Fighter?
		local best: Fighter? = nil
		for _, enemy in standing() do
			if best == nil or better(enemy, best) then
				best = enemy
			end
		end
		return best
	end
	local function stun(enemy: Fighter)
		if not enemy.alive then
			return
		end
		if enemy.stunTimer <= 0 then
			emit(events, { kind = "Stun", id = enemy.id, active = true })
		end
		enemy.stunTimer = math.max(enemy.stunTimer, ultimate.seconds or 0)
	end
	-- The enemies within reach of the front of their line. Measured by places in the line, so an
	-- enemy that happens to be dashing doesn't move the front.
	local function frontEnemies(): { Fighter }
		local frontX = math.huge
		for _, enemy in targets do
			frontX = math.min(frontX, enemy.homeX)
		end
		local front = {}
		for _, enemy in targets do
			if enemy.homeX <= frontX + (ultimate.reach or 0) then
				table.insert(front, enemy)
			end
		end
		return front
	end

	if ultimate.kind == "ShieldWall" or ultimate.kind == "ReactorBarrier" or ultimate.kind == "ElasticWall" then
		if battle.shieldTimer <= 0 then
			emit(events, { kind = "TeamShield", active = true })
		end
		battle.shieldTimer = ultimate.seconds or 0
		battle.shieldDamage = ultimate.damageTaken or 1
	elseif ultimate.kind == "PulseOverdrive" then
		if battle.boostTimer <= 0 then
			emit(events, { kind = "TeamBoost", active = true })
		end
		battle.boostTimer = ultimate.seconds or 0
		battle.boostDamage = ultimate.damageDealt or 1
	elseif ultimate.kind == "RadiantAegis" then
		-- Both at once: the boost and the shield.
		if battle.boostTimer <= 0 then
			emit(events, { kind = "TeamBoost", active = true })
		end
		battle.boostTimer = ultimate.seconds or 0
		battle.boostDamage = ultimate.damageDealt or 1
		if battle.shieldTimer <= 0 then
			emit(events, { kind = "TeamShield", active = true })
		end
		battle.shieldTimer = ultimate.seconds or 0
		battle.shieldDamage = ultimate.damageTaken or 1
	elseif ultimate.kind == "EmpathicBloom" or ultimate.kind == "TimeLoop" then
		-- Every hero gets heal of their max HP back; Time Loop also brings the fallen back, in their
		-- places, with that much.
		for _, fighter in battle.fighters do
			local revive = ultimate.kind == "TimeLoop" and not fighter.alive
			if fighter.side == "Hero" and (fighter.alive or revive) then
				local amount = math.round(fighter.maxHp * (ultimate.heal or 0))
				if revive then
					fighter.alive = true
					fighter.hp = math.max(1, math.min(amount, fighter.maxHp))
					fighter.x = fighter.homeX
					fighter.action = "Home"
					fighter.target = nil
					fighter.stunTimer = 0
					fighter.cooldown = fighter.attackInterval
					emit(events, { kind = "Heal", id = fighter.id, hp = fighter.hp, revived = true, x = fighter.x })
				elseif fighter.hp < fighter.maxHp then
					fighter.hp = math.min(fighter.maxHp, fighter.hp + amount)
					emit(events, { kind = "Heal", id = fighter.id, hp = fighter.hp, revived = false, x = fighter.x })
				end
			end
		end
	elseif ultimate.kind == "WebTrap" then
		for _, enemy in targets do
			stun(enemy)
		end
	elseif ultimate.kind == "Mirage" then
		if battle.dodgeTimer <= 0 then
			emit(events, { kind = "TeamDodge", active = true })
		end
		battle.dodgeTimer = ultimate.seconds or 0
		battle.dodgeChance = ultimate.dodge or 0
	elseif ultimate.kind == "ForceBubbles" then
		for _, fighter in battle.fighters do
			if fighter.side == "Hero" and fighter.alive then
				fighter.barrierMax = math.round(fighter.maxHp * (ultimate.absorb or 0))
				fighter.barrier = fighter.barrierMax
				fighter.barrierTimer = ultimate.seconds or 0
				emit(events, { kind = "Barrier", id = fighter.id, amount = fighter.barrier, max = fighter.barrierMax })
			end
		end
	elseif
		ultimate.kind == "Unibeam"
		or ultimate.kind == "FeralLunge"
		or ultimate.kind == "TitaniumHaymaker"
		or ultimate.kind == "AnnihilationRay"
	then
		local strongest: Fighter? = nil
		for _, enemy in targets do
			if strongest == nil or enemy.hp > strongest.hp then
				strongest = enemy
			end
		end
		if strongest then
			hit(strongest)
		end
	elseif ultimate.kind == "RageSmash" or ultimate.kind == "GrenadeBarrage" then
		for _, enemy in frontEnemies() do
			hit(enemy)
		end
	elseif
		ultimate.kind == "BoulderCrash"
		or ultimate.kind == "ShieldCharge"
		or ultimate.kind == "SeismicSlam"
		or ultimate.kind == "RootSnare"
		or ultimate.kind == "IronSphere"
	then
		-- Each enemy's hit comes before its stun, so the client can show both when the hero lands.
		for _, enemy in frontEnemies() do
			hit(enemy)
			stun(enemy)
		end
	elseif ultimate.kind == "TendrilEruption" or ultimate.kind == "TimeRift" or ultimate.kind == "ChaosPortal" then
		-- The same, on every enemy on the screen: unlike other ultimates it also reaches the ones
		-- still walking in to their places (a stunned one stops where it is).
		for _, fighter in battle.fighters do
			if fighter.side == "Enemy" and fighter.alive and fighter.x <= BattleConfig.ARENA_WIDTH then
				hit(fighter)
				stun(fighter)
			end
		end
	elseif ultimate.kind == "QuantumQuake" then
		-- Every enemy on the screen like Tendril Eruption, but only stunned: it does no damage.
		for _, fighter in battle.fighters do
			if fighter.side == "Enemy" and fighter.alive and fighter.x <= BattleConfig.ARENA_WIDTH then
				stun(fighter)
			end
		end
	elseif ultimate.kind == "ThunderStorm" or ultimate.kind == "BladeField" then
		-- Every enemy on the screen, like Tendril Eruption, front to back, without the stun.
		local struck = {}
		for _, fighter in battle.fighters do
			if fighter.side == "Enemy" and fighter.alive and fighter.x <= BattleConfig.ARENA_WIDTH then
				table.insert(struck, fighter)
			end
		end
		table.sort(struck, function(a, b)
			return a.x < b.x
		end)
		for _, enemy in struck do
			hit(enemy)
		end
	elseif
		ultimate.kind == "GemCataclysm"
		or ultimate.kind == "BoundingFury"
		or ultimate.kind == "ApeSpirit"
		or ultimate.kind == "BinaryBeam"
		or ultimate.kind == "EmeraldHex"
		or ultimate.kind == "OpticBlast"
		or ultimate.kind == "WingStorm"
	then
		for _, enemy in targets do
			hit(enemy)
		end
	elseif ultimate.kind == "ShockChain" or ultimate.kind == "WebBarrage" or ultimate.kind == "MindLock" then
		for _, enemy in targets do
			hit(enemy)
			stun(enemy)
		end
	elseif ultimate.kind == "MachBlitz" or ultimate.kind == "FullArsenal" then
		-- One run through the line per pass, hitting whoever is still standing.
		for _ = 1, ultimate.hits or 1 do
			for _, enemy in standing() do
				hit(enemy)
			end
		end
	elseif ultimate.kind == "KatanaCyclone" then
		for _, enemy in targets do
			hit(enemy)
		end
		if hero.alive and hero.hp < hero.maxHp then
			hero.hp = math.min(hero.maxHp, hero.hp + math.round(hero.maxHp * (ultimate.heal or 0)))
			emit(events, { kind = "Heal", id = hero.id, hp = hero.hp, revived = false, x = hero.x })
		end
	elseif ultimate.kind == "KineticBurst" then
		for _, enemy in targets do
			hit(enemy)
		end
		for _, fighter in battle.fighters do
			if fighter ~= hero and fighter.side == "Hero" and fighter.alive then
				gainEnergy(fighter, ultimate.energy or 0, events)
			end
		end
	elseif ultimate.kind == "ArmShockwave" or ultimate.kind == "ExplosiveArrow" then
		-- The front enemy takes the punch, and the shockwave goes on through the rest of the line.
		for index, enemy in targets do
			hit(enemy, if index == 1 then ultimate.power else ultimate.splash or 0)
		end
	elseif
		ultimate.kind == "SpearStorm"
		or ultimate.kind == "UnseenFrenzy"
		or ultimate.kind == "Reaping"
		or ultimate.kind == "TwinBlasters"
		or ultimate.kind == "PulseBarrage"
		or ultimate.kind == "CubeSurge"
	then
		-- Every hit picks its enemy again, so one that falls hands the rest on to the next.
		local function better(a: Fighter, b: Fighter): boolean
			if ultimate.kind == "SpearStorm" or ultimate.kind == "TwinBlasters" then
				return a.homeX < b.homeX
			elseif ultimate.kind == "UnseenFrenzy" or ultimate.kind == "PulseBarrage" then
				return a.hp > b.hp
			end
			return a.hp < b.hp
		end
		for _ = 1, ultimate.hits or 1 do
			local target = pick(better)
			if target == nil then
				break
			end
			hit(target)
		end
	elseif ultimate.kind == "Ricochet" or ultimate.kind == "TenRings" or ultimate.kind == "FireTornado" then
		-- Each hit goes to the next enemy standing along the line from the last one hit (by places),
		-- so one that falls is simply skipped. Ten Rings and Fire Tornado go front to back and start over
		-- at the front; Ricochet turns around at either end.
		local lastX = -math.huge
		local forward = true
		for _ = 1, ultimate.hits or 1 do
			local line = standing()
			if #line == 0 then
				break
			end
			local function nextAlong(ahead: boolean): Fighter?
				local found: Fighter? = nil
				for _, enemy in line do
					local beyond = if ahead then enemy.homeX > lastX else enemy.homeX < lastX
					if beyond and (found == nil or math.abs(enemy.homeX - lastX) < math.abs(found.homeX - lastX)) then
						found = enemy
					end
				end
				return found
			end
			local target = nextAlong(forward)
			if target == nil then
				if ultimate.kind ~= "Ricochet" then
					target = line[1]
				else
					forward = not forward
					-- With one enemy left it takes every bounce.
					target = nextAlong(forward) or line[1]
				end
			end
			hit(target)
			lastX = target.homeX
		end
	elseif ultimate.kind == "ThornLash" then
		-- The enemy furthest back in the line (by places, like frontEnemies), hit before it's stunned.
		local back: Fighter? = nil
		for _, enemy in targets do
			if back == nil or enemy.homeX > back.homeX then
				back = enemy
			end
		end
		if back then
			hit(back)
			stun(back)
		end
	elseif
		ultimate.kind == "ArrowRain"
		or ultimate.kind == "DaggerVolley"
		or ultimate.kind == "PumpkinBombs"
		or ultimate.kind == "ThunderSquall"
	then
		for _ = 1, ultimate.hits or 1 do
			local line = standing()
			if #line == 0 then
				break
			end
			hit(line[battle.rng:NextInteger(1, #line)])
		end
	elseif ultimate.kind == "FieldOrders" then
		if battle.hasteTimer <= 0 then
			emit(events, { kind = "TeamHaste", active = true })
		end
		battle.hasteTimer = ultimate.seconds or 0
		battle.hasteRate = ultimate.attackSpeed or 1
		for _, fighter in battle.fighters do
			if fighter ~= hero and fighter.side == "Hero" and fighter.alive then
				gainEnergy(fighter, ultimate.energy or 0, events)
			end
		end
	end
end

-- The equipped pet in a new battle, or nil if the pet isn't known. Like every battle, it starts on
-- a full cooldown.
local function newPetRun(choice: BattlePet): PetRun?
	if PetDefinitions[choice.petId] == nil then
		return nil
	end
	local skill = PetStats.skill(choice.petId, choice.quality)
	return {
		petId = choice.petId,
		quality = choice.quality,
		passive = PetStats.passive(choice.petId, choice.quality),
		skill = skill,
		timer = skill.cooldown,
		attack = 0,
		pending = {},
		revivedWave = 0,
		damageTakenTimer = 0,
		damageTaken = 1,
		dodgeTimer = 0,
		dodge = 0,
		hasteTimer = 0,
		haste = 1,
		shownSeconds = -1,
		shownRunning = nil,
	}
end

-- Every living hero, front slot first.
local function livingHeroes(battle: Battle): { Fighter }
	local heroes = {}
	for _, fighter in battle.fighters do
		if fighter.side == "Hero" and fighter.alive then
			table.insert(heroes, fighter)
		end
	end
	return heroes
end

-- Sorts enemies front to back by where they stand (`x`) or by their places in the line (`homeX`).
-- Two at the same spot go by their places, then by the order they came in, so the order is always
-- the same.
local function sortFrontToBack(enemies: { Fighter }, by: "x" | "homeX")
	table.sort(enemies, function(a, b)
		local aAt, bAt = if by == "x" then a.x else a.homeX, if by == "x" then b.x else b.homeX
		if aAt ~= bAt then
			return aAt < bAt
		elseif a.homeX ~= b.homeX then
			return a.homeX < b.homeX
		end
		return a.id < b.id
	end)
end

-- Living enemies on the screen, the ones still walking in too, front to back.
local function enemiesOnScreen(battle: Battle): { Fighter }
	local enemies = {}
	for _, fighter in battle.fighters do
		if fighter.side == "Enemy" and fighter.alive and fighter.x <= BattleConfig.ARENA_WIDTH then
			table.insert(enemies, fighter)
		end
	end
	sortFrontToBack(enemies, "x")
	return enemies
end

-- The enemies a step of the pet's skill can pick from, front to back so that ties go to the front:
-- the ones on the screen for AllVisible, the living ones an earlier step hit for LeastHpHit, and
-- otherwise the ones in reach (by places in the line, so a dashing enemy doesn't move the front).
local function petCandidates(battle: Battle, target: SkillTarget, hit: { [Fighter]: boolean }): { Fighter }
	if target == "AllVisible" then
		return enemiesOnScreen(battle)
	end
	local enemies = {}
	if target == "LeastHpHit" then
		for _, fighter in battle.fighters do
			if fighter.alive and hit[fighter] then
				table.insert(enemies, fighter)
			end
		end
	else
		enemies = enemiesInReach(battle)
	end
	sortFrontToBack(enemies, "homeX")
	return enemies
end

-- Of the candidates (front to back), the one a single-target step goes for.
local function pickTarget(target: SkillTarget, candidates: { Fighter }): Fighter
	local best = candidates[1]
	for index = 2, #candidates do
		local enemy = candidates[index]
		local better = if target == "Back"
			then enemy.homeX > best.homeX
			elseif target == "LeastHp" or target == "LeastHpHit" then enemy.hp < best.hp
			elseif target == "MostHp" then enemy.hp > best.hp
			else false
		if better then
			best = enemy
		end
	end
	return best
end

-- One hit from the pet's skill. Pet hits never crit, and nothing cuts them (only heroes dodge or
-- have shields).
local function petHit(enemy: Fighter, damage: number, events: { BattleEvent })
	enemy.hp = math.max(enemy.hp - damage, 0)
	emit(events, {
		kind = "Hit",
		source = 0,
		target = enemy.id,
		damage = damage,
		crit = false,
		hp = enemy.hp,
		ultimate = false,
		pet = true,
	})
	if enemy.hp <= 0 then
		enemy.alive = false
		emit(events, { kind = "Death", id = enemy.id })
	end
end

-- Stuns an enemy for `seconds`, or PetConfig.BOSS_STUN of that for a boss. A longer stun it's
-- already in stays.
local function petStun(enemy: Fighter, seconds: number, events: { BattleEvent })
	if not enemy.alive or seconds <= 0 then
		return
	end
	local definition = EnemyDefinitions[enemy.defId]
	if definition and definition.boss then
		seconds *= PetConfig.BOSS_STUN
	end
	if enemy.stunTimer <= 0 then
		emit(events, { kind = "Stun", id = enemy.id, active = true })
	end
	enemy.stunTimer = math.max(enemy.stunTimer, seconds)
end

-- A step on enemies: `hits` times, each picking its target as it lands, so a hit after a kill goes
-- to the next enemy. Each hit is `damage` times the team's average attack, give or take
-- DAMAGE_SPREAD, then the stun.
local function enemyStep(
	battle: Battle,
	pet: PetRun,
	step: SkillStep,
	hit: { [Fighter]: boolean },
	events: { BattleEvent },
	targets: { number }
)
	local function strikeOnce(enemy: Fighter)
		hit[enemy] = true
		if not table.find(targets, enemy.id) then
			table.insert(targets, enemy.id)
		end
		if step.damage then
			local spread = 1 + (battle.rng:NextNumber() * 2 - 1) * BattleConfig.DAMAGE_SPREAD
			petHit(enemy, math.max(1, math.round(pet.attack * spread * step.damage)), events)
		end
		petStun(enemy, step.stun or 0, events)
	end
	for _ = 1, step.hits or 1 do
		local candidates = petCandidates(battle, step.target, hit)
		if #candidates == 0 then
			break
		end
		if step.target == "AllInReach" or step.target == "AllVisible" then
			for _, enemy in candidates do
				strikeOnce(enemy)
			end
		else
			strikeOnce(pickTarget(step.target, candidates))
		end
	end
end

-- Starts one of the pet's team effects, or starts it over with this step's number if it's going.
local function startPetEffect(pet: PetRun, effect: PetEffect, value: number, seconds: number, events: { BattleEvent })
	local going
	if effect == "DamageTaken" then
		going = pet.damageTakenTimer > 0
		pet.damageTaken = value
		pet.damageTakenTimer = seconds
	elseif effect == "Dodge" then
		going = pet.dodgeTimer > 0
		pet.dodge = value
		pet.dodgeTimer = seconds
	else
		going = pet.hasteTimer > 0
		pet.haste = value
		pet.hasteTimer = seconds
	end
	if not going and seconds > 0 then
		emit(events, { kind = "PetEffect", effect = effect, active = true })
	end
end

-- A step on the team: these heroes heal, get energy, get shields and get the timed effects.
local function teamStep(pet: PetRun, step: SkillStep, heroes: { Fighter }, events: { BattleEvent }, targets: { number })
	for _, hero in heroes do
		table.insert(targets, hero.id)
	end
	local heal = step.heal
	if heal then
		for _, hero in heroes do
			if hero.hp < hero.maxHp then
				hero.hp = math.min(hero.maxHp, hero.hp + math.round(hero.maxHp * heal))
				emit(events, { kind = "Heal", id = hero.id, hp = hero.hp, revived = false, x = hero.x })
			end
		end
	end
	local energy = step.energy
	if energy then
		for _, hero in heroes do
			gainEnergy(hero, energy, events)
		end
	end
	local seconds = step.seconds or 0
	if (step.shield or step.shieldPool) and seconds > 0 then
		local before: { [Fighter]: number } = {}
		for _, hero in heroes do
			before[hero] = shieldTotal(hero)
		end
		local function addShield(hero: Fighter, amount: number)
			if amount >= 1 then
				table.insert(hero.shields, { amount = amount, timer = seconds })
			end
		end
		local shield = step.shield
		if shield then
			for _, hero in heroes do
				addShield(hero, math.round(hero.maxHp * shield))
			end
		end
		local shieldPool = step.shieldPool
		if shieldPool then
			-- Shared out to the heroes with the least HP left (as a share of their max HP) first,
			-- until each has the cap in shields.
			local pool = 0
			for _, hero in heroes do
				pool += hero.maxHp * shieldPool
			end
			pool = math.round(pool)
			local order = table.clone(heroes)
			table.sort(order, function(a, b)
				local shareA, shareB = a.hp / a.maxHp, b.hp / b.maxHp
				if shareA ~= shareB then
					return shareA < shareB
				end
				return a.slot < b.slot
			end)
			for _, hero in order do
				local room = math.round(hero.maxHp * (step.shieldCap or 1)) - shieldTotal(hero)
				local given = math.min(room, pool)
				if given >= 1 then
					addShield(hero, given)
					pool -= given
				end
			end
		end
		for _, hero in heroes do
			local total = shieldTotal(hero)
			if total ~= before[hero] then
				emit(events, { kind = "PetShield", id = hero.id, amount = total })
			end
		end
	end
	if step.damageTaken then
		startPetEffect(pet, "DamageTaken", step.damageTaken, seconds, events)
	end
	if step.dodge then
		startPetEffect(pet, "Dodge", step.dodge, seconds, events)
	end
	if step.haste then
		startPetEffect(pet, "Haste", step.haste, seconds, events)
	end
end

-- One step of the pet's skill lands: a PetStep event, then what it does. `revive` is the hero
-- Phoenix's revive brings back with this step, if any.
local function runPetStep(
	battle: Battle,
	pet: PetRun,
	index: number,
	hit: { [Fighter]: boolean },
	events: { BattleEvent },
	revive: Fighter?
)
	local step = pet.skill.steps[index]
	local targets: { number } = {}
	emit(events, { kind = "PetStep", pet = pet.petId, step = index, targets = targets })
	if step.target ~= "Team" then
		enemyStep(battle, pet, step, hit, events, targets)
		return
	end
	local heroes = livingHeroes(battle)
	local rule = pet.skill.revive
	if revive and rule then
		-- The fallen hero gets back up in their place, with HP for each hero standing and no energy,
		-- and the heroes standing get the revive's heal and energy in place of this step's.
		local share = math.min(rule.hpPerHero * #heroes, rule.hpCap)
		revive.alive = true
		revive.hp = math.max(1, math.min(math.round(revive.maxHp * share), revive.maxHp))
		revive.x = revive.homeX
		revive.action = "Home"
		revive.target = nil
		revive.stunTimer = 0
		revive.cooldown = revive.attackInterval
		table.insert(targets, revive.id)
		emit(events, { kind = "Heal", id = revive.id, hp = revive.hp, revived = true, x = revive.x })
		if revive.energy > 0 then
			revive.energy = 0
			emit(events, { kind = "Energy", id = revive.id, energy = 0 })
		end
		step = { target = "Team", heal = rule.heal, energy = rule.energy }
	end
	teamStep(pet, step, heroes, events, targets)
end

-- The pet fires its skill: each step lands now, or after its delay.
local function firePetSkill(battle: Battle, pet: PetRun, events: { BattleEvent })
	emit(events, { kind = "PetSkill", pet = pet.petId })
	-- Phoenix's revive, once a wave: the hero who fell last, if a hero is down.
	local fallen: Fighter? = nil
	if pet.skill.revive and pet.revivedWave ~= battle.wave then
		for _, fighter in battle.fighters do
			if fighter.side == "Hero" and not fighter.alive and (fallen == nil or fighter.fellAt > fallen.fellAt) then
				fallen = fighter
			end
		end
		if fallen then
			pet.revivedWave = battle.wave
		end
	end
	local hit: { [Fighter]: boolean } = {}
	for index, step in pet.skill.steps do
		local delay = step.delay or 0
		if delay > 0 then
			table.insert(pet.pending, { index = index, timer = delay, hit = hit })
		else
			runPetStep(battle, pet, index, hit, events, if index == 1 then fallen else nil)
		end
	end
end

-- Whether the pet's skill has something to do: one that starts on enemies needs an enemy it can
-- reach. One for the team always has.
local function petHasWork(battle: Battle, pet: PetRun): boolean
	local first = pet.skill.steps[1]
	if first == nil then
		return false
	elseif first.target == "Team" then
		return #livingHeroes(battle) > 0
	end
	return #petCandidates(battle, first.target, {}) > 0
end

-- Rounding: a timer this close to 0 has run out.
local TIMER_DONE = 1e-9

-- The pet's skill timer. It runs only while enemies are on the screen and no ultimate is playing,
-- and carries over from wave to wave. A ready skill waits until it has something to do.
local function tickPetTimer(battle: Battle, dt: number, events: { BattleEvent })
	local pet = battle.pet
	if pet == nil or battle.cutIn ~= nil or battle.ultimateGap > 0 or #enemiesOnScreen(battle) == 0 then
		return
	end
	pet.timer = math.max(0, pet.timer - dt)
	if pet.timer <= TIMER_DONE and petHasWork(battle, pet) then
		firePetSkill(battle, pet, events)
		pet.timer = pet.skill.cooldown
	end
end

-- The steps of the pet's skill that land later. They run before the statuses count down, so a step
-- that takes over from an effect ending in the same tick (Grand Protector's) keeps it going.
local function tickPetSteps(battle: Battle, dt: number, events: { BattleEvent })
	local pet = battle.pet
	if pet == nil or #pet.pending == 0 then
		return
	end
	local due = {}
	local waiting = {}
	for _, pending in pet.pending do
		pending.timer -= dt
		table.insert(if pending.timer <= TIMER_DONE then due else waiting, pending)
	end
	pet.pending = waiting
	for _, pending in due do
		runPetStep(battle, pet, pending.index, pending.hit, events, nil)
	end
end

-- Tells the screen about the pet's timer (PetTimer) when its whole seconds left change or it stops
-- or starts counting down (the same rule as tickPetTimer: enemies on the screen and no ultimate
-- playing). The screen counts down between reports by itself.
local function reportPetTimer(battle: Battle, events: { BattleEvent })
	local pet = battle.pet
	if pet == nil then
		return
	end
	local running = battle.phase == "Fighting" and battle.cutIn == nil and battle.ultimateGap <= 0
	if running then
		running = false
		for _, fighter in battle.fighters do
			if fighter.side == "Enemy" and fighter.alive and fighter.x <= BattleConfig.ARENA_WIDTH then
				running = true
				break
			end
		end
	end
	local seconds = math.ceil(pet.timer - TIMER_DONE)
	if seconds ~= pet.shownSeconds or running ~= pet.shownRunning then
		pet.shownSeconds = seconds
		pet.shownRunning = running
		emit(events, { kind = "PetTimer", timer = pet.timer, running = running })
	end
end

local function clearWave(battle: Battle, events: { BattleEvent })
	battle.phase = "WaveBreak"
	battle.phaseTimer = BattleConfig.WAVE_BREAK
	emit(events, { kind = "WaveCleared", wave = battle.wave })
	for _, fighter in battle.fighters do
		if fighter.side == "Hero" then
			local revived = not fighter.alive
			fighter.hp =
				math.min(fighter.hp + math.round(fighter.maxHp * BattleConfig.HEAL_ON_WAVE_CLEAR), fighter.maxHp)
			fighter.target = nil
			if revived then
				fighter.alive = true
				fighter.x = fighter.homeX
			end
			fighter.action = if isAt(fighter, fighter.homeX) then "Home" else "Returning"
			emit(events, { kind = "Heal", id = fighter.id, hp = fighter.hp, revived = revived, x = fighter.x })
		end
	end
end

function BattleSim.snapshot(battle: Battle): Snapshot
	local fighters = {}
	for _, fighter in battle.fighters do
		if fighter.alive or fighter.side == "Hero" then
			table.insert(fighters, info(fighter))
		end
	end
	local pet = battle.pet
	return {
		wave = battle.wave,
		fighters = fighters,
		origins = battle.origins,
		pet = if pet
			then { petId = pet.petId, quality = pet.quality, cooldown = pet.skill.cooldown, timer = pet.timer }
			else nil,
	}
end

local function restart(battle: Battle, wave: number, events: { BattleEvent })
	battle.fighters = {}
	battle.requested = {}
	battle.cutIn = nil
	battle.ultimateGap = 0
	battle.shieldTimer = 0
	battle.boostTimer = 0
	battle.dodgeTimer = 0
	battle.hasteTimer = 0
	-- Like a new battle, the pet starts on a full cooldown with no effects going.
	battle.pet = if battle.petChoice then newPetRun(battle.petChoice) else nil
	spawnTeam(battle)
	battle.wave = wave
	emit(events, { kind = "Reset", snapshot = BattleSim.snapshot(battle) })
	startWave(battle, wave, events)
end

-- A new battle for this team (slot 1 first), already on `firstWave` (1 if not given). `origins`
-- says whether origins count in it (see Origins); they don't in Infinite. `pet` is the equipped pet,
-- if there is one.
function BattleSim.new(
	team: { TeamMember },
	rng: Random,
	firstWave: number?,
	origins: boolean?,
	pet: BattlePet?
): Battle
	local battle: Battle = {
		team = team,
		rng = rng,
		origins = origins == true,
		wave = 0,
		phase = "Fighting",
		phaseTimer = 0,
		fighters = {},
		nextId = 1,
		auto = false,
		requested = {},
		cutIn = nil,
		ultimateGap = 0,
		shieldTimer = 0,
		shieldDamage = 1,
		boostTimer = 0,
		boostDamage = 1,
		dodgeTimer = 0,
		dodgeChance = 0,
		hasteTimer = 0,
		hasteRate = 1,
		petChoice = pet,
		pet = if pet then newPetRun(pet) else nil,
		falls = 0,
	}
	spawnTeam(battle)
	startWave(battle, firstWave or 1, {})
	return battle
end

local function sameTeam(a: { TeamMember }, b: { TeamMember }): boolean
	if #a ~= #b then
		return false
	end
	for index, member in a do
		local other = b[index]
		if other.id ~= member.id or other.level ~= member.level or other.grade ~= member.grade then
			return false
		end
	end
	return true
end

local function samePet(a: BattlePet?, b: BattlePet?): boolean
	if a == nil or b == nil then
		return a == b
	end
	return a.petId == b.petId and a.quality == b.quality
end

-- The player changed the team or the equipped pet, or levelled up its heroes: the wave being fought
-- starts over with the new team (during the break after a cleared wave, the next wave; after a
-- defeat, the checkpoint, as it would anyway). Returns what happened: nothing if the team and the
-- pet are the same.
function BattleSim.changeTeam(battle: Battle, team: { TeamMember }, pet: BattlePet?): { BattleEvent }
	local events: { BattleEvent } = {}
	if sameTeam(battle.team, team) and samePet(battle.petChoice, pet) then
		return events
	end
	battle.team = team
	battle.petChoice = pet
	local wave = if battle.phase == "WaveBreak"
		then battle.wave + 1
		elseif battle.phase == "Defeated" then Waves.checkpointFor(battle.wave)
		else battle.wave
	restart(battle, wave, events)
	emit(events, { kind = "TeamChanged", wave = wave })
	return events
end

-- The player tapped a hero's card. If the hero's ultimate is charged, it fires as soon as an enemy
-- is in reach and no other ultimate is showing. Returns whether the tap counted.
function BattleSim.requestUltimate(battle: Battle, fighterId: number): boolean
	for _, fighter in battle.fighters do
		if fighter.id == fighterId and isCharged(fighter) then
			battle.requested[fighterId] = true
			return true
		end
	end
	return false
end

-- True while an ultimate plays: during its cut-in the fight stands still, and while its animation
-- plays (ULTIMATE_GAP) the fight goes on. BattleService runs these ticks at 1x speed, so an
-- ultimate takes the same real time at every battle speed and the battle goes the same way.
function BattleSim.ultimatePlaying(battle: Battle): boolean
	return battle.cutIn ~= nil or battle.ultimateGap > 0
end

-- A Move event for a fighter that moved this tick. The battle is one line, but the client draws
-- each team in two rows, so a dash also says who it's aimed at (toward) and how far along it is
-- (closeness: 0 at the fighter's place, 1 at its strike spot); the client moves the fighter that
-- far over to the target's row. On the way back it gets closer to 0 again.
local function moveEvent(fighter: Fighter): BattleEvent
	local x = math.round(fighter.x * 10) / 10
	local fromHome = math.abs(fighter.x - fighter.homeX)
	if fighter.action == "Dashing" and fighter.target then
		local target = fighter.target
		local side = if fighter.side == "Hero" then -1 else 1
		local goal = math.abs(target.x + side * fighter.range - fighter.homeX)
		local closeness = if goal <= CLOSE_ENOUGH then 1 else math.clamp(fromHome / goal, 0, 1)
		fighter.towardId = target.id
		fighter.leaveX = fighter.x
		fighter.leaveCloseness = closeness
		return {
			kind = "Move",
			id = fighter.id,
			x = x,
			toward = target.id,
			closeness = math.round(closeness * 100) / 100,
		}
	elseif fighter.action == "Returning" and fighter.towardId then
		-- Back from where the dash ended, at the closeness it had there.
		local leftFrom = math.abs(fighter.leaveX - fighter.homeX)
		local share = if leftFrom <= CLOSE_ENOUGH then 0 else math.clamp(fromHome / leftFrom, 0, 1)
		local closeness = math.round(fighter.leaveCloseness * share * 100) / 100
		return { kind = "Move", id = fighter.id, x = x, toward = fighter.towardId, closeness = closeness }
	end
	return { kind = "Move", id = fighter.id, x = x }
end

-- Advances the battle by dt seconds and returns what happened, in order.
function BattleSim.step(battle: Battle, dt: number): { BattleEvent }
	local events: { BattleEvent } = {}
	local moved: { Fighter } = {}
	-- The wait after an ultimate. BattleService runs the battle at 1x meanwhile (ultimatePlaying).
	battle.ultimateGap = math.max(0, battle.ultimateGap - dt)

	if battle.phase == "Fighting" then
		local cutIn = battle.cutIn
		if cutIn then
			cutIn.timer -= dt
			if cutIn.timer <= 0 then
				battle.cutIn = nil
				useUltimate(battle, cutIn.hero, events)
			end
		else
			tickPetSteps(battle, dt, events)
			tickStatuses(battle, dt, events)
			startReadyUltimate(battle, events)
			if battle.cutIn == nil then
				tickPetTimer(battle, dt, events)
				for _, fighter in battle.fighters do
					if fighter.alive then
						act(battle, fighter, dt, events, moved)
					end
				end
			end
		end
		if not anyAlive(battle, "Enemy") then
			clearWave(battle, events)
		elseif not anyAlive(battle, "Hero") then
			battle.phase = "Defeated"
			battle.phaseTimer = BattleConfig.DEFEAT_PAUSE
			emit(events, { kind = "Defeat", wave = battle.wave, restartWave = Waves.checkpointFor(battle.wave) })
		end
	elseif battle.phase == "WaveBreak" then
		tickPetSteps(battle, dt, events)
		tickStatuses(battle, dt, events)
		-- Heroes that were out attacking dash back to their places while the next wave gets ready.
		for _, fighter in battle.fighters do
			if fighter.alive and fighter.side == "Hero" and fighter.action == "Returning" then
				travel(fighter, fighter.homeX, fighter.dashSpeed, dt, moved)
				if isAt(fighter, fighter.homeX) then
					fighter.action = "Home"
				end
			end
		end
		battle.phaseTimer -= dt
		if battle.phaseTimer <= 0 then
			startWave(battle, battle.wave + 1, events)
		end
	else
		battle.phaseTimer -= dt
		if battle.phaseTimer <= 0 then
			restart(battle, Waves.checkpointFor(battle.wave), events)
		end
	end

	for _, fighter in moved do
		if fighter.alive then
			emit(events, moveEvent(fighter))
		end
	end
	reportPetTimer(battle, events)
	return events
end

return BattleSim
