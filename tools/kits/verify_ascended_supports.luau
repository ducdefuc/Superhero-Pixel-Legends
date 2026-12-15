-- Run on a Studio playtest server. These isolated fights don't use a player's save.
local battle = game.ServerScriptService.Server.Battle
local sim = require(battle.BattleSim)
local pass = require(battle.PassiveRunner)
local function setup(id, other)
	local team = {
		{ id = id, slot = 1, level = 1, grade = 0, ascended = true },
		{ id = other or "Trunk", slot = 2, level = 1, grade = 0, ascended = true },
	}
	table.insert(team, { id = "ArrowHero", slot = 3, level = 1, grade = 0, ascended = true })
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
	local raised = 0
	for _ = 1, 210 do
		local fired = nil
		for _, e in sim.step(b, 1 / 30) do
			if e.kind == "Ultimate" and e.id == h.id then
				fired = e
			end
			if e.kind == "Heal" and e.revived then
				raised += 1
			end
			if e.kind == "Hit" and e.source == h.id and e.ultimate then
				if h.defId == "JeanGravy" then
					assert(raised == 2, "Revivals precede dive")
				end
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
local b, h, a, e = setup("NicholasFurios")
e[4].hp = 140000
local old = a.energy
local hits = cast(b, h)
assert(#hits == 3 and e[4].statuses.ArmorBreak.value == 0.25 and a.energy == old + 18, "Director mark and energy")
for _, hit in hits do
	assert(hit.target == e[4].id, "Locked drones")
end
advance(b, 455)
assert(e[4].statuses.ArmorBreak.value == 0.08, "Eyes Everywhere")
b, h, a, e = setup("Wung")
a.hp = 1
a.statuses.Moonless = { value = 0.2, timer = 5, tick = 1 }
cast(b, h)
assert(
	a.hp == 1 + math.round(0.05 * a.maxHp) + math.round(0.2 * a.maxHp) and a.statuses.Guard and not a.statuses.Moonless,
	"Sanctuary heal and cleanse"
)
assert(pass.hidden(b, a), "Sheltered ally")
b.lab = nil
e[1].defId = "Stinger"
e[1].attack = 35
e[1].specialTimer = 0
old = a.hp
advance(b, 2)
assert(a.hp == old, "Sheltered ally avoids special")
advance(b, 60)
assert(not pass.hidden(b, a), "Portal closes")
a.statuses.Weaken = { value = 0.1, timer = 10, tick = 1 }
a.statuses.Slow = { value = 0.1, timer = 10, tick = 1 }
advance(b, 181)
assert((a.statuses.Weaken ~= nil) ~= (a.statuses.Slow ~= nil), "Mandala removes one debuff")
b, h, a, e = setup("Wung")
a.hp = 1
cast(b, h)
b.lab = nil
for _, foe in e do
	foe.alive = false
end
local returned = false
for _, event in advance(b, 2) do
	if event.kind == "FighterProc" and event.cue == "PortalReturn" and event.target == a.id then
		returned = true
	end
end
assert(returned and not pass.hidden(b, a), "Wave completion closes the portal")
b, h, a, e = setup("EmpathyAlien")
a.hp = 1
e[5].defId = "Demise"
e[5].specialTimer = 0
cast(b, h)
assert(a.hp == 1 + math.round(0.1 * a.maxHp) and a.statuses.Regen and e[1].statuses.Stun, "Eden Lullaby")
assert(not e[5].statuses.Stun and e[5].specialTimer == 1.5, "Boss delays special")
e[3].hp = 200000
advance(b, 302)
assert(e[3].statuses.Stun and not e[3].statuses.Weaken, "Soothe")
advance(b, 30)
assert(e[3].statuses.Weaken.value == 0.1, "Gentle Waking")
b, h, a, e = setup("EnigmaHero")
hits = cast(b, h)
assert(#hits == 4 and e[3].statuses.Confuse.value == 0.3, "Confuse and beams")
a.hp = 2
pass.hurt(b, a, {})
assert(pass.dodge(b, a) >= 0.4, "Smoke screen")
h.hp = 2
pass.hurt(b, h, {})
assert(pass.dodge(b, h) < 0.4, "Only once for the team")
h.hp = h.maxHp
a.hp = a.maxHp
b.lab = nil
local enemy = e[1]
enemy.statuses.Confuse.value = 1
enemy.attack = 55
enemy.range = 1000
enemy.cooldown = 0
old = e[2].hp
advance(b, 18)
assert(e[2].hp < old and h.hp == h.maxHp, "Redirect hits the next occupied place")
b, h, a, e = setup("Shukri")
old = a.energy
hits = cast(b, h)
assert(#hits == 5 and a.energy == old + 17 and h.energy == 0 and a.statuses.Might.value == 0.2, "Bast roar")
assert(pass.wouldFall(b, a, {}) == math.round(0.2 * a.maxHp), "Bast rescue")
pass.waveStart(b, {})
assert(pass.wouldFall(b, h, {}) == nil, "Once per battle")
b, h, a, e = setup("DeceptiveGod")
e[5].action = "Entering"
e[5].enterTime = -1
e[5].enterX = e[5].x
cast(b, h)
assert(e[5].statuses.Slow and a.statuses.Might and a.statuses.Regen, "Branches and roots")
a.hp = 10
advance(b, 181)
assert(a.mirageGuard == h, "Mirage on weakest hero")
b.lab = nil
e[1].defId = "Stinger"
e[1].attack = 10
e[1].specialTimer = 0
old = a.hp
advance(b, 2)
assert(not a.mirageGuard and a.hp == old, "Mirage intercepts special")
b, h, a, e = setup("StretchyHero")
a.hp = 1
cast(b, h)
assert(
	a.hp == 1 + math.round(a.maxHp * 0.04) and a.statuses.Guard.value == 0.35 and a.statuses.Reflect.value == 0.3,
	"Elastic wall"
)
local snap = 0
for _, event in advance(b, 152) do
	if event.kind == "Hit" and event.ultimate then
		snap += 1
	end
end
assert(snap == 5 and not a.statuses.Guard, "Delayed rebound")
local function freeze()
	pass.ability(b, h, { { kind = "Status", effect = "Freeze", to = "Team", seconds = 3 } }, {})
end
freeze()
assert(not h.statuses.Freeze and a.statuses.Freeze, "Only first hold cancelled")
pass.waveStart(b, {})
freeze()
assert(not h.statuses.Freeze, "New interception next wave")
b, h, a, e = setup("SorcererHero")
old = a.energy
cast(b, h)
assert(a.energy == old + 12 and a.statuses.Might.value == 0.35 and pass.lifesteal(b, a) >= 0.15, "Pact gifts")
assert(
	h.hp == h.maxHp - math.round(h.maxHp * 0.15)
		and e[1].statuses.Stun
		and not e[2].statuses.Stun
		and e[5].statuses.Weaken,
	"Pact cost and grab"
)
b.lab = nil
e[2].defId = "Stinger"
e[2].attack = 60
e[2].specialTimer = 0
old = e[2].hp
advance(b, 2)
assert(e[2].hp < old and h.mirrorSigil.spent, "Mirror reflects first special")
old = e[2].hp
e[2].specialTimer = 0
advance(b, 2)
assert(e[2].hp == old, "No repeat reflect")
b, h, a, e = setup("JeanGravy")
h.hp = 1
h.statuses.Moonless = { value = 0.2, timer = 4, tick = 1 }
a.alive = false
local third = b.fighters[3]
third.alive = false
hits = cast(b, h)
assert(
	a.alive and third.alive and a.hp == math.round(a.maxHp * 0.3) and third.hp == math.round(third.maxHp * 0.3),
	"Revive every ally"
)
assert(#hits == 5 and e[1].statuses.Burn and h.hp == 1 + math.round(h.maxHp * 0.18), "Cleanse, heal and burn")
a.hp = 1
h.alive = false
pass.fell(b, h, e[1].id, {}, {})
advance(b, 92)
assert(h.alive and a.hp == 1 + math.round(0.2 * a.maxHp), "Rebirth triggers Ashes")
a.hp = 1
pass.reviveHero(b, h, 0.4, {})
assert(a.hp == 1, "External revive cannot trigger Ashes")
return "All nine AS1 and AS2 kits passed"
