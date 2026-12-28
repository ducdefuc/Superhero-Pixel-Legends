-- Run from a Studio playtest server. This only touches local simulations.
local battle = game.ServerScriptService.Server.Battle
local sim = require(battle.BattleSim)
local passives = require(battle.PassiveRunner)
local ids = { "ColdSoldier", "DeathMonger", "Deathpool", "SpeedySilver", "MisterPositiveHero" }
local function cast(index, mode)
	local id = ids[index]
	local team = {
		{ id = id, slot = 1, level = 1, grade = 0, ascended = true },
		{ id = "Trunk", slot = 2, level = 1, grade = 0 },
	}
	local b = sim.new(team, Random.new(123))
	sim.startLab(b, { kind = "Hero", id = id, dummies = 5, repeats = false }, team, nil)
	b.lab.fireIn = nil
	local started = sim.labFire(b)
	assert(started, "Failed to request the ultimate")
	if mode == "kills" or mode == "eclipse" then
		b.lab = nil
	end
	local enemies = {}
	local h, a = b.fighters[1], b.fighters[2]
	for _, f in b.fighters do
		f.cooldown = 100
		f.critChance = 0
		if f.side == "Enemy" then
			f.hp = 10000 + f.slot * 1000
			f.maxHp = f.hp
			table.insert(enemies, f)
		end
	end
	if mode == "late" then
		enemies[5].action = "Entering"
	end
	if mode == "kills" then
		for _, f in enemies do
			f.hp = 1
		end
	end
	if mode == "eclipse" then
		a.hp = math.floor(a.maxHp * 0.1)
		enemies[1].hp = 1
		sim.applyStatus(b, enemies[1].id, "Despair", 4, 0.2, h.id)
	end
	if mode == "hurt" then
		h.hp = math.floor(h.maxHp * 0.4)
		a.hp = math.floor(a.maxHp * 0.43)
	end
	local hits, heals = {}, {}
	for _ = 1, 90 do
		local fired = false
		for _, e in sim.step(b, 1 / 30) do
			if e.kind == "Ultimate" and e.id == h.id then
				fired = true
			end
			if e.kind == "Hit" and e.ultimate then
				table.insert(hits, e)
			elseif e.kind == "Heal" and e.strike then
				table.insert(heals, e)
			end
		end
		if fired then
			return b, h, a, enemies, hits, heals
		end
	end
	error(id .. " failed to cast")
end

local function advance(b, n)
	local events = {}
	for _ = 1, n do
		for _, e in sim.step(b, 1 / 30) do
			table.insert(events, e)
		end
	end
	return events
end
local b, h, a, enemies, hits, heals = cast(1)
assert(#hits == 5 and enemies[1].statuses.Freeze.timer == 1.5 and not enemies[1].statuses.Slow, "Front Freeze")
assert(enemies[5].statuses.Slow.value == 0.25, "Shockwave Slow")
for _, effect in { "Freeze", "Slow" } do
	sim.applyStatus(b, h.id, effect, 3, 0.25, enemies[1].id)
	assert(not h.statuses[effect], "Cryo")
end
for n = 1, 7 do
	local events = {}
	local factor, crit = passives.beforeAttack(b, h, enemies[if n % 2 == 0 then 1 else 2], events)
	assert(factor == (if n <= 5 then 2 else 1) and crit == (n <= 5), "Exactly five charged attacks")
	assert((n <= 5 and events[1].remaining == 5 - n) or (n > 5 and #events == 0), "Charge display")
end
b, h, a, enemies, hits = cast(2)
assert(#hits == 9 and hits[4].pass == nil, "Four throws then five reaps")
local withering = {}
for i = 1, 4 do
	withering[hits[i].target] = true
end
for i, f in enemies do
	local bonus = withering[f.id] == true
	assert((f.statuses.Wither ~= nil) == bonus, "Only spears apply Wither")
	local reap = hits[i + 4]
	assert(reap.target == f.id and reap.pass == (if bonus then 3 else 2), "Reap bonus per target")
	assert((reap.damage > h.attack * 3) == bonus, "Double damage on Wither")
end
b, h, a, enemies, hits = cast(2, "kills")
assert(#hits == 5 and passives.damageScale(b, h, a, false) == 1.05, "Five Kill Scars")
passives.fell(b, enemies[1], h.id, {}, {})
passives.waveStart(b, {})
assert(passives.damageScale(b, h, a, false) == 1.05, "Battle cap persists")
b, h, a, enemies, hits = cast(3, "hurt")
assert(#hits == 11 and not hits[6].pass and hits[7].pass == 2, "Six opening shots and spin")
assert(
	h.hp == math.floor(h.maxHp * 0.4) + math.round(h.maxHp * 0.25) and h.statuses.Undying.timer == 3,
	"Heal and Undying"
)
advance(b, 91)
h.hp = 0
h.alive = false
passives.fell(b, h, enemies[1].id, {}, {})
advance(b, 150)
assert(h.alive and h.statuses.Might.value == 0.25, "Self revival grants Might")
h.cooldown = 100
advance(b, 181)
assert(not h.statuses.Might, "Back for More expired")
h.alive = false
h.hp = 0
passives.reviveHero(b, h, 0.4, {})
assert(h.statuses.Might.timer == 6 and h.statuses.Might.value == 0.25, "Team revival grants Might")
b, h, a, enemies, hits = cast(4, "late")
assert(#hits == 8 and enemies[5].statuses.Stun.timer == 1 and h.statuses.Haste.value == 0.3, "Screen hold")
for i, hit in hits do
	assert(hit.target == enemies[(i - 1) % 4 + 1].id, "Sweep uses in-place targets")
end
advance(b, 298)
assert(not passives.consumeAfterimage(h, {}), "No early afterimage")
local armed = advance(b, 2)
assert(armed[#armed].kind == "Afterimage" and armed[#armed].active, "Armed after ten seconds")
b.lab = nil
local enemy = enemies[1]
enemy.attack = 10
enemy.ranged = true
enemy.cooldown = 0
local misses, damage = 0, 0
for _, event in advance(b, 149) do
	if event.source == enemy.id and event.target == h.id then
		if event.kind == "Miss" then
			misses += 1
		elseif event.kind == "Hit" then
			damage += event.damage
		end
	end
end
assert(misses == 1 and damage > 0, "Only one attack intercepted")
b, h, a, enemies, hits, heals = cast(5, "hurt")
assert(#hits == 6 and #heals == 3, "Three white strikes")
for i, hit in hits do
	assert(hit.pass == i and (hit.damage > h.attack) == (i % 2 == 1), "Alternating damage")
end
for i = 1, 5 do
	assert((enemies[i].statuses.Despair ~= nil) == (i % 2 == 1), "Only black strikes apply Despair")
end
for i, heal in heals do
	assert(
		heal.strike == i * 2 and heal.id == (if i == 2 then a.id else h.id),
		"Recheck lowest HP for each white strike"
	)
end
b, h, a, enemies, hits, heals = cast(5, "eclipse")
assert(
	a.hp == math.floor(a.maxHp * 0.1) + math.round(a.maxHp * 0.05) + 3 * math.round(a.maxHp * 0.06),
	"Eclipse plus white strikes"
)
return "AF2 passed all five kits"
