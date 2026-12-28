-- The new heroes' kits (docs/NEW_HEROES.md), batches N1 to N7. Run on a Studio playtest server (execute_luau,
-- datamodel Server): isolated fights that don't use a player's save. Returns one line for each check
-- and a total. Each check has its own fight, so one that fails doesn't stop the rest.
local F = game.ReplicatedStorage.Features
local battle = game.ServerScriptService.Server.Battle
local config = require(F.Battle.BattleConfig)
local heroes = require(F.Heroes.HeroDefinitions)
local stats = require(F.Heroes.HeroStats)
local passives = require(F.Heroes.Passives)
local sim = require(battle.BattleSim)
local pass = require(battle.PassiveRunner)
-- Modules load fresh here, so the running game keeps its spread.
local spread = config.DAMAGE_SPREAD
config.DAMAGE_SPREAD = 0

local FRAME = 1 / 30
local lines, failed = {}, 0

local function setup(id, ascended, options)
	options = options or {}
	local team = {}
	for slot, name in options.team or { id, "Trunk", "ArrowHero" } do
		table.insert(team, { id = name, slot = slot, level = 1, grade = 0, ascended = ascended })
	end
	local b = sim.new(team, Random.new(options.seed or 2026))
	sim.startLab(b, { kind = "Hero", id = id, dummies = options.dummies or 5, repeats = false }, team, nil)
	b.lab.fireIn = nil
	local w = { b = b, enemies = {}, allies = {}, events = {} }
	for _, f in b.fighters do
		f.cooldown = 1000
		f.critChance = 0
		if f.side == "Enemy" then
			f.hp = 1000000
			f.maxHp = 1000000
			table.insert(w.enemies, f)
		elseif f.defId == id then
			w.hero = f
		else
			w.allies[f.defId] = f
		end
	end
	table.sort(w.enemies, function(x, y)
		return x.x < y.x
	end)
	return w
end

-- Steps the fight `seconds`; returns the events of those steps.
local function advance(w, seconds)
	local events = {}
	for _ = 1, math.ceil(seconds / FRAME) do
		for _, e in sim.step(w.b, FRAME) do
			table.insert(events, e)
		end
	end
	return events
end

-- Casts and stops at the cast: its own hits, and every event of that step.
local function cast(w)
	w.b.lab.id = w.hero.defId
	assert(sim.labFire(w.b), "the lab fires")
	if w.mortal then
		w.b.lab = nil
	end
	for _ = 1, 240 do
		local events = sim.step(w.b, FRAME)
		for _, e in events do
			if e.kind == "Ultimate" and e.id == w.hero.id then
				local hits = {}
				for _, h in events do
					if h.kind == "Hit" and h.source == w.hero.id and h.ultimate then
						table.insert(hits, h)
					end
				end
				return hits, events
			end
		end
	end
	error("no cast")
end

local function only(events, kind, field, value)
	local list = {}
	for _, e in events do
		if e.kind == kind and (field == nil or e[field] == value) then
			table.insert(list, e)
		end
	end
	return list
end

local function near(a, b, slack)
	return math.abs(a - b) <= (slack or 2)
end

local function check(name, fn)
	local ok, problem = pcall(fn)
	if not ok then
		failed += 1
	end
	table.insert(lines, (if ok then "ok    " else "FAIL  ") .. name .. (if ok then "" else ": " .. tostring(problem)))
end

-- The TEST LAB fills a dummy up again rather than let it fall; from here on they can fall. They still
-- don't attack (their cooldown).
local function mortal(w)
	w.mortal = true
	w.b.lab = nil
end

-- The dummies fight back from here on, in front first.
local function fightBack(w, attack)
	w.b.lab = nil
	for _, e in w.enemies do
		e.attack = attack or 100
	end
end

local NEW = {
	"AgentSister",
	"ArrowApprentice",
	"RedProtector",
	"Elektri",
	"AngryWoman",
	"QuantumLight",
	"Barber",
	"SnowTempestHero",
	"WhipFighter",
	"WingedJuan",
	"SevenElevenShield",
	"MsWonder",
	"VaspHero",
	"YellowcoatHero",
	"BeatleFlyer",
	"MetalMongerHero",
	"PhantomHero",
	"WhirlgustHero",
	"AldichKianHero",
	"FireForceHero",
	"KlavHero",
	"RadioactiveGuyHero",
	"EzzkilStenHero",
	"RedDynamoHero",
	"TitaniumGuyHero",
	"CantoHero",
	"LivingBeamHero",
	"Sentri",
}

check("every new hero has its menu texts", function()
	for _, id in NEW do
		for _, ascended in { false, true } do
			local u = stats.describeUltimate(stats.ultimateOf(id, ascended))
			assert(#u > 20 and not string.find(u, "nil"), id .. " ultimate: " .. u)
			local def = heroes[id].passive
			for _, block in if ascended and def.ascended then def.ascended else def.blocks do
				local text = passives.describeBlock(block)
				assert(#text > 10 and not string.find(text, "nil"), id .. " passive: " .. text)
			end
		end
	end
end)

check("Agent Sister: six shots, then a slam on all", function()
	local w = setup("AgentSister", false)
	local hits = cast(w)
	assert(#hits == 11, #hits .. " hits")
	assert(near(hits[1].damage, w.hero.attack) and near(hits[11].damage, 2 * w.hero.attack), "damage")
end)
check("Agent Sister: gadgets in turn", function()
	local w = setup("AgentSister", false)
	local first = advance(w, 5.2)
	assert(w.enemies[1].statuses.Blind, "the flashbang Blinds")
	assert(#only(first, "FighterProc", "cue", "Flashbang") == 1, "its cue")
	assert(#only(first, "Passive", "text", "Flashbang") == 1, "its name shows")
	local second = advance(w, 5)
	assert(#only(second, "FighterProc", "cue", "ShockDisc") == 1, "then the disc")
	assert(near(only(second, "Hit", "source", w.hero.id)[1].damage, w.hero.attack), "the disc hits for 1x")
	assert(#only(advance(w, 5), "FighterProc", "cue", "Flashbang") == 1, "then the flashbang again")
end)
check("Livewire Agent: gadgets heal her", function()
	local w = setup("AgentSister", true)
	w.hero.hp = 100
	advance(w, 5.2)
	assert(near(w.hero.hp, 100 + 0.025 * w.hero.maxHp), "hp " .. w.hero.hp)
end)
check("Livewire Agent: a charged enemy that falls hits the others", function()
	local w = setup("AgentSister", true)
	local hits = cast(w)
	assert(#hits == 10, #hits .. " hits")
	mortal(w)
	advance(w, 1)
	w.enemies[2].hp = 1
	sim.applyStatus(w.b, w.enemies[2].id, "Burn", 3, 0.5, w.hero.id)
	local events = advance(w, 1.5)
	assert(not w.enemies[2].alive, "it fell")
	assert(#only(events, "FighterProc", "cue", "Discharge") == 4, "four discharges")
	local count = 0
	for _, e in only(events, "Hit", "source", w.hero.id) do
		if near(e.damage, 1.2 * w.hero.attack) then
			count += 1
		end
	end
	assert(count == 4, count .. " hits of 1.2x")
	-- And after 6 seconds the charge is gone.
	advance(w, 5)
	w.enemies[3].hp = 1
	sim.applyStatus(w.b, w.enemies[3].id, "Burn", 3, 0.5, w.hero.id)
	assert(#only(advance(w, 1.5), "FighterProc", "cue", "Discharge") == 0, "no late discharge")
end)

check("Arrow Apprentice: back, front, then the middle", function()
	local w = setup("ArrowApprentice", false)
	local hits = cast(w)
	assert(#hits == 7, #hits .. " hits")
	assert(hits[1].target == w.enemies[5].id and hits[2].target == w.enemies[1].id, "both ends")
	assert(w.enemies[5].statuses.Stun and not w.enemies[1].statuses.Stun, "only the back one is Stunned")
end)
check("Arrow Apprentice: a lone enemy takes both arrows", function()
	local w = setup("ArrowApprentice", false, { dummies = 1 })
	assert(#cast(w) == 3, "three hits")
end)
check("Arrow Apprentice: every trick arrow comes up", function()
	local w = setup("ArrowApprentice", true)
	w.hero.cooldown = 0
	local seen = {}
	local energy = w.hero.energy
	for _, e in advance(w, 60) do
		if e.kind == "FighterProc" and e.source == w.hero.id then
			seen[e.cue] = (seen[e.cue] or 0) + 1
		end
	end
	assert(seen.ShockArrow and seen.BombArrow and seen.TripleArrow, "all three")
	assert(w.hero.energy ~= energy, "Show-Off gives energy")
end)
check("Violet Bowmaster: eight arrows, then the blast", function()
	local w = setup("ArrowApprentice", true)
	assert(#cast(w) == 8, "eight arrows")
	local events = advance(w, 2.3)
	assert(#only(events, "DelayedBlast") == 1, "the blast")
	local blast = 0
	for _, e in only(events, "Hit", "source", w.hero.id) do
		blast += if e.ultimate and near(e.damage, 2.2 * w.hero.attack) then 1 else 0
	end
	assert(blast == 5, blast .. " hits of 2.2x")
end)

check("Red Protector: the planted shield blocks four hits on anyone", function()
	local w = setup("RedProtector", false)
	cast(w)
	assert(w.b.planted and w.b.planted.left == 4 and w.hero.statuses.Taunt, "planted, and he Taunts")
	fightBack(w)
	local ally = w.allies.Trunk
	w.hero.statuses.Taunt = nil
	ally.statuses.Taunt = { value = 0, timer = 30, tick = 1 }
	for _, e in w.enemies do
		e.cooldown = 0
	end
	local events = advance(w, 6)
	local blocks = only(events, "FighterProc", "cue", "PlantBlock")
	assert(#blocks == 4 and blocks[4].count == 0, #blocks .. " blocks")
	assert(w.b.planted == nil, "then it's gone")
	assert(#only(events, "Hit", "target", ally.id) > 0, "and hits land again")
end)
check("Red Protector: takes 20% of the hits on the others", function()
	local w = setup("RedProtector", false)
	advance(w, 0.2)
	fightBack(w, 100)
	local ally = w.allies.ArrowHero
	w.hero.statuses.Taunt = nil
	ally.statuses.Taunt = { value = 0, timer = 30, tick = 1 }
	ally.maxHp, ally.hp, w.hero.maxHp, w.hero.hp = 100000, 100000, 100000, 100000
	for i, e in w.enemies do
		e.cooldown = if i == 1 then 0 else 1000
	end
	local events = advance(w, 1.2)
	local toAlly, toHim = only(events, "Hit", "target", ally.id), only(events, "Hit", "target", w.hero.id)
	assert(#toAlly >= 1 and #toAlly == #toHim, #toAlly .. " and " .. #toHim .. " hits")
	assert(near(toAlly[1].damage, 80) and near(toHim[1].damage, 20), toAlly[1].damage .. " / " .. toHim[1].damage)
	-- A hit on himself isn't shared.
	ally.statuses.Taunt = nil
	w.hero.statuses.Taunt = { value = 0, timer = 30, tick = 1 }
	events = advance(w, 4)
	assert(#only(events, "Hit", "target", w.hero.id) >= 1 and #only(events, "Hit", "target", ally.id) == 0, "his own")
end)
check("Scarlet Bulwark: the comet, the splash, the Shield", function()
	local w = setup("RedProtector", true)
	w.enemies[3].hp = 1500000
	w.enemies[3].maxHp = 1500000
	local hits = cast(w)
	assert(hits[1].target == w.enemies[3].id and near(hits[1].damage, 6 * w.hero.attack), "the one with the most HP")
	assert(#hits == 5 and near(hits[2].damage, 2.5 * w.hero.attack), "the splash")
	assert(w.hero.statuses.Shield and w.hero.statuses.Taunt and w.enemies[1].statuses.Burn, "Shield, Taunt, Burn")
end)

check("Elektri: stops at the first survivor, who Withers", function()
	local w = setup("Elektri", false)
	assert(#cast(w) == 6, "five cuts and one strike")
	local withering = 0
	for _, e in w.enemies do
		withering += if e.statuses.Wither then 1 else 0
	end
	assert(withering == 1, withering .. " Wither")
end)
check("Elektri: strikes on while they fall", function()
	local w = setup("Elektri", false)
	for i = 1, 4 do
		w.enemies[i].hp = 3 * w.hero.attack
	end
	w.mortal = true
	local hits = cast(w)
	assert(#hits == 9, #hits .. " hits, not 5 and four strikes")
	local standing = 0
	for _, e in w.enemies do
		standing += if e.alive then 1 else 0
	end
	assert(standing == 1, standing .. " left")
end)
check("Elektri: Unseen Blade, only on enemies busy with another hero", function()
	local w = setup("Elektri", false)
	advance(w, 0.2)
	local enemy = w.enemies[1]
	w.hero.statuses.Taunt = { value = 0, timer = 30, tick = 1 }
	assert(near(pass.damageScale(w.b, w.hero, enemy, false), 1, 0.001), "not on her own")
	w.hero.statuses.Taunt = nil
	w.allies.Trunk.statuses.Taunt = { value = 0, timer = 30, tick = 1 }
	assert(near(pass.damageScale(w.b, w.hero, enemy, false), 1.18, 0.001), "18% more")
end)
check("Lotus Executioner: every sai rips out", function()
	local w = setup("Elektri", true)
	w.hero.statuses.Taunt = { value = 0, timer = 30, tick = 1 }
	local hits = cast(w)
	assert(#hits == 11, #hits .. " hits")
	local held = {}
	for i = 1, 6 do
		held[hits[i].target] = (held[hits[i].target] or 0) + 1
	end
	for i = 7, 11 do
		local expected = (1.2 + 1.1 * (held[hits[i].target] or 0)) * w.hero.attack
		assert(near(hits[i].damage, expected, 3), hits[i].damage .. ", not " .. expected)
	end
	for _, e in w.enemies do
		assert(e.statuses.Wither, "the burst's Wither")
	end
end)
check("Lotus Executioner: a kill hides her for a second", function()
	local w = setup("Elektri", true)
	advance(w, 0.2)
	mortal(w)
	w.enemies[1].hp = 1
	w.hero.cooldown = 0
	local events
	for _ = 1, 90 do
		events = sim.step(w.b, FRAME)
		if not w.enemies[1].alive then
			break
		end
	end
	assert(not w.enemies[1].alive and #only(events, "FighterProc", "cue", "BlackMist") == 1, "the mist")
	assert(pass.hidden(w.b, w.hero), "hidden")
	advance(w, 1.1)
	assert(not pass.hidden(w.b, w.hero), "and back")
end)

check("Angry Woman: two slams, all Sealed", function()
	local w = setup("AngryWoman", false)
	assert(#cast(w) == 10, "ten hits")
	for _, e in w.enemies do
		assert(e.statuses.Seal, "Seal")
	end
	assert(w.hero.statuses.Taunt, "Taunt")
end)
check("Angry Woman: Objection! answers a special", function()
	local w = setup("AngryWoman", true)
	advance(w, 0.2)
	local events, energy = {}, w.hero.energy
	pass.enemySpecial(w.b, w.enemies[4], events)
	assert(near(only(events, "Hit", "target", w.enemies[4].id)[1].damage, 1.2 * w.hero.attack), "1.2x")
	assert(w.enemies[4].statuses.Weaken and near(w.hero.energy, energy + 3, 0.6), "Weaken, and energy")
end)
check("Gamma Justicar: gone for a second, and her Taunt waits", function()
	local w = setup("AngryWoman", true)
	assert(#cast(w) == 10, "ten hits")
	assert(w.hero.sanctuary and w.hero.sanctuary.quiet, "nothing reaches her")
	local events = advance(w, 1.1)
	assert(w.hero.sanctuary == nil, "she's back")
	assert(#only(events, "FighterProc", "cue", "PortalReturn") == 0, "without a portal")
	assert(near(w.hero.statuses.Taunt.timer, 3.9, 0.2), "Taunt left: " .. w.hero.statuses.Taunt.timer)
end)

check("Quantum Light: linked to the strongest other hero", function()
	local w = setup("QuantumLight", false, { team = { "Trunk", "ArrowHero", "QuantumLight" } })
	local links = only(advance(w, 0.2), "FighterProc", "cue", "Link")
	local strong, weak = w.allies.ArrowHero, w.allies.Trunk
	if weak.attack > strong.attack then
		strong, weak = weak, strong
	end
	assert(#links <= 1, "one link")
	local enemy = w.enemies[1]
	local base = pass.damageScale(w.b, weak, enemy, false)
	assert(near(pass.damageScale(w.b, strong, enemy, false), base + 0.18, 0.02), "18% more for the linked hero")
	-- Its ultimate heals the team; another's doesn't.
	weak.hp, strong.hp = 10, 10
	pass.ultimate(w.b, weak, {})
	assert(weak.hp == 10, "not on the other's ultimate")
	pass.ultimate(w.b, strong, {})
	assert(near(weak.hp, 10 + 0.05 * weak.maxHp), "5% for all: " .. weak.hp)
	-- When it falls, the link moves on.
	strong.hp, strong.alive = 0, false
	assert(#only(advance(w, 0.1), "FighterProc", "target", weak.id) >= 1, "the link moves")
end)
check("Quantum Light: heals, speeds up and Blinds", function()
	local w = setup("QuantumLight", false, { team = { "Trunk", "ArrowHero", "QuantumLight" } })
	w.allies.Trunk.hp = 10
	assert(#cast(w) == 5, "five hits")
	assert(near(w.allies.Trunk.hp, 10 + 0.1 * w.allies.Trunk.maxHp), "10%")
	assert(w.enemies[5].statuses.Blind, "Blind")
end)
check("Quantum Aurora: each class gets its light", function()
	local w = setup("QuantumLight", true, { team = { "Trunk", "Elektri", "ArrowHero", "QuantumLight" } })
	assert(#cast(w) == 5, "five hits")
	assert(near(w.allies.Elektri.statuses.Might.value, 0.3, 0.001), "Might")
	assert(near(w.allies.ArrowHero.statuses.Haste.value, 0.3, 0.001), "Haste")
	local role = heroes.Trunk.role
	assert(role == "Tank" and near(w.allies.Trunk.statuses.Guard.value, 0.3, 0.001) or role ~= "Tank", "Guard")
	assert(w.hero.energy >= 15, "energy " .. w.hero.energy)
end)
check("Quantum Aurora: saves the linked hero once a wave", function()
	local w = setup("QuantumLight", true, { team = { "Trunk", "ArrowHero", "QuantumLight" } })
	advance(w, 0.2)
	local strong, weak = w.allies.ArrowHero, w.allies.Trunk
	if weak.attack > strong.attack then
		strong, weak = weak, strong
	end
	assert(pass.wouldFall(w.b, weak, {}, nil) == nil, "not the others")
	assert(pass.wouldFall(w.b, strong, {}, nil) ~= nil, "the linked hero")
	assert(pass.wouldFall(w.b, strong, {}, nil) == nil, "once")
end)

-- Batch N2.
local N2 = { "Barber", "SnowTempestHero", "WhipFighter", "WingedJuan" }
local enemyDefs = require(F.Enemies.EnemyDefinitions)

-- Casts, and the hero makes no normal attacks after it.
local function castOnly(w)
	local hits = cast(w)
	w.hero.cooldown = 1000
	return hits
end
-- The hero attacks from here on; returns its hits in the first `count` attacks' time.
local function attacks(w, seconds)
	w.hero.cooldown = 0
	local list = {}
	for _, e in only(advance(w, seconds), "Hit", "source", w.hero.id) do
		table.insert(list, e)
	end
	return list
end
local function powers(w, hits)
	local list = {}
	for _, h in hits do
		table.insert(list, math.round(h.damage / w.hero.attack * 100) / 100)
	end
	return list
end
local function countOf(list, value)
	local count = 0
	for _, v in list do
		if math.abs(v - value) < 0.03 then
			count += 1
		end
	end
	return count
end
-- An enemy that's a plain story boss (or, with `special`, one that has a special).
local function defWith(boss)
	local ids = {}
	for id, def in enemyDefs do
		if def.special and (def.boss == true) == boss and not def.constellation then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return ids[1]
end

check("Barber: ten stings, and three on one enemy cut it open", function()
	local cut, whole = 0, 0
	for seed = 1, 6 do
		local w = setup("Barber", false, { seed = seed })
		local hits = cast(w)
		assert(#hits == 10 and near(hits[1].damage, w.hero.attack), #hits .. " hits")
		for _, e in w.enemies do
			local stings = #only(hits, "Hit", "target", e.id)
			local open = e.statuses.ArmorBreak ~= nil
			assert(open == (stings >= 3), stings .. " stings, cut open: " .. tostring(open))
			cut += if open then 1 else 0
			whole += if open then 0 else 1
		end
	end
	assert(cut > 0 and whole > 0, "both came up")
end)
check("Barber: each shot trims its target's attack, to 16%", function()
	local w = setup("Barber", false)
	mortal(w) -- (the lab's dummies don't attack)
	-- What a front enemy's hit takes from the hero it goes for, trimmed or not.
	local function bite(enemy)
		enemy.attack = 1000
		enemy.cooldown = 0
		for _, ally in w.b.fighters do
			if ally.side == "Hero" then
				ally.hp, ally.maxHp = 1000000, 1000000
			end
		end
		local hit = nil
		for _ = 1, 20 do
			hit = hit or only(advance(w, 0.2), "Hit", "source", enemy.id)[1]
		end
		enemy.cooldown = 1000
		return assert(hit, "it hits back").damage
	end
	local before = bite(w.enemies[1])
	local shots = attacks(w, 2.5)
	w.hero.cooldown = 1000
	local after = bite(w.enemies[1])
	assert(near(after / before, 1 - 0.02 * #shots, 0.004), #shots .. " shots: " .. after / before)
	attacks(w, 12)
	w.hero.cooldown = 1000
	assert(near(bite(w.enemies[1]) / before, 0.84, 0.004), "no more than 16%")
end)
check("Razor Hornet: five stings on the most HP, then a burst, out of reach", function()
	local w = setup("Barber", true)
	w.enemies[4].hp = 2000000
	w.enemies[4].maxHp = 2000000
	local hits = cast(w)
	assert(#hits == 10, #hits .. " hits")
	for i = 1, 5 do
		assert(hits[i].target == w.enemies[4].id and near(hits[i].damage, 1.4 * w.hero.attack), "sting " .. i)
	end
	assert(near(hits[6].damage, 2 * w.hero.attack), "the burst")
	assert(w.hero.sanctuary and w.hero.sanctuary.quiet, "nothing reaches her")
	advance(w, 1.1)
	assert(w.hero.sanctuary == nil, "she's back")
end)
check("Razor Hornet: a kill gives her next shot two more stings", function()
	local w = setup("Barber", true)
	mortal(w)
	w.enemies[1].hp = 1
	w.hero.cooldown = 0
	local events = {}
	while w.enemies[1].alive and #events < 5000 do
		for _, e in advance(w, FRAME) do
			table.insert(events, e)
		end
	end
	assert(not w.enemies[1].alive, "it fell")
	local list = powers(w, only(advance(w, 2.6), "Hit", "source", w.hero.id))
	assert(countOf(list, 0.5) == 2, "two of 0.5x: " .. table.concat(list, " "))
	assert(countOf(list, 1) >= 2, "only on the next shot")
end)

check("Snow Tempest: the wedge grows with each enemy", function()
	local w = setup("SnowTempestHero", false)
	local list = powers(w, cast(w))
	assert(table.concat(list, " ") == "1.5 2.25 3 3 3", table.concat(list, " "))
	for _, e in w.enemies do
		assert(e.statuses.Slow, "Slow")
	end
end)
check("Snow Tempest: the 6th chill freezes", function()
	local w = setup("SnowTempestHero", false)
	w.hero.cooldown = 0
	local shots, froze = 0, nil
	for _ = 1, 300 do
		for _, e in sim.step(w.b, FRAME) do
			if e.kind == "Hit" and e.source == w.hero.id then
				shots += 1
			elseif e.kind == "Status" and e.effect == "Freeze" and e.active then
				froze = froze or shots
			end
		end
	end
	assert(froze == 6, "froze at shot " .. tostring(froze))
end)
check("Snow Tempest: a boss takes 1x instead", function()
	local w = setup("SnowTempestHero", false, { dummies = 1 })
	w.enemies[1].defId = defWith(true)
	w.enemies[1].specialTimer = 1000
	local hits = attacks(w, 6.4)
	assert(w.enemies[1].statuses.Freeze == nil, "no Freeze")
	local extra = 0
	for _, h in hits do
		extra += if h.passive then 1 else 0
	end
	assert(extra == 1 and #hits - extra >= 6, #hits .. " hits, " .. extra .. " extra")
end)
check("Polar Vortex: six gusts over 3 seconds, then all Freeze and crack", function()
	local w = setup("SnowTempestHero", true)
	local first = castOnly(w)
	assert(#first == 5 and near(first[1].damage, 0.5 * w.hero.attack), #first .. " hits at once")
	assert(w.enemies[1].statuses.Freeze == nil, "not frozen yet")
	local events = advance(w, 2.2)
	assert(#only(events, "Hit", "source", w.hero.id) == 20, "four more gusts by 2.2 s")
	events = advance(w, 0.5)
	assert(#only(events, "Hit", "source", w.hero.id) == 5, "the 6th")
	advance(w, 0.4)
	for _, e in w.enemies do
		assert(e.statuses.Freeze, "Freeze")
	end
	local list = powers(w, only(advance(w, 0.9), "Hit", "source", w.hero.id))
	assert(countOf(list, 0.35) == 5, "each cracks: " .. table.concat(list, " "))
end)
check("Polar Vortex: another hero's Freeze doesn't crack", function()
	local w = setup("SnowTempestHero", true)
	sim.applyStatus(w.b, w.enemies[1].id, "Freeze", 0.5, nil, w.allies.Trunk.id)
	assert(#only(advance(w, 1), "Hit", "source", w.hero.id) == 0, "no crack")
end)

check("Whip Hero: two wired enemies share 30%", function()
	local w = setup("WhipFighter", false)
	local hits = cast(w)
	assert(#hits == 2 and near(hits[1].damage, 2 * w.hero.attack), #hits .. " hits")
	assert(hits[1].target == w.enemies[1].id and hits[2].target == w.enemies[2].id, "the front two")
	w.allies.ArrowHero.cooldown = 0
	local events = advance(w, 1.5)
	local shot = only(events, "Hit", "source", w.allies.ArrowHero.id)[1]
	assert(shot and shot.target == w.enemies[1].id, "the archer hits the front one")
	local shared = only(events, "Hit", "target", w.enemies[2].id)
	assert(#shared >= 1 and near(shared[1].damage, 0.3 * shot.damage), "30% on the other")
	local ones = only(events, "Hit", "target", w.enemies[1].id)
	assert(#shared == #ones, "it doesn't come back: " .. #shared .. " of " .. #ones)
	advance(w, 3)
	assert(#only(advance(w, 1.5), "FighterProc", "cue", "Wired") == 0, "gone after 4 s")
end)
check("Whip Hero: a lone enemy takes both whips", function()
	local w = setup("WhipFighter", false, { dummies = 1 })
	local list = powers(w, cast(w))
	assert(countOf(list, 2) == 2 and #list == 2, table.concat(list, " "))
end)
check("Whip Hero: left hits harder, right delays the special", function()
	local w = setup("WhipFighter", false)
	local id = defWith(false)
	for i = 1, 2 do
		w.enemies[i].defId = id
		w.enemies[i].specialTimer = enemyDefs[id].special.cooldown / 2
	end
	local hits = attacks(w, 5)
	local list = powers(w, hits)
	assert(near(list[1], 1.35, 0.03) and near(list[2], 1, 0.03) and near(list[3], 1.35, 0.03), table.concat(list, " "))
	local later = w.enemies[1].specialTimer - w.enemies[2].specialTimer
	assert(near(later, 0.3 * (#hits // 2), 0.05), later .. " s after " .. #hits)
end)
check("Arc Lasher: four whirls, then the current Stuns", function()
	local w = setup("WhipFighter", true)
	local list = powers(w, cast(w))
	assert(countOf(list, 0.7) == 20 and countOf(list, 1.3) == 5 and #list == 25, table.concat(list, " "))
	for _, e in w.enemies do
		assert(e.statuses.Stun, "Stun")
	end
end)
check("Arc Lasher: three attacks lash twice after it", function()
	local w = setup("WhipFighter", true)
	cast(w)
	local list = powers(w, attacks(w, 7))
	assert(countOf(list, 0.25) == 3, table.concat(list, " "))
	assert(countOf(list, 1) + countOf(list, 1.35) >= 5, "and then as before: " .. table.concat(list, " "))
end)

check("Winged Juan: three passes, better each time, out of reach", function()
	local w = setup("WingedJuan", false)
	local list = powers(w, cast(w))
	assert(countOf(list, 0.6) == 5 and countOf(list, 1.2) == 5 and countOf(list, 2) == 5, table.concat(list, " "))
	assert(w.hero.sanctuary and w.hero.sanctuary.quiet, "nothing reaches him")
end)
check("Winged Juan: 2% better each wave after the first, to 14%", function()
	local w = setup("WingedJuan", false)
	local function scale()
		return pass.damageScale(w.b, w.hero, w.enemies[1], false)
	end
	local base = scale()
	assert(near(base, 1, 0.001), "the first wave: " .. base)
	pass.waveStart(w.b, {})
	assert(near(scale(), 1.02, 0.001), "the second: " .. scale())
	for _ = 1, 12 do
		pass.waveStart(w.b, {})
	end
	assert(near(scale(), 1.14, 0.001), "at most: " .. scale())
end)
check("Jade Falconer: three birds for 5 seconds, then the flight", function()
	local w = setup("WingedJuan", true)
	assert(#castOnly(w) == 0, "the birds take off first")
	local events = advance(w, 5.1)
	local birds = only(events, "Hit", "source", w.hero.id)
	local targets, count = {}, 0
	for i, h in birds do
		assert(near(h.damage, 0.5 * w.hero.attack), "0.5x: " .. h.damage)
		if i <= 3 and not targets[h.target] then
			targets[h.target] = true
			count += 1
		end
	end
	assert(#birds == 15, #birds .. " dives")
	assert(count == 3, "on three enemies")
	local list = powers(w, only(advance(w, 1.2), "Hit", "source", w.hero.id))
	assert(countOf(list, 2.1) == 5 and #list == 5, "the flight: " .. table.concat(list, " "))
end)
check("Jade Falconer: a bird picks another enemy when its own falls", function()
	local w = setup("WingedJuan", true)
	castOnly(w)
	mortal(w)
	w.enemies[1].hp = 1
	local birds = only(advance(w, 5.1), "Hit", "source", w.hero.id)
	assert(#birds == 15 and not w.enemies[1].alive, #birds .. " dives")
end)
check("Jade Falconer: a bird brings one Shield a wave", function()
	-- (Trunk has a Shield of his own for them.)
	local w = setup("WingedJuan", true, { team = { "WingedJuan", "Elektri", "ArrowHero" } })
	local first, second = w.allies.Elektri, w.allies.ArrowHero
	first.hp = 0.2 * first.maxHp
	pass.hurt(w.b, first, {})
	assert(first.statuses.Shield and near(first.statuses.Shield.value, 0.08 * first.maxHp), "8%")
	second.hp = 0.2 * second.maxHp
	pass.hurt(w.b, second, {})
	assert(second.statuses.Shield == nil, "once a wave")
	pass.waveStart(w.b, {})
	pass.hurt(w.b, second, {})
	assert(second.statuses.Shield, "again the next wave")
end)

-- A duel where the caster faces three heroes, one of them out of reach the whole time (Ultimate.vanish).
-- Returns the events of `seconds` after the caster fired, and the opponents.
-- (`sturdy`: the hero can't fall before it's his turn.)
local function duelWithGone(id, ascended, gone, seconds, sturdy)
	local mine, theirs = {}, {}
	for slot, name in { id, "Trunk", "ArrowHero" } do
		table.insert(mine, { id = name, slot = slot, level = 1, grade = 0, ascended = ascended })
	end
	for slot, name in { "Trunk", "AgentSister", "ArrowHero" } do
		table.insert(theirs, { id = name, slot = slot, level = 1, grade = 0, ascended = false })
	end
	local duel = sim.duel(mine, theirs, nil, nil, Random.new(5))
	local hero, foes = nil, {}
	for _, f in duel.fighters do
		if f.side == "Hero" and f.defId == id then
			hero = f
			if sturdy then
				f.maxHp, f.hp = 1000000, 1000000
			end
		elseif f.side == "Enemy" then
			f.maxHp, f.hp = 1000000, 1000000
			table.insert(foes, f)
		end
	end
	for i = 1, 4 * 30 do
		sim.duelStep(duel, FRAME, i % 2 == 0)
	end
	table.sort(foes, function(x, y)
		return x.x < y.x
	end)
	hero.energy = 100
	local events, fired = {}, false
	for i = 1, (seconds + 3) * 30 do
		for _, e in sim.duelStep(duel, FRAME, i % 2 == 0) do
			if e.kind == "Ultimate" and e.id == hero.id then
				fired = true
				if gone then
					foes[2].sanctuary = { owner = foes[2], remaining = 100, quiet = true }
				end
			end
			table.insert(events, e)
		end
	end
	assert(fired, "the ultimate fired")
	return events, foes
end
check("Whip Hero: the wire doesn't reach a duel hero who's gone", function()
	local events, foes = duelWithGone("WhipFighter", false, false, 4)
	assert(#only(only(events, "FighterProc", "cue", "Wired"), "FighterProc", "target", foes[2].id) > 0, "it does here")
	events, foes = duelWithGone("WhipFighter", false, true, 4)
	assert(#only(only(events, "FighterProc", "cue", "Wired"), "FighterProc", "target", foes[2].id) == 0, "not there")
end)
check("Polar Vortex: the ice doesn't close on a duel hero who's gone", function()
	local events, foes = duelWithGone("SnowTempestHero", true, false, 12)
	local function frozen()
		local count = 0
		for _, e in events do
			if e.kind == "Status" and e.effect == "Freeze" and e.id == foes[2].id then
				count += 1
			end
		end
		return count
	end
	assert(frozen() > 0, "it does here")
	events, foes = duelWithGone("SnowTempestHero", true, true, 12)
	assert(frozen() == 0, "not there")
end)

check("N2: Grand Mimic can copy all eight ultimates", function()
	local mimic = require(battle.Mimic)
	for _, id in N2 do
		for _, ascended in { false, true } do
			local copy = mimic.copy(stats.ultimateOf(id, ascended))
			assert(copy and copy.kind == "Mimic", id .. " copies")
			assert(copy.vanish == nil and copy.power < 12, id .. ": " .. copy.power)
		end
	end
end)
-- Batch N3.
local N3 = { "SevenElevenShield", "MsWonder", "VaspHero", "YellowcoatHero" }

-- The sizes fighter `id` is drawn at, in turn.
local function sizes(events, id)
	local list = {}
	for _, e in only(events, "Grow", "id", id) do
		table.insert(list, e.scale)
	end
	return list
end
local function cues(events, name)
	return only(events, "FighterProc", "cue", name)
end
-- The hits (not Burn or Wither ticks) the team landed in these events.
local function teamHits(w, events)
	local ours, count = {}, 0
	for _, f in w.b.fighters do
		ours[f.id] = f.side == "Hero"
	end
	for _, e in only(events, "Hit") do
		count += if ours[e.source] and not ours[e.target] then 1 else 0
	end
	return count
end

-- Fighter `id`'s attacks: not its passive's hits or its Burn and Wither.
local function attackHits(events, id)
	local list = {}
	for _, e in only(events, "Hit", "source", id) do
		if not e.passive and not e.status then
			table.insert(list, e)
		end
	end
	return list
end

check("7/11 Shield Hero: two throws, each shatters over everyone", function()
	local w = setup("SevenElevenShield", false)
	local hits = cast(w)
	local list = powers(w, hits)
	assert(#list == 12 and countOf(list, 3) == 2 and countOf(list, 1.3) == 10, table.concat(list, " "))
	assert(near(list[1], 3, 0.03) and near(list[7], 3, 0.03), "throw, shatter, throw, shatter")
	assert(hits[1].target ~= hits[7].target, "the second goes at whoever has the most HP now")
	assert(
		hits[1].pass == 1 and hits[2].pass == 2 and hits[7].pass == 3 and hits[12].pass == 4,
		"the screen knows which"
	)
	w = setup("SevenElevenShield", false, { dummies = 1 })
	list = powers(w, cast(w))
	assert(#list == 4 and countOf(list, 3) == 2 and countOf(list, 1.3) == 2, "alone: " .. table.concat(list, " "))
end)
check("7/11 Shield Hero: the shield shatters where its target fell", function()
	local w = setup("SevenElevenShield", false)
	w.mortal = true
	for i, e in w.enemies do
		e.hp = (if i == 2 then 2.5 else 2) * w.hero.attack
	end
	local list = powers(w, cast(w))
	-- One falls to the first throw, one more to the second: 1 + 4 + 1 + 3 hits.
	assert(#list == 9, table.concat(list, " "))
end)
check("7/11 Shield Hero: a snack every 7th attack, a heavy one every 11th", function()
	local w = setup("SevenElevenShield", false, { team = { "SevenElevenShield", "Elektri", "ArrowHero" } })
	local ally = w.allies.ArrowHero
	ally.hp = 1
	-- (The first goes off at once, the 14th would bring the second snack.)
	local list = powers(w, attacks(w, 12.2 * w.hero.attackInterval))
	assert(#list == 13, #list .. " attacks")
	assert(near(ally.hp, 1 + 0.07 * ally.maxHp), "one snack: " .. ally.hp)
	for i, p in list do
		assert(near(p, if i == 11 then 2.6 else 1, 0.03), "attack " .. i .. ": " .. p)
	end
end)
check("Nightshift Patriot: matches the highest attack, to 30% more", function()
	for _, case in { { 1.2, 1.2 }, { 5, 1.3 }, { 0.5, 1 } } do
		local w = setup("SevenElevenShield", true)
		for _, ally in w.allies do
			ally.attack = 0.3 * w.hero.attack
		end
		w.allies.ArrowHero.attack = case[1] * w.hero.attack
		local hits, events = cast(w)
		local list = powers(w, hits)
		assert(#list == 15, #list .. " hits")
		assert(countOf(list, 1.3 * case[2]) == 10 and countOf(list, 1.6 * case[2]) == 5, table.concat(list, " "))
		local shown = cues(events, "PriceMatch")
		assert(#shown == (if case[2] > 1 then 1 else 0), #shown .. " matches shown")
		assert(#shown == 0 or shown[1].target == w.allies.ArrowHero.id, "with the archer")
	end
end)
check("Nightshift Patriot: the 7th stamp gives 40 energy", function()
	local w = setup("SevenElevenShield", true)
	w.hero.energy = 0
	local events = {}
	local victim = w.enemies[1]
	for i = 1, 14 do
		pass.fell(w.b, victim, w.allies.ArrowHero.id, {}, events)
		pass.fell(w.b, victim, w.hero.id, {}, events)
		assert(near(w.hero.energy, 40 * (i // 7), 0.01), "after " .. i .. ": " .. w.hero.energy)
	end
	local stamps = cues(events, "Stamp")
	assert(#stamps == 14 and stamps[3].count == 3 and stamps[7].count == 7 and stamps[8].count == 1, "stamps shown")
end)

check("Ms. Wonder: the fist grows with the team's hits, then lands", function()
	local w = setup("MsWonder", false)
	assert(#castOnly(w) == 0, "nothing at once")
	local quiet = powers(w, only(advance(w, 3.1), "Hit", "source", w.hero.id))
	assert(#quiet == 5 and countOf(quiet, 2.6) == 5, "no hits: " .. table.concat(quiet, " "))

	w = setup("MsWonder", false)
	castOnly(w)
	w.allies.ArrowHero.cooldown = 0
	local events = advance(w, 2.9)
	local count = teamHits(w, events)
	assert(count >= 2 and count < 15, count .. " team hits")
	w.allies.ArrowHero.cooldown = 1000
	assert(#cues(events, "Swell") == count, "each one shows")
	events = advance(w, 0.3)
	local list = powers(w, only(events, "Hit", "source", w.hero.id))
	assert(#list == 5 and countOf(list, 2.6 + 0.2 * count) == 5, count .. " hits: " .. table.concat(list, " "))
	assert(#only(events, "DelayedBlast", "source", w.hero.id) == 1, "its landing shows")
end)
-- Every enemy falls now, and the next wave walks in until all of it is in place (and a moment more).
-- (`over`: this wave's enemies have already fallen.)
local function nextWave(w, over)
	mortal(w)
	for _, e in if over then {} else w.enemies do
		e.hp = 1
		sim.applyStatus(w.b, e.id, "Burn", 3, 0.5, w.allies.ArrowHero.id)
	end
	local events, wave, still = {}, w.b.wave, 0
	for _ = 1, 900 do
		for _, e in sim.step(w.b, FRAME) do
			table.insert(events, e)
		end
		for _, f in w.b.fighters do
			f.cooldown = 1000
			if f.side == "Enemy" and w.b.wave > wave then
				f.maxHp, f.hp = 1000000, 1000000
			end
		end
		still += if w.b.wave > wave then 1 else 0
		if still >= 150 then
			break
		end
	end
	assert(w.b.wave == wave + 1, "the next wave came")
	local enemies = 0
	for _, f in w.b.fighters do
		enemies += if f.side == "Enemy" and f.alive then 1 else 0
	end
	return events, enemies
end
check("Ms. Wonder: a fist still in the air falls on the next wave, on all of it", function()
	for _, ascended in { false, true } do
		local w = setup("MsWonder", ascended)
		castOnly(w)
		advance(w, 1)
		local events, enemies = nextWave(w)
		local down = only(events, "DelayedBlast", "source", w.hero.id)
		assert(#down == 1, #down .. " landings")
		assert(#down[1].targets == enemies and enemies >= 1, #down[1].targets .. " of " .. enemies .. " hit")
		local hits = only(events, "Hit", "source", w.hero.id)
		local list = powers(w, hits)
		local power = if ascended then 3 else 2.6 + 0.2 * #cues(events, "Swell")
		assert(#list >= enemies and countOf(list, power) == enemies, power .. ": " .. table.concat(list, " "))
		assert(#only(advance(w, 6), "DelayedBlast", "source", w.hero.id) == 0, "once")
	end
end)
check("Ms. Wonder: a fist that misses a whole wave falls as soon as the next one stands", function()
	local w = setup("MsWonder", true)
	castOnly(w)
	advance(w, 1)
	mortal(w)
	-- Every enemy falls the moment it's there, for two waves; the third one lives.
	local start, landed = w.b.wave, nil
	local since = 0
	for _ = 1, 1500 do
		local events = sim.step(w.b, FRAME)
		local passed = w.b.wave - start
		for _, f in w.b.fighters do
			f.cooldown = 1000
			if f.side == "Enemy" then
				f.hp = if passed >= 2 then 1000000 else 1
				f.maxHp = 1000000
				if passed < 2 and f.alive and not f.statuses.Burn then
					sim.applyStatus(w.b, f.id, "Burn", 3, 0.5, w.allies.ArrowHero.id)
				end
			end
		end
		since += if passed >= 2 and w.b.phase == "Fighting" then FRAME else 0
		if #only(events, "DelayedBlast", "source", w.hero.id) > 0 then
			landed = landed or { passed, since }
		end
		if since > 4 then
			break
		end
	end
	assert(landed, "it landed")
	assert(landed[1] <= 2, "by the third wave: " .. landed[1])
end)
check("Ms. Wonder: at most 3x more, and Burn doesn't count", function()
	local w = setup("MsWonder", false)
	castOnly(w)
	w.allies.ArrowHero.cooldown = 0
	w.allies.ArrowHero.attackInterval = 0.1
	local events = advance(w, 3.1)
	local list = powers(w, only(events, "Hit", "source", w.hero.id))
	assert(#list == 5 and countOf(list, 5.6) == 5, table.concat(list, " "))
	assert(#cues(events, "Swell") == 15, #cues(events, "Swell") .. " steps shown")
	w = setup("MsWonder", false)
	castOnly(w)
	for _, e in w.enemies do
		sim.applyStatus(w.b, e.id, "Burn", 3, 0.1, w.allies.ArrowHero.id)
	end
	list = powers(w, only(advance(w, 3.1), "Hit", "source", w.hero.id))
	assert(countOf(list, 2.6) == 5, "with Burn: " .. table.concat(list, " "))
end)
check("Ms. Wonder: another hero's crit makes her next attack a giant fist", function()
	local w = setup("MsWonder", false)
	local ally = w.allies.ArrowHero
	ally.critChance = 1
	ally.cooldown = 0
	-- (Often enough that he crits right as she's ready again.)
	ally.attackInterval = 0.1
	local events = advance(w, 1.2)
	local cheers = cues(events, "Cheer")
	assert(#cheers == 1 and cheers[1].source == w.hero.id and cheers[1].target == ally.id, #cheers .. " cheers")
	-- At most one in 4 seconds, and an unused one doesn't add up.
	assert(#cues(advance(w, 7), "Cheer") == 2, "two more in the next 7 s")
	ally.cooldown = 1000
	local list = powers(w, attacks(w, 2.5))
	assert(near(list[1], 2.6, 0.03) and near(list[2], 1, 0.03), table.concat(list, " "))
	-- Her own crits don't count.
	w = setup("MsWonder", false)
	w.hero.critChance = 1
	w.hero.cooldown = 0
	assert(#cues(advance(w, 6), "Cheer") == 0, "not her own")
end)
check("Amethyst Idol: a fist with each attack for 5 s, then all of them", function()
	local w = setup("MsWonder", true)
	assert(#castOnly(w) == 0, "nothing at once")
	local ally = w.allies.ArrowHero
	ally.cooldown = 0
	local events = advance(w, 4.9)
	local shots = attackHits(events, ally.id)
	local fists = only(events, "Hit", "source", w.hero.id)
	assert(#shots >= 3 and #fists == #shots, #fists .. " fists with " .. #shots .. " shots")
	for i, fist in fists do
		assert(near(fist.damage, 0.4 * w.hero.attack) and fist.target == shots[i].target, "0.4x, the same enemy")
	end
	local shown = cues(events, "HighFive")
	assert(#shown == #fists and shown[1].origin == ally.id, "shown beside the archer")
	ally.cooldown = 1000
	local list = powers(w, only(advance(w, 0.4), "Hit", "source", w.hero.id))
	assert(#list == 5 and countOf(list, 3) == 5, table.concat(list, " "))
	ally.cooldown = 0
	assert(#cues(advance(w, 3), "HighFive") == 0, "over")
	-- Her own attacks bring one too.
	w = setup("MsWonder", true)
	castOnly(w)
	w.hero.cooldown = 0
	list = powers(w, only(advance(w, 2.5), "Hit", "source", w.hero.id))
	assert(countOf(list, 0.4) == countOf(list, 1) and countOf(list, 1) >= 2, "hers: " .. table.concat(list, " "))
end)
check("Amethyst Idol: the hero she cheers for gets 2 energy", function()
	local w = setup("MsWonder", true)
	local ally = w.allies.ArrowHero
	ally.critChance = 1
	ally.cooldown = 0
	ally.energy = 0
	local gains = {}
	local last = 0
	for _ = 1, 60 do
		if #attackHits(advance(w, FRAME), ally.id) > 0 then
			table.insert(gains, ally.energy - last)
		end
		last = ally.energy
	end
	assert(#gains >= 2 and near(gains[1] - gains[2], 2, 0.01), table.concat(gains, " "))
end)

check("Vasp Hero: everyone Blinded, and each miss is stung", function()
	local w = setup("VaspHero", false)
	assert(#cast(w) == 0, "no hits of its own")
	for _, e in w.enemies do
		assert(e.statuses.Blind and near(e.statuses.Blind.value, 0.6, 0.001), "Blind 60%")
	end
	fightBack(w, 1)
	for _, e in w.enemies do
		e.cooldown = 0
		e.attackInterval = 0.25
	end
	w.hero.cooldown = 0
	local events = advance(w, 2.8)
	local ids, misses = {}, 0
	for _, e in w.enemies do
		ids[e.id] = true
	end
	for _, e in only(events, "Miss") do
		misses += if ids[e.source] then 1 else 0
	end
	local stings = only(events, "Hit", "source", w.hero.id)
	assert(misses > 8 and #stings == misses, misses .. " misses, " .. #stings .. " stings")
	assert(countOf(powers(w, stings), 0.5) == #stings, "0.5x each, and no attacks of hers meanwhile")
	assert(#cues(events, "Swat") == misses, "each shows")
	advance(w, 0.4)
	for _, e in w.enemies do
		sim.applyStatus(w.b, e.id, "Blind", 3, 1, w.allies.ArrowHero.id)
	end
	assert(#cues(advance(w, 2), "Swat") == 0, "over after 3 s")
end)
check("Vasp Hero: one enemy in, one hero out, every 8 s", function()
	local w = setup("VaspHero", false)
	local big, strong = w.enemies[3], w.allies.ArrowHero
	big.maxHp, big.hp = 2000000, 2000000
	strong.attack = 100 * w.hero.attack
	local events = advance(w, 8.1)
	assert(big.statuses.Weaken and near(big.statuses.Weaken.value, 0.25, 0.001), "Weaken 25%")
	assert(strong.statuses.Might and near(strong.statuses.Might.value, 0.25, 0.001), "Might 25%")
	assert(w.hero.statuses.Might == nil and w.enemies[1].statuses.Weaken == nil, "nobody else")
	local small, large = sizes(events, big.id), sizes(events, strong.id)
	assert(#small == 1 and small[1] < 1 and #large == 1 and large[1] > 1, "drawn smaller and bigger")
	events = advance(w, 3)
	assert(sizes(events, big.id)[1] == 1 and sizes(events, strong.id)[1] == 1, "and back to their size")
	-- She lets herself out if she's the strongest.
	w.hero.attack = 1000 * w.hero.attack
	advance(w, 5.2)
	assert(w.hero.statuses.Might, "herself")
end)
check("Gossamer Queen: the hero she lets out heals 4%", function()
	local w = setup("VaspHero", true, { team = { "VaspHero", "Elektri", "ArrowHero" } })
	local strong = w.allies.ArrowHero
	strong.attack = 100 * w.hero.attack
	strong.hp = 1
	advance(w, 8.1)
	assert(near(strong.hp, 1 + 0.04 * strong.maxHp), "hp " .. strong.hp)
end)
check("Gossamer Queen: they shrink, we grow, and it snaps back at 2x", function()
	local w = setup("VaspHero", true)
	local hits, events = cast(w)
	w.hero.cooldown = 1000
	assert(#hits == 0, "nothing at once")
	for _, f in w.b.fighters do
		local enemy = f.side == "Enemy"
		local status = f.statuses[if enemy then "Weaken" else "Might"]
		assert(status and near(status.value, if enemy then 0.25 else 0.15, 0.001), f.defId)
		local drawn = sizes(events, f.id)
		assert(#drawn == 1 and (drawn[1] < 1) == enemy, f.defId .. " drawn at " .. tostring(drawn[1]))
	end
	assert(#only(advance(w, 3.8), "Hit", "source", w.hero.id) == 0, "not yet")
	events = advance(w, 0.4)
	local list = powers(w, only(events, "Hit", "source", w.hero.id))
	assert(#list == 5 and countOf(list, 2) == 5, table.concat(list, " "))
	for _, f in w.b.fighters do
		assert(sizes(events, f.id)[1] == 1, f.defId .. " is back")
	end
end)
check("Sizes: a new wave, or falling, brings a fighter back to its size", function()
	local w = setup("VaspHero", true)
	cast(w)
	mortal(w)
	w.enemies[2].hp = 1
	sim.applyStatus(w.b, w.enemies[2].id, "Burn", 3, 0.5, w.hero.id)
	advance(w, 1.5)
	assert(not w.enemies[2].alive and w.enemies[2].sized == nil, "fell")
	assert(w.enemies[1].sized, "(the others are still small)")
end)

check("Yellowcoat: four stings from inside, then out", function()
	local w = setup("YellowcoatHero", false)
	local target = w.enemies[3]
	target.maxHp, target.hp = 2000000, 2000000
	assert(#castOnly(w) == 0, "nothing at once")
	assert(w.hero.sanctuary and w.hero.sanctuary.quiet, "nobody can attack him")
	local events = advance(w, 1.8)
	local list = powers(w, only(events, "Hit", "source", w.hero.id))
	assert(#list == 4 and countOf(list, 1.5) == 4, "inside: " .. table.concat(list, " "))
	assert(#only(only(events, "Hit", "source", w.hero.id), "Hit", "target", target.id) == 4, "all on the one he's in")
	events = advance(w, 0.4)
	local hits = only(events, "Hit", "source", w.hero.id)
	list = powers(w, hits)
	assert(#list == 5 and countOf(list, 4) == 1 and countOf(list, 1.2) == 4, "out: " .. table.concat(list, " "))
	assert(only(hits, "Hit", "target", target.id)[1].damage > 3.9 * w.hero.attack, "4x on that one")
	assert(w.hero.sanctuary == nil, "he's back")
	w.hero.cooldown = 0
	assert(#only(advance(w, 1.5), "Hit", "source", w.hero.id) >= 1, "and fights on")
end)
check("Yellowcoat: he charges up inside as if he attacked", function()
	local w = setup("YellowcoatHero", false)
	castOnly(w)
	local before = w.hero.energy
	advance(w, 2.2)
	assert(near(w.hero.energy - before, 2 / 12 * 100, 1), w.hero.energy - before .. " energy in 2 s")
end)
check("Yellowcoat: the last enemy's payout waits for the next one to fall", function()
	local w = setup("YellowcoatHero", false)
	for i, e in w.enemies do
		e.takenFrom = { [w.hero.id] = if i == 1 then 100000 else 0 }
	end
	mortal(w)
	for i, e in w.enemies do
		e.alive = i == 1
	end
	w.enemies[1].hp = 1
	sim.applyStatus(w.b, w.enemies[1].id, "Burn", 3, 0.5, w.allies.ArrowHero.id)
	local events = advance(w, 1.2)
	assert(not w.enemies[1].alive and #cues(events, "Payout") == 0, "nobody to pay")
	assert(w.hero.unpaid == 16000, "kept: " .. tostring(w.hero.unpaid))
	-- The next enemy that falls pays it too, to one of the others.
	w = setup("YellowcoatHero", false)
	w.hero.unpaid = 16000
	mortal(w)
	w.enemies[1].hp = 1
	w.enemies[1].takenFrom = { [w.hero.id] = 10000 }
	sim.applyStatus(w.b, w.enemies[1].id, "Burn", 3, 0.5, w.allies.ArrowHero.id)
	local paid = only(advance(w, 1.2), "Hit", "source", w.hero.id)
	assert(#paid == 1 and near(paid[1].damage, 17600), "both at once: " .. tostring(paid[1] and paid[1].damage))
	assert(w.hero.unpaid == nil, "and only once")
end)
check("Yellowcoat: out at once if it falls while he's inside", function()
	local w = setup("YellowcoatHero", false)
	local target, second = w.enemies[1], w.enemies[4]
	castOnly(w)
	mortal(w)
	for _, e in w.enemies do
		e.hp = 500000
	end
	-- (He went for the front one: they all had the same HP.)
	target.hp = 3 * w.hero.attack - 1.5
	second.hp = 600000
	local events = advance(w, 1.1)
	assert(not target.alive, "it fell to the second sting")
	assert(w.hero.sanctuary == nil, "he's out already")
	local list = powers(w, only(events, "Hit", "source", w.hero.id))
	-- (The payout of his passive is one more hit.)
	assert(countOf(list, 1.5) == 4 and countOf(list, 1.2) == 3 and countOf(list, 4) == 1, table.concat(list, " "))
	local late = powers(w, only(only(events, "Hit", "source", w.hero.id), "Hit", "target", second.id))
	assert(countOf(late, 1.5) == 2 and countOf(late, 4) == 1, "the two left and the 4x go at the most HP")
	assert(#only(advance(w, 1.5), "Hit", "source", w.hero.id) == 0, "and nothing after")
end)
check("Yellowcoat: 16% of what he dealt is paid out when it falls", function()
	local w = setup("YellowcoatHero", false)
	mortal(w)
	local first, richest = w.enemies[1], w.enemies[4]
	richest.maxHp, richest.hp = 2000000, 2000000
	local dealt = 0
	for _, h in attacks(w, 5) do
		assert(h.target == first.id, "his attacks go at the front one")
		dealt += h.damage
	end
	w.hero.cooldown = 1000
	advance(w, 0.5)
	-- Another hero finishes it.
	first.hp = 1
	sim.applyStatus(w.b, first.id, "Burn", 3, 0.5, w.allies.ArrowHero.id)
	local events = advance(w, 1.5)
	assert(not first.alive and dealt > 0, "it fell")
	local paid = only(events, "Hit", "source", w.hero.id)
	assert(#paid == 1 and paid[1].target == richest.id, #paid .. " payouts")
	assert(near(paid[1].damage, 0.16 * dealt), paid[1].damage .. " of " .. dealt)
	local shown = cues(events, "Payout")
	assert(#shown == 1 and shown[1].origin == first.id, "from the fallen one")
	-- One he never touched pays nothing.
	w.enemies[2].hp = 1
	sim.applyStatus(w.b, w.enemies[2].id, "Burn", 3, 0.5, w.allies.ArrowHero.id)
	assert(#cues(advance(w, 1.5), "Payout") == 0, "nothing invested")
end)
check("Hive Baron: seven stings, then every account closes", function()
	local w = setup("YellowcoatHero", true)
	w.enemies[2].takenFrom = { [w.hero.id] = 10 * w.hero.attack }
	w.enemies[3].takenFrom = { [w.hero.id] = 100 * w.hero.attack }
	local hits = cast(w)
	local on = {}
	for i, h in hits do
		if i <= 7 then
			assert(near(h.damage, 1.2 * w.hero.attack), "1.2x")
			on[h.target] = (on[h.target] or 0) + 1
		end
	end
	assert(#hits == 12, #hits .. " hits")
	for i = 8, 12 do
		local h = hits[i]
		local before = if h.target == w.enemies[2].id then 10 elseif h.target == w.enemies[3].id then 100 else 0
		local due = math.min(5, 0.3 * (before + 1.2 * on[h.target]))
		assert(near(h.damage, due * w.hero.attack, 3), "cashed out " .. h.damage / w.hero.attack .. " of " .. due)
	end
end)
check("Yellowcoat: nothing of his reaches a fighter who is out of reach", function()
	local w = setup("YellowcoatHero", true)
	local hidden = w.enemies[3]
	hidden.takenFrom = { [w.hero.id] = 100 * w.hero.attack }
	hidden.sanctuary = { owner = hidden, remaining = 60, quiet = true }
	local _, events = cast(w)
	local closed = 0
	for _, h in only(events, "Hit", "source", w.hero.id) do
		if h.pass == 2 then
			closed += 1
			assert(h.target ~= hidden.id, "his account stays open")
		end
	end
	assert(closed == 4, closed .. " closed")
	-- The payout goes to the richest one he can reach.
	w = setup("YellowcoatHero", false)
	mortal(w)
	w.enemies[4].hp = 900000
	w.enemies[3].hp = 990000
	w.enemies[3].sanctuary = { owner = w.enemies[3], remaining = 60, quiet = true }
	w.enemies[2].hp = 800000
	w.enemies[5].hp = 800000
	w.enemies[1].hp = 1
	w.enemies[1].takenFrom = { [w.hero.id] = 10000 }
	sim.applyStatus(w.b, w.enemies[1].id, "Burn", 3, 0.5, w.allies.ArrowHero.id)
	local paid = only(advance(w, 1.2), "Hit", "source", w.hero.id)
	assert(#paid == 1 and paid[1].target == w.enemies[4].id, "to the richest in reach")
end)
check("7/11 Shield Hero: a blocked hit still says which throw it was", function()
	local w = setup("SevenElevenShield", false)
	local safe = w.enemies[5]
	safe.barrier, safe.barrierMax, safe.barrierTimer = 1000000, 1000000, 60
	local _, events = cast(w)
	local passes = {}
	for _, e in only(events, "Barrier", "id", safe.id) do
		if e.blocked then
			table.insert(passes, tostring(e.pass))
		end
	end
	-- (Still the one with the most HP, so the second throw, pass 3, goes at it.)
	assert(table.concat(passes, " ") == "2 3 4", "passes: " .. table.concat(passes, " "))
end)
check("Hive Baron: the parachute, once a battle", function()
	local w = setup("YellowcoatHero", true, { team = { "YellowcoatHero", "ArrowHero" } })
	fightBack(w, 100000)
	w.enemies[1].cooldown = 0
	w.enemies[1].attackInterval = 0.2
	w.hero.hp = 1
	local events = {}
	for _ = 1, 90 do
		for _, e in advance(w, FRAME) do
			table.insert(events, e)
		end
		if #cues(events, "Parachute") > 0 then
			break
		end
	end
	assert(w.hero.alive and near(w.hero.hp, 0.2 * w.hero.maxHp), "left at 20%: " .. w.hero.hp)
	assert(w.hero.sanctuary and w.hero.sanctuary.quiet, "out of reach")
	advance(w, 1.8)
	assert(w.hero.alive and near(w.hero.hp, 0.2 * w.hero.maxHp), "nothing hits him")
	pass.waveStart(w.b, {})
	assert(pass.wouldFall(w.b, w.hero, {}, nil) == nil, "only once a battle")
end)

-- What the caster's ultimate does in a duel, where each side runs its own fight.
check("N3: the lasting ultimates work in a duel", function()
	local marks = {
		MsWonder = { { "Swell" }, { "HighFive" } },
		VaspHero = { { "Swat" }, {} },
		YellowcoatHero = { { "InsideSting", "InsideOut" }, {} },
	}
	for id, both in marks do
		for i, names in both do
			local events = duelWithGone(id, i == 2, false, 8)
			for _, name in names do
				assert(#cues(events, name) > 0, id .. ": " .. name)
			end
			if id == "MsWonder" or (id == "VaspHero" and i == 2) then
				assert(#only(events, "DelayedBlast") > 0, id .. " lands")
			end
		end
	end
end)
check("N3: Grand Mimic can copy all eight ultimates", function()
	local mimic = require(battle.Mimic)
	for _, id in N3 do
		for _, ascended in { false, true } do
			local copy = mimic.copy(stats.ultimateOf(id, ascended))
			assert(copy and copy.kind == "Mimic", id .. " copies")
			assert(copy.vanish == nil and copy.inside == nil and copy.power < 12, id .. ": " .. copy.power)
			assert(copy.shape ~= "None" and copy.power > 0, id .. ": it hits something")
		end
	end
end)
-- Batch N4.
local N4 = { "BeatleFlyer", "MetalMongerHero", "PhantomHero", "WhirlgustHero" }

-- `enemy` attacks once, whoever it goes for; the events until that attack is over (and a moment more).
local function enemyAttack(w, enemy)
	enemy.cooldown = 0
	local events, over = {}, nil
	for i = 1, 150 do
		for _, e in sim.step(w.b, FRAME) do
			table.insert(events, e)
			if e.source == enemy.id and (e.kind == "Hit" or e.kind == "Miss" or e.kind == "Barrier") and not over then
				over = i
				enemy.cooldown = 1000
			end
		end
		if over then
			break
		end
	end
	assert(over, "it attacked")
	return events
end
local function castBy(w, id)
	w.b.lab = w.b.lab or { kind = "Hero", id = id, dummies = 5, repeats = false }
	w.b.lab.id = id
	assert(sim.labFire(w.b), "the lab fires " .. id)
	local events = {}
	for _ = 1, 240 do
		local fired = false
		for _, e in sim.step(w.b, FRAME) do
			table.insert(events, e)
			fired = fired or e.kind == "Ultimate"
		end
		if fired then
			return events
		end
	end
	error("no cast")
end

check("Beatle Hero: one, two, three, four", function()
	local w = setup("BeatleFlyer", false)
	w.enemies[4].maxHp, w.enemies[4].hp = 2000000, 2000000
	local hits = cast(w)
	assert(#hits == 10 and countOf(powers(w, hits), 1.4) == 10, table.concat(powers(w, hits), " "))
	local order = {}
	for _, h in hits do
		for place, e in w.enemies do
			if e.id == h.target then
				table.insert(order, h.pass .. ":" .. place)
			end
		end
	end
	order = table.concat(order, " ")
	assert(order == "1:1 2:1 2:2 3:1 3:2 3:3 4:4 4:4 4:4 4:4", order)
	w = setup("BeatleFlyer", false, { dummies = 1 })
	assert(#cast(w) == 10, "a lone enemy takes all ten")
end)
check("Beatle Hero: every 4th shot, the others' next attack deals 40% more", function()
	local w = setup("BeatleFlyer", false)
	mortal(w)
	local arrow = w.allies.ArrowHero
	local mine = attackHits(attacks(w, 3 * w.hero.attackInterval + 0.1), w.hero.id)
	assert(#mine == 4 and countOf(powers(w, mine), 1) == 4, "her own shots stay 1x: " .. #mine)
	w.hero.cooldown = 1000
	arrow.cooldown = 0
	local list = attackHits(advance(w, arrow.attackInterval + 0.1), arrow.id)
	assert(#list == 2, #list .. " arrows")
	assert(near(list[1].damage, 1.4 * arrow.attack), "the first is stronger: " .. list[1].damage / arrow.attack)
	assert(near(list[2].damage, arrow.attack), "the second isn't")
	-- Two downbeats before it attacks don't add up.
	arrow.cooldown = 1000
	w.hero.cooldown = 0
	local beats = cues(advance(w, 8 * w.hero.attackInterval - 0.1), "Downbeat")
	assert(#beats == 4, #beats .. " heroes on two downbeats")
	w.hero.cooldown = 1000
	arrow.cooldown = 0
	list = attackHits(advance(w, 0.2), arrow.id)
	assert(#list == 1 and near(list[1].damage, 1.4 * arrow.attack), "40% once")
end)
check("Scarab Virtuoso: her first shot each wave is a downbeat too", function()
	for _, ascended in { false, true } do
		local w = setup("BeatleFlyer", ascended)
		mortal(w)
		w.hero.cooldown = 0
		local beats = cues(advance(w, 0.2), "Downbeat")
		assert(#beats == (if ascended then 2 else 0), #beats .. " on the first shot")
	end
	local text = passives.describe(heroes.BeatleFlyer.passive, true)
	assert(string.find(text, "4th") and string.find(text, "first attack each wave"), text)
end)
check("Scarab Virtuoso: everybody solos, then the finale", function()
	local w = setup("BeatleFlyer", true)
	local before = {}
	for _, f in w.b.fighters do
		before[f.id] = f.attacks
	end
	assert(#cast(w) == 0, "nothing at once")
	w.hero.cooldown = 1000
	local events = advance(w, 4)
	local solos = cues(events, "Solo")
	assert(#solos == 3, #solos .. " solos")
	for i, e in solos do
		local hero = nil
		for _, f in w.b.fighters do
			hero = if f.id == e.target then f else hero
		end
		assert(hero.slot == i and e.count == i, "in team order")
		assert(hero.attacks == before[hero.id] + 1, hero.defId .. "'s own attack")
		local list = attackHits(events, hero.id)
		local own = if hero == w.hero then list[1] else list[#list]
		-- (Her solo is her first shot of this wave, so a downbeat for the two after her.)
		-- Arrow Hero's own passive makes some of his shots stronger, so his is at least that.
		local power = if hero == w.hero then 1.5 else 1.5 * 1.4
		local dealt = own.damage / hero.attack
		assert(near(dealt, power, 0.03) or (hero.defId == "ArrowHero" and dealt > power), hero.defId .. ": " .. dealt)
	end
	local finale = {}
	for _, h in only(events, "Hit", "source", w.hero.id) do
		if h.ultimate then
			table.insert(finale, h)
		end
	end
	assert(
		#finale == 5 and countOf(powers(w, finale), 3.5) == 5,
		"3.5x to all: " .. table.concat(powers(w, finale), " ")
	)
	assert(#only(events, "DelayedBlast", "source", w.hero.id) == 1, "its landing shows")
	-- A hero who can't act sits out.
	w = setup("BeatleFlyer", true)
	cast(w)
	sim.applyStatus(w.b, w.allies.Trunk.id, "Stun", 5, 1, w.enemies[1].id)
	assert(#cues(advance(w, 4), "Solo") == 2, "two solos")
end)
check("Scarab Virtuoso: the finale waits for the next wave", function()
	local w = setup("BeatleFlyer", true)
	castOnly(w)
	advance(w, 0.4)
	local events, enemies = nextWave(w)
	local down = only(events, "DelayedBlast", "source", w.hero.id)
	assert(#down == 1 and #down[1].targets == enemies, #down .. " landings")
end)

check("Metal Monger: three missiles work, three wait for the next ultimate", function()
	local w = setup("MetalMongerHero", false)
	local hits = castOnly(w)
	assert(#hits == 5 and countOf(powers(w, hits), 2.4) == 5, table.concat(powers(w, hits), " "))
	assert(w.hero.statuses.Taunt and near(w.hero.statuses.Taunt.timer, 3, 0.1), "Taunts for 3 s")
	assert(#only(advance(w, 6), "Hit", "source", w.hero.id) == 0, "the duds wait")
	local events = castBy(w, "ArrowHero")
	for _, e in advance(w, 1.5) do
		table.insert(events, e)
	end
	local list = powers(w, only(events, "Hit", "source", w.hero.id))
	assert(#list == 5 and countOf(list, 1.9) == 5, "another hero sets them off: " .. table.concat(list, " "))
	assert(#cues(events, "DudsLit") == 1, "they light up")
	assert(#only(events, "DelayedBlast", "source", w.hero.id) == 1, "and it shows")
	events = castBy(w, "ArrowHero")
	for _, e in advance(w, 1.5) do
		table.insert(events, e)
	end
	assert(#only(events, "Hit", "source", w.hero.id) == 0, "only once")
end)
check("Metal Monger: his own next ultimate sets off the old duds, not the new ones", function()
	local w = setup("MetalMongerHero", false)
	castOnly(w)
	advance(w, 3)
	assert(#castOnly(w) == 5, "the new cast's own hits")
	local list = powers(w, only(advance(w, 5), "Hit", "source", w.hero.id))
	assert(#list == 5 and countOf(list, 1.9) == 5, table.concat(list, " "))
end)
check("Metal Monger: the duds wait through waves, and hit all of the wave they go off in", function()
	local w = setup("MetalMongerHero", false)
	castOnly(w)
	advance(w, 1)
	local events, enemies = nextWave(w)
	assert(#only(events, "DelayedBlast", "source", w.hero.id) == 0, "still in the ground")
	w.b.lab = nil
	w.allies.ArrowHero.energy = 100
	sim.requestUltimate(w.b, w.allies.ArrowHero.id)
	local down = only(advance(w, 4), "DelayedBlast", "source", w.hero.id)
	assert(#down == 1 and #down[1].targets == enemies, #down .. " blasts")
end)
check("Metal Monger: the TEST LAB still repeats with duds in the ground", function()
	local w = setup("MetalMongerHero", false)
	castOnly(w)
	w.b.lab.repeats = true
	w.b.lab.fireIn = 1
	assert(#only(advance(w, 10), "Ultimate", "id", w.hero.id) >= 2, "it fires again")
end)
check("Metal Monger: 8 quick shots, then 3 s behind his armor", function()
	local w = setup("MetalMongerHero", false)
	mortal(w)
	local gap = w.hero.attackInterval / 1.4
	w.hero.cooldown = 0
	local at, reload = {}, nil
	local time = 0
	for _ = 1, math.ceil((16 * gap + 3.5) / FRAME) do
		time += FRAME
		for _, e in sim.step(w.b, FRAME) do
			if e.kind == "Hit" and e.source == w.hero.id then
				table.insert(at, time)
			elseif e.kind == "FighterProc" and e.cue == "Reload" and not reload then
				reload = time
			end
		end
	end
	assert(#at >= 16, #at .. " shots")
	assert(near(at[8] - at[1], 7 * gap, 0.1), "8 shots in " .. at[8] - at[1])
	assert(reload and near(reload, at[8], 0.1), "then he reloads")
	assert(at[9] - at[8] >= 3 - 0.05 and at[9] - at[8] <= 3 + gap + 0.1, "no shot for " .. at[9] - at[8])
	assert(near(at[16] - at[9], 7 * gap, 0.1), "and again")
	-- What a hit takes from him, loaded and reloading.
	local function bite(reloading)
		local v = setup("MetalMongerHero", false)
		fightBack(v, 200)
		v.hero.cooldown = 0
		advance(v, 7 * gap + (if reloading then 0.3 else -0.6))
		v.hero.cooldown = 1000
		return only(enemyAttack(v, v.enemies[1]), "Hit", "target", v.hero.id)[1].damage
	end
	local loaded, reloading = bite(false), bite(true)
	assert(near(reloading, 0.65 * loaded), loaded .. " and " .. reloading)
end)
check("Plasma Warlord: his fist flies each time he reloads", function()
	local w = setup("MetalMongerHero", true)
	mortal(w)
	w.enemies[4].hp = 1500000
	w.hero.cooldown = 0
	local events = advance(w, 7 * w.hero.attackInterval / 1.4 + 0.5)
	local fists = {}
	for _, e in only(events, "Hit", "source", w.hero.id) do
		if e.passive then
			table.insert(fists, e)
		end
	end
	assert(#fists == 1 and fists[1].target == w.enemies[4].id, #fists .. " fists")
	assert(near(fists[1].damage, 0.6 * w.hero.attack), "60%")
	assert(#cues(events, "SpareHand") == 1, "it shows")
end)
check("Plasma Warlord: the strongest enemy takes his hits, then the plasma", function()
	local w = setup("MetalMongerHero", true)
	local held = w.enemies[3]
	held.hp = 2000000
	assert(#castOnly(w) == 0, "nothing at once")
	assert(held.statuses.Stun and near(held.statuses.Stun.timer, 2, 0.1), "held for 2 s")
	assert(w.hero.statuses.Taunt, "he Taunts")
	fightBack(w, 100)
	w.b.lab = nil
	local hp, its = w.hero.hp, held.hp
	local events = enemyAttack(w, w.enemies[1])
	assert(w.hero.hp == hp, "no hit reaches him")
	assert(its - held.hp >= 90 and its - held.hp <= 400, "it lands on the enemy he holds: " .. its - held.hp)
	assert(#cues(events, "ArmorHit") == 1, "and shows")
	events = advance(w, 2)
	local list = only(events, "Hit", "source", w.hero.id)
	assert(#list == 5, #list .. " hits")
	for _, h in list do
		assert(near(h.damage / w.hero.attack, if h.target == held.id then 3.6 else 1.1, 0.03), "damage")
	end
	hp = w.hero.hp
	enemyAttack(w, w.enemies[1])
	assert(w.hero.hp < hp, "after that they reach him again")
end)
check("Plasma Warlord: a boss is too heavy, and one that falls hands the shot on", function()
	local w = setup("MetalMongerHero", true)
	w.enemies[2].hp = 2000000
	w.enemies[2].defId = defWith(true)
	castOnly(w)
	assert(not w.enemies[2].statuses.Stun, "not held")
	assert(w.hero.statuses.Guard and near(w.hero.statuses.Guard.value, 0.4, 0.001), "he takes 40% less")
	local list = only(advance(w, 2.3), "Hit", "source", w.hero.id)
	assert(#list == 5 and countOf(powers(w, list), 3.6) == 1, "the shot still comes")
	w = setup("MetalMongerHero", true)
	w.enemies[3].hp = 2000000
	castOnly(w)
	mortal(w)
	w.enemies[3].hp = 1
	w.enemies[4].hp = 1500000
	sim.applyStatus(w.b, w.enemies[3].id, "Burn", 3, 0.5, w.allies.ArrowHero.id)
	list = only(advance(w, 2.3), "Hit", "source", w.hero.id)
	assert(#list == 4, #list .. " hits")
	for _, h in list do
		assert(near(h.damage / w.hero.attack, if h.target == w.enemies[4].id then 3.6 else 1.1, 0.03), "to the next")
	end
end)

check("Phantom: a second one strikes the enemy at the back, then both cross", function()
	local w = setup("PhantomHero", false)
	assert(#cast(w) == 0, "nothing at once")
	w.hero.cooldown = 0
	local events = advance(w, 4.9)
	local own = attackHits(events, w.hero.id)
	local copies = {}
	for _, h in only(events, "Hit", "source", w.hero.id) do
		if h.passive then
			table.insert(copies, h)
		end
	end
	assert(#own >= 3 and #copies == #own, #own .. " attacks, " .. #copies .. " copies")
	for i, h in copies do
		assert(h.target == w.enemies[5].id and near(h.damage, own[i].damage), "the same at the back")
	end
	assert(#cues(events, "Double") == #copies, "each shows")
	w.hero.cooldown = 1000
	local list = powers(w, only(advance(w, 0.4), "Hit", "source", w.hero.id))
	assert(#list == 5 and countOf(list, 2.9) == 5, table.concat(list, " "))
	w.hero.cooldown = 0
	advance(w, 0.5)
	assert(#cues(advance(w, 3), "Double") == 0, "then he's alone again")
end)
check("Phantom: damage reaches him 4 s late", function()
	local w = setup("PhantomHero", false)
	fightBack(w, 100)
	local hp = w.hero.hp
	local events = enemyAttack(w, w.enemies[1])
	local hit = only(events, "Hit", "target", w.hero.id)[1]
	assert(hit and hit.damage == 0 and hit.late and hit.late > 50, "on its way")
	advance(w, 3.8)
	assert(w.hero.hp == hp, "not yet")
	events = advance(w, 0.4)
	assert(w.hero.hp == hp - hit.late, "now: " .. hp - w.hero.hp)
	assert(only(events, "Hit", "target", w.hero.id)[1].arrives, "and it shows as late")
	-- Burn too, tick by tick.
	hp = w.hero.hp
	sim.applyStatus(w.b, w.hero.id, "Burn", 2, 0.5, w.enemies[1].id)
	advance(w, 3)
	assert(w.hero.hp == hp, "Burn waits too")
	advance(w, 4)
	assert(w.hero.hp < hp, "and comes")
end)
check("Phantom: an enemy that falls to him takes it all back", function()
	for _, mine in { true, false } do
		local w = setup("PhantomHero", false)
		fightBack(w, 100)
		local hp = w.hero.hp
		enemyAttack(w, w.enemies[1])
		w.enemies[2].hp = 1
		sim.applyStatus(w.b, w.enemies[2].id, "Burn", 2, 0.5, if mine then w.hero.id else w.allies.ArrowHero.id)
		local events = advance(w, 5)
		assert(not w.enemies[2].alive, "it fell")
		assert((w.hero.hp == hp) == mine, "his: " .. tostring(mine) .. ", lost " .. hp - w.hero.hp)
		assert(#cues(events, "LateGone") == (if mine then 1 else 0), "it shows")
	end
	-- Late damage fells him like any other, and nothing stays on its way when he's back.
	local w = setup("PhantomHero", false)
	fightBack(w, 100000)
	enemyAttack(w, w.enemies[1])
	assert(w.hero.alive, "not yet")
	enemyAttack(w, w.enemies[1])
	advance(w, 4.1)
	assert(not w.hero.alive, "down")
	pass.reviveHero(w.b, w.hero, 1, {}, true)
	advance(w, 5)
	assert(w.hero.alive and w.hero.hp == w.hero.maxHp, "a fresh start")
end)
check("Riftwalker: what's gone comes out at the enemy with the most HP", function()
	local w = setup("PhantomHero", true)
	fightBack(w, 100)
	w.enemies[4].hp = 1500000
	enemyAttack(w, w.enemies[1])
	local function fells(place)
		w.enemies[place].hp = 1
		sim.applyStatus(w.b, w.enemies[place].id, "Burn", 2, 0.5, w.hero.id)
		local list = {}
		for _, h in only(advance(w, 1.5), "Hit", "source", w.hero.id) do
			if h.passive then
				table.insert(list, h)
			end
		end
		return list
	end
	local back = fells(2)
	assert(#back == 1 and back[1].target == w.enemies[4].id and near(back[1].damage, w.hero.attack), #back .. " back")
	assert(#fells(3) == 0, "nothing when nothing was on its way")
end)
check("Riftwalker: each enemy's next attack goes through the wrong door", function()
	local w = setup("PhantomHero", true)
	local hits = castOnly(w)
	assert(#hits == 5 and countOf(powers(w, hits), 1.9) == 5, table.concat(powers(w, hits), " "))
	fightBack(w, 100)
	local hp = w.hero.hp
	local events = enemyAttack(w, w.enemies[1])
	assert(#only(events, "Miss", "source", w.enemies[1].id) == 1, "it never lands")
	local fist = only(events, "Hit", "source", w.hero.id)
	assert(#fist == 1 and fist[1].target == w.enemies[1].id and near(fist[1].damage, 1.5 * w.hero.attack), "the fist")
	assert(#cues(events, "WrongDoor") == 1, "it shows")
	events = enemyAttack(w, w.enemies[1])
	assert(#cues(events, "WrongDoor") == 0, "once for each")
	events = enemyAttack(w, w.enemies[2])
	assert(#cues(events, "WrongDoor") == 1, "the next one has its own")
	advance(w, 4)
	events = enemyAttack(w, w.enemies[3])
	assert(#cues(events, "WrongDoor") == 0, "over after 4 s")
	assert(w.hero.hp <= hp, "sane")
end)

check("Whirlgust: the more enemies in the storm, the more it hurts", function()
	for count, power in { 1.8, 2.7, 3.6, 4.5, 4.5 } do
		local w = setup("WhirlgustHero", false, { dummies = count })
		local list = powers(w, cast(w))
		assert(#list == count and countOf(list, power) == count, count .. ": " .. table.concat(list, " "))
		for _, e in w.enemies do
			assert(e.statuses.Stun and near(e.statuses.Stun.timer, 0.5, 0.05), "off its feet for 0.5 s")
		end
	end
end)
check("Whirlgust: a saw stays in the enemy with the most HP", function()
	local w = setup("WhirlgustHero", false)
	mortal(w)
	w.enemies[3].hp = 1500000
	local events = advance(w, 5.1)
	local cuts = only(events, "Hit", "source", w.hero.id)
	assert(#cuts >= 4 and #cuts <= 5, #cuts .. " cuts in 5 s")
	assert(countOf(powers(w, cuts), 0.28) == #cuts, "28% each")
	w.enemies[2].hp = 3000000
	for _, h in only(advance(w, 3), "Hit", "source", w.hero.id) do
		assert(h.target == w.enemies[3].id, "it stays in the one it's in")
	end
	w.enemies[3].hp = 1
	advance(w, 1.2)
	assert(not w.enemies[3].alive, "that one fell")
	events = advance(w, 3)
	cuts = only(events, "Hit", "source", w.hero.id)
	assert(#cuts >= 2 and cuts[1].target == w.enemies[2].id, "then it flies to the next")
	assert(#cues(events, "SawStuck") + #cues(events, "SawCut") > 0, "it shows")
end)
check("Cyclone Ripper: drags them all in, four cuts in 2 s, then the crash", function()
	local w = setup("WhirlgustHero", true)
	local late = w.enemies[5]
	late.action = "Entering"
	late.enterX, late.enterTime, late.x = late.homeX + 32, -30, late.homeX + 32
	assert(#castOnly(w) == 0, "nothing at once")
	assert(late.action == "Home" and late.x == late.homeX, "dragged in")
	local function mine(seconds)
		local list = {}
		for _, h in only(advance(w, seconds), "Hit", "source", w.hero.id) do
			if h.ultimate then
				table.insert(list, h)
			end
		end
		return powers(w, list)
	end
	local list = mine(2.1)
	assert(#list == 20 and countOf(list, 0.6) == 20, table.concat(list, " "))
	list = mine(1)
	assert(#list == 5 and countOf(list, 3.1) == 5, table.concat(list, " "))
	assert(#mine(3) == 0, "then it's over")
	w = setup("WhirlgustHero", true, { dummies = 2 })
	castOnly(w)
	list = mine(4)
	assert(countOf(list, 1.9) == 2, "two: " .. table.concat(list, " "))
end)
check("Cyclone Ripper: leftover damage goes to the next enemy", function()
	for _, ascended in { false, true } do
		local w = setup("WhirlgustHero", ascended)
		mortal(w)
		w.enemies[1].hp = 1
		w.enemies[2].hp = 11
		w.hero.cooldown = 0
		local events = {}
		for _ = 1, 60 do
			for _, e in sim.step(w.b, FRAME) do
				table.insert(events, e)
			end
			if not w.enemies[1].alive then
				break
			end
		end
		local gone = cues(events, "CarriedAway")
		if ascended then
			assert(#gone == 2, #gone .. " carried")
			assert(gone[1].origin == w.enemies[1].id and gone[1].target == w.enemies[2].id, "to the next one")
			assert(gone[2].origin == w.enemies[2].id and gone[2].target == w.enemies[3].id, "and on")
			local last = only(events, "Hit", "target", w.enemies[3].id)
			last = last[#last]
			assert(near(last.damage, w.hero.attack - 12, 3), "what was left: " .. last.damage)
		else
			assert(#gone == 0 and w.enemies[2].alive, "only once ascended")
		end
	end
end)

check("N4: the lasting ultimates work in a duel", function()
	local marks = {
		BeatleFlyer = { { "Downbeat" }, { "Solo" } },
		MetalMongerHero = { { "Reload" }, { "Grab", "SpareHand" } },
		PhantomHero = { { "Double" }, { "WrongDoor" } },
		WhirlgustHero = { { "SawCut" }, { "StormCut" } },
	}
	for id, both in marks do
		for i, names in both do
			local events = duelWithGone(id, i == 2, false, 14)
			for _, name in names do
				assert(#cues(events, name) > 0, id .. ": " .. name)
			end
			duelWithGone(id, i == 2, true, 14)
		end
	end
end)
check("Phantom: in a duel, a kill that lands late is still the other side's kill", function()
	local one = { { id = "PhantomHero", slot = 1, level = 1, grade = 0, ascended = false } }
	local duel = sim.duel(one, one, nil, nil, Random.new(11))
	local killer, victim = nil, nil
	for _, f in duel.fighters do
		if f.side == "Hero" then
			killer = f
		else
			victim = f
		end
	end
	killer.maxHp, killer.hp = 1000000, 1000000
	victim.maxHp, victim.hp = 1000000, 200
	for i = 1, 40 * 30 do
		local events = sim.duelStep(duel, FRAME, i % 2 == 0)
		if not victim.alive then
			-- He had damage on its way himself: this kill calls it off.
			local gone = cues(events, "LateGone")
			assert(#gone == 1 and gone[1].source == killer.id, "the killer's own passive fired: " .. #gone)
			return
		end
	end
	error("nobody fell")
end)
check("N4: Grand Mimic can copy all eight ultimates", function()
	local mimic = require(battle.Mimic)
	for _, id in N4 do
		for _, ascended in { false, true } do
			local copy = mimic.copy(stats.ultimateOf(id, ascended))
			assert(copy and copy.kind == "Mimic", id .. " copies")
			assert(copy.shape ~= "None" and copy.power > 0 and copy.power < 12, id .. ": " .. copy.power)
		end
	end
end)
-- Batch N5.
local N5 = { "AldichKianHero", "FireForceHero", "KlavHero", "RadioactiveGuyHero" }

-- The hero's own hits of one kind: `field` set ("ultimate", "passive").
local function own(w, events, field)
	local list = {}
	for _, h in only(events, "Hit", "source", w.hero.id) do
		if h[field] then
			table.insert(list, h)
		end
	end
	return list
end
-- Every enemy but `kept` falls at once.
local function fellAll(w, kept)
	mortal(w)
	for _, e in w.enemies do
		if e ~= kept then
			e.hp = 1
			sim.applyStatus(w.b, e.id, "Burn", 3, 0.5, w.allies.ArrowHero.id)
		end
	end
end

check("Aldich Kian: burns a fifth of his HP, and hits harder the more he had", function()
	for share, power in { [1] = 5.8, [0.55] = 4.8, [0.08] = 3.8 } do
		local w = setup("AldichKianHero", false)
		w.hero.hp = math.round(w.hero.maxHp * share)
		local before = w.hero.hp
		local hits, events = cast(w)
		assert(#hits == 5 and countOf(powers(w, hits), power) == 5, share .. ": " .. table.concat(powers(w, hits), " "))
		local cost = only(events, "HpCost", "id", w.hero.id)
		assert(
			#cost == 1 and near(cost[1].damage, 0.2 * before) and near(w.hero.hp, 0.8 * before),
			"his HP: " .. w.hero.hp
		)
		local burn = w.enemies[3].statuses.Burn
		assert(burn and near(burn.timer, 5, 0.1), "they Burn for 5 s")
	end
end)
check("Aldich Kian: runs hot for 1.2% of his HP an attack, until the fire goes out", function()
	local w = setup("AldichKianHero", false)
	local first = attackHits(attacks(w, 0.7), w.hero.id)
	assert(#first == 1 and near(first[1].damage, 1.4 * w.hero.attack), "40% more")
	assert(near(w.hero.hp, 0.988 * w.hero.maxHp), "1.2% of his max HP")
	-- His ultimate and passive hits aren't attacks: no 40%.
	assert(near(pass.damageScale(w.b, w.hero, w.enemies[1], true), 1, 0.001), "only attacks")
	w.hero.cooldown = 1000
	w.hero.hp = math.round(0.345 * w.hero.maxHp)
	local events = advance(w, 0.1)
	assert(#cues(events, "FireOut") == 1, "at 35% it goes out")
	assert(#own(w, events, "passive") == 0, "nothing else happens before he ascends")
	local hp = w.hero.hp
	w.hero.cooldown = 0
	events = advance(w, 0.7)
	local cold = attackHits(events, w.hero.id)
	assert(#cold >= 1 and near(cold[1].damage, w.hero.attack), "no extra damage")
	assert(#only(events, "HpCost", "id", w.hero.id) == 0, "and no cost")
	w.hero.cooldown = 1000
	events = advance(w, 3.35)
	assert(near(w.hero.hp - hp, 4 * 0.04 * w.hero.maxHp, 6), "4% a second: " .. (w.hero.hp - hp) / w.hero.maxHp)
	events = advance(w, 6)
	assert(#cues(events, "FireOn") == 1, "at 70% it's back")
	assert(w.hero.hp < 0.76 * w.hero.maxHp, "and he stops growing back: " .. w.hero.hp / w.hero.maxHp)
	w.hero.cooldown = 0
	assert(near(attackHits(advance(w, 0.5), w.hero.id)[1].damage, 1.4 * w.hero.attack), "hot again")
end)
check("Aldich Kian: his fire never fells him", function()
	local w = setup("AldichKianHero", false)
	mortal(w)
	w.hero.cooldown = 0
	advance(w, 60)
	assert(w.hero.alive and w.hero.hp > 0.3 * w.hero.maxHp, "hp " .. w.hero.hp / w.hero.maxHp)
end)
check("Molten Dragon: when the fire goes out, it goes out through the line", function()
	local w = setup("AldichKianHero", true)
	advance(w, 0.1)
	w.hero.hp = math.round(0.3 * w.hero.maxHp)
	local events = advance(w, 0.2)
	local hits = own(w, events, "passive")
	assert(#hits == 5 and countOf(powers(w, hits), 0.4) == 5, table.concat(powers(w, hits), " "))
	assert(#cues(events, "LetItOut") == 1, "it shows")
	assert(#own(w, advance(w, 2), "passive") == 0, "once")
end)
check("Molten Dragon: for 2 s there's nothing left of him but fire", function()
	local w = setup("AldichKianHero", true)
	w.hero.hp = math.round(0.6 * w.hero.maxHp)
	local hits = castOnly(w)
	assert(#hits == 5 and countOf(powers(w, hits), 3.3) == 5, table.concat(powers(w, hits), " "))
	assert(w.hero.sanctuary, "out of reach")
	fightBack(w, 100)
	for _, e in w.enemies do
		e.cooldown = 0
	end
	local hp = w.hero.hp
	local events = advance(w, 1.9)
	assert(#only(events, "Hit", "target", w.hero.id) == 0 and w.hero.hp == hp, "nobody attacks him")
	assert(#only(events, "Hit", "target", w.allies.Trunk.id) > 0, "they go for the others")
	local list = powers(w, own(w, events, "ultimate"))
	assert(#list == 20 and countOf(list, 0.4) == 20, #list .. " burns")
	assert(#cues(events, "FireRun") == 4, "each run shows")
	for _, e in w.enemies do
		e.cooldown = 1000
	end
	events = advance(w, 0.3)
	assert(w.hero.sanctuary == nil and #cues(events, "FireBack") == 1, "he's back")
	assert(near(w.hero.hp, hp + 0.15 * w.hero.maxHp, 3), "and heals 15%: " .. (w.hero.hp - hp) / w.hero.maxHp)
end)
check("Molten Dragon: he grows back too if the wave ends first", function()
	local w = setup("AldichKianHero", true)
	w.hero.hp = math.round(0.5 * w.hero.maxHp)
	castOnly(w)
	local events = nextWave(w)
	assert(#cues(events, "FireBack") == 1 and w.hero.sanctuary == nil, "back")
	assert(w.hero.hp >= 0.65 * w.hero.maxHp - 3, "healed")
end)

check("Fire Force: every 3rd shot a missile, down 6 s later on the one with the most HP", function()
	local w = setup("FireForceHero", false)
	mortal(w)
	w.enemies[4].hp = 1500000
	w.hero.cooldown = 0
	local events = advance(w, 3 * w.hero.attackInterval - 0.1)
	assert(#attackHits(events, w.hero.id) == 3 and #cues(events, "MissileUp") == 1, "up with the 3rd")
	w.hero.cooldown = 1000
	-- (The 3rd shot was 2 intervals in, so 1.1 s of its 6 are over.)
	w.fall = advance(w, 4.8)
	assert(#own(w, w.fall, "passive") == 0, "not yet")
	events = advance(w, 0.2)
	local hits = own(w, events, "passive")
	assert(#hits == 1 and hits[1].target == w.enemies[4].id and near(hits[1].damage, 1.2 * w.hero.attack), "120%")
	assert(#cues(w.fall, "MissileDown") == 1, "its fall shows")
end)
check("Fire Force: a missile in the air waits for the next wave", function()
	local w = setup("FireForceHero", false)
	w.hero.cooldown = 0
	advance(w, 3 * w.hero.attackInterval - 0.1)
	w.hero.cooldown = 1000
	advance(w, 3)
	local events = nextWave(w)
	assert(#own(w, events, "passive") == 1, #own(w, events, "passive") .. " landed")
end)
check("Fire Force: everything lands at the same moment", function()
	local w = setup("FireForceHero", false)
	w.hero.cooldown = 0
	advance(w, 6 * w.hero.attackInterval - 0.1)
	assert(#castOnly(w) == 0, "nothing at once")
	local at, count = {}, { ultimate = 0, passive = 0 }
	for i = 1, 90 do
		for _, h in only(sim.step(w.b, FRAME), "Hit", "source", w.hero.id) do
			at[i] = true
			local kind = if h.passive then "passive" else "ultimate"
			count[kind] += 1
			local power = if h.passive then 2.4 else 4.6
			assert(near(h.damage, power * w.hero.attack), kind .. " " .. h.damage / w.hero.attack)
		end
	end
	local moments = 0
	for _ in at do
		moments += 1
	end
	assert(moments == 1, moments .. " moments")
	assert(count.ultimate == 5 and count.passive == 2, count.ultimate .. " and " .. count.passive)
	assert(#own(w, advance(w, 7), "passive") == 0, "the called ones don't come twice")
end)
check("Fire Force: Time on Target lands on the next wave if this one ends first", function()
	local w = setup("FireForceHero", false)
	castOnly(w)
	advance(w, 0.3)
	local events, enemies = nextWave(w)
	local down = only(events, "DelayedBlast", "source", w.hero.id)
	assert(#down == 1 and #down[1].targets == enemies, #down .. " landings")
end)
check("Inferno Bombardier: he hits each enemy before its attack lands", function()
	local w = setup("FireForceHero", true)
	assert(#castOnly(w) == 0, "nothing at once")
	fightBack(w, 100)
	local events = enemyAttack(w, w.enemies[2])
	local shots = own(w, events, "ultimate")
	assert(#shots == 1 and shots[1].target == w.enemies[2].id and near(shots[1].damage, 0.9 * w.hero.attack), "0.9x")
	assert(#cues(events, "FirstShot") == 1, "it shows")
	local order = {}
	for _, e in events do
		if e.kind == "Hit" and (e.source == w.hero.id or e.source == w.enemies[2].id) then
			table.insert(order, e.source)
		end
	end
	assert(order[1] == w.hero.id and order[2] == w.enemies[2].id, "his first, then its own")
	-- One it fells never attacks.
	w.enemies[3].hp = 1
	w.enemies[3].cooldown = 0
	events = advance(w, 1.2)
	assert(not w.enemies[3].alive, "it fell")
	for _, kind in { "Hit", "Miss", "Barrier" } do
		assert(#only(events, kind, "source", w.enemies[3].id) == 0, "its attack never came: " .. kind)
	end
	events = advance(w, 4)
	local last = powers(w, own(w, events, "ultimate"))
	assert(#last == 4 and countOf(last, 2.8) == 4, "both racks: " .. table.concat(last, " "))
	assert(#cues(enemyAttack(w, w.enemies[1]), "FirstShot") == 0, "after that they're quicker again")
end)
check("Inferno Bombardier: a missile is on its way when a wave arrives", function()
	for _, ascended in { false, true } do
		local w = setup("FireForceHero", ascended)
		advance(w, 4)
		local events = nextWave(w)
		local hits = own(w, events, "passive")
		assert(#hits == (if ascended then 1 else 0), #hits .. " on arrival")
		assert(not ascended or near(hits[1].damage, w.hero.attack), "100%")
	end
end)

check("Klav: plays back the team's hardest hit every 8 s", function()
	local w = setup("KlavHero", false)
	mortal(w)
	w.enemies[2].hp = 1500000
	local arrow = w.allies.ArrowHero
	arrow.attack = 1.8 * w.hero.attack
	arrow.cooldown = 0
	advance(w, 0.3)
	arrow.cooldown = 1000
	w.hero.cooldown = 0
	advance(w, 0.3)
	w.hero.cooldown = 1000
	local events = advance(w, 7.6)
	local back = own(w, events, "passive")
	assert(#back == 1 and back[1].target == w.enemies[2].id, #back .. " played back")
	assert(near(back[1].damage, 1.8 * w.hero.attack, 3), "as hard as it was: " .. back[1].damage / w.hero.attack)
	assert(#cues(events, "Playback") == 1 and #cues(events, "BSide") == 0, "it shows")
	-- Up to 250%.
	arrow.attack = 9 * w.hero.attack
	arrow.cooldown = 0
	advance(w, 0.3)
	arrow.cooldown = 1000
	back = own(w, advance(w, 8), "passive")
	assert(#back == 1 and near(back[1].damage, 2.5 * w.hero.attack), "250% at most")
	-- A playback isn't recorded itself.
	assert(near(own(w, advance(w, 8), "passive")[1].damage, 2.5 * w.hero.attack), "the same again")
end)
check("Ultrasonic Maestro: turns the record over", function()
	local w = setup("KlavHero", true)
	w.hero.cooldown = 0
	advance(w, 0.3)
	w.hero.cooldown = 1000
	local events = advance(w, 8)
	local list = powers(w, own(w, events, "passive"))
	assert(#list == 5 and countOf(list, 1) == 1 and countOf(list, 0.2) == 4, table.concat(list, " "))
	assert(#cues(events, "BSide") == 4, "each shows")
end)
check("Klav: the three hardest hits of the battle, then the whole line", function()
	local w = setup("KlavHero", false)
	local arrow = w.allies.ArrowHero
	for _, power in { 1.5, 6, 2, 1.2 } do
		arrow.attack = power * w.hero.attack
		arrow.cooldown = 0
		advance(w, 0.3)
	end
	arrow.cooldown = 1000
	w.enemies[4].hp, w.enemies[4].maxHp = 2000000, 2000000
	local hits = cast(w)
	local list = powers(w, hits)
	assert(#list == 8, #list .. " hits")
	assert(near(list[1], 1.5, 0.04) and near(list[2], 2, 0.04) and near(list[3], 3.4, 0.04), table.concat(list, " "))
	for i = 1, 3 do
		assert(hits[i].target == w.enemies[4].id and hits[i].pass == i, "at the one with the most HP, one by one")
	end
	assert(countOf(list, 2.2) == 5 and hits[8].pass == 4, "then 2.2x to all")
end)
check("Klav: with nothing recorded yet, his own attack is on the disc", function()
	local w = setup("KlavHero", false)
	local list = powers(w, cast(w))
	assert(#list == 8 and countOf(list, 1) == 3, table.concat(list, " "))
end)
check("Ultrasonic Maestro: eight beats, silence, the drop", function()
	local w = setup("KlavHero", true)
	assert(#castOnly(w) == 0, "nothing at once")
	local beats, drop, held, time = {}, nil, nil, 0
	for _ = 1, 150 do
		time += FRAME
		local step = sim.step(w.b, FRAME)
		local list = powers(w, own(w, step, "ultimate"))
		if #cues(step, "Beat") > 0 then
			assert(#list == 5 and countOf(list, 0.3) == 5, table.concat(list, " "))
			table.insert(beats, time)
		elseif #list > 0 then
			assert(#list == 5 and countOf(list, 2.7) == 5 and not drop, table.concat(list, " "))
			assert(#only(step, "DelayedBlast", "source", w.hero.id) == 1, "its landing shows")
			drop = time
		end
		if w.enemies[1].statuses.Stun and not held then
			held = time
		end
	end
	assert(#beats == 8 and drop, #beats .. " beats")
	for i = 3, 8 do
		assert(beats[i] - beats[i - 1] <= beats[i - 1] - beats[i - 2] + 0.04, "each a little sooner")
	end
	assert(beats[8] - beats[7] < 0.6 * (beats[2] - beats[1]), "a lot sooner at the end")
	assert(held and held >= beats[8] and near(drop - held, 0.6, 0.1), "they hang for 0.6 s")
end)
check("Ultrasonic Maestro: the drop waits for the next wave", function()
	local w = setup("KlavHero", true)
	castOnly(w)
	advance(w, 0.9)
	local events, enemies = nextWave(w)
	local down = only(events, "DelayedBlast", "source", w.hero.id)
	assert(#down == 1 and #down[1].targets == enemies, #down .. " drops")
end)

check("Radioactive Guy: half as much every second", function()
	local w = setup("RadioactiveGuyHero", false)
	local hits = castOnly(w)
	assert(#hits == 5 and countOf(powers(w, hits), 2.8) == 5, table.concat(powers(w, hits), " "))
	assert(w.hero.statuses.Taunt and near(w.hero.statuses.Taunt.timer, 4, 0.1), "Taunts for 4 s")
	for _, power in { 1.4, 0.7, 0.35 } do
		local list = powers(w, own(w, advance(w, 1), "ultimate"))
		assert(#list == 5 and countOf(list, power) == 5, power .. ": " .. table.concat(list, " "))
	end
	assert(#own(w, advance(w, 3), "ultimate") == 0, "then it's over")
end)
check("Radioactive Guy: Half-Life goes on in the next wave", function()
	local w = setup("RadioactiveGuyHero", false)
	castOnly(w)
	-- The Burn that fells this wave ticks between the 1.4x and the 0.7x.
	advance(w, 0.4)
	for _, e in w.enemies do
		sim.applyStatus(w.b, e.id, "Burn", 9, 0.5, w.allies.ArrowHero.id)
	end
	assert(#own(w, advance(w, 0.8), "ultimate") == 5, "the 1.4x")
	mortal(w)
	for _, e in w.enemies do
		e.hp = 1
	end
	advance(w, 0.4)
	for _, e in w.enemies do
		assert(not e.alive, "the wave is over")
	end
	local events, enemies = nextWave(w, true)
	local list = powers(w, own(w, events, "ultimate"))
	assert(countOf(list, 0.7) == enemies and countOf(list, 0.35) == enemies, table.concat(list, " "))
end)
check("Radioactive Guy: every hit he takes gives its attacker a dose", function()
	local w = setup("RadioactiveGuyHero", false)
	fightBack(w, 1000)
	w.hero.maxHp, w.hero.hp = 1000000, 1000000
	w.hero.statuses.Taunt = { value = 0, timer = 100, tick = 1 }
	local taken = {}
	for _ = 1, 8 do
		local events = enemyAttack(w, w.enemies[1])
		table.insert(taken, only(events, "Hit", "target", w.hero.id)[1].damage)
	end
	for i, damage in taken do
		assert(near(damage / taken[1], 1 - 0.02 * math.min(5, i - 1), 0.003), i .. ": " .. damage / taken[1])
	end
	assert(w.enemies[1].doses == 5 and not w.enemies[2].doses, "five at most, and only the attacker")
	enemyAttack(w, w.enemies[3])
	assert(w.enemies[3].doses == 1, "another has its own")
	-- They pass on when it falls.
	w.enemies[3].hp = 1500000
	w.enemies[3].maxHp = 1500000
	w.enemies[1].hp = 1
	sim.applyStatus(w.b, w.enemies[1].id, "Burn", 3, 0.5, w.allies.ArrowHero.id)
	local events = advance(w, 1.3)
	assert(not w.enemies[1].alive, "it fell")
	assert(w.enemies[3].doses == 5, "to the one with the most HP: " .. tostring(w.enemies[3].doses))
	assert(#cues(events, "Dose") >= 1, "it shows")
end)
check("Radioactive Guy: the last one's doses wait for the next wave", function()
	local w = setup("RadioactiveGuyHero", false)
	fightBack(w, 10)
	w.hero.statuses.Taunt = { value = 0, timer = 100, tick = 1 }
	for _ = 1, 3 do
		enemyAttack(w, w.enemies[5])
	end
	nextWave(w)
	local doses = 0
	for _, f in w.b.fighters do
		doses += if f.side == "Enemy" and f.alive then f.doses or 0 else 0
	end
	assert(doses == 3, doses .. " passed on")
end)
check("Fallout Behemoth: one hit, two, four, eight, each with a dose", function()
	local w = setup("RadioactiveGuyHero", true)
	local hits = cast(w)
	assert(#hits == 15 and countOf(powers(w, hits), 1.05) >= 9, table.concat(powers(w, hits), " "))
	local rounds, on = { 0, 0, 0, 0 }, {}
	for _, h in hits do
		rounds[h.pass] += 1
		on[h.target] = (on[h.target] or 0) + 1
	end
	assert(rounds[1] == 1 and rounds[2] == 2 and rounds[3] == 4 and rounds[4] == 8, table.concat(rounds, " "))
	for _, e in w.enemies do
		assert((e.doses or 0) == math.min(5, on[e.id] or 0), "a dose for each hit")
	end
	assert(w.hero.statuses.Taunt and near(w.hero.statuses.Taunt.timer, 4, 0.1), "Taunts for 4 s")
end)
check("Fallout Behemoth: an enemy with all five doses takes 3% more from every hero", function()
	for _, ascended in { false, true } do
		local w = setup("RadioactiveGuyHero", ascended)
		w.enemies[2].doses = 5
		w.enemies[3].doses = 4
		local arrow = w.allies.ArrowHero
		local plain = pass.damageScale(w.b, arrow, w.enemies[3], false)
		local glows = pass.damageScale(w.b, arrow, w.enemies[2], false)
		assert(near(glows / plain, if ascended then 1.03 else 1, 0.001), glows / plain)
	end
end)

check("N5: the lasting ultimates and passives work in a duel", function()
	local marks = {
		AldichKianHero = { {}, { "FireRun", "FireBack" } },
		FireForceHero = { { "MissileUp", "MissileDown" }, { "FirstShot" } },
		KlavHero = { { "Playback" }, { "Beat", "BSide" } },
		RadioactiveGuyHero = { { "Dose" }, { "Dose" } },
	}
	for id, both in marks do
		for i, names in both do
			local events = duelWithGone(id, i == 2, false, 14, true)
			for _, name in names do
				assert(#cues(events, name) > 0, id .. ": " .. name)
			end
			duelWithGone(id, i == 2, true, 14, true)
		end
	end
end)
check("N5: Grand Mimic can copy all eight ultimates", function()
	local mimic = require(battle.Mimic)
	for _, id in N5 do
		for _, ascended in { false, true } do
			local copy = mimic.copy(stats.ultimateOf(id, ascended))
			assert(copy and copy.kind == "Mimic", id .. " copies")
			assert(copy.shape ~= "None" and copy.power > 0 and copy.power < 14, id .. ": " .. copy.power)
		end
	end
end)
check("Radioactive Guy: in a duel, a hero back from a fall to Burn has no doses left", function()
	local mine = { { id = "RadioactiveGuyHero", slot = 1, level = 1, grade = 0, ascended = false } }
	local theirs = {
		{ id = "ArrowHero", slot = 1, level = 1, grade = 0, ascended = false },
		{ id = "Trunk", slot = 2, level = 1, grade = 0, ascended = false },
	}
	local duel = sim.duel(mine, theirs, nil, nil, Random.new(5))
	local victim = nil
	for _, f in duel.fighters do
		f.cooldown = 1000
		if f.defId == "ArrowHero" then
			victim = f
		end
	end
	victim.doses, victim.doseCut, victim.hp = 5, 0.02, 1
	victim.statuses.Burn = { value = 0.1, timer = 5, tick = 0.1 }
	local byBurn = false
	for i = 1, 60 do
		for _, e in sim.duelStep(duel, FRAME, i % 2 == 0) do
			byBurn = byBurn or (e.kind == "Hit" and e.target == victim.id and e.status == "Burn")
		end
	end
	assert(byBurn and not victim.alive, "Burn felled him")
	pass.reviveHero(duel.rival, victim, 1, {})
	assert(victim.alive and (victim.doses or 0) == 0, "doses left: " .. tostring(victim.doses))
end)
-- Batch N6.
local N6 = { "EzzkilStenHero", "RedDynamoHero", "TitaniumGuyHero" }
-- The enemies all go for `target`, who can take it.
local function bait(w, target)
	for _, f in w.b.fighters do
		if f.side == "Hero" then
			f.statuses.Taunt = nil
			f.maxHp, f.hp = 1000000, 1000000
		end
	end
	target.statuses.Taunt = { value = 0, timer = 100, tick = 1 }
end
-- An enemy that shoots, and one that has to come close.
local function shooterAndFist(w)
	local shooter, fist = w.enemies[4], w.enemies[1]
	shooter.ranged, shooter.range = true, 100
	fist.ranged, fist.range = false, 6
	return shooter, fist
end

check("Ezzkil Sten: every hit is split evenly between the heroes for 6 s", function()
	local w = setup("EzzkilStenHero", false)
	local hits = castOnly(w)
	assert(#hits == 5 and countOf(powers(w, hits), 1.5) == 5, table.concat(powers(w, hits), " "))
	fightBack(w, 300)
	local arrow = w.allies.ArrowHero
	bait(w, arrow)
	for _, f in w.b.fighters do
		if f.side == "Hero" then
			assert(f.statuses.Guard and near(f.statuses.Guard.value, 0.2, 0.001), "Guard on " .. f.defId)
			f.damageCut = 0
		end
	end
	local events = enemyAttack(w, w.enemies[1])
	local taken = {}
	for _, h in only(events, "Hit", "source", w.enemies[1].id) do
		taken[h.target] = (taken[h.target] or 0) + h.damage
	end
	for _, f in { w.hero, arrow, w.allies.Trunk } do
		assert(taken[f.id] and near(taken[f.id], 80, 3), f.defId .. " took " .. tostring(taken[f.id]))
	end
	assert(#cues(events, "SharedHit") == 2, "it shows on the other two")
	-- And after 6 s each takes his own again.
	advance(w, 6)
	events = enemyAttack(w, w.enemies[1])
	assert(#cues(events, "SharedHit") == 0, "over")
	assert(near(only(events, "Hit", "target", arrow.id)[1].damage, 300, 12), "the whole hit")
end)
check("Ezzkil Sten: the heroes stay wired in the next wave", function()
	local w = setup("EzzkilStenHero", false)
	castOnly(w)
	assert(w.b.network and near(w.b.network.remaining, 6, 0.1), "wired")
	advance(w, 0.5)
	nextWave(w)
	assert(w.b.network or w.b.elapsed > 6, "still wired as the next wave comes")
end)
check("Ezzkil Sten: every hero gets 15% of the others' crit chance while he stands", function()
	local w = setup("EzzkilStenHero", false)
	local arrow, trunk = w.allies.ArrowHero, w.allies.Trunk
	arrow.critChance, trunk.critChance, w.hero.critChance = 0.6, 0.2, 0.4
	local function chance(f)
		return pass.borrowedCrit(w.b, f)
	end
	assert(near(chance(arrow), 0.15 * 0.6, 0.001), "Arrow Hero: " .. chance(arrow))
	assert(near(chance(trunk), 0.15 * 1, 0.001), "Trunk: " .. chance(trunk))
	assert(near(chance(w.hero), 0.15 * 0.8, 0.001), "himself: " .. chance(w.hero))
	trunk.alive = false
	assert(near(chance(arrow), 0.15 * 0.4, 0.001), "only from those who stand")
	trunk.alive, w.hero.alive = true, false
	assert(chance(arrow) == 0, "not without him")
	w.hero.alive = true
	-- It really makes crits: his 100% gives Arrow Hero 15%, who has none of his own.
	arrow.critChance, trunk.critChance, w.hero.critChance = 0, 0, 1
	arrow.attackInterval, arrow.cooldown = 0.2, 0
	local events = advance(w, 40)
	local shots, crits = attackHits(events, arrow.id), 0
	for _, h in shots do
		crits += if h.crit then 1 else 0
	end
	assert(#shots > 100 and near(crits / #shots, 0.15, 0.07), crits .. " crits in " .. #shots)
	assert(#cues(events, "OpenSource") == crits, "each borrowed crit shows")
end)
check("Voltaic Prodigy: for 2.5 s every attack and ultimate hit is a crit, and the heroes stay wired", function()
	local w = setup("EzzkilStenHero", true)
	local arrow, trunk = w.allies.ArrowHero, w.allies.Trunk
	local hits = castOnly(w)
	assert(#hits == 5 and countOf(powers(w, hits), 2) == 5, table.concat(powers(w, hits), " "))
	-- (Arrow Hero's first shot is Iaido Draw's, for double.)
	arrow.attackInterval, arrow.cooldown = 0.25, 0
	local shot = attackHits(advance(w, 0.6), arrow.id)
	assert(#shot >= 2 and shot[1].crit and shot[2].crit, "every attack")
	assert(near(shot[2].damage, arrow.critDamage * arrow.attack), "an attack: " .. shot[2].damage / arrow.attack)
	arrow.cooldown = 1000
	-- An ultimate's hit: Trunk's, by hand.
	trunk.critDamage = 2
	w.b.exploit.remaining = 100
	castBy(w, "Trunk")
	local ultimate = only(advance(w, 0.1), "Hit", "source", trunk.id)
	for _, h in ultimate do
		assert(h.crit, "an ultimate's hit")
	end
	w.b.exploit.remaining = 0.01
	advance(w, 0.2)
	assert(w.b.exploit == nil, "then the hole is closed")
	assert(w.b.network, "but the wires stay")
	arrow.cooldown = 0
	shot = attackHits(advance(w, 0.4), arrow.id)
	assert(#shot >= 1 and not shot[1].crit, "and crits are luck again")
end)
check("Voltaic Prodigy: every 10th crit of the team sends a bolt at the one with the most HP", function()
	local w = setup("EzzkilStenHero", true)
	w.enemies[3].hp, w.enemies[3].maxHp = 2000000, 2000000
	local arrow = w.allies.ArrowHero
	arrow.critChance, arrow.attackInterval, arrow.cooldown = 1, 0.25, 0
	local crits, bolts, first = 0, {}, nil
	for _ = 1, 9 * 30 do
		local events = sim.step(w.b, FRAME)
		for _, h in attackHits(events, arrow.id) do
			crits += if h.crit then 1 else 0
		end
		for _, h in own(w, events, "passive") do
			table.insert(bolts, h)
			first = first or crits
		end
	end
	assert(first == 10 or first == 11, "after " .. tostring(first) .. " crits")
	assert(#bolts == crits // 10 or #bolts == crits // 10 - 1, #bolts .. " bolts for " .. crits .. " crits")
	for _, h in bolts do
		assert(
			h.target == w.enemies[3].id and near(h.damage, 0.8 * w.hero.attack) and not h.crit,
			"0.8x to the richest"
		)
	end
end)

check("Red Dynamo: switches them off one after another, then the power is back", function()
	local w = setup("RedDynamoHero", false)
	assert(#castOnly(w) == 0, "nothing at once")
	assert(w.hero.statuses.Taunt and near(w.hero.statuses.Taunt.timer, 4, 0.1), "Taunts for 4 s")
	assert(w.hero.statuses.Guard and near(w.hero.statuses.Guard.value, 0.2, 0.001), "and takes 20% less")
	local off, back = {}, nil
	for _ = 1, 5 * 30 do
		local events = sim.step(w.b, FRAME)
		local list = own(w, events, "ultimate")
		local p = powers(w, list)
		if #cues(events, "SwitchOff") > 0 then
			assert(#list == 1 and near(p[1], 0.6, 0.02), "one at a time: " .. table.concat(p, " "))
			local out = 0
			for _, e in w.enemies do
				out += if e.statuses.Stun then 1 else 0
				if e.id == list[1].target then
					assert(e.statuses.Stun and near(e.statuses.Stun.timer, 0.7, 0.08), "out for 0.7 s")
				end
			end
			assert(out <= 2, out .. " out at once")
			table.insert(off, list[1].target)
		elseif #list > 0 then
			assert(#list == 5 and countOf(p, 1.2) == 5 and not back, table.concat(p, " "))
			assert(#only(events, "DelayedBlast", "source", w.hero.id) == 1, "it shows")
			back = #off
		end
	end
	assert(#off == 5 and back == 5, #off .. " switched off")
	for i, id in off do
		assert(id == w.enemies[i].id, "down the line")
	end
end)
check("Red Dynamo: with two enemies left he starts over at the front", function()
	local w = setup("RedDynamoHero", false, { dummies = 2 })
	castOnly(w)
	local events = advance(w, 5)
	local off = cues(events, "SwitchOff")
	assert(#off == 5 and off[1].target == off[3].target and off[2].target == off[4].target, #off .. " switches")
end)
check("Red Dynamo: every 30th hit, theirs or ours, discharges into the line", function()
	local w = setup("RedDynamoHero", false)
	fightBack(w, 1)
	bait(w, w.allies.Trunk)
	local arrow = w.allies.ArrowHero
	arrow.attackInterval, arrow.cooldown = 0.25, 0
	w.enemies[2].attackInterval, w.enemies[2].cooldown = 0.5, 0
	local hits, theirs, at, blasts = 0, 0, {}, 0
	for _ = 1, 45 * 30 do
		local events = sim.step(w.b, FRAME)
		for _, h in only(events, "Hit") do
			-- (A Wither's damage is no hit.)
			if h.source ~= w.hero.id and h.status == nil then
				hits += 1
				theirs += if h.target == w.allies.Trunk.id then 1 else 0
			end
		end
		local mine = own(w, events, "passive")
		if #mine > 0 then
			assert(#mine == 5 and countOf(powers(w, mine), 1.1) == 5, table.concat(powers(w, mine), " "))
			-- (Several can land in one step, like Arrow Hero's ultimate: what's over is on the next count.)
			table.insert(at, hits - w.hero.passive.dynamo.turns)
			blasts += #cues(events, "DynamoBlast")
		end
	end
	assert(theirs > 10 and #at >= 2, theirs .. " of theirs, " .. #at .. " discharges")
	for i, n in at do
		assert(near(n, 30 * i, 1), "discharge " .. i .. " after " .. n .. " hits")
	end
	assert(blasts == #at, "each shows once")
end)
check("Redline Reactor: the wheel rolls through the line eight times, faster and faster", function()
	local w = setup("RedDynamoHero", true)
	assert(#castOnly(w) == 0, "nothing at once")
	assert(w.hero.statuses.Taunt and w.hero.statuses.Guard, "Taunt and Guard")
	assert(near(w.hero.statuses.Taunt.timer, 5, 0.1) and near(w.hero.statuses.Guard.value, 0.25, 0.001), "5 s, 25%")
	local passes, starts, order, time = 0, {}, {}, 0
	for _ = 1, 12 * 30 do
		time += FRAME
		local events = sim.step(w.b, FRAME)
		for _, c in cues(events, "WheelPass") do
			passes += 1
			assert(c.count == passes, "pass " .. tostring(c.count))
			starts[passes] = time
			order[passes] = {}
		end
		for _, h in own(w, events, "ultimate") do
			assert(near(h.damage, 0.5 * w.hero.attack), "0.5x")
			table.insert(order[passes], h.target)
		end
	end
	assert(passes == 8, passes .. " passes")
	for i, list in order do
		assert(#list == 5, "pass " .. i .. " hits " .. #list)
		for place, id in list do
			local expected = if i % 2 == 1 then w.enemies[place] else w.enemies[6 - place]
			assert(id == expected.id, "in the order it meets them")
		end
	end
	for i = 3, 8 do
		assert(starts[i] - starts[i - 1] <= starts[i - 1] - starts[i - 2] + 0.04, "each faster")
	end
	assert(starts[8] - starts[7] < 0.75 * (starts[2] - starts[1]), "a lot faster at the end")
	assert(#w.b.wheels == 0, "then it stops")
end)
check("Redline Reactor: the wheel goes on in the next wave", function()
	local w = setup("RedDynamoHero", true)
	castOnly(w)
	advance(w, 2)
	local before = w.b.wheels[1].pass
	assert(before >= 1, "it rolls")
	local events = nextWave(w)
	local passes = cues(events, "WheelPass")
	assert(#passes >= 1 and passes[#passes].count == 8, "all eight: " .. #passes .. " more")
	assert(#own(w, events, "ultimate") >= 4, "and it hits the new wave")
end)
check("Redline Reactor: once a battle, the dynamo starts him up again", function()
	for _, case in { { 24, 0.25 }, { 29, 0.3 }, { 0, 0.01 } } do
		local w = setup("RedDynamoHero", true)
		advance(w, 0.1)
		fightBack(w, 1)
		w.hero.passive.dynamo.turns = case[1]
		w.hero.hp = 1
		w.hero.statuses.Taunt = { value = 0, timer = 100, tick = 1 }
		local events = enemyAttack(w, w.enemies[1])
		assert(w.hero.alive, "he stands at " .. case[1])
		-- (The hit that would fell him turned it once more.)
		local share = w.hero.hp / w.hero.maxHp
		assert(near(share, case[2], 0.012), share .. " of his HP with " .. case[1] .. " turns")
		assert(w.hero.passive.dynamo.turns <= 1, "it's empty")
		assert(#cues(events, "BackupPower") == 1, "it shows")
		w.hero.hp = 1
		enemyAttack(w, w.enemies[1])
		assert(not w.hero.alive, "only once")
	end
	local w = setup("RedDynamoHero", false)
	fightBack(w, 1)
	w.hero.hp = 1
	w.hero.statuses.Taunt = { value = 0, timer = 100, tick = 1 }
	enemyAttack(w, w.enemies[1])
	assert(not w.hero.alive, "and only once he's ascended")
end)

check("Titanium Guy: up out of reach, then flat on the line", function()
	local w = setup("TitaniumGuyHero", false)
	assert(#castOnly(w) == 0, "nothing at once")
	assert(pass.hidden(w.b, w.hero), "no enemy can attack him")
	assert(#own(w, advance(w, 0.7), "ultimate") == 0, "still up there")
	local events = advance(w, 0.25)
	local hits = own(w, events, "ultimate")
	assert(#hits == 5 and #cues(events, "FlopLand") == 1, #hits .. " hits")
	for _, h in hits do
		assert(near(h.damage, 0.08 * w.hero.maxHp), h.damage .. " of " .. w.hero.maxHp)
	end
	assert(not pass.hidden(w.b, w.hero), "he's back")
	assert(w.hero.statuses.Taunt and near(w.hero.statuses.Taunt.timer, 4, 0.2), "Taunts for 4 s")
	for _, e in w.enemies do
		assert(e.statuses.Stun and e.statuses.Stun.timer <= 0.64, "stunned for 0.6 s")
	end
end)
check("Titanium Guy: if the wave ends while he's up, he's simply back", function()
	local w = setup("TitaniumGuyHero", false)
	castOnly(w)
	mortal(w)
	for _, e in w.enemies do
		e.hp = 1
		sim.applyStatus(w.b, e.id, "Burn", 3, 0.5, w.allies.ArrowHero.id)
		e.statuses.Burn.tick = 0.1
	end
	advance(w, 0.5)
	assert(not pass.hidden(w.b, w.hero), "within reach again")
end)
check("Titanium Guy: grows every 6 s, up to 25%", function()
	local w = setup("TitaniumGuyHero", false)
	local start = w.hero.maxHp
	w.hero.hp = start - 500
	local events = advance(w, 6.2)
	assert(near(w.hero.maxHp, 1.025 * start, 1), "max HP " .. w.hero.maxHp)
	assert(near(w.hero.hp, start - 500 + 0.025 * start, 2), "and the HP with it")
	local grow = only(events, "Grow", "id", w.hero.id)
	assert(#grow == 1 and grow[1].scale > 1 and grow[1].maxHp == w.hero.maxHp and grow[1].hp == w.hero.hp, "it shows")
	advance(w, 60)
	assert(near(w.hero.maxHp, 1.25 * start, 2), "25% at most: " .. w.hero.maxHp / start)
	nextWave(w)
	assert(near(w.hero.maxHp, 1.25 * start, 2), "until the battle ends")
	-- His ultimate goes by it.
	local hits = {}
	w.b.lab = { kind = "Hero", id = "TitaniumGuyHero", dummies = 5, repeats = false }
	castOnly(w)
	hits = own(w, advance(w, 1), "ultimate")
	assert(#hits > 0 and near(hits[1].damage, 0.08 * 1.25 * start, 3), "the bigger he is, the harder he lands")
end)
check("Titanium Guy: a level-up in the battle keeps what he has grown", function()
	local w = setup("TitaniumGuyHero", false)
	advance(w, 6.2)
	w.b.lab = nil
	local team = {}
	for _, member in w.b.team do
		local copy = table.clone(member)
		copy.level += 10
		table.insert(team, copy)
	end
	assert(#only(sim.setLevels(w.b, team), "HeroLevel", "id", w.hero.id) == 1, "he levels up")
	local levelled = w.hero.maxHp
	w.b.lab = { kind = "Hero", id = "TitaniumGuyHero", dummies = 5, repeats = false }
	local events = advance(w, 6)
	assert(#only(events, "Grow", "id", w.hero.id) == 1, "he grows again")
	assert(near(w.hero.maxHp, levelled / 1.025 * 1.05, 2), "from " .. levelled .. " to " .. w.hero.maxHp)
end)
check("Emerald Goliath: no shot gets through the wall, and fists burn", function()
	local w = setup("TitaniumGuyHero", true)
	assert(#castOnly(w) == 0, "nothing at once")
	fightBack(w, 100)
	bait(w, w.allies.Trunk)
	local shooter, fist = shooterAndFist(w)
	local events = enemyAttack(w, shooter)
	assert(#only(events, "Hit", "source", shooter.id) == 0, "the shot is gone")
	assert(#cues(events, "WallBlock") == 1 and #only(events, "Miss", "source", shooter.id) == 1, "it shows")
	assert(#only(events, "Hit", "target", shooter.id) == 0, "the shooter doesn't burn")
	events = enemyAttack(w, fist)
	assert(#only(events, "Hit", "source", fist.id) == 1, "a fist gets through")
	local burn = only(events, "Hit", "target", fist.id)
	assert(#burn == 1 and near(burn[1].damage, 0.8 * w.hero.attack), "and burns for 0.8x")
	assert(#cues(events, "WallBurn") == 1, "it shows")
	events = advance(w, 3)
	local hits = own(w, events, "ultimate")
	assert(#hits == 5 and near(hits[1].damage, 0.05 * w.hero.maxHp), #hits .. " hits")
	assert(#cues(events, "WallShove") == 1, "the shove")
	events = enemyAttack(w, shooter)
	assert(#only(events, "Hit", "source", shooter.id) == 1, "then shots land again")
end)
check("Emerald Goliath: specials and passives go through the wall", function()
	local w = setup("TitaniumGuyHero", true)
	castOnly(w)
	assert(#w.b.rangeEffects.walls == 1, "it stands")
	fightBack(w, 100)
	local shooter = shooterAndFist(w)
	w.b.rangeEffects.walls[1].remaining = 100
	assert(w.b.rangeEffects.walls[1].power == 0.8 and shooter.ranged, "set")
	nextWave(w)
	assert(w.b.rangeEffects == nil, "gone with its wave")
end)
check("Emerald Goliath: no hit takes more than 8% of his max HP", function()
	for _, ascended in { false, true } do
		local w = setup("TitaniumGuyHero", ascended)
		fightBack(w, 3000)
		w.hero.maxHp, w.hero.hp = 10000, 10000
		w.hero.statuses.Taunt = { value = 0, timer = 100, tick = 1 }
		local events = enemyAttack(w, w.enemies[1])
		local taken = only(events, "Hit", "target", w.hero.id)[1].damage
		assert(if ascended then taken == 800 else taken > 2000, "took " .. taken)
		assert(#cues(events, "BuiltDifferent") == (if ascended then 1 else 0), "it shows")
		for _, e in w.enemies do
			e.attack = 300
		end
		w.hero.hp = 10000
		events = enemyAttack(w, w.enemies[1])
		taken = only(events, "Hit", "target", w.hero.id)[1].damage
		assert(taken > 200 and taken <= 300, "a small one is as it was: " .. taken)
	end
end)

check("Emerald Goliath: against a World Boss the cap grows as the fight goes on", function()
	local worlds = require(F.WorldBoss.WorldBossDefinitions)
	local rules = require(F.WorldBoss.WorldBossRules)
	local team = {}
	for slot, id in { "TitaniumGuyHero", "Trunk", "ArrowHero" } do
		table.insert(team, { id = id, slot = slot, level = 1, grade = 0, ascended = true })
	end
	for _, boss in worlds.BOSSES do
		local b = sim.new(team, Random.new(2026), 1, false, nil, rules.plan(boss, 30000, 1e15, 1e15))
		local hero
		for _, f in b.fighters do
			f.cooldown = 1000
			if f.defId == "TitaniumGuyHero" then
				hero = f
			end
		end
		local w = { b = b, hero = hero }
		advance(w, 3)
		local foe = b.world.boss
		foe.attack = 1e7
		-- (He'd grow on his own, and fall to the first hits.)
		hero.grown = nil
		local seen = {}
		for _, seconds in { 1, 12, 41, 61, 121 } do
			b.elapsed = seconds
			for _, f in b.fighters do
				if f.side == "Hero" then
					f.alive, f.hp, f.maxHp = true, 1e9, 1e9
					f.statuses.Shield = nil
					f.energy = 0
				end
			end
			hero.hp, hero.maxHp = 10000, 10000
			hero.statuses.Taunt = { value = 0, timer = 100, tick = 1 }
			foe.specialTimer, foe.cooldown = 1000, 0
			local hit
			for _ = 1, 150 do
				for _, e in sim.step(b, FRAME) do
					if e.kind == "Hit" and e.target == hero.id and e.source == foe.id then
						hit = hit or e
					end
				end
				if hit then
					break
				end
			end
			assert(hit, boss.id .. " hits him at " .. seconds .. " s")
			foe.cooldown = 1000
			table.insert(seen, hit.damage)
		end
		-- 8% of his max HP, and 1% more every 5 s.
		for i, want in { 800, 1000, 1600, 2000, 3200 } do
			assert(near(seen[i], want, 2), boss.id .. " hit " .. i .. ": " .. seen[i] .. ", not " .. want)
		end
	end
end)

check("N6: the lasting ultimates and passives work in a duel", function()
	local marks = {
		EzzkilStenHero = { { "SharedHit" }, {} },
		RedDynamoHero = { { "SwitchOff", "DynamoBlast" }, { "WheelPass" } },
		TitaniumGuyHero = { { "FlopLand" }, { "WallShove" } },
	}
	for id, both in marks do
		for i, names in both do
			local events = duelWithGone(id, i == 2, false, 16, true)
			for _, name in names do
				assert(#cues(events, name) > 0, id .. ": " .. name)
			end
			duelWithGone(id, i == 2, true, 16, true)
		end
	end
end)
check("N6: Grand Mimic can copy all six ultimates", function()
	local mimic = require(battle.Mimic)
	for _, id in N6 do
		for _, ascended in { false, true } do
			local copy = mimic.copy(stats.ultimateOf(id, ascended))
			assert(copy and copy.kind == "Mimic", id .. " copies")
			assert(copy.shape ~= "None" and copy.power > 0 and copy.power < 14, id .. ": " .. copy.power)
		end
	end
end)
-- Batch N7.
local N7 = { "CantoHero", "LivingBeamHero", "Sentri" }

-- The enemies standing now.
local function foesNow(w)
	local count = 0
	for _, f in w.b.fighters do
		count += if f.side == "Enemy" and f.alive then 1 else 0
	end
	return count
end

check("Canto: ten rings, each halves a hit on a hero and flies back into whoever dealt it", function()
	local w = setup("CantoHero", false)
	assert(#castOnly(w) == 0, "nothing at once")
	assert(#w.b.loans == 1 and w.b.loans[1].left == 10, "ten rings")
	fightBack(w, 100)
	local arrow = w.allies.ArrowHero
	bait(w, arrow)
	arrow.damageCut = 0
	for i = 1, 10 do
		local enemy = w.enemies[(i - 1) % 5 + 1]
		local events = enemyAttack(w, enemy)
		local hit = attackHits(events, enemy.id)
		assert(#hit == 1 and near(hit[1].damage, 50, 1), "half of 100: " .. hit[1].damage)
		local ring = cues(events, "LoanRing")
		assert(#ring == 1 and ring[1].count == 10 - i and ring[1].origin == enemy.id, "ring " .. i)
		assert(ring[1].target == arrow.id, "it was round the one who was hit")
		events = advance(w, 0.5)
		local back = own(w, events, "ultimate")
		assert(#back == 1 and back[1].target == enemy.id and near(back[1].damage, 0.6 * w.hero.attack), "0.6x back")
	end
	assert(#w.b.loans == 0, "all ten are used")
	local events = enemyAttack(w, w.enemies[1])
	assert(
		near(attackHits(events, w.enemies[1].id)[1].damage, 100, 2) and #cues(events, "LoanRing") == 0,
		"the whole hit"
	)
end)
check("Canto: the rings stay for the next waves, and leave with him", function()
	local w = setup("CantoHero", false)
	castOnly(w)
	nextWave(w)
	assert(#w.b.loans == 1 and w.b.loans[1].left == 10, "still there")
	-- A second cast fills them up again, no more than ten.
	w.b.loans[1].left = 4
	w.b.lab = { kind = "Hero", id = "CantoHero", dummies = 5, repeats = false }
	castOnly(w)
	assert(w.b.loans[1].left == 10, w.b.loans[1].left .. " rings")
	w.b.lab = nil
	w.hero.hp, w.hero.alive = 0, false
	local events = advance(w, 0.1)
	assert(#w.b.loans == 0 and #cues(events, "LoanOver") == 1, "gone with him")
end)
check("Canto: two of them in one raid each keep their own rings", function()
	local w = setup("CantoHero", false)
	castOnly(w)
	-- The other player's, which has one ring left.
	local arrow = w.allies.ArrowHero
	table.insert(w.b.loans, 1, { hero = arrow, left = 1, cut = 0.5, power = 0.6, back = {} })
	castOnly(w)
	assert(#w.b.loans == 2, "a cast fills up only its own")
	fightBack(w, 100)
	bait(w, arrow)
	local ring = cues(enemyAttack(w, w.enemies[1]), "LoanRing")
	assert(#ring == 1 and ring[1].source == arrow.id, "the first one's ring")
	local events = advance(w, 0.5)
	local over = cues(events, "LoanOver")
	assert(#over == 1 and over[1].source == arrow.id, "its last one is used")
	assert(#w.b.loans == 1 and w.b.loans[1].hero == w.hero and w.b.loans[1].left == 10, "his are all there")
	ring = cues(enemyAttack(w, w.enemies[2]), "LoanRing")
	assert(#ring == 1 and ring[1].source == w.hero.id, "now his")
end)
check("Canto: below half its HP an enemy bows, once, and is weaker until it falls", function()
	local w = setup("CantoHero", false)
	local enemy = w.enemies[2]
	enemy.hp = 0.5 * enemy.maxHp + 10
	sim.applyStatus(w.b, enemy.id, "Burn", 3, 0.5, w.allies.ArrowHero.id)
	local events = advance(w, 1.7)
	assert(#cues(events, "Bow") == 1 and cues(events, "Bow")[1].target == enemy.id, "it bows")
	assert(enemy.bowed and near(enemy.bowed, 0.15, 0.001), "15% weaker")
	assert(#only(events, "Stun", "id", enemy.id) == 2, "held, then free")
	assert(not enemy.statuses.Stun, "for 0.5 s")
	fightBack(w, 1000)
	local trunk = w.allies.Trunk
	bait(w, trunk)
	trunk.damageCut = 0
	local weak = attackHits(enemyAttack(w, enemy), enemy.id)[1].damage
	local whole = attackHits(enemyAttack(w, w.enemies[1]), w.enemies[1].id)[1].damage
	assert(near(weak / whole, 0.85, 0.01), weak .. " and " .. whole)
	sim.applyStatus(w.b, enemy.id, "Burn", 3, 0.5, w.allies.ArrowHero.id)
	assert(#cues(advance(w, 2), "Bow") == 0, "only once")
end)
check("Canto: a boss bows without being held", function()
	local w = setup("CantoHero", false)
	local boss = w.enemies[1]
	boss.defId = defWith(true)
	boss.specialTimer = 1
	boss.hp = 0.5 * boss.maxHp + 1
	sim.applyStatus(w.b, boss.id, "Burn", 3, 0.5, w.allies.ArrowHero.id)
	local events = advance(w, 1.05)
	assert(#cues(events, "Bow") == 1 and boss.bowed and not boss.statuses.Stun, "bows, isn't held")
	assert(#only(events, "Resist", "id", boss.id) == 1, "its special comes later instead")
end)
check("Tenfold Sovereign: five rings take, five give, then both hands", function()
	local w = setup("CantoHero", true)
	for _, f in w.b.fighters do
		if f.side == "Hero" then
			f.energy = 0
		end
	end
	local boss = w.enemies[5]
	boss.defId = defWith(false)
	boss.specialTimer = 2
	assert(#castOnly(w) == 0, "nothing at once")
	local first, seen, blasts = nil, {}, nil
	for i = 1, 90 do
		local before = boss.specialTimer
		local events = sim.step(w.b, FRAME)
		if #cues(events, "HandTake") > 0 then
			assert(#cues(events, "HandTake") == 5 and not seen.take, "five, once")
			seen.take = i
			for _, e in w.enemies do
				assert(e.statuses.Weaken and near(e.statuses.Weaken.value, 0.2, 0.001), "Weaken on " .. e.id)
			end
			assert(boss.specialTimer > before + 2.5, "its special comes later: " .. boss.specialTimer)
		end
		if #cues(events, "HandGive") > 0 then
			assert(#cues(events, "HandGive") == 3 and not seen.give, "three heroes, once")
			seen.give = i
			for _, f in { w.hero, w.allies.Trunk, w.allies.ArrowHero } do
				assert(f.statuses.Might and near(f.statuses.Might.value, 0.2, 0.001), "Might on " .. f.defId)
				assert(near(f.energy, if f == w.hero then 0 else 12, 0.01), f.defId .. " has " .. f.energy)
			end
		end
		local mine = own(w, events, "ultimate")
		if #mine > 0 then
			first = first or i
			blasts = powers(w, mine)
		end
	end
	assert(seen.take and seen.give and first and seen.take < seen.give and seen.give < first, "left, right, both")
	-- (With his own 20% Might.)
	assert(#blasts == 5 and countOf(blasts, 2.4 * 1.2) == 5, table.concat(blasts, " "))
end)
check("Tenfold Sovereign: what's still to come isn't lost with the wave", function()
	local w = setup("CantoHero", true)
	w.mortal = true
	castOnly(w)
	for _, f in w.b.fighters do
		if f.side == "Hero" then
			f.energy = 0
		end
	end
	local events = nextWave(w)
	assert(#cues(events, "HandGive") == 3, "the right hand gives at once")
	local mine = own(w, events, "ultimate")
	local there = foesNow(w)
	assert(#mine == there and there >= 2, "and the lance crosses the next wave: " .. #mine .. " of " .. there)
end)
check("Tenfold Sovereign: respects are paid to the hero with the least HP", function()
	local w = setup("CantoHero", true)
	local arrow = w.allies.ArrowHero
	arrow.hp = 100
	local enemy = w.enemies[2]
	enemy.hp = 0.5 * enemy.maxHp + 1
	sim.applyStatus(w.b, enemy.id, "Burn", 3, 0.5, w.allies.Trunk.id)
	local events = advance(w, 1.05)
	assert(#cues(events, "Bow") == 1 and #cues(events, "PayRespects") == 1, "it shows")
	assert(near(arrow.hp, 100 + 0.025 * arrow.maxHp, 1.5), "HP " .. arrow.hp)
end)

check("Living Beam: one beam, 19x, and it goes on while there's some left", function()
	local w = setup("LivingBeamHero", false)
	w.mortal = true
	-- Three it burns through, one it's spent on.
	for i, e in w.enemies do
		e.maxHp, e.hp = 1000000, (if i <= 3 then 4 else 1000) * w.hero.attack
	end
	-- (Without his passive, which makes him stronger with each one that falls.)
	w.hero.passive.focus = nil
	assert(#castOnly(w) == 0, "nothing at once")
	local events = advance(w, 2)
	local hits = own(w, events, "ultimate")
	local list = powers(w, hits)
	assert(#hits == 4, #hits .. " hits: " .. table.concat(list, " "))
	for i, h in hits do
		assert(h.target == w.enemies[i].id, "down the line")
		assert(near(list[i], if i <= 3 then 4 else 7, 0.05), i .. ": " .. list[i])
	end
	assert(#cues(events, "BeamOn") == 4, "each shows")
	assert(w.enemies[4].alive and not w.enemies[3].alive, "spent on the fourth")
end)
check("Living Beam: a lone enemy takes all 19x, and 48% more", function()
	local w = setup("LivingBeamHero", false, { dummies = 1 })
	castOnly(w)
	local list = powers(w, own(w, advance(w, 1), "ultimate"))
	assert(#list == 1 and near(list[1], 19 * 1.48, 0.1), table.concat(list, " "))
end)
check("Living Beam: the fewer enemies, the narrower his beam", function()
	for count, more in { 0.48, 0.36, 0.24, 0.12, 0 } do
		local w = setup("LivingBeamHero", false, { dummies = count })
		advance(w, 0.2)
		local list = powers(w, attacks(w, 0.6))
		assert(#list >= 1 and near(list[1], 1 + more, 0.02), count .. " enemies: " .. tostring(list[1]))
	end
	local w = setup("LivingBeamHero", false, { dummies = 1 })
	local events = advance(w, 0.5)
	assert(#cues(events, "Focus") == 1 and cues(events, "Focus")[1].count == 0, "it shows")
	assert(near(pass.damageScale(w.b, w.allies.Trunk, w.enemies[1], false), 1, 0.001), "only his own beam")
end)
check("Photon Wraith: a low wall, a high wall, then the grid", function()
	local w = setup("LivingBeamHero", true)
	assert(#castOnly(w) == 0, "nothing at once")
	local stages = {}
	for _ = 1, 90 do
		local events = sim.step(w.b, FRAME)
		local mine = own(w, events, "ultimate")
		if #mine > 0 then
			table.insert(stages, { hits = mine, dodges = cues(events, "RowMiss") })
		end
	end
	assert(#stages == 3, #stages .. " walls")
	local low, high, grid = stages[1], stages[2], stages[3]
	assert(#low.hits == 3 and countOf(powers(w, low.hits), 2) == 3 and #low.dodges == 2, "the low one")
	assert(#high.hits == 2 and countOf(powers(w, high.hits), 2) == 2 and #high.dodges == 3, "the high one")
	assert(low.hits[1].target == w.enemies[1].id and high.hits[1].target == w.enemies[2].id, "one, then the others")
	assert(low.dodges[1].count == 1 and high.dodges[1].count == 2, "jump, then duck")
	assert(#grid.hits == 5 and countOf(powers(w, grid.hits), 3.6) == 5 and #grid.dodges == 0, "nobody gets past it")
end)
check("Photon Wraith: the grid isn't lost with the wave", function()
	local w = setup("LivingBeamHero", true)
	w.mortal = true
	castOnly(w)
	local mine = own(w, nextWave(w), "ultimate")
	local there = foesNow(w)
	local power = 18 / there
	assert(#mine >= there and mine[#mine].damage >= 0.98 * power * w.hero.attack, #mine .. " hits on " .. there)
end)
check("Photon Wraith: the fewer enemies there are, the more of the grid each one gets", function()
	-- (Without his passive, which does the same to all his damage.)
	for count, power in { 18, 9, 6, 4.5, 3.6 } do
		local w = setup("LivingBeamHero", true, { dummies = count })
		w.hero.passive.focus = nil
		castOnly(w)
		local list = powers(w, own(w, advance(w, 3), "ultimate"))
		assert(#list == 2 * count and countOf(list, power) == count, count .. ": " .. table.concat(list, " "))
	end
end)
check("Photon Wraith: a crit splits onto the two nearest", function()
	local w = setup("LivingBeamHero", true)
	w.hero.critChance = 1
	w.hero.cooldown = 0
	local events = advance(w, 0.6)
	local shot, split = attackHits(events, w.hero.id), own(w, events, "passive")
	assert(#shot == 1 and shot[1].crit and #split == 2 and countOf(powers(w, split), 0.3) == 2, #split .. " more")
	for _, h in split do
		assert(h.target ~= shot[1].target, "two others")
	end
	assert(#cues(events, "Prism") == 2, "it shows")
	w = setup("LivingBeamHero", true)
	w.hero.cooldown = 0
	assert(#own(w, advance(w, 3), "passive") == 0, "not without a crit")
end)

check("Sentri: the sun climbs a step every 2 s, five at most, and burns the line at each", function()
	local w = setup("Sentri", false)
	local trunk = w.allies.Trunk
	assert(near(pass.damageScale(w.b, w.enemies[1], trunk, false), 1, 0.001), "none yet")
	local steps = {}
	for i = 1, 14 * 30 do
		local events = sim.step(w.b, FRAME)
		for _, c in cues(events, "SunStep") do
			table.insert(steps, { at = i * FRAME, count = c.count })
			local mine = own(w, events, "passive")
			assert(#mine == 5 and countOf(powers(w, mine), 0.2) == 5, table.concat(powers(w, mine), " "))
			local cut = 1 - pass.damageScale(w.b, w.enemies[1], trunk, false)
			assert(near(cut, 0.02 * c.count, 0.001), "2% a step: " .. cut)
		end
	end
	assert(#steps == 7, #steps .. " in 14 s")
	for i, step in steps do
		assert(near(step.at, 2 * i, 0.1) and step.count == math.min(5, i), i .. ": " .. step.count)
	end
	w.hero.alive = false
	assert(near(pass.damageScale(w.b, w.enemies[1], trunk, false), 1, 0.001), "not without him")
end)
check("Sentri: each wave it comes up again", function()
	local w = setup("Sentri", false)
	advance(w, 6.5)
	assert(w.hero.passive.sun.step == 3, "three steps")
	mortal(w)
	for _, e in w.enemies do
		e.hp = 1
		sim.applyStatus(w.b, e.id, "Burn", 3, 0.5, w.allies.ArrowHero.id)
	end
	local wave, down = w.b.wave, nil
	for _ = 1, 600 do
		local events = sim.step(w.b, FRAME)
		if w.b.wave > wave then
			down = cues(events, "SunStep")
			break
		end
	end
	assert(down and #down == 1 and down[1].count == 0 and w.hero.passive.sun.step == 0, "night again")
end)
check("Sentri: three dark seconds, then all of the sun at once", function()
	local w = setup("Sentri", false)
	assert(#castOnly(w) == 0, "nothing at once")
	for _, f in { w.hero, w.allies.Trunk, w.allies.ArrowHero } do
		local s = f.statuses
		assert(s.Guard and near(s.Guard.value, 0.3, 0.001) and near(s.Guard.timer, 3, 0.1), "Guard on " .. f.defId)
		assert(s.Reflect and near(s.Reflect.value, 1, 0.001) and near(s.Reflect.timer, 3, 0.1), "Reflect")
	end
	assert(w.hero.statuses.Taunt and near(w.hero.statuses.Taunt.timer, 3, 0.1), "he Taunts")
	fightBack(w, 100)
	w.hero.maxHp, w.hero.hp = 100000, 100000
	w.hero.damageCut = 0
	local events = enemyAttack(w, w.enemies[1])
	local taken = attackHits(events, w.enemies[1].id)[1].damage
	assert(near(taken, 70, 1), "30% less: " .. taken)
	local back = only(events, "Hit", "status", "Reflect")
	assert(#back == 1 and back[1].target == w.enemies[1].id and near(back[1].damage, taken, 1), "and back at it")
	local shadow = cues(events, "ShadowStrike")
	assert(#shadow == 1 and shadow[1].target == w.enemies[1].id, "his shadow does it")
	events = advance(w, 3)
	local mine = own(w, events, "ultimate")
	assert(#mine == 5 and countOf(powers(w, mine), 4.2) == 5, table.concat(powers(w, mine), " "))
	assert(#only(events, "DelayedBlast") == 1, "it shows")
	assert(w.hero.passive.sun.step == 5, "and it's noon")
end)
check("Sentri: if the wave ends in the dark, the sun comes back over the next one", function()
	local w = setup("Sentri", false)
	w.mortal = true
	castOnly(w)
	local events = nextWave(w)
	local mine = own(w, events, "ultimate")
	local there = foesNow(w)
	assert(#mine == there and there >= 2 and near(mine[1].damage, 4.2 * w.hero.attack), #mine .. " of " .. there)
	local noon = 0
	for _, c in cues(events, "SunStep") do
		noon = math.max(noon, c.count)
	end
	assert(noon == 5 and w.hero.passive.sun.step == 5, "it's noon there")
end)
check("Sentri: he doesn't ascend", function()
	-- (The save and the menus ask canAscend, so an ascended one never reaches the engine.)
	assert(heroes.Sentri.rarity == "Divine" and heroes.Sentri.ascendedUltimate == nil, "a Divine")
	assert(not stats.canAscend("Sentri"), "no ASCEND button")
	assert(stats.canAscend("CantoHero") and stats.canAscend("LivingBeamHero"), "the two Mythics do")
end)

check("N7: the lasting ultimates and passives work in a duel", function()
	local marks = {
		CantoHero = { { "LoanRing" }, { "HandTake", "HandGive" } },
		LivingBeamHero = { { "BeamOn" }, { "RowSweep" } },
		Sentri = { { "SunStep" }, { "SunStep" } },
	}
	for id, both in marks do
		for i, names in both do
			local events = duelWithGone(id, i == 2, false, 16, true)
			for _, name in names do
				assert(#cues(events, name) > 0, id .. ": " .. name)
			end
			duelWithGone(id, i == 2, true, 16, true)
		end
	end
end)
check("N7: a hero revived in a duel can bow again", function()
	local w = setup("CantoHero", false)
	local enemy = w.enemies[1]
	enemy.bowed = 0.15
	pass.fell(w.b, enemy, w.hero.id, {}, {}, false)
	assert(enemy.bowed == nil, "its ring is off")
end)
check("N7: Grand Mimic can copy all five ultimates", function()
	local mimic = require(battle.Mimic)
	for _, id in N7 do
		for _, ascended in if id == "Sentri" then { false } else { false, true } do
			local copy = mimic.copy(stats.ultimateOf(id, ascended))
			assert(copy and copy.kind == "Mimic", id .. " copies")
			assert(copy.shape ~= "None" and copy.power > 0 and copy.power < 25, id .. ": " .. copy.power)
		end
	end
end)
check("N2 to N7: real fights and duels run to the end", function()
	for _, case in
		{
			{ N2, false },
			{ N2, true },
			{ N3, false },
			{ N3, true },
			{ N4, false },
			{ N4, true },
			{ N5, false },
			{ N5, true },
			{ N6, false },
			{ N6, true },
			{ N7, false },
			{ N7, true },
		}
	do
		local ids, ascended = case[1], case[2]
		local team = {}
		for slot, id in ids do
			table.insert(team, { id = id, slot = slot, level = 40, grade = 0, ascended = ascended })
		end
		for _, wave in { 5, 12 } do
			local b = sim.new(team, Random.new(7), wave, false)
			for _ = 1, 40 * 30 do
				for _, f in b.fighters do
					if f.side == "Hero" and f.alive then
						f.energy = math.max(f.energy, 60)
						sim.requestUltimate(b, f.id)
					end
				end
				sim.step(b, FRAME)
			end
		end
		local duel = sim.duel(team, team, nil, nil, Random.new(3))
		for i = 1, 60 * 30 do
			sim.duelStep(duel, FRAME, i % 2 == 0)
		end
	end
end)

-- The next check in this playtest gets the real spread again.
config.DAMAGE_SPREAD = spread
table.insert(lines, string.format("%d checks, %d failed", #lines, failed))
return table.concat(lines, "\n")
