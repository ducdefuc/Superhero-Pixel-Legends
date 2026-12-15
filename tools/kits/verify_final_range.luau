-- Run on a Studio playtest server. These isolated fights don't use a player's save.
local battle = game.ServerScriptService.Server.Battle
local sim = require(battle.BattleSim)
local pass = require(battle.PassiveRunner)
local function setup(id, other, dummies)
	local team = {
		{ id = id, slot = 1, level = 1, grade = 0, ascended = true },
		{ id = other or "Trunk", slot = 2, level = 1, grade = 0, ascended = true },
	}
	local b = sim.new(team, Random.new(2026))
	sim.startLab(b, { kind = "Hero", id = id, dummies = dummies or 5, repeats = false }, team, nil)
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
local function count(events, cue)
	local n = 0
	for _, ev in events do
		if ev.kind == "FighterProc" and ev.cue == cue then
			n += 1
		end
	end
	return n
end
local b, h, a, e = setup("EbonyMao")
e[3].hp = 150000
local hits = cast(b, h)
assert(#hits == 4 and e[3].turned and e[2].statuses.Despair, "Whisper and splash")
assert(b.rangeEffects.servants[1].power == 4.5, "Normal boulder")
local events = advance(b, 93)
assert(
	not e[3].turned and count(events, "Betray") > 0 and count(events, "Boulder") == 1,
	"Turn expires with one boulder"
)
b, h, a, e = setup("EbonyMao")
e[1].defId = "Demise"
e[1].hp = 120000
cast(b, h)
assert(not e[1].turned and e[1].statuses.Despair.value == 0.4, "Boss resists turning")
assert(b.rangeEffects.servants[1].power == 9, "Boss boulder")
local beforeBoulder = e[1].hp
assert(count(advance(b, 93), "Boulder") == 1 and e[1].hp < beforeBoulder, "Single delayed boss hit")
e[1].statuses.Despair = nil
for _ = 1, 100 do
	pass.beforeHit(b, h, e[1])
	pass.afterHit(b, h, e[1], {})
end
assert(e[1].statuses.Despair and e[1].statuses.Despair.value == 0.15, "Debris Ring")
b, h, a, e = setup("EbonyMao", nil, 1)
e[1].defId = "Demise"
cast(b, h)
assert(not e[1].turned and b.rangeEffects.servants[1].power == 14, "Lone boss takes the spare rings")
assert(count(advance(b, 93), "Boulder") == 1, "One boulder against a lone boss")
b, h, a, e = setup("ElectricHero")
for _ = 1, 7 do
	pass.ultimate(b, a, {})
end
hits = cast(b, h)
assert(#hits == 11 and e[5].statuses.Slow, "Sovereign bolts cap")
pass.fell(b, h, e[3].id, {}, {})
assert(e[1].statuses.Stun, "Last Spark")
b, h, a, e = setup("FlameHero")
hits = cast(b, h)
events = advance(b, 65)
assert(
	#hits == 5 and count(events, "Twister") == 10 and count(events, "FireSweep") == 5 and e[1].statuses.Burn,
	"Firestorm"
)
b, h, a, e = setup("FlameHero")
cast(b, h)
advance(b, 92)
for i = 2, 5 do
	e[i].statuses.Burn = nil
end
advance(b, 94)
assert(e[2].statuses.Burn and not e[3].statuses.Burn, "Only one Wildfire hop")
b, h, a, e = setup("GreenImp")
e[5].action = "Entering"
e[5].enterTime = -2
e[5].enterX = e[5].x
hits = cast(b, h)
assert(#hits == 15 and e[1].statuses.Poison and not e[5].statuses.Poison, "Bomb count")
e[5].action = "Home"
advance(b, 5)
assert(e[5].statuses.Poison, "Late poison")
advance(b, 125)
assert(not e[5].statuses.Poison, "Gas expiry")
e[4].hp = 1000
assert(count(advance(b, 180), "Swoop") == 1 and e[4].hp < 1000, "Glider Swoop")
b, h, a, e = setup("Conqueror")
hits = cast(b, h)
assert(#hits == 5 and e[1].statuses.TimeStop, "Time stop")
a.cooldown = 0
events = advance(b, 124)
assert(count(events, "Rewind") == 5 and not b.rangeEffects, "Replay all survivors once")
local echoed = 0
for _, event in events do
	if event.kind == "Hit" and event.ultimate and event.source == h.id then
		echoed += 1
	end
end
assert(echoed >= 6, "Also replay an ally hit")
b, h, a, e = setup("Hellene")
h.hp = h.maxHp * 0.4
pass.hurt(b, h, {})
assert(e[1].statuses.Moonless, "Thorn Crown")
hits = cast(b, h)
assert(#hits == 6 and hits[6].pass == 2 and e[2].statuses.Moonless.value == 0.2, "Army and sword")
local roster = #b.fighters
b.lab = nil
e[1].hp = 1
e[1].defId = "Thug"
a.cooldown = 0
h.cooldown = 0
events = advance(b, 115)
assert(
	count(events, "Shade") == 1 and count(events, "ShadeHit") > 0 and #b.fighters == roster and not e[1].alive,
	"Shade stays outside roster"
)
advance(b, 100)
assert(not b.rangeEffects, "Army expiry")
b, h, a, e = setup("MadRobot")
pass.ultimate(b, a, {})
pass.ultimate(b, a, {})
assert(#h.passive.empowered == 1, "Learning refreshes")
e[3].hp = 200000
hits = cast(b, h)
assert(#hits == 13 and hits[13].target == e[3].id and e[3].statuses.ArmorBreak, "Drone finisher")
b, h, a, e = setup("StormMutant")
hits = cast(b, h)
assert(#hits == 1 and a.statuses.Haste.value == 0.25 and e[2].statuses.Slow.value == 0.15, "Tailwind")
events = advance(b, 185)
assert(count(events, "Lightning") == 10 and count(events, "StormFront") == 5, "Storm timing")
pass.waveStart(b, {})
assert(count(advance(b, 31), "StormFront") == 1, "Front restarts")
b, h, a, e = setup("MetalSurfer")
hits = cast(b, h)
assert(
	#hits == 25 and hits[21].target == hits[20].target and hits[25].pass == 5 and e[2].statuses.Slow,
	"Board returns"
)
e[4].hp = 160000
pass.fell(b, e[2], a.id, {}, {})
assert(e[4].statuses.ArmorBreak, "Mark follows highest HP")
b, h, a, e = setup("SentiRobot")
e[5].action = "Entering"
e[5].enterTime = -2
e[5].enterX = e[5].x
local old = pass.damageScale(b, h, e[2], true)
hits = cast(b, h)
assert(
	#hits == 8
		and not e[5].statuses.Seal
		and e[2].statuses.Seal
		and e[2].statuses.ArmorBreak
		and pass.damageScale(b, h, e[2], true) > old,
	"Grid and Mutant Hunter"
)
e[5].action = "Home"
advance(b, 12)
assert(e[5].statuses.Seal and e[5].statuses.ArmorBreak, "Late grid")
advance(b, 111)
assert(not e[2].statuses.Seal and not e[5].statuses.Seal, "Grid ends")
b, h, a, e = setup("SkullRider")
hits = cast(b, h)
assert(#hits == 10 and e[5].statuses.Burn and e[5].statuses.Stun, "Hellfire chains")
pass.fell(b, a, e[2].id, {}, {})
assert(h.statuses.Might and h.statuses.Might.value == 0.25, "Vengeance")
b, h, a, e = setup("MindProfessor")
hits = cast(b, h)
assert(#hits == 5 and e[5].statuses.Despair and pass.dodge(b, a) >= 0.2, "Team dodge")
e[2].defId = "Stinger"
e[2].specialTimer = 5
e[3].defId = "Stinger"
e[3].specialTimer = 4
advance(b, 245)
assert(pass.dodge(b, a) < 0.2 and e[3].specialTimer == 6 and e[2].specialTimer == 5, "Foresight priority")
return "All twelve AR3 to AR5 kits passed"
