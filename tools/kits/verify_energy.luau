-- Run on a local Studio playtest server. Only these simulated teams change.
local server = game.ServerScriptService.Server.Battle
local sim = require(server.BattleSim)
local passive = require(server.PassiveRunner)
local config = require(game.ReplicatedStorage.Features.Battle.BattleConfig)
local dt = 1 / config.TICK_RATE
local full = config.ENERGY_MAX
local cap = full + config.ENERGY_RESERVE

local function setup()
	local team = {}
	for slot, id in { "Mpaku", "ArrowHero", "AgentHero", "NicholasFurios" } do
		team[slot] = { id = id, slot = slot, level = 1, grade = 0 }
	end
	local b = sim.new(team, Random.new(15))
	sim.startLab(b, { kind = "Hero", id = "NicholasFurios", dummies = 3, repeats = false }, team, nil)
	b.lab.fireIn = nil
	for _, f in b.fighters do
		f.cooldown = 100
		f.energy = 0
	end
	return b, b.fighters[1], b.fighters[2], b.fighters[3], b.fighters[4]
end

local function nextCast(b)
	for _ = 1, 100 do
		local events = sim.step(b, dt)
		for _, e in events do
			if e.kind == "Ultimate" then
				return e.id, events
			end
		end
	end
	error("No ultimate")
end

local b, front, range, third, director = setup()
front.energy = full - 4
range.energy = cap - 1
third.energy = 80
sim.applyStatus(b, third.id, "Despair", 5, 0.2)
assert(sim.labFire(b))
assert(nextCast(b) == director.id, "Field Orders must fire first")
assert(front.energy == full + 12 and range.energy == cap and third.energy == 80, "Team grant, cap and Despair")
assert(math.abs(front.statuses.Haste.value - 0.3) < 1e-6 and front.statuses.Haste.timer == 4, "Field Orders")
local cd = range.cooldown
sim.step(b, dt)
assert(math.abs(cd - range.cooldown - dt * 1.3) < 1e-6, "Haste changes attack timing")
sim.fillEnergy(b)
assert(range.energy == cap and front.energy == full + 12, "Admin fill preserves overflow")
assert(sim.requestUltimate(b, range.id))
local id, events = nextCast(b)
assert(id == range.id and range.energy == cap - full, "Spend one bar")
local sent = false
for _, e in events do
	if e.kind == "Energy" and e.id == range.id then
		sent = e.energy == cap - full
	end
end
assert(sent and sim.snapshot(b).fighters[2].energy == range.energy, "Replicated reserve")
range.energy = cap
range.alive = false
passive.reviveHero(b, range, 0.5, {})
assert(range.energy == 0, "Combat revival clears reserve")

b, front, range, third, director = setup()
b.auto = true
b.ultimateGap = 1
director.energy = full
sim.step(b, dt)
front.energy = full
assert(nextCast(b) == director.id, "First ready beats first slot")
director.energy = cap
assert(sim.requestUltimate(b, director.id))
assert(nextCast(b) == director.id, "Tap beats AUTO")
assert(nextCast(b) == front.id, "Waiting hero still fires")

b, front, range, third, director = setup()
b.auto = true
sim.fillEnergy(b)
for _, hero in { front, range, third, director } do
	assert(nextCast(b) == hero.id, "Equal readiness follows slot order without starvation")
	hero.energy = cap
end
assert(nextCast(b) == front.id, "Queue rotates")

b, front, range, third, director = setup()
range.energy = cap
sim.applyStatus(b, range.id, "Seal", 3)
assert(not sim.requestUltimate(b, range.id), "Seal blocks a full bar")
range.energy = full
range.cooldown = 0
sim.step(b, dt)
assert(range.energy == full, "Seal blocks attack charge even with space in the reserve")
return "Energy, Haste, manual priority, reserve and AUTO rotation passed"
