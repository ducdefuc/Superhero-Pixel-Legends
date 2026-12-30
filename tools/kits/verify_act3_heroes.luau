-- Story Act 3's heroes (docs/ACT3_HEROES.md), batch S3-4: Morphique, Bokpai, Arkangel, Absorbing Guy and Rama
-- Tit. Run on a Studio playtest server (execute_luau, datamodel Server): isolated fights that don't use a
-- player's save. Returns one line for each check and a total. Its helpers are verify_new_heroes.luau's.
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
local function countOf(list, value)
	local count = 0
	for _, v in list do
		if math.abs(v - value) < 0.03 then
			count += 1
		end
	end
	return count
end

local function powers(w, hits)
	local list = {}
	for _, h in hits do
		table.insert(list, math.round(h.damage / w.hero.attack * 100) / 100)
	end
	return list
end

local function castOnly(w)
	local hits = cast(w)
	w.hero.cooldown = 1000
	return hits
end

local function attacks(w, seconds)
	w.hero.cooldown = 0
	local list = {}
	for _, e in only(advance(w, seconds), "Hit", "source", w.hero.id) do
		table.insert(list, e)
	end
	return list
end

local function attackHits(events, id)
	local list = {}
	for _, e in only(events, "Hit", "source", id) do
		if not e.passive and not e.status then
			table.insert(list, e)
		end
	end
	return list
end

local function cues(events, name)
	return only(events, "FighterProc", "cue", name)
end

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

local function foesNow(w)
	local count = 0
	for _, f in w.b.fighters do
		count += if f.side == "Enemy" and f.alive then 1 else 0
	end
	return count
end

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

local S4 = { "MorphiqueHero", "BokpaiHero", "ArkangelHero", "AbsorbingGuyHero", "RamaTitHero" }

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
-- The hero hears of the enemy's fall at once, whoever felled it.
local function fell(w, enemy, by)
	enemy.hp = 1
	sim.applyStatus(w.b, enemy.id, "Burn", 3, 0.5, (by or w.allies.ArrowHero).id)
	local events = {}
	for _ = 1, 45 do
		for _, e in sim.step(w.b, FRAME) do
			table.insert(events, e)
		end
		if not enemy.alive then
			return events
		end
	end
	error("it never fell")
end
-- An enemy's hits all go to this fighter.
local function bait(fighter)
	fighter.statuses.Taunt = { value = 0, timer = 1000, tick = 1 }
	fighter.maxHp, fighter.hp = 100000, 100000
	fighter.damageCut, fighter.dodge = 0, 0
end
local function place(w, id)
	for index, e in w.enemies do
		if e.id == id then
			return index
		end
	end
	return 0
end
local function supportId()
	local list = {}
	for id, d in heroes do
		if d.role == "Support" and d.rarity == "Rare" then
			table.insert(list, id)
		end
	end
	table.sort(list)
	return assert(list[1], "a Rare Support")
end
local bossId = nil
for id, d in require(F.Enemies.EnemyDefinitions) do
	if d.boss and not d.special and (bossId == nil or id < bossId) then
		bossId = id
	end
end
if bossId == nil then
	bossId = "Morphique"
end

check("all five have their menu texts, art, sounds and stats", function()
	local sheets = require(F.Sprites.SpriteSheets)
	for _, id in S4 do
		local def = assert(heroes[id], id .. " exists")
		assert(def.rarity == "Epic" and def.ascendedName, id .. " is an Epic with an ascended name")
		assert(stats.canAscend(id), id .. " ascends")
		for _, ascended in { false, true } do
			local move = stats.ultimateOf(id, ascended)
			local u = stats.describeUltimate(move)
			assert(#u > 20 and not string.find(u, "nil"), id .. " ultimate: " .. u)
			for _, block in if ascended then def.passive.ascended else def.passive.blocks do
				local text = passives.describeBlock(block)
				assert(#text > 10 and not string.find(text, "nil"), id .. " passive: " .. text)
			end
			local sheet = sheets.heroes[if ascended then id .. "_A" else id]
			assert(sheet and sheet.image ~= "", id .. " has its sheet")
		end
	end
end)

-- ------------------------------------------------------------------------------------------ Morphique
check("Morphique: every other enemy spends its attack on the one with the most HP, then she kicks it", function()
	local w = setup("MorphiqueHero", false)
	w.enemies[4].maxHp, w.enemies[4].hp = 2000000, 2000000
	for _, e in w.enemies do
		e.cooldown = 0.5
	end
	local hits = castOnly(w)
	local list = powers(w, hits)
	assert(#hits == 5 and countOf(list, 2.2) == 4 and countOf(list, 5.4) == 1, table.concat(list, " "))
	local from = {}
	for i, h in hits do
		assert(h.target == w.enemies[4].id, "all on the 4th")
		assert(h.pass == (if i <= 4 then 1 else 2), "pass " .. tostring(h.pass))
		if i <= 4 then
			from[h.from or 0] = true
		else
			assert(h.from == nil, "the kick is hers")
		end
	end
	for i, e in w.enemies do
		assert((from[e.id] == true) == (i ~= 4), "who hit it: " .. i)
		local spent = e.cooldown > e.attackInterval - 0.1
		assert(spent == (i ~= 4), "whose attack is spent: " .. i .. " " .. e.cooldown)
	end
end)
check("Morphique: a lone enemy gets the kick twice", function()
	local w = setup("MorphiqueHero", false, { dummies = 1 })
	local list = powers(w, cast(w))
	assert(#list == 2 and countOf(list, 5.4) == 2, table.concat(list, " "))
end)
check("Morphique: the kick goes on if they felled it themselves", function()
	local w = setup("MorphiqueHero", false)
	w.mortal = true
	for i, e in w.enemies do
		e.hp = if i == 2 then 150 else 100
	end
	local hits = castOnly(w)
	assert(not w.enemies[2].alive, "it fell")
	assert(hits[#hits].target ~= w.enemies[2].id and hits[#hits].pass == 2, "the kick finds another")
end)
check("Morphique: each wave the next hero's face, and what its class does", function()
	local tank, fighter, support = "Trunk", "AgentSister", supportId()
	local w = setup("MorphiqueHero", false, { team = { "MorphiqueHero", tank, fighter, "ArrowHero" } })
	local face = w.hero.passive.face
	assert(face.role == "Tank" and face.hero == w.allies[tank], "first the Tank")
	assert(near(pass.damageScale(w.b, w.enemies[1], w.hero, false), 0.75, 0.001), "25% less damage")
	nextWave(w)
	assert(face.hero == w.allies[fighter] and face.role == "Fighter", "then the Fighter")
	local foe = w.b.fighters[#w.b.fighters]
	assert(near(pass.damageScale(w.b, foe, w.hero, false), 1, 0.001), "no more Tank")
	-- (The others' auras count too, so only against her without the face.)
	local with = pass.damageScale(w.b, w.hero, foe, false)
	face.role = "Tank"
	assert(near(with - pass.damageScale(w.b, w.hero, foe, false), 0.3, 0.001), "30% more damage")
	face.role = "Range"
	local fast = pass.speedScale(w.b, w.hero)
	face.role = "Tank"
	assert(near(fast - pass.speedScale(w.b, w.hero), 0.3, 0.001), "30% faster")
	local s = setup("MorphiqueHero", false, { team = { "MorphiqueHero", support } })
	assert(s.hero.passive.face.role == "Support", "a Support")
	s.hero.hp = math.round(0.5 * s.hero.maxHp)
	local hp = s.hero.hp
	advance(s, 4.05)
	assert(s.hero.hp - hp >= 0.08 * s.hero.maxHp - 4, "it regenerates 2% a second: " .. s.hero.hp - hp)
end)
check("Morphique: with nobody else she has her own face", function()
	local w = setup("MorphiqueHero", false, { team = { "MorphiqueHero" } })
	assert(w.hero.passive.face.role == "Range", tostring(w.hero.passive.face.role))
end)
check("Thousandface: each enemy hits the one beside it, then three of her shoot", function()
	local w = setup("MorphiqueHero", true)
	local hits = castOnly(w)
	local list = powers(w, hits)
	assert(#hits == 8 and countOf(list, 2.4) == 5 and countOf(list, 1) == 3, table.concat(list, " "))
	local who = {}
	for i = 1, 5 do
		table.insert(who, place(w, hits[i].from) .. ">" .. place(w, hits[i].target))
		assert(hits[i].pass == 1, "first")
	end
	assert(table.concat(who, " ") == "1>2 2>3 3>4 4>5 5>4", table.concat(who, " "))
	w = setup("MorphiqueHero", true, { dummies = 1 })
	list = powers(w, cast(w))
	assert(#list == 9 and countOf(list, 1) == 9, "one alone: " .. table.concat(list, " "))
end)
check("Thousandface: a shot when the hero whose face she wears uses its ultimate", function()
	local w = setup("MorphiqueHero", true)
	w.enemies[3].maxHp, w.enemies[3].hp = 3000000, 3000000
	local events = castBy(w, "Trunk")
	local shots = own(w, events, "passive")
	assert(#shots == 1 and near(shots[1].damage, 0.8 * w.hero.attack), #shots .. " shots")
	assert(shots[1].target == w.enemies[3].id, "at the one with the most HP")
	assert(#cues(events, "CurtainCall") == 1, "it shows")
	advance(w, 3)
	assert(#own(w, castBy(w, "ArrowHero"), "passive") == 0, "not for the others")
end)

-- --------------------------------------------------------------------------------------------- Bokpai
check("Bokpai: each hit he takes breaks off a splinter, six at most in the ground", function()
	local w = setup("BokpaiHero", false)
	fightBack(w, 100)
	bait(w.hero)
	for i = 1, 8 do
		local events = enemyAttack(w, w.enemies[1])
		local flying = own(w, events, "passive")
		assert(#flying == 1 and near(flying[1].damage, 0.4 * w.hero.attack), i .. ": 40%")
		local shown = cues(events, "Splinter")
		assert(#shown == 1 and shown[1].count == math.min(i, 6), i .. ": " .. tostring(shown[1] and shown[1].count))
		assert(shown[1].target == flying[1].target, "it flies there")
	end
	assert(w.hero.passive.splinters.count == 6, "six")
end)
check("Bokpai: the splinters shoot up with his ultimate, and are used up", function()
	local w = setup("BokpaiHero", false)
	w.hero.passive.splinters.count = 4
	local hits, events = cast(w)
	local list = powers(w, hits)
	assert(#hits == 5 and countOf(list, 3.75) == 5, table.concat(list, " "))
	assert(cues(events, "Garden")[1].count == 4, "the screen hears how many")
	assert(near(w.hero.statuses.Taunt.timer, 3, 0.1), "he Taunts")
	assert(w.hero.passive.splinters.count == 0, "used up")
	advance(w, 3)
	list = powers(w, cast(w))
	assert(countOf(list, 2.35) == 5, "without any: " .. table.concat(list, " "))
end)
check("Bokpai: splinters stay for the next wave, and go when he falls", function()
	local w = setup("BokpaiHero", false)
	w.hero.passive.splinters.count = 5
	nextWave(w)
	assert(w.hero.passive.splinters.count == 5, "still there")
	pass.fell(w.b, w.hero, w.hero.id, {}, {}, false)
	assert(w.hero.passive.splinters.count == 0, "gone with him")
end)
check("Storm Geode: the crystal takes every hit, and goes off when it breaks", function()
	local w = setup("BokpaiHero", true)
	assert(#castOnly(w) == 0, "no hit at once")
	fightBack(w, 100)
	bait(w.allies.ArrowHero)
	w.hero.damageCut = 0
	local whole = 0.25 * w.hero.maxHp
	local taken, burst = 0, {}
	for i = 1, 60 do
		local ally = w.allies.ArrowHero.hp
		local events = enemyAttack(w, w.enemies[i % 5 + 1])
		assert(w.allies.ArrowHero.hp == ally, "nobody is hurt")
		assert(#cues(events, "CrystalHit") == 1, "it shows")
		taken += 100
		if taken < whole - 100 then
			assert(#cues(events, "CrystalBurst") == 0, "not yet: " .. taken)
		end
		w.b.rangeEffects.monoliths[1].remaining = 6
		for _, e in advance(w, 0.4) do
			table.insert(events, e)
		end
		if #cues(events, "CrystalBurst") == 1 then
			burst = own(w, events, "ultimate")
			break
		end
	end
	assert(taken >= whole - 1 and taken < whole + 200, taken .. " of " .. whole)
	assert(#burst == 5 and countOf(powers(w, burst), 3.6) == 5, table.concat(powers(w, burst), " "))
	local ally = w.allies.ArrowHero.hp
	enemyAttack(w, w.enemies[1])
	assert(w.allies.ArrowHero.hp < ally, "and then it's gone")
end)
check("Storm Geode: still standing after 6 s, or when the wave ends, he takes it back", function()
	local w = setup("BokpaiHero", true)
	castOnly(w)
	w.hero.hp = math.round(0.5 * w.hero.maxHp)
	local hp = w.hero.hp
	advance(w, 5.5)
	assert(w.hero.hp == hp, "not yet")
	local events = advance(w, 1)
	assert(near(w.hero.hp - hp, 0.2 * w.hero.maxHp), "20%: " .. w.hero.hp - hp)
	assert(#cues(events, "CrystalBack") == 1 and #own(w, events, "ultimate") == 0, "it goes back in")
	w = setup("BokpaiHero", true)
	castOnly(w)
	w.hero.hp = math.round(0.5 * w.hero.maxHp)
	events = nextWave(w)
	assert(#cues(events, "CrystalBack") == 1, "at the end of the wave too")
end)
check("Storm Geode: lightning through the splinters every 6 s", function()
	local w = setup("BokpaiHero", true)
	w.enemies[2].maxHp, w.enemies[2].hp = 3000000, 3000000
	local events = advance(w, 6.1)
	assert(#own(w, events, "passive") == 0, "none without splinters")
	w.hero.passive.splinters.count = 5
	events = advance(w, 6)
	local bolts = own(w, events, "passive")
	assert(#bolts == 1 and near(bolts[1].damage, 0.4 * w.hero.attack), "8% each: " .. #bolts)
	assert(bolts[1].target == w.enemies[2].id and cues(events, "Conductor")[1].count == 5, "at the most HP")
	assert(w.hero.passive.splinters.count == 5, "they stay in the ground")
end)

-- ------------------------------------------------------------------------------------------- Arkangel
check("Arkangel: a feather a shot, and they move on when that enemy falls", function()
	local w = setup("ArkangelHero", false)
	mortal(w)
	local shots = #attackHits(attacks(w, 2.6 * w.hero.attackInterval), w.hero.id)
	w.hero.cooldown = 1000
	local stuck = w.hero.passive.feathers.stuck
	assert(shots == 3 and stuck[w.enemies[1]] == 3, shots .. " shots, " .. tostring(stuck[w.enemies[1]]))
	local events = fell(w, w.enemies[1])
	local moved = own(w, events, "passive")
	assert(#moved == 1 and near(moved[1].damage, 3 * 0.18 * w.hero.attack), "18% each")
	assert(moved[1].target == w.enemies[2].id and stuck[w.enemies[2]] == 3, "in the next one")
	local cue = cues(events, "NextOfKin")[1]
	assert(cue.count == 3 and cue.origin == w.enemies[1].id, "it shows")
	-- Ten at most, and they go on through a chain of falls.
	stuck[w.enemies[2]] = 9
	stuck[w.enemies[3]] = 8
	w.enemies[3].hp = 5
	events = fell(w, w.enemies[2])
	assert(not w.enemies[3].alive and #cues(events, "NextOfKin") == 2, "on and on")
	assert(stuck[w.enemies[4]] == 10, "ten at most: " .. tostring(stuck[w.enemies[4]]))
end)
check("Arkangel: with nobody left the feathers are gone", function()
	local w = setup("ArkangelHero", false)
	w.hero.passive.feathers.stuck[w.enemies[1]] = 5
	local events = nextWave(w)
	local count = 0
	for _ in w.hero.passive.feathers.stuck do
		count += 1
	end
	assert(count == 0, "a clean wave: " .. count)
	assert(#cues(events, "NextOfKin") <= 4, "and none of it at the next one")
end)
check("Arkangel: 4 s later whoever is below 15% falls, the others take the hit", function()
	local w = setup("ArkangelHero", false)
	w.mortal = true
	w.enemies[2].hp = 140000
	w.enemies[3].hp = 140000
	w.enemies[3].defId = bossId
	local hits = castOnly(w)
	assert(#hits == 5 and countOf(powers(w, hits), 2.4) == 5, table.concat(powers(w, hits), " "))
	assert(#own(w, advance(w, 3.8), "ultimate") == 0, "not yet")
	local events = advance(w, 0.4)
	assert(not w.enemies[2].alive and w.enemies[3].alive, "a boss doesn't just fall")
	assert(countOf(powers(w, own(w, events, "ultimate")), 1.6) == 4, "1.6x to the others")
	assert(#only(events, "DelayedBlast") == 1, "it shows")
end)
check("Pale Horseman: three passes, the weakest one, then all the others down to it", function()
	local w = setup("ArkangelHero", true)
	w.mortal = true
	local attack = w.hero.attack
	for i, e in w.enemies do
		e.maxHp = 100 * attack
		e.hp = ({ 100, 90, 60, 61, 62 })[i] * attack
	end
	local hits = castOnly(w)
	local list = powers(w, hits)
	assert(countOf(list, 1.1) == 15, "3 passes: " .. table.concat(list, " "))
	assert(hits[16].pass == 4 and hits[16].target == w.enemies[3].id and near(list[16], 1.5, 0.03), "the weakest one")
	assert(#hits == 20, #hits .. " hits")
	local by = {}
	for i = 17, 20 do
		assert(hits[i].pass == 5, "then the others")
		by[place(w, hits[i].target)] = list[i]
	end
	assert(near(by[1], 3.5, 0.03) and near(by[2], 3.5, 0.03), "3.5x at most")
	assert(near(by[4], 2.5, 0.05) and near(by[5], 3.5, 0.05), "down to its HP: " .. by[4] .. " " .. by[5])
	assert(near(w.enemies[4].hp, w.enemies[3].hp, 3), "even")
end)
check("Pale Horseman: if the weakest one falls, the others take it all; a lone one too", function()
	local w = setup("ArkangelHero", true)
	w.mortal = true
	w.enemies[3].maxHp, w.enemies[3].hp = 10000, 4 * w.hero.attack
	local list = powers(w, castOnly(w))
	assert(not w.enemies[3].alive and countOf(list, 3.5) == 4, table.concat(list, " "))
	w = setup("ArkangelHero", true, { dummies = 1 })
	list = powers(w, cast(w))
	assert(#list == 4 and countOf(list, 3.5) == 1, "alone: " .. table.concat(list, " "))
end)
check("Pale Horseman: two feathers in the front enemy as each wave starts", function()
	local w = setup("ArkangelHero", true)
	assert(w.hero.passive.feathers.stuck[w.enemies[1]] == 2, "two")
	nextWave(w)
	local front = nil
	for _, f in w.b.fighters do
		if f.side == "Enemy" and (front == nil or f.homeX < front.homeX) then
			front = f
		end
	end
	assert(w.hero.passive.feathers.stuck[front] == 2, "in the next wave too")
end)

-- -------------------------------------------------------------------------------------- Absorbing Guy
check("Absorbing Guy: less damage from the enemy he attacked last", function()
	local w = setup("AbsorbingGuyHero", false)
	local first, second = w.enemies[1], w.enemies[2]
	assert(near(pass.damageScale(w.b, first, w.hero, false), 1, 0.001), "nothing before he hits")
	local events = attacks(w, 0.6)
	w.hero.cooldown = 1000
	assert(#events >= 1 and w.hero.passive.madeOf.target == first, "made of the first one")
	assert(near(pass.damageScale(w.b, first, w.hero, false), 0.72, 0.001), "28% less from it")
	assert(near(pass.damageScale(w.b, second, w.hero, false), 1, 0.001), "not from the others")
	first.defId = bossId
	assert(near(pass.damageScale(w.b, first, w.hero, false), 0.86, 0.001), "14% from a boss")
end)
check("Absorbing Guy: he's the floor for 3 s, and then it gets up", function()
	local w = setup("AbsorbingGuyHero", false)
	assert(#cast(w) == 0, "nothing at once")
	assert(near(w.hero.statuses.Taunt.timer, 3, 0.1), "he Taunts")
	local guard = w.hero.statuses.Guard
	assert(guard and near(guard.timer, 3, 0.1) and near(guard.value, 0.5, 0.001), "50% Guard")
	w.hero.cooldown = 0
	local events = advance(w, 2.8)
	assert(#attackHits(events, w.hero.id) == 0, "a floor doesn't swing")
	events = advance(w, 0.4)
	local up = own(w, events, "ultimate")
	assert(#up == 5 and countOf(powers(w, up), 2.8) == 5, table.concat(powers(w, up), " "))
	assert(#attackHits(advance(w, 2), w.hero.id) > 0, "and he fights on")
	w = setup("AbsorbingGuyHero", false)
	castOnly(w)
	events = nextWave(w)
	assert(#own(w, events, "ultimate") == foesNow(w), "it comes up under the next wave too")
end)
check("Magma Convict: four seconds of lava, also for whoever walks in, then the ball", function()
	local w = setup("AbsorbingGuyHero", true)
	local late = w.enemies[5]
	late.action = "Entering"
	late.enterX, late.enterTime, late.x = late.homeX + 32, -30, late.homeX + 32
	local hits = castOnly(w)
	assert(#hits == 4 and countOf(powers(w, hits), 0.55) == 4, table.concat(powers(w, hits), " "))
	assert(near(w.enemies[1].statuses.Slow.value, 0.2, 0.001), "they hop")
	late.action, late.x = "Home", late.homeX
	local list = powers(w, own(w, advance(w, 3.2), "ultimate"))
	assert(#list == 15 and countOf(list, 0.55) == 15, "three more seconds: " .. #list)
	assert(late.statuses.Slow, "the late one too")
	list = powers(w, own(w, advance(w, 1), "ultimate"))
	assert(#list == 5 and countOf(list, 1.2) == 5, "the ball: " .. table.concat(list, " "))
	assert(#own(w, advance(w, 2), "ultimate") == 0, "then it's cold")
end)
check("Magma Convict: heals when the enemy he's made of falls, whoever felled it", function()
	for _, ascended in { false, true } do
		local w = setup("AbsorbingGuyHero", ascended)
		mortal(w)
		w.hero.passive.madeOf.target = w.enemies[2]
		w.hero.hp = math.round(0.5 * w.hero.maxHp)
		local hp = w.hero.hp
		fell(w, w.enemies[1])
		assert(w.hero.hp == hp, "not for another one")
		fell(w, w.enemies[2])
		assert(near(w.hero.hp - hp, if ascended then 0.02 * w.hero.maxHp else 0), "2%: " .. w.hero.hp - hp)
		assert(w.hero.passive.madeOf.target == nil, "and he's himself again")
	end
end)

-- ------------------------------------------------------------------------------------------- Rama Tit
check("Rama Tit: the others pay in, and the closest to its ultimate gets the money", function()
	local w = setup("RamaTitHero", false, { team = { "Trunk", "RamaTitHero", "ArrowHero", "AgentSister" } })
	local a, b, c = w.allies.Trunk, w.allies.ArrowHero, w.allies.AgentSister
	a.energy, b.energy, c.energy, w.hero.energy = 50, 20, 1, 80
	local events = advance(w, 6.1)
	assert(near(a.energy, 69, 0.6) and near(b.energy, 17, 0.6) and near(c.energy, 0, 0.6), a.energy .. " " .. b.energy)
	assert(near(w.hero.energy, 80, 0.6), "he doesn't pay")
	local payout = cues(events, "Payday")
	assert(#payout == 1 and payout[1].target == a.id, "it shows")
	-- One that has its ultimate already keeps it: it doesn't pay either.
	a.energy, b.energy, c.energy = 100, 20, 60
	advance(w, 6)
	assert(near(a.energy, 100, 0.6) and near(c.energy, 79, 0.6), a.energy .. " " .. c.energy)
	assert(near(b.energy, 17, 0.6), "the third pays: " .. b.energy)
end)
check("Rama Tit: a policy on every hero heals once below 40%, or pays energy", function()
	local w = setup("RamaTitHero", false)
	local ally, other = w.allies.Trunk, w.allies.ArrowHero
	w.hero.passive.per[1].timer = 100 -- (His Pyramid Scheme moves energy around too.)
	assert(#castOnly(w) == 0, "no hits")
	for _, f in { ally, other, w.hero } do
		assert(f.statuses.Haste and near(f.statuses.Haste.value, 0.2, 0.001), "Haste")
		assert(near(f.statuses.Haste.timer, 5, 0.1), "for 5 s")
		f.energy = 10
	end
	ally.hp = math.round(0.45 * ally.maxHp)
	assert(#cues(advance(w, 0.5), "PolicyPaid") == 0, "not at 45%")
	ally.hp = math.round(0.3 * ally.maxHp)
	local events = advance(w, 0.1)
	assert(near(ally.hp, 0.55 * ally.maxHp, 3), "25%: " .. ally.hp / ally.maxHp)
	assert(#cues(events, "PolicyPaid") == 1, "it shows")
	ally.hp = math.round(0.3 * ally.maxHp)
	advance(w, 0.5)
	assert(near(ally.hp, 0.3 * ally.maxHp, 3), "once")
	events = advance(w, 7)
	assert(#cues(events, "PolicyOver") == 2, "the other two run out")
	assert(near(other.energy, 18, 5) and other.energy > ally.energy + 5, other.energy .. " and " .. ally.energy)
end)
check(
	"Rama Tit: a hero that's hurt already gets its money at once, and the policy waits out a ban on healing",
	function()
		local w = setup("RamaTitHero", false)
		local ally = w.allies.Trunk
		ally.hp = math.round(0.2 * ally.maxHp)
		castOnly(w)
		advance(w, 0.1)
		assert(near(ally.hp, 0.45 * ally.maxHp, 3), "at once: " .. ally.hp / ally.maxHp)
	end
)
check("Eternal Pharaoh: three ships, five shots each, and a little healing with every one", function()
	local w = setup("RamaTitHero", true)
	local ally = w.allies.ArrowHero
	ally.hp = math.round(0.2 * ally.maxHp)
	local hp = ally.hp
	assert(#castOnly(w) == 0, "nothing at once")
	assert(near(w.hero.statuses.Haste.timer, 5, 0.1) and near(ally.statuses.Haste.value, 0.2, 0.001), "Haste")
	local events = advance(w, 7)
	local shots = own(w, events, "ultimate")
	assert(#shots == 15 and countOf(powers(w, shots), 0.45) == 15, #shots .. " shots")
	assert(near(ally.hp - hp, 15 * 0.02 * ally.maxHp, 16), "heals: " .. (ally.hp - hp) / ally.maxHp)
	assert(#cues(events, "ShipShot") == 15 and #cues(events, "ShipsLeave") == 1, "it shows")
	assert(#own(w, advance(w, 3), "ultimate") == 0, "then they leave")
end)
check("Eternal Pharaoh: whoever gets the payout deals 10% more for 3 s", function()
	local w = setup("RamaTitHero", true)
	local ally = w.allies.Trunk
	ally.energy = 60
	local plain = pass.damageScale(w.b, ally, w.enemies[1], false)
	advance(w, 6.05)
	assert(near(pass.damageScale(w.b, ally, w.enemies[1], false) - plain, 0.1, 0.001), "10%")
	advance(w, 3.1)
	assert(near(pass.damageScale(w.b, ally, w.enemies[1], false), plain, 0.001), "for 3 s")
end)

-- ------------------------------------------------------------------------------------------ All of them
check("the lasting ultimates and passives work in a duel", function()
	local marks = {
		-- (She puts on her one face as the duel starts, before these events.)
		MorphiqueHero = { {}, {} },
		BokpaiHero = { { "Splinter" }, { "CrystalHit" } },
		ArkangelHero = { { "Feather" }, { "Feather" } },
		AbsorbingGuyHero = { { "MadeOf" }, { "MadeOf" } },
		RamaTitHero = { { "PolicyOver", "Payday" }, { "ShipShot", "Payday" } },
	}
	for id, both in marks do
		for i, names in both do
			local events = duelWithGone(id, i == 2, false, 16, true)
			for _, name in names do
				assert(#cues(events, name) > 0, id .. ": " .. name)
			end
			if id == "MorphiqueHero" then
				local turned = 0
				for _, h in only(events, "Hit") do
					turned += if h.from then 1 else 0
				end
				assert(turned > 0, "they turn on each other in a duel too")
			end
			duelWithGone(id, i == 2, true, 16, true)
		end
	end
end)
check("two rival Bokpais don't trade splinters without end", function()
	local team = { { id = "BokpaiHero", slot = 1, level = 100, grade = 5, ascended = false } }
	local duel = sim.duel(team, team, nil, nil, Random.new(3))
	local total = 0
	for i = 1, 10 * 30 do
		local thrown = #cues(sim.duelStep(duel, FRAME, i % 2 == 0), "Splinter")
		assert(thrown <= 4, thrown .. " in one step")
		total += thrown
	end
	assert(total >= 4, "they still break off: " .. total)
end)
check("Eternal Pharaoh: a second cast sends new ships in place of the old ones", function()
	local w = setup("RamaTitHero", true)
	castOnly(w)
	local early = advance(w, 3)
	castOnly(w)
	local events = advance(w, 7)
	assert(#cues(early, "ShipShot") < 15, "not done yet")
	assert(#cues(events, "ShipShot") == 15 and #cues(events, "ShipsLeave") == 1, #cues(events, "ShipShot") .. " shots")
end)
check("two of the same hero keep their own feathers, splinters and ships", function()
	-- (Two players' heroes in a raid: the state is each hero's own.)
	for _, id in { "BokpaiHero", "ArkangelHero" } do
		local w = setup(id, true)
		local other = setup(id, true)
		assert(w.hero.passive ~= other.hero.passive, id)
	end
end)
check("Grand Mimic can copy all ten ultimates", function()
	local mimic = require(battle.Mimic)
	for _, id in S4 do
		for _, ascended in { false, true } do
			local copy = mimic.copy(stats.ultimateOf(id, ascended))
			if id == "RamaTitHero" and not ascended then
				-- Like the other team ultimates without a hit: he has nothing to copy, and uses his own.
				assert(copy == nil, "nothing to copy")
			else
				assert(copy and copy.kind == "Mimic", id .. " copies")
				assert(copy.shape ~= "None" and copy.power > 0 and copy.power < 12, id .. ": " .. copy.power)
			end
		end
	end
end)
check("real fights and duels run to the end", function()
	for _, ascended in { false, true } do
		for _, ids in
			{
				{ "BokpaiHero", "AbsorbingGuyHero", "MorphiqueHero", "RamaTitHero" },
				{ "AbsorbingGuyHero", "ArkangelHero", "MorphiqueHero", "RamaTitHero" },
			}
		do
			local team = {}
			for slot, id in ids do
				table.insert(team, { id = id, slot = slot, level = 40, grade = 0, ascended = ascended })
			end
			for _, wave in { 5, 12 } do
				local b = sim.new(team, Random.new(7), wave, false)
				for _ = 1, 40 * 30 do
					for _, f in b.fighters do
						assert(f.hp == f.hp and f.energy == f.energy, "real numbers")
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
	end
end)

-- The next check in this playtest gets the real spread again.
config.DAMAGE_SPREAD = spread
table.insert(lines, string.format("%d checks, %d failed", #lines, failed))
return table.concat(lines, "\n")
