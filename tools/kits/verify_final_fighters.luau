-- Run on a Studio playtest server. These isolated fights don't use a player's save.
local battle = game.ServerScriptService.Server.Battle
local sim = require(battle.BattleSim)
local pass = require(battle.PassiveRunner)
local function setup(id, other)
	local team = {
		{ id = id, slot = 1, level = 1, grade = 0, ascended = true },
		{ id = other or "Trunk", slot = 2, level = 1, grade = 0, ascended = true },
	}
	if id == "DrSquidHero" then
		table.insert(team, { id = "ClawMutant", slot = 3, level = 1, grade = 0, ascended = true })
	end
	local b = sim.new(team, Random.new(2026))
	sim.startLab(b, { kind = "Hero", id = id, dummies = 5, repeats = false }, team, nil)
	b.lab.fireIn = nil
	local enemies = {}
	for _, f in b.fighters do
		f.cooldown = 100
		f.critChance = 0
		if f.side == "Enemy" then
			f.hp = 100000
			f.maxHp = 100000
			table.insert(enemies, f)
		end
	end
	return b, b.fighters[1], b.fighters[2], enemies
end
local function cast(b, h)
	b.lab.id = h.defId
	assert(sim.labFire(b), "Lab fire")
	local hits = {}
	for _ = 1, 210 do
		local fired = nil
		for _, e in sim.step(b, 1 / 30) do
			if e.kind == "Ultimate" and e.id == h.id then
				fired = e
			end
			if e.kind == "Hit" and e.source == h.id and e.ultimate then
				table.insert(hits, e)
			end
		end
		if fired then
			return hits
		end
	end
	error("No cast " .. h.defId)
end

local function advance(b, frames)
	local events = {}
	for _ = 1, frames do
		for _, ev in sim.step(b, 1 / 30) do
			table.insert(events, ev)
		end
	end
	return events
end
local function attack(b, h, victim, crit)
	pass.beforeAttack(b, h, victim, {})
	pass.afterAttack(b, h, victim, crit == true, true, {})
end
local b, h, a, e = setup("ClawMutant")
attack(b, h, e[1], true)
assert(e[1].statuses.Wither, "Crit should wither")
for _, pair in { { 1, 9 }, { 0.7, 12 }, { 0.25, 14 } } do
	b, h, a, e = setup("ClawMutant")
	h.hp = h.maxHp * pair[1]
	e[3].hp = 150000
	local swings = cast(b, h)
	assert(#swings == pair[2] and swings[#swings].target == e[3].id, "Frenzy scaling and finish")
end
b, h, a, e = setup("SpiderHero")
pass.dodged(b, h, e[1], {})
assert(e[1].hp < 100000, "Dodge counter")
local hits = cast(b, h)
assert(#hits == 5 and e[2].statuses.Stun, "Trap")
e[1].alive = false
local blasts = 0
for _, ev in advance(b, 45) do
	if ev.kind == "DelayedBlast" then
		blasts += 1
		assert(#ev.targets == 4, "Shatter survivors")
	end
end
assert(blasts == 1 and e[2].statuses.ArmorBreak, "Shatter break")
b, h, a, e = setup("StarHero")
assert(pass.beforeHit(b, h, e[1], false) == 1, "Normal hit")
pass.afterHit(b, h, e[1], {})
local start = h.energy
assert(pass.beforeHit(b, h, e[1], true) == 0.7, "Special hit")
pass.afterHit(b, h, e[1], {})
assert(h.energy == start + 10, "Absorption")
hits = cast(b, h)
assert(#hits == 10 and h.statuses.Haste and e[1].statuses.Burn, "Photon return")
b, h, a, e = setup("PantherHero")
for _ = 1, 12 do
	pass.beforeHit(b, h, e[1])
	pass.afterHit(b, h, e[1], {})
end
attack(b, h, e[2])
assert(a.statuses.Might, "Rally")
hits = cast(b, h)
assert(#hits == 0 and h.kineticHits == 0 and h.statuses.Taunt, "Absorb start")
local old = h.hp
b.lab = nil
e[1].attack = 50
e[1].range = 100
e[1].cooldown = 0
advance(b, 60)
assert(h.hp == old and h.kineticHits > 0, "Absorb actual hits")
start = a.energy
advance(b, 50)
assert(h.kineticHits == nil and a.energy >= start + 12 and e[2].hp < 100000, "Kinetic release")
b, h, a, e = setup("Rowg")
a.hp = 100
hits = cast(b, h)
assert(#hits == 5 and e[1].statuses.Weaken and a.hp > 100, "Drain and heal")
local healed = a.hp
local ticks = 0
for _, ev in advance(b, 74) do
	if ev.kind == "PoolTick" then
		ticks += 1
		assert(ev.final == (ticks == 2), "Wave timing")
	end
end
assert(ticks == 2 and a.hp == healed and h.statuses.Might.value == 0.5, "Count each target and heal once")
for _, enemy in e do
	pass.fell(b, enemy, a.id, table.clone(enemy.statuses), {})
end
local amount = 0
for _, v in h.passive.stacks do
	amount += v
end
assert(math.abs(amount - 0.15) < 0.0001, "Tagged falls")
b, h, a, e = setup("DrSquidHero", "StarHero")
a.hp = 100
pass.hurt(b, a, {})
local shield = a.statuses.Shield
assert(shield, "Shield ally")
a.statuses.Shield = nil
pass.hurt(b, a, {})
assert(not a.statuses.Shield, "Once per ally")
local third = b.fighters[3]
third.hp = 100
pass.hurt(b, third, {})
assert(
	third.statuses.Shield and third.statuses.Shield.value == math.round(0.08 * third.maxHp),
	"Second ally gets its own rescue"
)
pass.waveStart(b, {})
pass.hurt(b, a, {})
assert(a.statuses.Shield, "Rescue resets with the next wave")
e[1].hp = 150000
e[3].hp = 70000
hits = cast(b, h)
assert(#hits == 8 and e[1].statuses.ArmorBreak and e[1].statuses.Stun and h.statuses.Guard, "Kraken opening")
for i = 6, 8 do
	assert(hits[i].target == e[3].id and hits[i].pass == 4, "Kraken weakest")
end
b, h, a, e = setup("Magika")
for _ = 1, 5 do
	attack(b, h, e[1])
end
local sealed = 0
for _, enemy in e do
	if enemy.statuses.Seal then
		sealed += 1
	end
end
assert(sealed == 1, "Soul Cut")
e[2].hp = 150000
hits = cast(b, h)
assert(#hits == 11 and e[2].statuses.Stun and e[2].statuses.Seal.timer == 4, "Seal and pin")
for i = 7, 11 do
	assert(hits[i].target == e[2].id, "Last gate")
end
b, h, a, e = setup("RingHero")
hits = cast(b, h)
assert(#hits == 15 and hits[11].pass == 3 and a.statuses.Guard and e[1].statuses.Slow, "Three sweeps")
start = h.energy
pass.fell(b, e[3], a.id, { Slow = { source = a } }, {})
assert(h.energy == start, "Other hero's Slow")
pass.fell(b, e[1], a.id, {}, {})
assert(h.energy == start, "No Slow")
pass.fell(b, e[2], a.id, table.clone(e[2].statuses), {})
assert(h.energy == start + 5, "Own Slow")
b, h, a, e = setup("ThunderHero", "StarHero")
for _ = 1, 5 do
	attack(b, h, e[1])
end
assert(e[1].bifrost == 0.5, "Mark after strikes")
cast(b, a)
assert(e[1].bifrost == nil, "Ally consumes")
e[5].hp = 150000
e[4].hp = 140000
e[2].hp = 130000
hits = cast(b, h)
assert(
	#hits == 13 and hits[11].target == e[5].id and hits[12].target == e[4].id and hits[13].target == e[2].id,
	"Distinct hammers"
)
assert(h.statuses.Might and e[3].statuses.Stun, "Storm")
return "All nine AF4 and AF5 kits passed"
