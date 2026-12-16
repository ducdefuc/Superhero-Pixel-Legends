-- Fight pace harness (docs/CODEX_TALK.md, Problem 1). Run on a Studio playtest server: it puts
-- helpers in _G.pace for later execute_luau calls, e.g.
--   local list = {} for seed = 1, 12 do table.insert(list, _G.pace.fight(team, plan, seed, _G.pace.pet)) end
--   return _G.pace.report("Raid", list)
-- Every tick of a fight is one of: cut (an ultimate's cut-in, the fight frozen), gap (the
-- ultimate's animation, the fight going on), brk (a wave break) or other. Real seconds at 2x are
-- worked out from those counts under four timings, so all four come from the same seeds:
--   base: today (cut-in and gap at 1x, BattleSim.advance), gap: gap at the speed, cut-in at 1x,
--   all: cut-in and gap at the speed, fr: gap at the speed, cut-in 0.6 s first time per fighter
--   and 0.3 s after.
local f = game.ReplicatedStorage.Features
local s = game.ServerScriptService.Server
local sim = require(s.Battle.BattleSim)
local dt = 1 / require(f.Battle.BattleConfig).TICK_RATE
local progress = require(s.PlayerData.Progress)
local stats = require(f.Heroes.HeroStats)
local pets = require(f.Pets.PetStats)
local armory = require(s.Gear.Armory)

local P = { sim = sim, dt = dt }

-- The raid benchmark squad (tools/raids/timing.luau): maxed grades, gear +10, Allyoth.
local kits = {
	{ "BosspinsEnergyCane", "CrimsonConquerorsGauntlet", "ElectricsLightningCore" },
	{ "ColdSoldiersBionicArm", "MakersCerebralHelmet", "GreenImpsGlider" },
	{ "CowseyesAdamantiumSai", "InfernalSovereignsCrown", "Draupnir" },
	{ "DrSquidsMechanicalArms" },
}
local data = progress.template()
progress.maxEverything(data)
data.gear = {}
local roster = { "AngryHero", "ThunderHero", "StormMutant", "JeanGravy" }
for i, id in roster do
	data.emblems[id] = "Avengers"
	for _, gearId in kits[i] do
		local piece = assert(armory.give(data, gearId, 1), "Missing gear " .. gearId)
		piece.hero = id
		piece.level = 10
	end
end
P.pet = { petId = "Allyoth", quality = 1, stars = 5 }

local function squadAt(level)
	local team, power = {}, 0
	for i, id in roster do
		data.heroes[id].level = level
		local m = assert(progress.battleMember(data, id, i))
		local bonus = stats.addBonuses(m.gear, pets.passive(P.pet.petId, P.pet.quality, P.pet.stars))
		power += stats.power(id, level, m.grade, bonus)
		team[i] = m
	end
	return team, power
end

-- The squad (team, power, level) whose power is closest to `target`. Its top is about 324.6k.
function P.squadFor(target)
	local power, level = math.huge, 1
	for l = 1, stats.MAX_LEVEL do
		local _, p = squadAt(l)
		if math.abs(p - target) < math.abs(power - target) then
			power, level = p, l
		end
		if p >= target then
			break
		end
	end
	local team
	team, power = squadAt(level)
	return team, power, level
end

-- One staged fight (Story, Origin, Raid, Rush round) to StageOver, AUTO on.
function P.fight(team, plan, seed, pet, limit)
	local b = sim.new(team, Random.new(seed), 1, true, pet, plan)
	b.auto = true
	local c = { cut = 0, gap = 0, brk = 0, other = 0, casts = 0, first = 0, bossCasts = 0, combat = 0 }
	local seen = {}
	for _ = 1, math.ceil((limit or 600) / dt) do
		if b.cutIn then
			c.cut += 1
		elseif b.ultimateGap > 0 then
			c.gap += 1
		elseif b.phase == "WaveBreak" then
			c.brk += 1
		else
			c.other += 1
		end
		for _, e in sim.step(b, dt) do
			if e.kind == "UltimateStart" then
				c.casts += 1
				if not seen[e.id] then
					seen[e.id] = true
					c.first += 1
				end
				for _, fighter in b.fighters do
					if fighter.id == e.id and fighter.side == "Enemy" then
						c.bossCasts += 1
					end
				end
			elseif e.kind == "StageOver" then
				c.won, c.combat = e.won, e.seconds
				return c
			end
		end
	end
	c.won, c.stalled = false, true
	return c
end

-- Real seconds at `speed` (default 2) under one of the timings above.
function P.real(c, timing, speed)
	speed = speed or 2
	local other = (c.other + c.brk) * dt / speed
	if timing == "base" then
		return other + (c.cut + c.gap) * dt
	elseif timing == "gap" then
		return other + c.cut * dt + c.gap * dt / speed
	elseif timing == "all" then
		return other + (c.cut + c.gap) * dt / speed
	end
	return other + c.gap * dt / speed + c.first * 0.6 + (c.casts - c.first) * 0.3
end

P.timings = { "base", "gap", "all", "fr" }

-- One line: wins, mean combat seconds, casts, and per timing median/longest (fights over 20 s).
function P.report(name, list)
	local n = #list
	local wins, combat, casts, bossCasts = 0, 0, 0, 0
	local reals = {}
	for _, timing in P.timings do
		reals[timing] = {}
	end
	for _, c in list do
		wins += if c.won then 1 else 0
		combat += c.combat / n
		casts += c.casts / n
		bossCasts += c.bossCasts / n
		for _, timing in P.timings do
			table.insert(reals[timing], P.real(c, timing))
		end
	end
	local parts = {}
	for _, timing in P.timings do
		local values = reals[timing]
		table.sort(values)
		local over = 0
		for _, value in values do
			over += if value > 20 then 1 else 0
		end
		table.insert(parts, string.format("%s %.1f/%.1f(>20:%d)", timing, values[math.ceil(n / 2)], values[n], over))
	end
	return string.format(
		"%s win%d/%d combat%.1f casts%.1f boss%.1f | %s",
		name,
		wins,
		n,
		combat,
		casts,
		bossCasts,
		table.concat(parts, " ")
	)
end

-- Kept between execute_luau calls in the same playtest.
-- selene: allow(global_usage)
_G.pace = P
return "pace ready"
