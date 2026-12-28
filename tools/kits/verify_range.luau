-- Run on a Studio playtest server. These isolated fights don't use a player's save.
local battle = game.ServerScriptService.Server.Battle
local sim = require(battle.BattleSim)
local pass = require(battle.PassiveRunner)
local function setup(id, other)
	local team = {
		{ id = id, slot = 1, level = 1, grade = 0, ascended = true },
		{ id = other or "Trunk", slot = 2, level = 1, grade = 0, ascended = true },
	}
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
			return hits, fired.hand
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
local b, h, a, e = setup("ArrowHero")
assert(pass.beforeAttack(b, h, e[1], {}) == 2, "Iaido first attack")
pass.afterAttack(b, h, e[1], false, true, {})
assert(e[1].statuses.Wither and pass.beforeAttack(b, h, e[1], {}) == 1, "Iaido once and wither")
local hits = cast(b, h)
assert(#hits == 5 and e[2].statuses.Wither, "First cut")
e[5].alive = false
local cuts = 0
for _, v in advance(b, 36) do
	if v.kind == "Hit" and v.ultimate then
		cuts += 1
	end
end
assert(cuts == 4, "Cuts only reopen on survivors")
b, h, a, e = setup("GalaxyLord")
hits = cast(b, h)
assert(#hits == 11 and hits[6].target == hits[1].target and hits[7].pass == 2, "Nova shot")
b.lab = nil
e[1].defId = "Stinger"
e[1].attack = 25
e[1].specialTimer = 0
local old = h.hp
advance(b, 2)
assert(h.hp == old and not h.passive.jetReady, "First special dodged")
e[1].specialTimer = 0
advance(b, 2)
assert(h.hp < old, "Second special lands")
pass.waveStart(b, {})
assert(h.passive.jetReady, "Jet rearmed")
b, h, a, e = setup("RocketVermin")
attack(b, h, e[1])
assert(e[5].hp < 100000, "Big Guns opener")
hits = cast(b, h)
assert(#hits == 9, "Missiles")
for _, v in hits do
	for _, enemy in e do
		if enemy.id == v.target then
			assert(enemy.statuses.ArmorBreak.value == 0.15, "Missile debuff")
		end
	end
end
b, h, a, e = setup("RedSkeleton")
e[4].hp = 140000
hits = cast(b, h)
assert(
	#hits == 2
		and hits[2].target == e[4].id
		and e[4].statuses.Stun.timer == 2
		and e[4].statuses.ArmorBreak.value == 0.25
		and a.statuses.Might.value == 0.15,
	"Cage and team buff"
)
old = h.energy
pass.tick(b, 10, {})
assert(h.energy == old + 3, "Cube pulse")
b, h, a, e = setup("CowseyeHero")
attack(b, h, e[3], true)
assert(e[3].statuses.ArmorBreak.value == 0.05, "Target Lock")
e[4].hp = 10000
hits = cast(b, h)
assert(
	#hits == 6
		and hits[4].target == hits[6].target
		and hits[4].damage > hits[5].damage * 1.45
		and hits[6].damage > hits[1].damage * 2.7,
	"Trick Shot"
)
b, h, a, e = setup("ZapperHero", "StarHero")
hits = cast(b, h)
assert(#hits == 5 and e[1].statuses.Slow and pass.beforeAttack(b, h, e[1], {}) == 1.15, "Aftershock")
local function echoCount()
	local count = 0
	local events = {}
	pass.ability(b, a, { { kind = "Strike", to = "MostHp", power = 1 } }, events)
	for _, ev in events do
		if ev.kind == "Hit" and ev.source == h.id then
			count += 1
		end
	end
	return count
end
e[3].hp = 160000
assert(echoCount() == 2, "Echoes stop after one neighbor on each side")
e[1].hp = 200000
assert(echoCount() == 1, "An end only echoes once")
advance(b, 130)
assert(echoCount() == 0, "No echoes after expiry")
b, h, a, e = setup("BattleMachine")
e[4].hp = 150000
pass.ultimate(b, h, {})
assert(e[4].hp == 150000, "No self trigger")
pass.ultimate(b, a, {})
assert(e[4].hp < 150000, "Covering Fire")
hits = cast(b, h)
assert(#hits == 16 and hits[16].pass == 4 and hits[16].target == e[4].id, "Warforge salvo")
b, h, a, e = setup("Gamble")
local hand
hits, hand = cast(b, h)
assert(#hits == 10 and hand and hits[6].pass == 2, "Cards and one hand")
local def = require(game.ReplicatedStorage.Features.Heroes.HeroDefinitions).Gamble.ascendedUltimate
local weights = { 60, 70, 36, 20, 10, 3, 1 }
local powers = { 2.5, 3.5, 4, 5, 6.5, 8, 12 }
for i, entry in def.hands do
	assert(entry.weight == weights[i] and entry.power == powers[i], "All In distribution")
end
local events = {}
pass.fell(b, e[3], a.id, {}, events)
assert(#events > 0, "Card Trick after ally kill")
b, h, a, e = setup("WingedHero", "StarHero")
a.hp = 100
assert(pass.damageScale(b, e[1], a, false) == 0.95, "Sky Cover follows lowest HP")
hits = cast(b, h)
assert(
	#hits == 5 and h.statuses.Guard and e[1].statuses.Stun and not e[1].statuses.Slow and e[2].statuses.Slow,
	"Shield Dive"
)
b, h, a, e = setup("LaserEye", "StarHero")
assert(a.statuses.Might and a.statuses.Might.value == 0.04, "Opening Orders")
hits = cast(b, h)
assert(
	#hits == 15
		and hits[1].damage < hits[6].damage
		and hits[6].damage < hits[11].damage
		and e[1].statuses.Stun
		and not e[2].statuses.Stun
		and e[3].statuses.ArmorBreak,
	"Crimson Gaze"
)
b, h, a, e = setup("MetalHero")
e[4].hp = 150000
hits = cast(b, h)
assert(
	#hits == 10
		and hits[5].target == e[4].id
		and hits[10].target == e[4].id
		and hits[10].pass == 3
		and not e[1].statuses.ArmorBreak,
	"Nano Arsenal"
)
old = h.energy
pass.fell(b, e[1], h.id, {}, {}, false)
assert(h.energy == old, "No basic refund")
pass.fell(b, e[2], h.id, {}, {}, true)
assert(h.energy == old + 12, "Reactor Surge")
-- Test lethal contacts outside dummy refill mode.
local function lethal(id, health)
	local trial, actor, _, targets = setup(id)
	for i, foe in targets do
		foe.hp = health[i]
	end
	-- Keep the lab formation and allow lethal hits.
	trial.lab = nil
	actor.energy = require(game.ReplicatedStorage.Features.Battle.BattleConfig).ENERGY_MAX
	assert(sim.requestUltimate(trial, actor.id), "Request lethal cast")
	local landed = {}
	for _ = 1, 120 do
		for _, event in sim.step(trial, 1 / 30) do
			if event.kind == "Hit" and event.ultimate and event.source == actor.id then
				table.insert(landed, event)
			end
		end
		if #landed > 0 then
			break
		end
	end
	return actor, targets, landed
end
local actor, targets, landed = lethal("MetalHero", { 2000, 1900, 1800, 1700, 1600 })
assert(
	not targets[1].alive
		and landed[#landed].pass == 3
		and landed[#landed].target ~= targets[1].id
		and actor.energy >= 12,
	"Blade collateral, refunded kill and unibeam retarget"
)
actor, targets, landed = lethal("GalaxyLord", { 1, 90000, 90000, 90000, 90000 })
assert(
	not targets[1].alive and landed[2].target == targets[2].id and landed[7].pass == 2,
	"Bolts retarget and nova skips the fallen"
)
actor, targets, landed = lethal("RedSkeleton", { 5, 4, 3, 2, 1 })
assert(#landed == 1 and not targets[1].alive and targets[2].alive, "Cage never transfers")
return "All eleven AR1 and AR2 kits passed"
