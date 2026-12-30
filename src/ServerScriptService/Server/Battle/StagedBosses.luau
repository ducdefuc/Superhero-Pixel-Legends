--!strict
-- The five boss-fight bosses' abilities in a battle (docs/BOSS_FIGHTS.md; texts and numbers in
-- Features/Bosses/BossFights): Dunphy the Duck, Grandganto, Apilfisk, Dwelleran and Hydra. BattleSim runs
-- them as raid bosses (battle.raid) and calls this module at the moments that matter: the fight starting,
-- his shots, his ultimate, a hit on him, a hero's ultimate, each tick. A boss's state is on his fighter
-- (`staged`), and what the screen shows of it in his RaidState (`staged` there too).
--
-- A fight goes in parts (LINES): his HP stops at each line, nothing hurts him for SWITCH seconds while the
-- next part's name shows, and that part's rules start. Times are battle seconds.
-- All but Dunphy are the guilds' bosses (GuildBoss): there battle.world has the HP the whole guild shares, so the
-- second part starts at a time (partAt), and what goes by his HP goes by the team's own damage (whole).
--
-- Cues (RaidCue), with the heroes they're about:
--   all: "Part"
--   Dunphy: "Reload", "Drop" and "Wave" (rockets landing on them), "Ducked", "DuckReady", "Mark" (a crosshair
--     on the hero), "Unmark", "Rocket" (it lands: the marked hero first, then its neighbors)
--   Grandganto: "Blink", "Open", "Stare", "Grab", "Slip" (the arm couldn't hold it), "Squeeze", "Loose", "Throw"
--   Apilfisk: "HideOpen", "HideShut", "Swallow", "Digest", "Spit"
--   Dwelleran: "Bite", "SoulsBack", "Dark", "Light"
--   Hydra: "Breath" (the other heads' heroes), "Cut", "Burned", "Regrown", "Regrow", "Choke"
--
-- Fighters and battles are BattleSim's; they're `any` here so this module doesn't need its types.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local BossFights = require(ReplicatedStorage.Features.Bosses.BossFights)
local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local WorldBossConfig = require(ReplicatedStorage.Features.WorldBoss.WorldBossConfig)

type Fighter = any
type Battle = any
type Raid = any
type Events = { any }

export type Api = {
	emit: (events: Events, event: any) -> (),
	applyStatus: (target: Fighter, effect: StatusEffects.Effect, events: Events, options: any) -> boolean,
	endStatus: (fighter: Fighter, effect: StatusEffects.Effect, events: Events) -> (),
	rollDamage: (battle: Battle, attacker: Fighter, multiplier: number) -> number,
	dealDamage: (
		battle: Battle,
		attacker: Fighter,
		target: Fighter,
		damage: number,
		crit: boolean,
		ultimate: boolean,
		events: Events,
		passive: boolean?
	) -> boolean,
	-- `amount` HP off a hero, from the boss, that nothing changes or soaks.
	drainHp: (battle: Battle, hero: Fighter, amount: number, events: Events, source: Fighter) -> (),
	livingHeroes: (battle: Battle) -> { Fighter },
	nearestOpponent: (battle: Battle, fighter: Fighter) -> Fighter?,
	hidden: (battle: Battle, hero: Fighter) -> boolean,
	cue: (raid: Raid, events: Events, what: string, targets: { Fighter }?, name: string?) -> (),
	tell: (raid: Raid, events: Events) -> (),
}

-- What every one of them has. The rest of a run's fields are its boss's own (see each).
type Run = {
	-- A part is starting: until safeUntil nothing hurts him, he does nothing and no hero casts.
	still: boolean,
	safeUntil: number,
	-- The share of his HP this part ends at (0 in the last, and with `partAt`).
	line: number,
	-- Against a guild (docs/GUILDS.md) his HP is everybody's, so his second part starts at this fight second, and
	-- `teamDps` is an average team's damage a second (`whole`).
	partAt: number?,
	teamDps: number?,
	-- What the damage he takes is multiplied by.
	taken: number,
	-- From one ultimate to the next, in this part.
	cooldown: number,
	-- Each hero's last ultimate that was counted (Fighter.casts), so one with many hits counts once.
	counted: { [Fighter]: number },
	-- His state changed: the screen hears of it at the end of the tick.
	changed: boolean,
	[string]: any,
}

type Kit = {
	begin: (raid: Raid, run: Run, now: number) -> (),
	-- The next part starts; `from` is when he's back in the fight.
	part: (battle: Battle, raid: Raid, run: Run, from: number, events: Events) -> (),
	tick: ((battle: Battle, raid: Raid, run: Run, events: Events) -> ())?,
	-- How hard his next attack hits, in multiples of his attack, and what follows it.
	attack: ((raid: Raid, run: Run) -> number)?,
	attacked: ((battle: Battle, raid: Raid, run: Run, target: Fighter, landed: boolean, events: Events) -> ())?,
	-- His ultimate, if EnemyDefinitions can't say it. Returns whether it did it.
	cast: ((battle: Battle, raid: Raid, run: Run, misses: (Fighter) -> boolean, events: Events) -> boolean)?,
	-- Damage about to come off his HP: how much of it does.
	incoming: ((battle: Battle, run: Run, source: number, damage: number, crit: boolean, ultimate: boolean) -> number)?,
	-- Whether a hero's hit misses him.
	dodges: ((battle: Battle, raid: Raid, run: Run, hero: Fighter, ultimate: boolean, events: Events) -> boolean)?,
	-- He lost HP, whoever took it.
	lost: ((battle: Battle, raid: Raid, run: Run, amount: number, hero: Fighter?, events: Events) -> ())?,
	-- A normal hit of a hero reached him, and a hero's ultimate did (once a cast).
	struck: ((battle: Battle, raid: Raid, run: Run, hero: Fighter, events: Events) -> ())?,
	blasted: ((battle: Battle, raid: Raid, run: Run, hero: Fighter, events: Events) -> ())?,
	-- A hero used its ultimate, wherever it went.
	heroCast: ((battle: Battle, raid: Raid, run: Run, hero: Fighter, events: Events) -> ())?,
	-- The fight is over: heroes he holds are free.
	over: ((raid: Raid, run: Run, events: Events) -> ())?,
}

local TIMER_DONE = 1e-9
local KITS = BossFights.KITS

local StagedBosses = {}
local api: Api

function StagedBosses.bind(given: Api)
	api = given
end

-- What shares of his HP are shares of: his max HP. Against a guild it's what this team deals in SHARED_BAR seconds, by
-- its own damage over the fight so far (once there's enough of it).
local function whole(battle: Battle, raid: Raid): number
	local run: Run = raid.boss.staged
	local average = run.teamDps
	if average == nil then
		return raid.boss.maxHp
	end
	local world = battle.world
	local dealt = if world then world.view.dealt else 0
	local own = if battle.elapsed >= BossFights.SHARED_FROM and dealt > 0 then dealt / battle.elapsed else average
	return math.max(1, own * BossFights.SHARED_BAR)
end

-- One hit of his that can't miss, as an ultimate's.
local function blow(battle: Battle, raid: Raid, hero: Fighter, power: number, events: Events): boolean
	local boss = raid.boss
	local crit = battle.rng:NextNumber() < boss.critChance
	local damage = api.rollDamage(battle, boss, power * (if crit then boss.critDamage else 1))
	return api.dealDamage(battle, boss, hero, damage, crit, true, events)
end

-- The heroes he can pick one of, front first.
local function choices(battle: Battle): { Fighter }
	local list = {}
	for _, hero in api.livingHeroes(battle) do
		if not api.hidden(battle, hero) then
			table.insert(list, hero)
		end
	end
	table.sort(list, function(a, b)
		return a.slot < b.slot
	end)
	return list
end

local function isIn(list: { Fighter }, hero: Fighter): boolean
	return table.find(list, hero) ~= nil
end

local kits: { [string]: Kit } = {}

-- Whether what the hero is doing is still going over Dunphy's head: its ultimate, with what it would give him.
function StagedBosses.ducking(boss: Fighter, hero: Fighter): boolean
	local ducked = boss.staged.ducked
	return ducked ~= nil
		and ducked.hero == hero
		and ducked.cast == (hero.casts or 0)
		and ducked.battle.elapsed < ducked.untilTime
end

-- ---- Dunphy the Duck ----
-- shots: left before he reloads. reloading: until when, or nil. drops: when rockets on the way land.
-- duckAt: when he can duck again (nil in part 1). ducked: the cast that's going over his head, and until when.
-- mark: the hero under the crosshair and when its rocket lands. markAt: the next crosshair. waves: how many
-- of Quackmageddon's are still to come, and `wavesFrom` its cast.
do
	local KIT = KITS.DunphyBoss
	local function calm(run: Run)
		run.taken = 1
		run.reloading = nil
		run.shots = KIT.SHOTS
	end
	local function ready(raid: Raid, run: Run, now: number)
		local view = raid.view.staged
		local up = run.duckAt ~= nil and now + TIMER_DONE >= run.duckAt and run.reloading == nil
		if view.up ~= up then
			view.up = up
			run.changed = true
			return up
		end
		return false
	end
	kits.DunphyBoss = {
		begin = function(raid, run)
			raid.boss.attackInterval = KIT.SHOT_EVERY
			raid.view.staged.count = KIT.SHOTS
			run.drops = {}
			calm(run)
		end,
		part = function(_, raid, run, from)
			local boss, view = raid.boss, raid.view.staged
			run.drops = {}
			calm(run)
			view.count = KIT.SHOTS
			view.up = false
			boss.busyUntil = from
			if raid.view.part == 2 then
				run.duckAt = from
			else
				run.duckAt = nil
				run.taken = 1 + KIT.LAST_TAKEN
				run.cooldown = KIT.LAST_COOLDOWN
				run.markAt = from + 1
				boss.specialTimer = KIT.LAST_COOLDOWN / 2
				boss.busyUntil = math.huge
				view.count = 0
			end
		end,
		tick = function(battle, raid, run, events)
			local now = battle.elapsed
			local boss, view = raid.boss, raid.view.staged
			while run.drops[1] and now + TIMER_DONE >= run.drops[1] do
				table.remove(run.drops, 1)
				local heroes = api.livingHeroes(battle)
				api.cue(raid, events, "Drop", heroes)
				for _, hero in heroes do
					if blow(battle, raid, hero, KIT.DROP_HIT, events) and hero.alive then
						api.applyStatus(hero, "Burn", events, { seconds = KIT.DROP_BURN, source = boss })
					end
				end
			end
			if run.reloading and now + TIMER_DONE >= run.reloading then
				calm(run)
				view.count = KIT.SHOTS
				run.changed = true
			end
			if ready(raid, run, now) then
				api.cue(raid, events, "DuckReady")
			end
			if raid.view.part < 3 then
				return
			end
			-- Quackmageddon's waves.
			local sent = run.waves
			if sent and now + TIMER_DONE >= run.wavesFrom + KIT.WAVES[sent] then
				run.waves = if sent < #KIT.WAVES then sent + 1 else nil
				local heroes = api.livingHeroes(battle)
				api.cue(raid, events, "Wave", heroes, tostring(sent))
				for _, hero in heroes do
					blow(battle, raid, hero, KIT.WAVE_HIT, events)
				end
			end
			-- The crosshair, and its rocket.
			local mark = run.mark
			local heroes = choices(battle)
			if mark then
				if not isIn(heroes, mark.hero) then
					run.mark = nil
					view.held = {}
					run.changed = true
					api.cue(raid, events, "Unmark", { mark.hero })
				elseif now + TIMER_DONE >= mark.at then
					run.mark = nil
					view.held = {}
					run.changed = true
					local at = table.find(heroes, mark.hero) :: number
					local near = {}
					for _, index in { at - 1, at + 1 } do
						if heroes[index] then
							table.insert(near, heroes[index])
						end
					end
					api.cue(raid, events, "Rocket", { mark.hero, table.unpack(near) })
					blow(battle, raid, mark.hero, KIT.MARK_HIT, events)
					for _, hero in near do
						blow(battle, raid, hero, KIT.MARK_NEAR, events)
					end
				end
			end
			if now + TIMER_DONE >= run.markAt and run.mark == nil and #heroes > 0 then
				local hero = heroes[battle.rng:NextInteger(1, #heroes)]
				run.mark = { hero = hero, at = now + KIT.MARK_DELAY }
				run.markAt = now + KIT.MARK_EVERY
				view.held = { hero.id }
				run.changed = true
				api.cue(raid, events, "Mark", { hero })
			end
		end,
		attack = function()
			return KIT.SHOT_HIT
		end,
		attacked = function(battle, raid, run, _, _, events)
			run.shots -= 1
			raid.view.staged.count = run.shots
			run.changed = true
			if run.shots <= 0 then
				run.reloading = battle.elapsed + KIT.RELOAD
				run.taken = 1 + KIT.RELOAD_TAKEN
				raid.boss.busyUntil = run.reloading
				raid.view.staged.up = false
				api.cue(raid, events, "Reload")
			end
		end,
		cast = function(battle, raid, run)
			if raid.view.part == 3 then
				run.waves, run.wavesFrom = 1, battle.elapsed
			else
				table.insert(run.drops, battle.elapsed + KIT.DROP_AFTER)
			end
			return true
		end,
		dodges = function(battle, raid, run, hero, ultimate, events)
			if not ultimate then
				return false
			end
			local now, cast = battle.elapsed, hero.casts or 0
			if StagedBosses.ducking(raid.boss, hero) then
				return true
			end
			if run.duckAt == nil or now + TIMER_DONE < run.duckAt or run.reloading then
				return false
			end
			if run.counted[hero] == cast then
				-- He was in the way of this one before: it has him.
				return false
			end
			run.ducked = { battle = battle, hero = hero, cast = cast, untilTime = now + KIT.DUCK_SECONDS }
			run.duckAt = now + KIT.DUCK_EVERY
			raid.view.staged.up = false
			run.changed = true
			api.cue(raid, events, "Ducked", { hero })
			return true
		end,
	}
end

-- ---- Grandganto ----
-- turnAt: when the eye blinks or opens again (part 1). grabAt: the next grab (part 2). grab: the hero held,
-- until when, the hits left until it lets go, and the next squeeze.
do
	local KIT = KITS.GrandgantoBoss
	local function look(raid: Raid, run: Run, open: boolean)
		raid.view.staged.up = open
		run.taken = if open then 1 - KIT.OPEN_CUT else 1 + KIT.BLINK_TAKEN
		run.changed = true
	end
	local function letGo(raid: Raid, run: Run, what: string, events: Events)
		local hero = run.grab.hero
		run.grab = nil
		raid.view.staged.held = {}
		raid.view.staged.count = 0
		run.changed = true
		api.cue(raid, events, what, { hero })
		api.endStatus(hero, "Stun", events)
	end
	kits.GrandgantoBoss = {
		begin = function(raid, run, now)
			look(raid, run, true)
			run.turnAt = now + KIT.OPEN
		end,
		part = function(_, raid, run, from)
			raid.view.staged.up = false
			run.taken = 1
			run.grabAt = from + KIT.GRAB_FIRST
		end,
		tick = function(battle, raid, run, events)
			local now = battle.elapsed
			if raid.view.part == 1 then
				if now + TIMER_DONE >= run.turnAt then
					local open = not raid.view.staged.up
					look(raid, run, open)
					run.turnAt += if open then KIT.OPEN else KIT.BLINK
					api.cue(raid, events, if open then "Open" else "Blink")
				end
				return
			end
			local grab = run.grab
			if grab then
				local hero = grab.hero
				if not hero.alive or hero.dust or not hero.statuses.Stun or #api.livingHeroes(battle) < 2 then
					-- (Freed by a cleanse, or nobody's left to free it.)
					letGo(raid, run, "Loose", events)
				elseif now + TIMER_DONE >= grab.untilTime then
					letGo(raid, run, "Throw", events)
					blow(battle, raid, hero, KIT.THROW, events)
				elseif now + TIMER_DONE >= grab.squeezeAt then
					grab.squeezeAt += 1
					api.cue(raid, events, "Squeeze", { hero })
					blow(battle, raid, hero, KIT.SQUEEZE, events)
				end
				return
			end
			if now + TIMER_DONE < run.grabAt then
				return
			end
			local heroes = choices(battle)
			if #heroes < 2 then
				return
			end
			run.grabAt = now + KIT.GRAB_EVERY
			local most = heroes[1]
			for _, hero in heroes do
				if hero.energy > most.energy then
					most = hero
				end
			end
			-- (A little longer than it holds on, so it's the arm that ends it.)
			if
				not api.applyStatus(most, "Stun", events, { seconds = KIT.GRAB_SECONDS + 0.5, source = raid.boss })
				or not most.statuses.Stun
			then
				api.cue(raid, events, "Slip", { most })
				return
			end
			run.grab = {
				hero = most,
				untilTime = now + KIT.GRAB_SECONDS,
				hits = KIT.GRAB_HITS,
				squeezeAt = now + 1,
			}
			raid.view.staged.held = { most.id }
			raid.view.staged.count = KIT.GRAB_HITS
			run.changed = true
			api.cue(raid, events, "Grab", { most })
		end,
		heroCast = function(_, raid, run, hero, events)
			if raid.view.part == 1 and raid.view.staged.up and not run.still and hero.alive then
				api.cue(raid, events, "Stare", { hero })
				api.applyStatus(hero, "Stun", events, { seconds = KIT.STARE_STUN, source = raid.boss })
			end
		end,
		struck = function(_, raid, run, _, events)
			local grab = run.grab
			if grab == nil then
				return
			end
			grab.hits -= 1
			raid.view.staged.count = grab.hits
			run.changed = true
			if grab.hits <= 0 then
				letGo(raid, run, "Loose", events)
			end
		end,
		blasted = function(_, raid, run, hero, events)
			if run.grab and run.grab.hero ~= hero then
				letGo(raid, run, "Loose", events)
			end
		end,
		over = function(raid, run, events)
			if run.grab then
				letGo(raid, run, "Loose", events)
			end
		end,
	}
end

-- ---- Apilfisk ----
-- openUntil: a critical hit opened the hide until then. swallowAt: the next one (part 2). belly: the hero in
-- there, until when, the next bite of its HP and its own next swing.
do
	local KIT = KITS.ApilfiskBoss
	local function spit(raid: Raid, run: Run, events: Events)
		local hero = run.belly.hero
		run.belly = nil
		hero.dust = nil
		raid.view.staged.held = {}
		run.changed = true
		api.cue(raid, events, "Spit", { hero })
	end
	kits.ApilfiskBoss = {
		begin = function(raid, run)
			raid.view.staged.up = true
			run.openUntil = 0
		end,
		part = function(_, _, run, from)
			run.swallowAt = from + KIT.SWALLOW_FIRST
		end,
		incoming = function(battle, run, source, damage, crit, ultimate)
			local belly = run.belly
			if ultimate or (belly and belly.hero.id == source) then
				return damage
			end
			if crit then
				run.openUntil = battle.elapsed + KIT.HIDE_OPEN
				return damage
			end
			if battle.elapsed < run.openUntil then
				return damage
			end
			return if damage > 0 then math.max(1, math.round(damage * (1 - KIT.HIDE))) else 0
		end,
		tick = function(battle, raid, run, events)
			local now = battle.elapsed
			local boss, view = raid.boss, raid.view.staged
			local shut = now + TIMER_DONE >= run.openUntil
			if shut ~= view.up then
				view.up = shut
				run.changed = true
				api.cue(raid, events, if shut then "HideShut" else "HideOpen")
			end
			if raid.view.part == 1 then
				return
			end
			local belly = run.belly
			if belly then
				local hero = belly.hero
				if now + TIMER_DONE >= belly.untilTime or #api.livingHeroes(battle) == 0 then
					spit(raid, run, events)
					return
				end
				if now + TIMER_DONE >= belly.biteAt then
					belly.biteAt += 1
					api.cue(raid, events, "Digest", { hero })
					hero.dust = nil
					api.drainHp(battle, hero, math.max(1, math.round(hero.maxHp * KIT.DIGEST)), events, boss)
					if not hero.alive then
						run.belly = nil
						view.held = {}
						run.changed = true
						return
					end
					hero.dust = true
				end
				if now + TIMER_DONE >= belly.swingAt then
					belly.swingAt += hero.attackInterval
					local crit = battle.rng:NextNumber() < hero.critChance
					local power = KIT.INSIDE_HIT * (if crit then hero.critDamage else 1)
					api.dealDamage(battle, hero, boss, api.rollDamage(battle, hero, power), crit, false, events, true)
				end
				return
			end
			if now + TIMER_DONE < run.swallowAt or #api.livingHeroes(battle) < 2 then
				return
			end
			local hero = api.nearestOpponent(battle, boss)
			if hero == nil or hero.side ~= "Hero" then
				return
			end
			run.swallowAt = now + KIT.SWALLOW_EVERY
			hero.dust = true
			run.belly = {
				hero = hero,
				untilTime = now + KIT.SWALLOW_SECONDS,
				biteAt = now + 1,
				swingAt = now + math.min(1, hero.attackInterval),
			}
			view.held = { hero.id }
			run.changed = true
			api.cue(raid, events, "Swallow", { hero })
		end,
		over = function(raid, run, events)
			if run.belly then
				spit(raid, run, events)
			end
		end,
	}
end

-- ---- Dwelleran ----
-- souls: the hero each piece is from, oldest first; a hero's `soulCut` is how much less it deals for its own.
-- litUntil: an ultimate lit the place up until then (part 2).
do
	local KIT = KITS.DwelleranBoss
	local function count(raid: Raid, run: Run)
		local ids = {}
		local pieces: { [Fighter]: number } = {}
		for _, hero in run.owners do
			pieces[hero] = 0
		end
		for _, hero in run.souls do
			table.insert(ids, hero.id)
			pieces[hero] = (pieces[hero] or 0) + 1
		end
		for hero, taken in pieces do
			run.owners[hero] = hero
			hero.soulCut = if taken > 0 then KIT.SOUL_CUT * taken else nil
		end
		raid.view.staged.held = ids
		raid.view.staged.count = #ids
		run.changed = true
	end
	local function back(raid: Raid, run: Run, many: number, events: Events)
		local heroes = {}
		for _ = 1, math.min(many, #run.souls) do
			table.insert(heroes, table.remove(run.souls, 1))
		end
		if #heroes > 0 then
			count(raid, run)
			api.cue(raid, events, "SoulsBack", heroes)
		end
	end
	kits.DwelleranBoss = {
		begin = function(_, run)
			run.souls = {}
			run.owners = {}
		end,
		part = function(_, raid, run, from, events)
			back(raid, run, #run.souls, events)
			run.litUntil = from
			raid.view.staged.up = true
		end,
		attack = function(raid, run)
			if raid.view.part == 1 then
				return 1 + KIT.SOUL_CLAW * #run.souls
			end
			return if raid.view.staged.up then 1 + KIT.DARK_HIT else 1
		end,
		attacked = function(_, raid, run, target, landed, events)
			if
				raid.view.part == 1
				and landed
				and raid.boss.attacks % KIT.BITE_EVERY == 0
				and target.alive
				and target.side == "Hero"
				and #run.souls < KIT.SOULS
			then
				table.insert(run.souls, target)
				count(raid, run)
				api.cue(raid, events, "Bite", { target })
			end
		end,
		cast = function(battle, raid, run, misses, events)
			local power = KIT.DINNER + KIT.DINNER_SOUL * #run.souls
			for _, hero in api.livingHeroes(battle) do
				if not misses(hero) then
					blow(battle, raid, hero, power, events)
				end
			end
			return true
		end,
		blasted = function(_, raid, run, _, events)
			if raid.view.part == 1 then
				back(raid, run, KIT.SHAKE, events)
			end
		end,
		heroCast = function(battle, raid, run, hero, events)
			if raid.view.part == 1 or run.still then
				return
			end
			run.litUntil = battle.elapsed + KIT.LIGHT
			run.taken = 1 + KIT.LIGHT_TAKEN
			raid.view.staged.up = false
			run.changed = true
			api.cue(raid, events, "Light", { hero })
		end,
		dodges = function(battle, raid, _, _, ultimate)
			return not ultimate
				and raid.view.part == 2
				and raid.view.staged.up
				and battle.rng:NextNumber() < KIT.DARK_MISS
		end,
		tick = function(battle, raid, run, events)
			local view = raid.view.staged
			if raid.view.part == 2 and not view.up and battle.elapsed + TIMER_DONE >= run.litUntil then
				view.up = true
				run.taken = 1
				run.changed = true
				api.cue(raid, events, "Dark")
			end
		end,
		over = function(raid, run, events)
			back(raid, run, #run.souls, events)
		end,
	}
end

-- ---- Hydra ----
-- heads: how many breathe now. hurt: the HP lost toward the next cut. stumpUntil: a head is off and two grow
-- back then. regrowAt: the next healing (part 2; against a guild a Shield), and `window` the HP lost toward it.
do
	local KIT = KITS.HydraBoss
	local function heads(raid: Raid, run: Run, many: number)
		run.heads = many
		run.hurt = 0
		raid.view.staged.count = many
		raid.view.staged.up = run.stumpUntil ~= nil
		run.changed = true
	end
	kits.HydraBoss = {
		begin = function(raid, run)
			heads(raid, run, KIT.HEADS)
		end,
		part = function(_, raid, run, from)
			if run.stumpUntil then
				run.stumpUntil = nil
				heads(raid, run, run.heads + 1)
			end
			run.window = 0
			run.regrowAt = from + KIT.REGROW_EVERY
		end,
		attack = function(raid)
			return if raid.view.part == 1 then KIT.HEAD_HIT else KIT.LAST_HEAD_HIT
		end,
		attacked = function(battle, raid, run, target, _, events)
			-- The first head has its hero (the attack itself); the others share out the rest, front first, and
			-- go round again if there are more heads than heroes.
			local heroes = choices(battle)
			local at = table.find(heroes, target)
			if at then
				table.remove(heroes, at)
				table.insert(heroes, target)
			end
			if #heroes == 0 then
				return
			end
			local each: { [Fighter]: number } = {}
			for head = 1, run.heads - 1 do
				local hero = heroes[(head - 1) % #heroes + 1]
				each[hero] = (each[hero] or 0) + 1
			end
			local struck = {}
			for _, hero in heroes do
				if each[hero] then
					table.insert(struck, hero)
				end
			end
			api.cue(raid, events, "Breath", struck)
			local boss = raid.boss
			local power = if raid.view.part == 1 then KIT.HEAD_HIT else KIT.LAST_HEAD_HIT
			for _, hero in struck do
				local damage = api.rollDamage(battle, boss, power * each[hero])
				api.dealDamage(battle, boss, hero, damage, false, false, events, true)
			end
		end,
		cast = function(battle, raid, run, misses, events)
			for _, hero in api.livingHeroes(battle) do
				if misses(hero) then
					continue
				end
				blow(battle, raid, hero, KIT.TOGETHER * run.heads, events)
				if hero.alive then
					api.applyStatus(hero, "Burn", events, { seconds = KIT.TOGETHER_BURN, source = raid.boss })
				end
			end
			return true
		end,
		lost = function(battle, raid, run, amount, hero, events)
			if run.still then
				return
			end
			if raid.view.part > 1 then
				run.window += amount
				return
			end
			if run.stumpUntil then
				return
			end
			run.hurt += amount
			if run.hurt < whole(battle, raid) * KIT.CUT_AT then
				return
			end
			run.stumpUntil = battle.elapsed + KIT.STUMP
			if hero then
				-- The ultimate that cut it off doesn't burn the stump as well.
				run.counted[hero] = hero.casts or 0
			end
			heads(raid, run, run.heads - 1)
			api.cue(raid, events, "Cut", if hero then { hero } else nil)
		end,
		blasted = function(_, raid, run, hero, events)
			if run.stumpUntil then
				run.stumpUntil = nil
				heads(raid, run, run.heads + 1)
				api.cue(raid, events, "Burned", { hero })
			end
		end,
		tick = function(battle, raid, run, events)
			local now, boss = battle.elapsed, raid.boss
			if run.stumpUntil and now + TIMER_DONE >= run.stumpUntil then
				run.stumpUntil = nil
				heads(raid, run, math.min(KIT.MOST_HEADS, run.heads + 2))
				api.cue(raid, events, "Regrown")
			end
			if raid.view.part == 1 or now + TIMER_DONE < run.regrowAt then
				return
			end
			run.regrowAt = now + KIT.REGROW_EVERY
			local lost = run.window
			run.window = 0
			if lost > whole(battle, raid) * KIT.CHOKE_AT then
				api.cue(raid, events, "Choke")
				api.applyStatus(boss, "Stun", events, { seconds = KIT.CHOKE, force = true })
				return
			end
			if run.teamDps then
				-- A guild's damage is never taken back: it grows a Shield instead, until the next time.
				if lost > 0 then
					api.cue(raid, events, "Regrow", nil, "Shield")
					api.applyStatus(boss, "Shield", events, {
						seconds = KIT.REGROW_EVERY,
						strength = lost * KIT.REGROW / boss.maxHp,
					})
				end
				return
			end
			local hp = math.min(math.ceil(boss.maxHp * KIT.LINES[1]), boss.hp + math.round(lost * KIT.REGROW))
			if hp > boss.hp then
				boss.hp = hp
				api.cue(raid, events, "Regrow")
				api.emit(events, { kind = "Heal", id = boss.id, hp = hp, revived = false, x = boss.x })
			end
		end,
	}
end

-- ---- What BattleSim calls ----

function StagedBosses.has(id: string): boolean
	return kits[id] ~= nil
end

-- The boss just joined a raid's fight, or a guild's (`teamDps`: an average team's damage a second): his run, and what
-- the screen shows of it.
function StagedBosses.start(battle: Battle, raid: Raid, cooldown: number, teamDps: number?)
	local boss = raid.boss
	local kit = kits[boss.defId]
	if kit == nil then
		return
	end
	local run: Run = {
		still = false,
		safeUntil = 0,
		line = if teamDps then 0 else (KITS :: any)[boss.defId].LINES[1],
		partAt = if teamDps then WorldBossConfig.TWIST_AT else nil,
		teamDps = teamDps,
		taken = 1,
		cooldown = cooldown,
		counted = {},
		changed = false,
	}
	raid.view.staged = { count = 0, up = false, held = {} }
	boss.staged = run
	kit.begin(raid, run, battle.elapsed)
	run.changed = false
end

function StagedBosses.copy(view: BattleTypes.StagedState?): BattleTypes.StagedState?
	return if view then { count = view.count, up = view.up, held = table.clone(view.held) } else nil
end

-- His HP reached this part's line (applyLoss stops it there), or against a guild it's time: the next part starts. An
-- ultimate used before the switch no longer counts after it.
function StagedBosses.part(battle: Battle, raid: Raid, events: Events)
	local boss, view = raid.boss, raid.view
	local run: Run = boss.staged
	local partAt = run.partAt
	local due = if partAt
		then battle.elapsed + TIMER_DONE >= partAt
		else run.line > 0 and boss.hp <= math.ceil(boss.maxHp * run.line)
	if not boss.alive or not due then
		return
	end
	view.part += 1
	view.twisted = true
	if partAt then
		run.partAt = math.huge
	else
		run.line = (KITS :: any)[boss.defId].LINES[view.part] or 0
	end
	run.still = true
	run.safeUntil = battle.elapsed + BossFights.SWITCH
	for _, fighter in battle.fighters do
		if fighter.side == "Hero" then
			run.counted[fighter] = fighter.casts or 0
		end
	end
	kits[boss.defId].part(battle, raid, run, run.safeUntil, events)
	run.changed = false
	api.cue(raid, events, "Part")
	api.tell(raid, events)
end

-- His clock. Returns whether his state changed.
function StagedBosses.tick(battle: Battle, raid: Raid, events: Events): boolean
	local run: Run = raid.boss.staged
	if run.still then
		if battle.elapsed + TIMER_DONE < run.safeUntil then
			return false
		end
		run.still = false
	end
	local tick = kits[raid.boss.defId].tick
	if tick then
		tick(battle, raid, run, events)
	end
	local changed = run.changed
	run.changed = false
	return changed
end

function StagedBosses.attack(raid: Raid): number
	local attack = kits[raid.boss.defId].attack
	return if attack then attack(raid, raid.boss.staged) else 1
end

function StagedBosses.attacked(battle: Battle, raid: Raid, target: Fighter, landed: boolean, events: Events)
	local attacked = kits[raid.boss.defId].attacked
	if attacked then
		attacked(battle, raid, raid.boss.staged, target, landed, events)
	end
end

function StagedBosses.cast(battle: Battle, raid: Raid, misses: (Fighter) -> boolean, events: Events): boolean
	local cast = kits[raid.boss.defId].cast
	return cast ~= nil and cast(battle, raid, raid.boss.staged, misses, events)
end

function StagedBosses.incoming(
	battle: Battle,
	boss: Fighter,
	source: number,
	damage: number,
	crit: boolean,
	ultimate: boolean
): number
	local incoming = kits[boss.defId].incoming
	return if incoming then incoming(battle, boss.staged, source, damage, crit, ultimate) else damage
end

-- Whether a hero's hit (an attack's or an ultimate's, not a passive's) goes past him.
function StagedBosses.dodges(battle: Battle, boss: Fighter, hero: Fighter, ultimate: boolean, events: Events): boolean
	local raid = battle.raid
	local dodges = kits[boss.defId].dodges
	if raid == nil or raid.boss ~= boss or boss.staged.still or dodges == nil or hero.side ~= "Hero" then
		return false
	end
	return dodges(battle, raid, boss.staged, hero, ultimate, events)
end

-- A hit reached him: `lost` HP came off, from `hero` if it was one. `plain` is an attack's or an ultimate's
-- own hit, not an effect's tick or a passive's.
function StagedBosses.took(
	battle: Battle,
	raid: Raid,
	hero: Fighter?,
	lost: number,
	ultimate: boolean,
	plain: boolean,
	events: Events
)
	local run: Run = raid.boss.staged
	local kit = kits[raid.boss.defId]
	if run.still then
		return
	end
	if hero and plain and not ultimate and kit.struck then
		kit.struck(battle, raid, run, hero, events)
	elseif hero and plain and ultimate then
		local cast = hero.casts or 0
		if run.counted[hero] ~= cast then
			run.counted[hero] = cast
			if kit.blasted then
				kit.blasted(battle, raid, run, hero, events)
			end
		end
	end
	if lost > 0 and kit.lost then
		kit.lost(battle, raid, run, lost, hero, events)
	end
end

function StagedBosses.heroCast(battle: Battle, raid: Raid, hero: Fighter, events: Events)
	local heroCast = kits[raid.boss.defId].heroCast
	if heroCast and raid.boss.alive then
		heroCast(battle, raid, raid.boss.staged, hero, events)
	end
end

-- The fight ended, either way.
function StagedBosses.over(raid: Raid, events: Events)
	local run: Run? = raid.boss.staged
	local over = if run then kits[raid.boss.defId].over else nil
	if run and over then
		over(raid, run, events)
		run.changed = false
	end
end

return StagedBosses
