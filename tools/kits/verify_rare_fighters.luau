-- Run from a Studio playtest server. This only touches local simulations.
local battle = game.ServerScriptService.Server.Battle
local sim = require(battle.BattleSim)
local passives = require(battle.PassiveRunner)
local ids = { "AgentHero", "Akoya", "CondorHero", "CrossSkeletonHero", "DareDemon", "StingerHero" }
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
	if mode == "lethal" or mode == "finish" then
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
	if mode == "lethal" then
		enemies[1].hp = 1
	end
	if mode == "finish" then
		enemies[1].hp = math.round(h.attack * 5)
	end
	if mode == "low" then
		h.hp = 2
	end
	if mode == "fuse" then
		h.hp = math.round(h.maxHp * 0.6)
	end
	if mode == "poison" then
		h.hp = math.floor(h.maxHp / 2)
		for _, e in enemies do
			e.hp = 1
		end
		enemies[5].hp = math.floor(h.attack * 5.9)
		b.lab = nil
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
	for _ = 1, n do
		sim.step(b, 1 / 30)
	end
end
local b, h, a, enemies, hits = cast(1)
assert(#hits == 5 and enemies[5].statuses.Slow.value == 0.25, "Protocol slows the line")
for n = 1, 5 do
	local events = {}
	local scale = passives.beforeAttack(b, h, enemies[1], events)
	if n <= 3 then
		assert(#events == 1 and events[1].kind == "AttackCharge" and events[1].remaining == 3 - n, "Charge display")
	else
		assert(#events == 0, "Natural attack spent a charge")
	end
	assert(math.abs(scale - (if n <= 4 then 2.6 else 1)) < 0.001, "Three charges then natural fourth attack")
	passives.afterAttack(b, h, enemies[1], false, true, {})
end
h.hp = math.round(h.maxHp * 0.35)
passives.hurt(b, h, {})
assert(passives.dodge(b, h) == 1, "Guaranteed Vanish")
advance(b, 61)
passives.hurt(b, h, {})
assert(passives.dodge(b, h) == 0, "Vanish only once")
b, h, a, enemies, hits = cast(2)
assert(#hits == 10 and hits[6].pass == 2 and hits[5].target == enemies[1].id, "Five thrusts then shockwave")
assert(enemies[1].statuses.ArmorBreak and not enemies[2].statuses.ArmorBreak, "Only thrusts break armor")
a.hp = 1
passives.hurt(b, a, {})
assert(h.statuses.Might.value == 0.2, "Loyal")
advance(b, 121)
passives.hurt(b, a, {})
assert(not h.statuses.Might, "Loyal only once for this ally")
b, h, a, enemies, hits = cast(2, "lethal")
assert(#hits == 9 and hits[2].target == enemies[2].id, "Thrusts retarget")
b, h, a, enemies, hits = cast(3, "finish")
assert(#hits == 16 and hits[16].pass == 4 and hits[16].target == enemies[1].id, "Cyclone dive")
assert(not enemies[1].alive and h.energy == 32, "Dive refund and Scavenger")
b, h, a, enemies, hits = cast(4, "low")
assert(h.hp == 1 and h.energy == 0 and #hits == 5 and enemies[5].statuses.Burn, "Nonlethal HP cost")
assert(passives.beforeAttack(b, h, enemies[1]) == 1.1, "Live Wire")
b, h, a, enemies, hits = cast(4, "fuse")
assert(h.hp == math.round(h.maxHp * 0.6) - math.round(h.maxHp * 0.15) and h.statuses.Might, "Short Fuse from cost")
b, h, a, enemies, hits = cast(5, "late")
assert(
	#hits == 6 and enemies[5].statuses.Blind.value == 0.3 and hits[5].target == enemies[3].id,
	"Screen blind and bounce"
)
for _, effect in { "Weaken", "Blind", "Despair" } do
	sim.applyStatus(b, h.id, effect, 3, 0.2, enemies[1].id)
	assert(not h.statuses[effect], "Without Fear and Radar Sense")
end
b, h, a, enemies, hits = cast(6)
assert(#hits == 3 and hits[3].pass == 2 and hits[3].target == enemies[5].id, "Two stings then burst")
local target = enemies[5]
local status = require(game.ReplicatedStorage.Features.Battle.StatusEffects)
local tick = math.round(math.min(h.attack * status.POISON_CAP, target.maxHp * 0.02))
assert(hits[3].damage == tick * 6, "Six capped ticks in one burst")
assert(
	target.statuses.Weaken.value == 0.25 and not target.statuses.Poison and enemies[1].statuses.Poison,
	"Consume one poison"
)
local hp = target.hp
advance(b, 60)
assert(target.hp == hp, "No extra ticks after burst")
b, h, a, enemies, hits = cast(6, "poison")
assert(#hits == 3 and not enemies[5].alive and h.hp > math.floor(h.maxHp / 2), "Lethal poison triggers Venom Feast")
return "AF1 passed all six kits"
