--!strict
-- The kit lab (docs/BUILD_PLAN.md, 0c; docs/HERO_KITS.md, step 2, piece 6): prices each hero's damage
-- a round against the ladder (docs/KIT_PLAN.md, "The power ladder") in headless BattleSim fights. Not
-- used by the game. Run it from a playtest's Server datamodel with execute_luau, where modules load
-- fresh (what it puts in HeroDefinitions there never reaches the running game):
--
--   local KitLab = require(game:GetService("ServerScriptService").Server.Battle.KitLab)
--   print(KitLab.report(KitLab.run({ ids = { "Beasto", "Trunk" } })))
--
-- The fight: the standard team, one hero of each class front to back (Tank, Fighter, Range, Support),
-- with the hero in its class's place and the lab's stand-ins in the others. A stand-in has its class's
-- Rare stats (KitLabData.TEMPLATE), no passive, and an ultimate of plain damage on a Rare's budget (12
-- BP: 4x attack on each of the three front enemies), so it helps no one. They fight the price list's
-- standard fight: three TEST LAB dummies in their places, which never attack or fall (`fight = "Waves"`
-- fights the game's waves instead, as a cross-check). AUTO is on: ultimates fire as they charge, and
-- every hero starts with some energy, as in a long fight. Each hero fights `seeds` runs of `seconds`
-- fighting seconds (not counting cut-ins and wave breaks), and so does a team of stand-ins only, on
-- the same seeds.
--
-- What a hero is worth in a round (12 fighting seconds, one ultimate), in multiples of its class's Rare
-- attack:
-- - its damage: its attacks, its ultimates, its passive's hits, and the Burn, Wither and Poison it gave;
-- - what it adds to the others' damage (Might, Haste, Armor break, energy, auras): the stand-ins' damage
--   with it, less their damage in the stand-ins' team, times its rarity's step (the price list prices a
--   team like the hero, not a team of Rares);
-- - the effects whose worth isn't damage, priced by the price list from the seconds and strength the
--   fights saw, times its rarity's step: holds, Weaken, Slow, Blind, Seal and Despair on enemies; Guard,
--   Reflect, Regen, Taunt, Undying and Shields on heroes. Its ultimate's heals, force bubbles and
--   own dodge are priced from its definition each time it fires (the dummies hurt no one, so a heal
--   or a dodge can't show).
-- Its index is that against its class's stand-in (the stand-in's damage in the stand-ins' team, plus a
-- Rare's passive budget, which the stand-in hasn't got), so a Rare on budget is about 1.00. The target is
-- its rarity's damage a round (KitLabData.TARGET, 1.00 to 2.79); within 15% of it is on the ladder.
--
-- What it can't see: whatever needs an enemy to attack or fall (hits taken, dodges, kills, revives,
-- executes) and its passive's heals, so a kit built on those reads low here. The batches check those in
-- real fights.
--
-- KitLab.calibrate() checks the price list with single-effect probes
-- (damage, a hold, Armor break, Might, Haste, energy).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local BattleSim = require(script.Parent.BattleSim)
local PassiveDrafts = require(script.Parent.PassiveDrafts)
local PassiveRunner = require(script.Parent.PassiveRunner)

type TeamMember = BattleTypes.TeamMember

-- KitLabData (generated from tools/kits), typed for lookups by name.
type Data = {
	TEMPLATE: {
		[string]: { maxHp: number, attack: number, attackInterval: number, critChance: number, range: number },
	},
	STEP: { [string]: number },
	TARGET: { [string]: number },
	ASCENDED_STEP: { [string]: number },
	ASCENDED_TARGET: { [string]: number },
	PASSIVE: { [string]: number },
	SUPPORT_PASSIVE: number,
	POINTS_PER_BP: number,
	ENEMY: { [string]: number },
	TEAM: { [string]: number },
	SELF_SHARE: { [string]: { [string]: number } },
	TEAM_ULT_HASTE: number,
	TEAM_ULT_ENERGY: number,
	TAUNT: number,
	UNDYING: number,
	UNDYING_SELF: number,
	SHIELD: number,
	SHIELD_SELF: number,
	HEAL: number,
	SELF_HEAL: { [string]: number },
	BUILD: { [string]: string },
}
local KitLabData: Data = require(script.Parent.KitLabData) :: any

-- The standard team's places, front to back.
local CLASSES = { "Tank", "Fighter", "Range", "Support" }
local RARITIES = { "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine" }
-- A stand-in's id is this and its class.
local STAND_IN = "KitLab"
-- The stand-ins' ultimate: power x attack on each enemy within reach of the front one (all three).
local STAND_IN_POWER = 4
local STAND_IN_REACH = 40
-- The price list's team.
local TEAM_SIZE = 4
-- A round: the seconds of attacking that fill an ultimate.
local ROUND = BattleConfig.ENERGY_FILL_SECONDS
local DT = 1 / BattleConfig.TICK_RATE
-- How far off its target a hero may be and still be on the ladder.
local LADDER_MISS = 0.15

export type Options = {
	-- The heroes to price; all of them (filtered by rarity and role, if given) if left out.
	ids: { string }?,
	rarity: string?,
	role: string?,
	-- "Dummies" (the default: the price list's standard fight) or "Waves" (the game's, from `wave`).
	fight: string?,
	dummies: number?,
	wave: number?,
	-- Fighting seconds a run, and runs a hero.
	seconds: number?,
	seeds: number?,
	-- Give each hero its drafted passive (PassiveDrafts) for its runs, if it has none in the game.
	drafts: boolean?,
	level: number?,
	grade: number?,
	-- Price the heroes ascended (docs/ASCENSION.md): x1.10 stats, ascended passive and ultimate.
	-- Only the subject ascends; the stand-ins stay as they are. Heroes that don't ascend are priced
	-- plain.
	ascended: boolean?,
}

-- One hero's price, every number a round in multiples of its class's Rare attack.
export type Row = {
	id: string,
	name: string,
	rarity: string,
	role: string,
	build: string,
	passive: string,
	attack: number,
	ultimate: number,
	passiveHits: number,
	ticks: number,
	lift: number,
	effects: number,
	worth: number,
	index: number,
	target: number,
	ratio: number,
	ultimates: number,
	attacks: number,
	-- The priced effects, by effect (BP a round, before the rarity's step).
	effectParts: { [string]: number },
}

export type Result = {
	options: Options,
	-- Each class's stand-in in the stand-ins' team: its damage a round (in its attack), and the
	-- reference its class's heroes are measured against (that plus a Rare's passive).
	standIns: { [string]: { damage: number, reference: number, ultimates: number } },
	rows: { Row },
}

-- What one fight saw.
type Tally = {
	seconds: number,
	-- By place in the line.
	damage: { [number]: { attack: number, ultimate: number, passive: number, status: number } },
	ultimates: { [number]: number },
	attacks: { [number]: number },
	attackOf: { [number]: number },
	-- The subject's priced effects, in BP (its attack), by effect.
	effects: { [string]: number },
}

local KitLab = {}

local function defaults(given: Options?): Options
	local options: Options = table.clone(given or {})
	options.fight = options.fight or "Dummies"
	options.dummies = options.dummies or 3
	options.wave = options.wave or 10
	options.seconds = options.seconds or 90
	options.seeds = options.seeds or 8
	options.level = options.level or 1
	options.grade = options.grade or 0
	return options
end

-- Puts a Rare hero of the class's Rare stats with this ultimate in HeroDefinitions (the lab's own copy
-- of it), under this id.
local function addLabHero(id: string, class: string, ultimate: { [string]: any })
	local template = KitLabData.TEMPLATE[class]
	local definitions = HeroDefinitions :: any
	definitions[id] = {
		name = id,
		rarity = "Rare",
		role = class,
		origin = "Skill",
		attackEffect = "Impact",
		color = Color3.new(1, 1, 1),
		stats = {
			maxHp = template.maxHp,
			attack = template.attack,
			attackInterval = template.attackInterval,
			range = template.range,
			moveSpeed = 10,
			critChance = template.critChance,
		},
		ultimate = ultimate,
	}
end

-- Puts the stand-ins in HeroDefinitions. Returns their ids by class.
local function addStandIns(): { [string]: string }
	local ids = {}
	for _, class in CLASSES do
		local id = STAND_IN .. class
		ids[class] = id
		addLabHero(
			id,
			class,
			{ name = "Lab Smash", kind = "RageSmash", shape = "Front", power = STAND_IN_POWER, reach = STAND_IN_REACH }
		)
	end
	return ids
end

local function removeStandIns()
	local definitions = HeroDefinitions :: any
	for _, class in CLASSES do
		definitions[STAND_IN .. class] = nil
	end
end

-- The standard team with the subject (nil: stand-ins only) in its class's place. Returns the team and
-- the subject's place.
local function teamFor(subject: string?, standIns: { [string]: string }, options: Options): ({ TeamMember }, number?)
	local team: { TeamMember } = {}
	local subjectSlot: number? = nil
	local role = if subject then HeroDefinitions[subject].role else nil
	for slot, class in CLASSES do
		local id = standIns[class]
		if class == role then
			id = subject :: string
			subjectSlot = slot
		end
		table.insert(team, {
			id = id,
			slot = slot,
			level = options.level :: number,
			grade = options.grade :: number,
			ascended = if id == subject and options.ascended and HeroStats.canAscend(id) then true else nil,
		})
	end
	return team, subjectSlot
end

-- One second of the effect (at `value`) on an enemy, in BP; nil when its worth shows as damage (Burn,
-- Wither, Poison, Armor break, Moonless, and the Armor break in Flattened and Time stop).
local function enemyPrice(effect: string, value: number): number?
	local enemy = KitLabData.ENEMY
	if effect == "Stun" or effect == "Freeze" or effect == "TimeStop" then
		return enemy.Hold
	elseif effect == "Seal" then
		return enemy.Seal
	elseif effect == "Despair" then
		return enemy.Despair * value + enemy.Seal / 2
	elseif effect == "Flattened" then
		return enemy.Slow * value
	elseif effect == "Confuse" then
		return enemy.Blind * value * 1.3
	elseif effect == "Weaken" or effect == "Slow" or effect == "Blind" then
		return enemy[effect] * value
	end
	return nil
end

-- One second of the effect (at `value`) on a hero, in BP: on the subject itself a share of the team's
-- price, on another hero a fourth of it. Nil when its worth shows as damage (Might, Haste) or is
-- priced as it's given (Shield).
local function heroPrice(effect: string, value: number, holder: any, subject: any, class: string): number?
	local own = holder == subject
	local share = KitLabData.SELF_SHARE[class]
	if effect == "Guard" or effect == "Reflect" then
		local team = KitLabData.TEAM[effect] * value
		return if own then team * share[effect] else team / TEAM_SIZE
	elseif effect == "Regen" then
		-- Its value is the HP a tick (a second) heals.
		local team = KitLabData.TEAM.Regen * value / holder.maxHp
		return if own then team * share.Regen else team / TEAM_SIZE
	elseif effect == "Taunt" then
		return KitLabData.TAUNT
	elseif effect == "Undying" then
		return if own then KitLabData.UNDYING_SELF else KitLabData.UNDYING / TEAM_SIZE
	end
	return nil
end

-- What the subject's ultimate gives each time it fires that the dummies can't show, in BP: heals
-- and force bubbles (the price list's, on the whole team or on the hero alone), and its own buffs
-- against damage (selfBuffs: a dodge priced as a Guard 1.5 times as strong, as price.py does; the
-- buffs to damage show as damage).
local function ultimateExtras(id: string, class: string, subject: any): number
	local ultimate = HeroStats.ultimateOf(id, subject.ascended)
	local total = KitLabData.HEAL * (ultimate.heal or 0)
		+ KitLabData.SHIELD * (ultimate.absorb or 0) * (1 + PassiveRunner.shieldPower(subject))
		+ KitLabData.SELF_HEAL[class] * (ultimate.selfHeal or 0)
	-- Dummies cannot knock out allies. Use the same estimates as the kit plan.
	if ultimate.rewind then
		total += 12.5 + 4.8
	end
	if ultimate.sanctuary then
		total += KitLabData.HEAL / TEAM_SIZE * ultimate.sanctuary.heal + ultimate.sanctuary.seconds
	end
	if ultimate.reviveAll then
		total += 1.2 * 10 * ultimate.reviveAll
	end
	if ultimate.teamSteal then
		total += 3 - KitLabData.SELF_HEAL[class] * (ultimate.hpCost or 0)
	end
	if ultimate.reviveFirst then
		total += 10 * ultimate.reviveFirst
	end
	-- Dummies apply no debuffs. Use the same team cleanse price as the kit plan.
	if ultimate.cleanse then
		total += 2
	end
	-- Team dodge is a timed passive buff, so the status loop never sees it.
	local dodge = ultimate.teamDodge
	if dodge then
		total += KitLabData.TEAM.Guard * 1.5 * dodge.value * dodge.seconds
	end
	local guard = KitLabData.TEAM.Guard * KitLabData.SELF_SHARE[class].Guard
	for _, buff in ultimate.selfBuffs or {} do
		if buff.stat == "dodge" then
			total += guard * 1.5 * buff.value * buff.seconds
		elseif buff.stat == "damageTaken" and buff.value < 0 then
			total += guard * -buff.value * buff.seconds
		end
	end
	return total
end

local function add(map: { [string]: number }, key: string, amount: number)
	map[key] = (map[key] or 0) + amount
end

-- One fight of the team on this seed. With a subject place, it also prices what that hero gives.
local function fightOnce(team: { TeamMember }, seed: number, options: Options, subjectSlot: number?): Tally
	local battle: any = BattleSim.new(team, Random.new(seed), options.wave)
	if options.fight ~= "Waves" then
		BattleSim.startLab(
			battle,
			{ kind = "Hero", id = team[1].id, dummies = options.dummies :: number, repeats = false },
			team,
			nil
		)
		battle.lab.fireIn = nil
	end
	battle.auto = true
	-- Each hero starts with some energy, as in a long fight, so a run's few ultimates don't depend on
	-- who charges first (AUTO fires the front one first).
	local energyRng = Random.new(seed + 7919)
	for _, fighter in battle.fighters do
		if fighter.side == "Hero" then
			-- Keep BattleStart energy (Marked Target) on top of the seeded starting charge.
			local charge = energyRng:NextNumber() * BattleConfig.ENERGY_MAX * 0.99
			fighter.energy = math.min(BattleConfig.ENERGY_MAX, fighter.energy + charge)
		end
	end

	local tally: Tally = { seconds = 0, damage = {}, ultimates = {}, attacks = {}, attackOf = {}, effects = {} }
	for slot = 1, #CLASSES do
		tally.damage[slot] = { attack = 0, ultimate = 0, passive = 0, status = 0 }
		tally.ultimates[slot] = 0
		tally.attacks[slot] = 0
	end
	-- Fighters by id and by place (a lost wave in Waves brings the team back as new fighters).
	local slotOf: { [number]: number } = {}
	local heroAt: { [number]: any } = {}
	local function mapHeroes()
		for _, fighter in battle.fighters do
			if fighter.side == "Hero" then
				slotOf[fighter.id] = fighter.slot
				heroAt[fighter.slot] = fighter
				tally.attackOf[fighter.slot] = fighter.attack
			end
		end
	end
	mapHeroes()

	local subjectId = if subjectSlot then team[subjectSlot].id else nil
	local class = if subjectId and HeroDefinitions[subjectId].role == "Tank" then "Tank" else "Other"
	local extras = if subjectId and subjectSlot then ultimateExtras(subjectId, class, heroAt[subjectSlot]) else 0
	-- Each fighter's Shield from the subject as last seen, to price only what's newly given.
	local shieldSeen: { [any]: { status: any, value: number } } = {}

	local steps = 0
	local maxSteps = math.ceil((options.seconds :: number) / DT) * 20
	while tally.seconds < (options.seconds :: number) and steps < maxSteps do
		steps += 1
		local before = battle.elapsed
		local events = BattleSim.step(battle, DT)
		for _, event: any in events do
			if event.kind == "Hit" then
				local slot = slotOf[event.source]
				if slot then
					local bucket = if event.status
						then "status"
						elseif event.ultimate then "ultimate"
						elseif event.passive then "passive"
						else "attack"
					local damage = tally.damage[slot] :: any
					damage[bucket] += event.damage
					if bucket == "attack" then
						tally.attacks[slot] += 1
					end
				end
			elseif event.kind == "Ultimate" then
				local slot = slotOf[event.id]
				if slot then
					tally.ultimates[slot] += 1
					if slot == subjectSlot and extras > 0 then
						add(tally.effects, "Heal", extras)
					end
				end
			elseif event.kind == "Reset" then
				mapHeroes()
			end
		end
		local fought = battle.elapsed - before
		tally.seconds += fought

		local subject = if subjectSlot then heroAt[subjectSlot] else nil
		if subject then
			-- The suit blocks damage outside the normal Guard status. Price
			-- only time actually protected, excluding any Guard already counted.
			if fought > 0 and subject.alive and subject.kineticHits ~= nil then
				local guard = subject.statuses.Guard
				local covered = if guard and guard.source == subject then guard.value else 0
				add(
					tally.effects,
					"Guard",
					(1 - covered) * KitLabData.TEAM.Guard * KitLabData.SELF_SHARE[class].Guard * fought
				)
			end
			for _, fighter in battle.fighters do
				if not fighter.alive then
					continue
				end
				local shield = fighter.statuses.Shield
				if shield and shield.source == subject then
					local seen = shieldSeen[fighter]
					local gained = if seen and seen.status == shield
						then math.max(0, shield.value - seen.value)
						else shield.value
					if gained > 0 then
						local share = gained / fighter.maxHp
						local scale = if fighter == subject then KitLabData.SHIELD_SELF else 1 / TEAM_SIZE
						add(tally.effects, "Shield", KitLabData.SHIELD * share * scale)
					end
					shieldSeen[fighter] = { status = shield, value = shield.value }
				end
				if fought <= 0 then
					continue
				end
				for effect, status in fighter.statuses do
					if status.source ~= subject or effect == "Shield" then
						continue
					end
					local price = if fighter.side == "Enemy"
						then enemyPrice(effect, status.value)
						else heroPrice(effect, status.value, fighter, subject, class)
					if price then
						add(tally.effects, effect, price * fought)
					end
				end
			end
		end
	end
	return tally
end

-- The heroes to price, in the plan's order (rarity, class, name).
local function heroesFor(options: Options): { string }
	if options.ids then
		return options.ids
	end
	local rank: { [string]: number } = {}
	for index, rarity in RARITIES do
		rank[rarity] = index * 10
	end
	for index, class in CLASSES do
		rank[class] = index
	end
	local ids = {}
	for id, definition in HeroDefinitions do
		if string.sub(id, 1, #STAND_IN) == STAND_IN then
			continue
		end
		if
			(options.rarity == nil or definition.rarity == options.rarity)
			and (options.role == nil or definition.role == options.role)
		then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		local da, db = HeroDefinitions[a], HeroDefinitions[b]
		local ra, rb = rank[da.rarity] + rank[da.role], rank[db.rarity] + rank[db.role]
		if ra ~= rb then
			return ra < rb
		end
		return da.name < db.name
	end)
	return ids
end

-- Prices the heroes (see the top of this file). Can take a while: about a second a hero at the
-- defaults, yielding between heroes.
function KitLab.run(given: Options?): Result
	local options = defaults(given)
	local standIns = addStandIns()
	local ok, result = pcall(function(): Result
		local seeds = options.seeds :: number
		-- The stand-ins' team on every seed: each stand-in's damage, and the reference for its class.
		local baseTeam = teamFor(nil, standIns, options)
		local base: { Tally } = {}
		local baseSeconds = 0
		for seed = 1, seeds do
			base[seed] = fightOnce(baseTeam, seed, options, nil)
			baseSeconds += base[seed].seconds
		end
		local baseRounds = baseSeconds / ROUND
		-- Each place's damage a round in the stand-ins' team, and its stand-in's attack.
		local baseDamage: { [number]: number } = {}
		local standInAttack: { [number]: number } = {}
		local baseUltimates: { [number]: number } = {}
		for slot = 1, #CLASSES do
			local total, ultimates = 0, 0
			for _, tally in base do
				local damage = tally.damage[slot]
				total += damage.attack + damage.ultimate + damage.passive + damage.status
				ultimates += tally.ultimates[slot]
			end
			baseDamage[slot] = total / baseRounds
			baseUltimates[slot] = ultimates / baseRounds
			standInAttack[slot] = base[1].attackOf[slot]
		end
		local standInRows = {}
		for slot, class in CLASSES do
			local damage = baseDamage[slot] / standInAttack[slot]
			local passive = KitLabData.PASSIVE.Rare
				* (if class == "Support" then KitLabData.SUPPORT_PASSIVE else 1)
				/ KitLabData.POINTS_PER_BP
			standInRows[class] = { damage = damage, reference = damage + passive, ultimates = baseUltimates[slot] }
		end

		local rows: { Row } = {}
		for _, id in heroesFor(options) do
			local definition = HeroDefinitions[id] :: any
			assert(definition, `Unknown hero id "{id}"`)
			local saved = definition.passive
			local passiveName = if saved then saved.name else "none"
			if options.drafts and saved == nil and PassiveDrafts[id] then
				definition.passive = PassiveDrafts[id]
				passiveName = PassiveDrafts[id].name .. " (draft)"
			end
			local team, subjectSlot = teamFor(id, standIns, options)
			local tallies: { Tally } = {}
			local seconds = 0
			local fine, problem = pcall(function()
				for seed = 1, seeds do
					tallies[seed] = fightOnce(team, seed, options, subjectSlot)
					seconds += tallies[seed].seconds
				end
			end)
			definition.passive = saved
			if not fine then
				error(`{id}: {problem}`, 0)
			end
			local slot = subjectSlot :: number
			local class = definition.role
			local rounds = seconds / ROUND
			local templateAttack = standInAttack[slot]
			-- Use the same stats and budgets as the generated ladder. An ascended
			-- Legendary sits between Legendary and Mythic, not at full Mythic.
			local rarity = definition.rarity
			local ascended = options.ascended and HeroStats.canAscend(id)
			local step = if ascended then KitLabData.ASCENDED_STEP[rarity] else KitLabData.STEP[rarity]
			local own = { attack = 0, ultimate = 0, passive = 0, status = 0 }
			local ultimates, attacks = 0, 0
			local effects: { [string]: number } = {}
			local others: { [number]: number } = {}
			for _, tally in tallies do
				local damage = tally.damage[slot]
				own.attack += damage.attack
				own.ultimate += damage.ultimate
				own.passive += damage.passive
				own.status += damage.status
				ultimates += tally.ultimates[slot]
				attacks += tally.attacks[slot]
				for effect, amount in tally.effects do
					add(effects, effect, amount)
				end
				for other = 1, #CLASSES do
					if other ~= slot then
						local d = tally.damage[other]
						others[other] = (others[other] or 0) + d.attack + d.ultimate + d.passive + d.status
					end
				end
			end
			-- The lift: each stand-in's damage with the hero less without, in its own attack.
			local lift = 0
			for other, total in others do
				lift += (total / rounds - baseDamage[other]) / standInAttack[other]
			end
			local effectTotal = 0
			for effect, amount in effects do
				effects[effect] = amount / rounds
				effectTotal += amount / rounds
			end
			local perRound = function(amount: number): number
				return amount / rounds / templateAttack
			end
			local row: Row = {
				id = id,
				name = definition.name,
				rarity = definition.rarity,
				role = class,
				build = KitLabData.BUILD[id] or "?",
				passive = passiveName,
				attack = perRound(own.attack),
				ultimate = perRound(own.ultimate),
				passiveHits = perRound(own.passive),
				ticks = perRound(own.status),
				lift = lift * step,
				effects = effectTotal * step,
				worth = 0,
				index = 0,
				target = if ascended then KitLabData.ASCENDED_TARGET[rarity] else KitLabData.TARGET[rarity],
				ratio = 0,
				ultimates = ultimates / rounds,
				attacks = attacks / rounds,
				effectParts = effects,
			}
			row.worth = row.attack + row.ultimate + row.passiveHits + row.ticks + row.lift + row.effects
			row.index = row.worth / standInRows[class].reference
			row.ratio = row.index / row.target
			table.insert(rows, row)
			task.wait()
		end
		return { options = options, standIns = standInRows, rows = rows }
	end)
	removeStandIns()
	if not ok then
		error(result, 0)
	end
	return result :: Result
end

local function fixed(value: number, places: number): string
	return string.format(`%.{places}f`, value)
end

local function pad(text: string, width: number): string
	return if #text >= width then text else text .. string.rep(" ", width - #text)
end

local function padLeft(text: string, width: number): string
	return if #text >= width then text else string.rep(" ", width - #text) .. text
end

-- The result as a table to read: each hero's index against its target, and what it's made of.
function KitLab.report(result: Result): string
	local options = result.options
	local lines = {}
	local fight = if options.fight == "Waves"
		then `the game's waves from wave {options.wave}`
		else `{options.dummies} dummies`
	table.insert(
		lines,
		`Kit lab: {fight}, {options.seeds} runs of {options.seconds} s, level {options.level}{if options.ascended
			then ", ascended"
			else ""}, passives `
			.. (if options.drafts then "drafted where the game has none" else "as in the game")
	)
	local parts = {}
	for _, class in CLASSES do
		local standIn = result.standIns[class]
		table.insert(
			parts,
			`{class} {fixed(standIn.damage, 1)} ({fixed(standIn.ultimates, 2)} ults) -> {fixed(standIn.reference, 1)}`
		)
	end
	table.insert(
		lines,
		"Stand-ins a round, x their attack, and the reference (+ a Rare's passive): " .. table.concat(parts, ", ")
	)
	table.insert(
		lines,
		"Every number a round, x the class's Rare attack. own: attacks, ultimate, passive's hits, Burn/Wither/Poison;"
	)
	table.insert(lines, "lift: the others' extra damage; effects: priced holds, debuffs and buffs.")
	table.insert(lines, "")
	table.insert(
		lines,
		pad("Hero", 20)
			.. pad("Rarity", 10)
			.. pad("Class", 8)
			.. pad("Build", 10)
			.. padLeft("Index", 6)
			.. padLeft("Target", 7)
			.. padLeft("Ratio", 6)
			.. "      "
			.. padLeft("atk", 6)
			.. padLeft("ult", 6)
			.. padLeft("pas", 6)
			.. padLeft("dot", 6)
			.. padLeft("lift", 6)
			.. padLeft("eff", 6)
			.. padLeft("ults", 6)
			.. "  passive"
	)
	local within, total = 0, 0
	for _, row in result.rows do
		total += 1
		local off = math.abs(row.ratio - 1) > LADDER_MISS
		if not off then
			within += 1
		end
		local flag = if not off then "" elseif row.ratio < 1 then "LOW" else "HIGH"
		table.insert(
			lines,
			pad(row.name, 20)
				.. pad(row.rarity, 10)
				.. pad(row.role, 8)
				.. pad(row.build, 10)
				.. padLeft(fixed(row.index, 2), 6)
				.. padLeft(fixed(row.target, 2), 7)
				.. padLeft(fixed(row.ratio, 2), 6)
				.. " "
				.. pad(flag, 5)
				.. padLeft(fixed(row.attack, 1), 6)
				.. padLeft(fixed(row.ultimate, 1), 6)
				.. padLeft(fixed(row.passiveHits, 1), 6)
				.. padLeft(fixed(row.ticks, 1), 6)
				.. padLeft(fixed(row.lift, 1), 6)
				.. padLeft(fixed(row.effects, 1), 6)
				.. padLeft(fixed(row.ultimates, 2), 6)
				.. "  "
				.. row.passive
		)
	end
	table.insert(lines, "")
	table.insert(lines, `{within} of {total} within 15% of their rarity's damage a round.`)
	return table.concat(lines, "\n")
end

-- Keep probe sizes fixed so previous runs remain comparable. Haste and Energy
-- were repriced from the original 12 BP. Compare the observed BP per firing
-- with the current price. Holds only check the duration and enemies reached.
local PROBE = "KitLabProbe"
local PROBES: { { key: string, note: string, price: number?, ultimate: { [string]: any } } } = {
	{
		key = "Damage",
		note = "4x attack on each of the 3 enemies",
		ultimate = { kind = "RageSmash", shape = "Front", power = 4, reach = STAND_IN_REACH },
	},
	{
		key = "Hold",
		note = "every enemy stunned for 2 s",
		ultimate = { kind = "QuantumQuake", shape = "Screen", power = 0, seconds = 2, hold = "Stun" },
	},
	{
		key = "ArmorBreak",
		note = "20% Armor break on each enemy for 9.3 s",
		ultimate = {
			kind = "RageSmash",
			shape = "Front",
			power = 0,
			reach = STAND_IN_REACH,
			statuses = { { effect = "ArmorBreak", to = "Hit", strength = 0.2, seconds = 9.3 } },
		},
	},
	{
		key = "Might",
		note = "+25% damage for the team for 7.4 s",
		ultimate = { kind = "PulseOverdrive", shape = "None", power = 0, damageDealt = 1.25, seconds = 7.4 },
	},
	{
		key = "Haste",
		price = KitLabData.TEAM_ULT_HASTE * 0.3 * 4.3,
		note = "+30% attack speed for the team for 4.3 s",
		ultimate = { kind = "FieldOrders", shape = "None", power = 0, attackSpeed = 1.3, seconds = 4.3, energy = 0 },
	},
	{
		key = "Energy",
		price = KitLabData.TEAM_ULT_ENERGY * 26.7 * (TEAM_SIZE - 1),
		note = "26.7 energy to each other hero",
		ultimate = { kind = "FieldOrders", shape = "None", power = 0, attackSpeed = 1, seconds = 0, energy = 26.7 },
	},
}

function KitLab.calibrate(given: Options?): string
	local ids = {}
	for _, probe in PROBES do
		local ultimate = table.clone(probe.ultimate)
		ultimate.name = probe.key
		addLabHero(PROBE .. probe.key, "Fighter", ultimate)
		table.insert(ids, PROBE .. probe.key)
	end
	local options: Options = table.clone(given or {})
	options.ids = ids
	local ok, result = pcall(KitLab.run, options)
	local definitions = HeroDefinitions :: any
	for _, id in ids do
		definitions[id] = nil
	end
	if not ok then
		error(result, 0)
	end
	local rows = (result :: Result).rows
	local plain = rows[1].attack
	local lines =
		{
			"Single-effect Rare Fighter probes. BP per cast above a plain attacker's damage.",
			"Compare measured BP per firing with the planned price. A ratio of 1.00 matches.",
			"",
			pad("Part", 12) .. pad("Ultimate", 42) .. padLeft("ults", 6) .. padLeft("price", 8) .. padLeft(
				"a firing",
				10
			) .. padLeft("x price", 9),
		}
	for index, row in rows do
		local probe = PROBES[index]
		local firing = if row.ultimates > 0 then (row.worth - plain) / row.ultimates else 0
		table.insert(
			lines,
			pad(probe.key, 12)
				.. pad(probe.note, 42)
				.. padLeft(fixed(row.ultimates, 2), 6)
				.. padLeft(fixed(probe.price or 12, 1), 8)
				.. padLeft(fixed(firing, 1), 10)
				.. padLeft(fixed(firing / (probe.price or 12), 2), 9)
		)
	end
	return table.concat(lines, "\n")
end

return KitLab
