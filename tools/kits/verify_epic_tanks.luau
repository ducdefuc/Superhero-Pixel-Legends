-- Run from a Studio playtest server. This only touches local simulations.
local battle = game.ServerScriptService.Server.Battle
local sim = require(battle.BattleSim)
local passives = require(battle.PassiveRunner)
local energyStart = require(game.ReplicatedStorage.Features.Battle.BattleConfig).ENERGY_START
local ids = { "BosspinHero", "CullObsi", "GravelmanHero", "InsectMan", "ShieldHero" }
local function cast(index, lethal)
	local id = ids[index]
	local team = {
		{ id = id, slot = 1, level = 1, grade = 0, ascended = true },
		{ id = "Trunk", slot = 2, level = 1, grade = 0 },
	}
	local b = sim.new(team, Random.new(123))
	sim.startLab(b, { kind = "Hero", id = id, dummies = 3, repeats = false }, team, nil)
	b.lab.fireIn = nil
	local started = sim.labFire(b)
	assert(started, "Failed to request the ultimate")
	if lethal then
		b.lab = nil
	end
	local enemies = {}
	local h, a = b.fighters[1], b.fighters[2]
	for _, f in b.fighters do
		f.cooldown = 100
		f.critChance = 0
		if f.side == "Enemy" then
			f.hp = if lethal then 1 else 10000 + f.slot * 1000
			f.maxHp = f.hp
			table.insert(enemies, f)
		end
	end
	local hits = {}
	for _ = 1, 90 do
		local fired = false
		for _, e in sim.step(b, 1 / 30) do
			if e.kind == "Ultimate" then
				fired = true
			end
			if e.kind == "Hit" and e.ultimate then
				table.insert(hits, e.target)
			end
		end
		if fired then
			return b, h, a, enemies, hits
		end
	end
	error(id .. " failed to cast")
end
local function advance(b, n)
	local blasts = 0
	for _ = 1, n do
		for _, e in sim.step(b, 1 / 30) do
			if e.kind == "DelayedBlast" then
				blasts += 1
				assert(#e.targets == 3, "Eruption must hit all three enemies")
			end
		end
	end
	return blasts
end
local b, h, a, enemies, hits = cast(1, false)
assert(#hits == 3 and hits[1] == enemies[3].id, "Cane should prioritize most HP")
assert(
	enemies[3].bounty and enemies[3].statuses.ArmorBreak.value == 0.25 and not enemies[1].bounty,
	"Only the primary target gets the mark and Armor Break"
)
for n = 1, 6 do
	passives.beforeAttack(b, h, enemies[1])
	passives.afterAttack(b, h, enemies[1], false, true, {})
	assert((enemies[1].statuses.Weaken ~= nil) == (n == 6), "Gold Cane must weaken on the sixth hit")
end
advance(b, 179)
assert(enemies[3].bounty, "Bounty expired early")
advance(b, 1)
assert(not enemies[3].bounty and a.energy == energyStart, "Bounty must expire after six fighting seconds")
-- An expired mark pays nothing, even when the target is killed on the next step.
b.lab = nil
enemies[3].hp = 1
sim.applyStatus(b, enemies[3].id, "Burn", 2, 1, h.id)
advance(b, 31)
assert(not enemies[3].alive and a.energy == energyStart, "Expired bounty awarded energy")
-- An ally's damage over time can claim the mark too.
b, h, a, enemies = cast(1, false)
b.lab = nil
enemies[3].hp = 1
sim.applyStatus(b, enemies[3].id, "Burn", 2, 1, a.id)
advance(b, 31)
assert(
	not enemies[3].alive and a.energy == energyStart + 20 and h.energy == 0,
	"Damage over time should pay just the ally"
)
b, h, a = cast(1, true)
assert(a.energy == energyStart + 20 and h.energy == 0, "bounty award")
b, h, a, enemies, hits = cast(2, false)
assert(
	#hits == 3 and h.statuses.Guard.value == 0.35 and h.statuses.Taunt,
	"Obsidian Eruption must protect the caster and hit all three"
)
passives.beforeHit(b, h, enemies[1])
passives.afterHit(b, h, enemies[1], {})
assert(enemies[1].statuses.Burn.value == math.round(h.attack * 0.1), "Attacker should burn for 10% of attack")
local early = advance(b, 119)
local eruption = advance(b, 1)
assert(early == 0 and eruption == 1 and not h.statuses.Guard, "delayed eruption")
advance(b, 120)
for _, f in enemies do
	assert(f.statuses.Burn.value == math.round(h.attack * 0.05), "Molten Hide must burn for 5% of attack")
end
b, h, a, enemies, hits = cast(3, false)
assert(
	h.giantTimer == 5 and #hits == 0 and enemies[1].statuses.Stun and not enemies[2].statuses.Stun,
	"Dune Titan must hold the front without damaging it"
)
for _ = 1, 100 do
	enemies[1].ranged = false
	passives.beforeHit(b, h, enemies[1])
	passives.afterHit(b, h, enemies[1], {})
	enemies[2].ranged = true
	passives.beforeHit(b, h, enemies[2])
	passives.afterHit(b, h, enemies[2], {})
end
assert(
	not enemies[1].statuses.Blind and enemies[2].statuses.Blind.value == 0.2,
	"Sandblast must blind only ranged attackers"
)
advance(b, 150)
assert(h.giantTimer == 0, "Giant form must end after five seconds")
b, h, a, enemies, hits = cast(4, false)
assert(
	#hits == 3 and hits[1] == enemies[3].id and enemies[3].statuses.ArmorBreak.value == 0.2,
	"Pym Punch must break armor on the strongest target"
)
for _, f in enemies do
	assert(f.statuses.Stun.timer == 1, "The stomp must stun all targets for one second")
end
advance(b, 360)
assert(enemies[1].statuses.ArmorBreak.value == 0.1, "timer target")
b, h, a, enemies, hits = cast(5, false)
assert(
	#hits == 4 and hits[4] == enemies[3].id and enemies[1].statuses.Stun and not enemies[3].statuses.Stun,
	"Worthy must stun front and finish on most HP"
)
for _, ally in { h, a } do
	for n = 1, 3 do
		local factor = passives.beforeAttack(b, ally, enemies[1])
		assert(factor == (if n < 3 then 1.4 else 1), "team empower")
	end
end
local hp = enemies[3].hp
advance(b, 300)
assert(enemies[3].hp < hp, "lightning call")
return "AT2 passed for five ultimates and five passive lines"
