-- Run from a Studio playtest server. This only touches local simulations.
local battle = game.ServerScriptService.Server.Battle
local sim = require(battle.BattleSim)
local passives = require(battle.PassiveRunner)
local ids = { "GiantBuster", "JuggTitan", "RockHero", "SteelMutant", "StoneGiant", "SymbioteVigilante", "AngryHero" }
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
	if mode == "boss" or mode == "execute" then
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
	if index == 6 then
		h.hp = math.floor(h.maxHp / 2)
		if mode then
			enemies[1].hp = 2000
		end
		if mode == "boss" then
			enemies[1].defId = "Demise"
			enemies[1].specialTimer = 10
		end
	end
	local hits = {}
	for _ = 1, 90 do
		local fired = false
		for _, e in sim.step(b, 1 / 30) do
			if e.kind == "Ultimate" and e.id == h.id then
				fired = true
			end
			if e.kind == "Hit" and e.ultimate then
				table.insert(hits, e)
			end
		end
		if fired then
			return b, h, a, enemies, hits
		end
	end
	error(id .. " failed to cast")
end

local function advance(b, n)
	local pulses = {}
	for _ = 1, n do
		for _, e in sim.step(b, 1 / 30) do
			if e.kind == "ZonePulse" then
				table.insert(pulses, e)
			end
		end
	end
	return pulses
end
local function reflection(own)
	local b, h, a, enemies = cast(1)
	b.lab = nil
	local enemy = enemies[1]
	enemy.ranged = true
	enemy.cooldown = 0
	enemy.attack = 100
	sim.applyStatus(b, h.id, "Shield", 10, 0.4, if own then h.id else a.id)
	local start = h.statuses.Shield.value
	for _ = 1, 130 do
		local reflected = 0
		for _, e in sim.step(b, 1 / 30) do
			if e.kind == "Hit" and e.status == "Reflect" then
				reflected += e.damage
			end
		end
		local delta = start - (if h.statuses.Shield then h.statuses.Shield.value else 0)
		if delta > 0 then
			return reflected, delta
		end
	end
	error("No incoming hit")
end
local b, h, a, enemies, hits = cast(1)
assert(#hits == 16 and hits[16].target == enemies[5].id and enemies[5].statuses.Stun, "Beam finisher")
for i, e in hits do
	assert(e.pass == math.ceil(i / 5), "Beam pass")
end
assert(passives.shieldReflect(h) == 0.4, "Arc plating")
b, h, a, enemies, hits = cast(2)
assert(#hits == 6 and hits[6].pass == 2 and hits[6].target == enemies[5].id, "Charge finisher")
local energy = h.energy
sim.applyStatus(b, h.id, "Freeze", 2, 1, enemies[1].id)
assert(not h.statuses.Freeze and h.energy == energy + 4, "Resisted freeze")
assert(enemies[1].statuses.Slow.value == 0.2, "Slowing trail")
assert(#advance(b, 89) == 0, "Early eruption")
local hp = enemies[1].hp
local pulses = advance(b, 1)
assert(#pulses == 1 and pulses[1].ended and #pulses[1].targets == 5 and enemies[1].hp < hp, "Eruption")
assert(#advance(b, 91) == 0, "Repeated eruption")
b, h, a, enemies, hits = cast(3)
assert(
	#hits == 7 and hits[1].target == enemies[1].id and hits[2].target == enemies[1].id and hits[3].pass == 2,
	"Clobber"
)
assert(enemies[5].statuses.Flattened.value == 0.2, "Flatten")
sim.applyStatus(b, h.id, "Weaken", 15, 0.2, enemies[1].id)
assert(h.statuses.Weaken, "Weaken")
advance(b, 300)
assert(not h.statuses.Weaken, "Shake it off")
b, h, a, enemies, hits = cast(4)
assert(#hits == 6 and hits[1].pass == 1 and hits[2].pass == 2 and hits[4].pass == 3, "Ring passes")
for i = 1, 3 do
	assert(math.abs(enemies[i].statuses.ArmorBreak.value - 0.08 * (4 - i)) < 1e-5, "Stacked armor break")
end
assert(not enemies[4].statuses.ArmorBreak, "Ring range")
local function hitBy(e)
	passives.beforeHit(b, h, e)
	passives.afterHit(b, h, e, {})
end
hitBy(enemies[4])
assert(enemies[4].statuses.ArmorBreak, "Steelborn")
advance(b, 121)
hitBy(enemies[5])
assert(not enemies[5].statuses.ArmorBreak, "Steelborn expiry")
b, h, a, enemies, hits = cast(5, "late")
assert(#hits == 4 and not enemies[5].statuses.Slow, "Mace cast")
enemies[5].action = "Home"
advance(b, 1)
assert(enemies[5].statuses.Slow, "Slow on arrival")
passives.beforeAttack(b, h, enemies[1])
passives.afterAttack(b, h, enemies[1], false, true, {})
assert(enemies[1].statuses.Burn, "Molten Core")
pulses = advance(b, 119)
assert(
	#pulses == 4 and pulses[1].pulse == 2 and #pulses[1].targets == 5 and not pulses[3].ended and pulses[4].ended,
	"Mace pulses"
)
b, h, a, enemies, hits = cast(6, "execute")
assert(#hits == 6 and hits[6].pass == 2 and not enemies[1].alive and h.hp > h.maxHp * 0.64, "Devour")
b, h, a, enemies, hits = cast(6, "boss")
assert(#hits == 6 and enemies[1].alive and enemies[1].hp < 2000, "Boss survives")
b, h, a, enemies, hits = cast(6)
assert(#hits == 5 and enemies[1].statuses.Poison and h.hp > h.maxHp * 0.64, "Healthy target")
advance(b, 121)
a.hp = 1
passives.hurt(b, a, {})
advance(b, 1)
assert(h.statuses.Taunt, "Ally below 30%")
advance(b, 100)
passives.hurt(b, a, {})
assert(not h.statuses.Taunt, "Only once per wave")
b, h, a, enemies, hits = cast(7)
assert(#hits == 15 and enemies[5].statuses.Stun.timer == 0.5, "Final stun")
for i, e in hits do
	assert(e.pass == math.ceil(i / 5), "Gamma pass")
end
h.hp = math.floor(h.maxHp * 0.2)
advance(b, 30)
assert(h.hp > h.maxHp * 0.22, "Gamma healing")
local reflected, delta = reflection(true)
local allied = reflection(false)
assert(reflected == math.round(delta * 0.4) and allied == 0, "Only Modular Armor reflects shield damage")
return "AT3 passed for seven ultimates and passive lines"
