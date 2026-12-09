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

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local EnemyDefinitions = require(ReplicatedStorage.Features.Enemies.EnemyDefinitions)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local Waves = require(ReplicatedStorage.Features.Battle.Waves)

type BattleEvent = BattleTypes.BattleEvent
type FighterInfo = BattleTypes.FighterInfo
type FighterStats = BattleTypes.FighterStats
type Side = BattleTypes.Side
type Snapshot = BattleTypes.Snapshot
type TeamMember = BattleTypes.TeamMember

-- Distances smaller than this count as "already there", so rounding never leaves a fighter
-- stepping a tiny bit every tick instead of attacking.
local CLOSE_ENOUGH = 0.05

-- What a fighter is doing. Enemies start out walking to their place ("Entering"); after that a
-- fighter waits in its place ("Home") until its attack is ready. A melee fighter then dashes to
-- its target ("Dashing"), hits it, stays by it for STRIKE_PAUSE ("Striking") and dashes back to
-- its place ("Returning"). Ranged fighters never leave their place.
type Action = "Entering" | "Home" | "Dashing" | "Striking" | "Returning"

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
}

type Phase = "Fighting" | "WaveBreak" | "Defeated"

-- An ultimate waiting for its cut-in to finish.
type CutIn = {
	hero: Fighter,
	timer: number,
}

export type Battle = {
	team: { TeamMember },
	rng: Random,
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
	}
	fighter.cooldown = randomCooldown(battle, fighter)
	battle.nextId += 1
	table.insert(battle.fighters, fighter)
	return fighter
end

local function spawnTeam(battle: Battle)
	for slot, member in battle.team do
		assert(HeroDefinitions[member.id], `Unknown hero id "{member.id}" in the team`)
		local stats = HeroStats.stats(member.id, member.level, member.grade)
		-- The stand-in boost on top of the levels, until balancing (see BattleConfig).
		local power = BattleConfig.TEST_TEAM_POWER
		local x = BattleConfig.HERO_HOME_X[slot]
		local hero = addFighter(battle, "Hero", member.id, slot, x, x, stats, power, power)
		hero.level = member.level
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

local function dealDamage(
	battle: Battle,
	attacker: Fighter,
	target: Fighter,
	damage: number,
	crit: boolean,
	ultimate: boolean,
	events: { BattleEvent }
)
	-- Trickster's Mirage: the attack may hit an illusion instead.
	if
		target.side == "Hero"
		and not ultimate
		and battle.dodgeTimer > 0
		and battle.rng:NextNumber() < battle.dodgeChance
	then
		emit(events, { kind = "Miss", source = attacker.id, target = target.id })
		return
	end
	if attacker.side == "Hero" and battle.boostTimer > 0 then
		damage = math.max(1, math.round(damage * battle.boostDamage))
	end
	if target.side == "Hero" and battle.shieldTimer > 0 then
		damage = math.max(1, math.round(damage * battle.shieldDamage))
	end
	-- Force Bubbles: the bubble soaks what it can, and pops when it's used up.
	if target.barrier > 0 then
		local soaked = math.min(target.barrier, damage)
		target.barrier -= soaked
		damage -= soaked
		if target.barrier <= 0 then
			target.barrier = 0
			target.barrierTimer = 0
		end
		-- A hit it soaks whole has no Hit event (blocked), so this one says who attacked.
		emit(events, {
			kind = "Barrier",
			id = target.id,
			amount = target.barrier,
			max = target.barrierMax,
			source = attacker.id,
			blocked = damage <= 0,
		})
		if damage <= 0 then
			return
		end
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
	})
	if target.hp <= 0 then
		target.alive = false
		battle.requested[target.id] = nil
		emit(events, { kind = "Death", id = target.id })
	else
		gainEnergy(target, damage / target.maxHp * BattleConfig.ENERGY_FROM_DAMAGE, events)
	end
end

local function strike(battle: Battle, attacker: Fighter, target: Fighter, events: { BattleEvent })
	local crit = battle.rng:NextNumber() < attacker.critChance
	local damage = rollDamage(battle, attacker, if crit then BattleConfig.CRIT_MULTIPLIER else 1)
	dealDamage(battle, attacker, target, damage, crit, false, events)
	local energyPerAttack = attacker.attackInterval / BattleConfig.ENERGY_FILL_SECONDS * BattleConfig.ENERGY_MAX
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
		-- The orders' haste: the heroes' attack timers run faster.
		local rate = if fighter.side == "Hero" and battle.hasteTimer > 0 then battle.hasteRate else 1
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

-- Counts down Shield Wall, Pulse Overdrive, Trickster's Mirage, force bubbles and webs.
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
	return { wave = battle.wave, fighters = fighters }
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
	spawnTeam(battle)
	battle.wave = wave
	emit(events, { kind = "Reset", snapshot = BattleSim.snapshot(battle) })
	startWave(battle, wave, events)
end

-- A new battle for this team (slot 1 first), already on `firstWave` (1 if not given).
function BattleSim.new(team: { TeamMember }, rng: Random, firstWave: number?): Battle
	local battle: Battle = {
		team = team,
		rng = rng,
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

-- The player changed the team, or levelled up its heroes: the wave being fought starts over with
-- the new team (during the break after a cleared wave, the next wave; after a defeat, the
-- checkpoint, as it would anyway). Returns what happened: nothing if the team is the same.
function BattleSim.changeTeam(battle: Battle, team: { TeamMember }): { BattleEvent }
	local events: { BattleEvent } = {}
	if sameTeam(battle.team, team) then
		return events
	end
	battle.team = team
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
			tickStatuses(battle, dt, events)
			startReadyUltimate(battle, events)
			if battle.cutIn == nil then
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
	return events
end

return BattleSim
