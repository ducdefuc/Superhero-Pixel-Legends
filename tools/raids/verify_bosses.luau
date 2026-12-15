-- RD4 boss regression checks for the Studio server. No player data or live services.
local f = game.ReplicatedStorage.Features
local s = game.ServerScriptService.Server
local defs = require(f.Raids.RaidsDefinitions)
local rules = require(f.Raids.RaidsRules)
local config = require(f.Raids.RaidsConfig)
local sim = require(s.Battle.BattleSim)
local dt = 1 / require(f.Battle.BattleConfig).TICK_RATE

local ids = { "Mpaku", "AgentHero", "ArrowHero", "NicholasFurios" }
local function step(b, seconds)
	local list = {}
	local deadline = b.elapsed + seconds
	for _ = 1, (seconds + 45) / dt do
		for _, e in sim.step(b, dt) do
			table.insert(list, e)
		end
		if b.elapsed >= deadline - 1e-5 then
			return list
		end
	end
	error("battle stalled")
end
local function cue(events, name)
	for _, e in events do
		if e.kind == "RaidCue" and e.what == name then
			return e
		end
	end
	return nil
end
local function setup(i)
	local team = {}
	for slot, id in ids do
		team[slot] = { id = id, slot = slot, level = 60, grade = 2 }
	end
	local boss = defs.BOSSES[i]
	local b = sim.new(team, Random.new(2026), 1, true, nil, rules.plan(boss, 1))
	local r = b.raid
	for _, v in b.fighters do
		v.cooldown = 1000
		v.critChance = 0
		v.maxHp = 1000000
		v.hp = v.maxHp
		v.attack = 1000
	end
	local enemy = r.boss
	enemy.specialTimer = 1000
	step(b, 2)
	assert(not sim.applyStatus(b, enemy.id, "Stun", 3), "boss immunity")
	local stage = sim.snapshot(b).stage
	assert(stage.raidBoss == boss.id and not stage.raidState.twisted, "Initial snapshot")
	return b, r, enemy
end
local function cast(b, boss)
	boss.specialTimer = 0
	for _ = 1, 300 do
		for _, e in sim.step(b, dt) do
			if e.kind == "Ultimate" and e.id == boss.id then
				return
			end
		end
	end
	error("no boss cast")
end
local function twist(b, enemy)
	enemy.hp = enemy.maxHp / 2
	local events = step(b, dt)
	assert(b.raid.view.twisted and sim.snapshot(b).stage.raidState.twisted, "Half HP snapshot")
	return events
end
local b, r, x = setup(1)
assert(cue(twist(b, x), "Fakes"), "Fakes spawn")
assert(#r.fakes == 2 and math.abs(r.fakes[1].attack - x.attack / 2) < 0.001, "Two half-strength copies")
for _, fake in r.fakes do
	fake.cooldown = 1000
end
local places = { x.homeX, r.fakes[1].homeX, r.fakes[2].homeX }
assert(cue(step(b, 8), "Swap"), "Trade places")
assert(
	x.homeX ~= places[1] and r.fakes[1].homeX ~= places[2] and r.fakes[2].homeX ~= places[3],
	"every body trades places"
)
cast(b, x)
assert(b.fighters[1].statuses.Blind, "Rift blind")
step(b, 4)
-- Force a Confused hero's next swing. Its neighbor takes the hit.
local h = b.fighters[3]
sim.applyStatus(b, h.id, "Confuse", 3, 1, x.id)
h.cooldown = 0
local proc = false
for _, e in step(b, 0.25) do
	if e.kind == "FighterProc" and e.cue == "Confuse" then
		assert(e.origin == h.id and (e.target == 2 or e.target == 4), "Nearest ally")
		proc = true
	end
end
assert(proc, "friendly fire")
h.cooldown = 1000
step(b, 3)
local fake = r.fakes[1]
local hp = fake.hp
for _, other in r.fakes do
	other.homeX = x.homeX + 5
	other.x = other.homeX
end
fake.homeX = x.homeX - 5
fake.x = fake.homeX
r.swapAt = math.huge
for n = 1, 10 do
	b.fighters[4].cooldown = 0
	step(b, dt)
	assert(fake.alive == (n < 10) and (n == 10 or fake.hp == hp), "normal hits " .. n)
end
assert(r.view.fakes == 1, "One fake left")
b.fighters[4].cooldown = 1000
local second = r.fakes[2]
second.x = x.homeX - 4
second.homeX = second.x
h.energy = 100
assert(sim.requestUltimate(b, h.id), "Hero cast")
local timer = x.specialTimer
local snap = step(b, 1)
assert(cue(snap, "Snapback") and not second.alive and x.specialTimer > timer + 1.9, "ultimate snapback")
x.specialTimer = 1000
assert(cue(step(b, 10), "Fakes"), "reform")
assert(sim.clearEnemies(b), "Clear command")
local won = false
for _, e in sim.step(b, dt) do
	if e.kind == "StageOver" then
		won = e.won
	end
end
assert(won, "admin clear")

-- A no-damage screen ultimate reaches both fakes.
ids[4] = "SorcererHero"
b, r, x = setup(1)
ids[4] = "NicholasFurios"
twist(b, x)
local support = b.fighters[4]
support.ascended = true
support.energy = 100
assert(sim.requestUltimate(b, support.id), "Dread Pact")
assert(cue(step(b, 1), "Snapback") and r.view.fakes == 0, "control ultimate")

b, r, x = setup(2)
assert(r.lock == b.fighters[1], "Initial lock")
local top = b.fighters[3]
top.cooldown = 0
step(b, 6.1)
assert(r.lock == top, "highest damage")
top.cooldown = 1000
assert(cue(twist(b, x), "Overload"), "Overload")
assert(x.rushSpeed == 1.5, "Faster attacks")
x.cooldown = 0
step(b, 2)
assert(r.view.climb >= 0.2, "Damage ramp")
assert(sim.applyStatus(b, top.id, "Shield", 10, 0.25), "Shield setup")
top.barrier = 10000
top.barrierTimer = 8
top.shields = { { amount = 10000, timer = 8 } }
local prior = top.hp
cast(b, x)
assert(not top.statuses.Shield and top.barrier == 0 and #top.shields == 0 and top.hp < prior, "beam")
assert(cue(step(b, r.heatAt - b.elapsed + dt), "Overheat") and x.venting, "Venting")
local count = x.attacks
x.cooldown = 0
x.specialTimer = 0
step(b, 2.8)
assert(x.venting and x.attacks == count and x.specialTimer == 0, "vent blocks actions")
assert(cue(step(b, 0.3), "Cooled"), "Vent ends")
x.specialTimer = 1000
step(b, 86 - b.elapsed)
assert(r.view.fury == 2 and x.rushDamage > 1.5, "fury")

b, r, x = setup(3)
for i, name in config.KITS.STONES do
	x.attacks = i * 5 - 1
	x.cooldown = 0
	local stone = cue(step(b, 0.1), "Stone")
	assert(stone and stone.name == name, name)
end
assert(r.view.stone == 1, "Stone cycle")
cast(b, x)
assert(not cue(step(b, 2.9), "Ruin"), "No early burst")
assert(cue(step(b, 0.2), "Ruin"), "delayed burst")
local snapCue = cue(twist(b, x), "Snap")
assert(#snapCue.targets == 2 and #r.dust == 2, "Two heroes snapped")
local gone = r.dust[1]
gone.hp = gone.maxHp / 2
local energy = gone.energy
assert(not sim.applyStatus(b, gone.id, "Regen", 5, 0.2), "No healing in dust")
assert(not sim.applyStatus(b, gone.id, "Shield", 5, 0.2), "No shield in dust")
gone.cooldown = 0
local attacks = gone.attacks
local passiveTime = gone.passive.waveTime
step(b, 9.9)
assert(
	gone.hp == gone.maxHp / 2
		and gone.energy == energy
		and gone.attacks == attacks
		and gone.dust
		and gone.passive.waveTime == passiveTime,
	"dust isolation"
)
assert(cue(step(b, 0.2), "DustBack") and not gone.dust, "Ten second return")
b, r, x = setup(3)
twist(b, x)
for _, hero in b.fighters do
	if hero.side == "Hero" and not hero.dust then
		hero.alive = false
	end
end
assert(cue(step(b, dt), "DustBack") and b.phase == "Fighting", "early return")

b, r, x = setup(4)
local caster = b.fighters[3]
caster.energy = 100
assert(sim.requestUltimate(b, caster.id), "Trigger retaliation")
assert(cue(step(b, 1), "Retort") and #r.pillars == 1, "Retort scheduled")
assert(cue(step(b, 1.2), "Pillar") and caster.statuses.Seal, "Pillar seal")
cast(b, x)
assert(caster.statuses.Hex, "Dominion Hex")
assert(sim.applyStatus(b, caster.id, "Shield", 5, 0.2), "Shield setup")
assert(caster.statuses.Shield.value == caster.maxHp * 0.1, "hex halves shield")
caster.hp = caster.maxHp / 2
assert(sim.applyStatus(b, caster.id, "Regen", 3, 0.1), "Regen setup")
step(b, 1.1)
assert(caster.hp == caster.maxHp * 0.55, "hex halves healing")
assert(cue(twist(b, x), "Unleashed"), "Doom Unleashed")
local before = x.hp
cast(b, x)
assert(x.specialTimer == 5 and before - x.hp == x.maxHp * 0.01, "unleashed health cost")
return "All four raid kits passed"
