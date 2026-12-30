-- Story Act 3's heroes (docs/ACT3_HEROES.md), batches S3-5 and S3-6: the six Legendaries and five Mythics. Run on
-- a Studio playtest server (execute_luau, datamodel Server): isolated fights that don't use a player's save.
-- Returns one line for each check and a total. Its helpers are verify_act3_heroes.luau's.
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
		-- (The most it can have too: the fifth wave's boss heals them by a share of that.)
		e.maxHp, e.hp = 1, 1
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

local S5 = {
	BladetoothHero = "Legendary",
	BBombHero = "Legendary",
	WonderSkrollLieutenantHero = "Legendary",
	AberrantCroHero = "Legendary",
	TyranHero = "Legendary",
	RedCenturiHero = "Legendary",
	WonderSkrollHero = "Mythic",
	AbomHero = "Mythic",
	RedAngryHeroHero = "Mythic",
	ExudosHero = "Mythic",
	MoleGuyGagintoHero = "Mythic",
}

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
local bossId = nil
for id, d in require(F.Enemies.EnemyDefinitions) do
	if d.boss and not d.special and (bossId == nil or id < bossId) then
		bossId = id
	end
end
if bossId == nil then
	bossId = "Morphique"
end

check("all eleven have their menu texts, art, sounds and stats", function()
	local sheets = require(F.Sprites.SpriteSheets)
	for id, rarity in S5 do
		local def = assert(heroes[id], id .. " exists")
		assert(def.rarity == rarity and def.ascendedName, id .. " is " .. rarity .. " with an ascended name")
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

-- What `fighter`'s damage on `target` is multiplied by, and what `target` takes from `fighter`.
local function deals(w, fighter, target)
	return pass.damageScale(w.b, fighter, target, false)
end
-- Every hit of `list` at this power, and on this many enemies.
local function expect(w, hits, power, count, what)
	local list = powers(w, hits)
	assert(#hits == count and countOf(list, power) == count, `{what}: {#hits} hits, {table.concat(list, " ")}`)
end

-- ----------------------------------------------------------------------------------------- Bladetooth
check("Bladetooth: through the line, gone for 2.5 s, and back from behind", function()
	local w = setup("BladetoothHero", false)
	expect(w, castOnly(w), 2.8, 5, "the first time")
	assert(w.hero.sanctuary, "nobody can reach him")
	fightBack(w, 100)
	for i = 1, 3 do
		local hp = w.hero.hp
		enemyAttack(w, w.enemies[i])
		assert(w.hero.hp == hp, "they go for the others")
		w.hero.sanctuary.remaining = 2
	end
	w = setup("BladetoothHero", false)
	castOnly(w)
	assert(#own(w, advance(w, 2.35), "ultimate") == 0, "not yet")
	local events = advance(w, 0.3)
	expect(w, own(w, events, "ultimate"), 2.6, 5, "the second time")
	assert(w.hero.sanctuary == nil and #only(events, "DelayedBlast") == 1, "and he's back")
	-- The wave ends first: he's there again, and it doesn't land on the next one.
	w = setup("BladetoothHero", false)
	castOnly(w)
	events = nextWave(w)
	assert(w.hero.sanctuary == nil and #own(w, events, "ultimate") == 0, "a new wave")
end)
check("Bladetooth: an enemy below 30% feeds him", function()
	local w = setup("BladetoothHero", false)
	w.hero.hp = math.round(0.5 * w.hero.maxHp)
	local hp = w.hero.hp
	attacks(w, 0.6)
	w.hero.cooldown = 1000
	assert(w.hero.hp == hp, "not above 30%")
	advance(w, 0.5)
	w.enemies[1].hp = 250000
	w.hero.energy = 0
	local shots = attackHits(attacks(w, 0.6), w.hero.id)
	w.hero.cooldown = 1000
	assert(#shots == 1 and near(w.hero.hp - hp, 0.03 * w.hero.maxHp), "3%: " .. w.hero.hp - hp)
	assert(w.hero.energy >= 5, "5 energy: " .. w.hero.energy)
end)
check("Savage Maneater: nine pounces on the weakest, and he can't fall for 5 s", function()
	local w = setup("BladetoothHero", true)
	w.enemies[4].hp = 500000
	local hits = castOnly(w)
	expect(w, hits, 1.75, 9, "nine")
	for _, h in hits do
		assert(h.target == w.enemies[4].id, "the one with the least HP")
	end
	assert(near(w.hero.statuses.Undying.timer, 5, 0.1), "Undying")
end)
check("Savage Maneater: each enemy that falls to him makes him 25% faster for 3 s", function()
	local w = setup("BladetoothHero", true)
	mortal(w)
	local plain = pass.speedScale(w.b, w.hero)
	fell(w, w.enemies[2])
	assert(near(pass.speedScale(w.b, w.hero), plain, 0.001), "not for the others' kills")
	fell(w, w.enemies[1], w.hero)
	assert(near(pass.speedScale(w.b, w.hero) - plain, 0.25, 0.001), "25%")
	advance(w, 3.1)
	assert(near(pass.speedScale(w.b, w.hero), plain, 0.001), "for 3 s")
end)

-- --------------------------------------------------------------------------------------------- B-Bomb
check("B-Bomb: a strike, and then the spare", function()
	local w = setup("BBombHero", false)
	local hits = castOnly(w)
	local list = powers(w, hits)
	assert(#hits == 10 and countOf(list, 3) == 5 and countOf(list, 2.2) == 5, table.concat(list, " "))
	assert(near(w.hero.statuses.Taunt.timer, 2, 0.1), "he Taunts")
end)
check("B-Bomb: takes the hits meant for a hero below 40%, and 30% less from them", function()
	local w = setup("BBombHero", false)
	fightBack(w, 100)
	local ally = w.allies.ArrowHero
	bait(ally)
	w.hero.damageCut, w.hero.dodge = 0, 0
	w.hero.maxHp, w.hero.hp = 100000, 100000
	enemyAttack(w, w.enemies[1])
	assert(ally.shelter == nil and ally.hp < 100000, "not above 40%")
	ally.hp = 39000
	local events = enemyAttack(w, w.enemies[1])
	assert(ally.shelter and #cues(events, "Shelter") == 1, "he curls up around it")
	local mine, its = w.hero.hp, ally.hp
	events = enemyAttack(w, w.enemies[2])
	assert(ally.hp == its and near(mine - w.hero.hp, 70), "70 of 100: " .. mine - w.hero.hp)
	assert(#cues(events, "Sheltered") == 1, "it shows")
	ally.shelter.remaining = 0.05
	events = advance(w, 0.1)
	assert(ally.shelter == nil and #cues(events, "ShelterOver") == 1, "4 s, then it's over")
	enemyAttack(w, w.enemies[2])
	assert(ally.hp < its and ally.shelter == nil, "not again at once")
	w.b.elapsed += 8
	enemyAttack(w, w.enemies[2])
	assert(ally.shelter ~= nil and near(ally.shelter.remaining, 4, 0.2), "again after 8 s")
	-- He's gone: nobody is covered any more.
	w.hero.alive = false
	its = ally.hp
	enemyAttack(w, w.enemies[3])
	assert(ally.hp < its, "not without him")
end)
check("Cobalt Meltdown: he holds it in for 3 s, and every hit he takes makes it bigger", function()
	local w = setup("BBombHero", true)
	assert(#castOnly(w) == 0, "nothing at once")
	assert(near(w.hero.statuses.Taunt.timer, 3, 0.1), "he Taunts")
	expect(w, own(w, advance(w, 3.1), "ultimate"), 4.3, 5, "without a hit")
	for _, taken in { 3, 8 } do
		w = setup("BBombHero", true)
		castOnly(w)
		fightBack(w, 1)
		w.hero.maxHp, w.hero.hp, w.hero.dodge = 100000, 100000, 0
		for i = 1, taken do
			for _, blast in w.b.blasts do
				blast.timer = 3
			end
			enemyAttack(w, w.enemies[i % 5 + 1])
		end
		for _, e in w.enemies do
			e.cooldown = 1000
		end
		expect(w, own(w, advance(w, 3.1), "ultimate"), 4.3 + math.min(2.1, taken * 0.35), 5, taken .. " hits taken")
	end
	w = setup("BBombHero", true)
	castOnly(w)
	local events = nextWave(w)
	assert(#own(w, events, "ultimate") == foesNow(w), "the wave ends first: it lands on the next one")
end)
check("Cobalt Meltdown: the hero he covers also heals 4%", function()
	local w = setup("BBombHero", true)
	fightBack(w, 100)
	local ally = w.allies.ArrowHero
	bait(ally)
	ally.hp = 39000
	enemyAttack(w, w.enemies[1])
	assert(near(ally.hp, 39000 - 100 + 4000, 5), "4%: " .. ally.hp)
end)

-- --------------------------------------------------------------------------- Wonder Skroll Lieutenant
check("Lieutenant: one knock, their armor breaks, and everybody's next 2 attacks deal 50% more", function()
	local w = setup("WonderSkrollLieutenantHero", false)
	expect(w, castOnly(w), 1.7, 5, "the knock")
	for _, e in w.enemies do
		assert(near(e.statuses.ArmorBreak.value, 0.2, 0.001) and near(e.statuses.ArmorBreak.timer, 6, 0.1), "20%")
	end
	for _, f in { w.hero, w.allies.Trunk, w.allies.ArrowHero } do
		local scales = {}
		for i = 1, 3 do
			scales[i] = pass.beforeAttack(w.b, f, w.enemies[1])
		end
		assert(near(scales[1] - scales[3], 0.5, 0.001) and near(scales[2] - scales[3], 0.5, 0.001), f.defId)
	end
end)
check("Lieutenant: whoever fells an enemy is promoted, three times at most, until the wave ends", function()
	local w = setup("WonderSkrollLieutenantHero", false)
	mortal(w)
	local ally, foe = w.allies.ArrowHero, w.enemies[5]
	local plain = deals(w, ally, foe)
	for i = 1, 4 do
		local events = fell(w, w.enemies[i], ally)
		assert(
			near(deals(w, ally, foe) - plain, 0.11 * math.min(i, 3), 0.001),
			i .. ": " .. deals(w, ally, foe) - plain
		)
		local shown = cues(events, "Promoted")
		assert(#shown == (if i <= 3 then 1 else 0), "it shows")
		assert(i > 3 or (shown[1].target == ally.id and shown[1].count == i), "its rank")
	end
	nextWave(w)
	assert(near(deals(w, ally, w.b.fighters[#w.b.fighters]), plain, 0.001), "a new wave, no rank")
end)
check("Skroll Field Marshal: 21 fists, and 20% more damage for 7 s; a promotion comes with 2 energy", function()
	local w = setup("WonderSkrollLieutenantHero", true)
	expect(w, castOnly(w), 0.5, 21, "fists")
	for _, f in { w.hero, w.allies.Trunk, w.allies.ArrowHero } do
		assert(near(f.statuses.Might.value, 0.2, 0.001) and near(f.statuses.Might.timer, 7, 0.1), "Might")
	end
	mortal(w)
	local ally = w.allies.ArrowHero
	ally.energy = 10
	fell(w, w.enemies[1], ally)
	assert(near(ally.energy, 12, 0.6), "2 energy: " .. ally.energy)
end)

-- --------------------------------------------------------------------------------------- Aberrant Cro
check("Cro: ties every enemy to all the others for 4 s", function()
	local w = setup("AberrantCroHero", false)
	expect(w, castOnly(w), 2.9, 5, "the hug")
	local function shared()
		local before = {}
		for i, e in w.enemies do
			before[i] = e.hp
		end
		w.allies.ArrowHero.cooldown = 0
		local events = advance(w, 0.5)
		w.allies.ArrowHero.cooldown = 1000
		local lost = {}
		for i, e in w.enemies do
			lost[i] = before[i] - e.hp
		end
		return lost, events
	end
	-- (An idle ally doesn't attack in the lab.)
	mortal(w)
	local lost, events = shared()
	assert(lost[1] > 0, "it was hit")
	for i = 2, 5 do
		assert(near(lost[i], 0.15 * lost[1], 1), i .. ": " .. lost[i] .. " of " .. lost[1])
	end
	assert(#cues(events, "Hugged") == 4, "it shows")
	advance(w, 4)
	lost = shared()
	assert(lost[1] > 0 and lost[2] == 0, "not after 4 s")
end)
check("Cro: grows something new each wave, two of each at most", function()
	for _, ascended in { false, true } do
		local w = setup("AberrantCroHero", ascended)
		for _, f in { w.hero, w.allies.Trunk, w.allies.ArrowHero } do
			-- (The fifth wave's boss doesn't get to fell them.)
			f.maxHp, f.hp = 1000000, 1000000
		end
		local function grown()
			local total, most = 0, 0
			for _, value in w.hero.passive.stacks do
				local count = math.round(math.abs(value) / 0.07)
				total += count
				most = math.max(most, count)
			end
			return total, most
		end
		local first = if ascended then 3 else 1
		assert(grown() == first, "in the first wave: " .. grown())
		for wave = 2, 8 do
			local events = nextWave(w)
			local total, most = grown()
			assert(total == math.min(6, first - 1 + wave) and most <= 2, wave .. ": " .. total .. ", " .. most)
			local named = 0
			for _, e in only(events, "Passive", "id", w.hero.id) do
				named += if e.text then 1 else 0
			end
			assert(named == (if first - 1 + wave <= 6 then 1 else 0), "the screen says it: " .. named)
			-- (Only this wave's enemies are the next ones to fall.)
			w.enemies = {}
			for _, f in w.b.fighters do
				if f.side == "Enemy" and f.alive then
					table.insert(w.enemies, f)
				end
			end
		end
	end
end)
check("Perfect Organism: its heart beats three times and comes home", function()
	local w = setup("AberrantCroHero", true)
	w.hero.hp = math.round(0.5 * w.hero.maxHp)
	local hp = w.hero.hp
	local hits = castOnly(w)
	local list = powers(w, hits)
	assert(#hits == 15, #hits .. " hits")
	-- (Claws are one of the things it can start with: 7% more damage each.)
	local claws = deals(w, w.hero, w.enemies[1])
	for i, times in { 1.2, 1.7, 2.5 } do
		local power = times * claws
		assert(countOf(list, power) == 5 and hits[5 * i].pass == i, "beat " .. i .. ": " .. table.concat(list, " "))
	end
	assert(near(w.hero.hp - hp, 0.15 * w.hero.maxHp), "15%")
end)

-- ---------------------------------------------------------------------------------------------- Tyran
check("Tyran: the ground gives way under them", function()
	local w = setup("TyranHero", false)
	expect(w, castOnly(w), 1.8, 5, "the hole")
	for _, e in w.enemies do
		assert(near(e.statuses.Stun.timer, 1, 0.1), "1 s")
		assert(near(e.statuses.Slow.value, 0.2, 0.001) and near(e.statuses.Slow.timer, 4, 0.1), "Slow")
	end
end)
check("Tyran: 0.6% a second for every hero, and what it doesn't need becomes a Shield up to 8%", function()
	local w = setup("TyranHero", false)
	local hurt, whole = w.allies.Trunk, w.allies.ArrowHero
	hurt.hp = math.round(0.5 * hurt.maxHp)
	local hp = hurt.hp
	advance(w, 3.05)
	assert(near(hurt.hp - hp, 3 * 0.006 * hurt.maxHp, 3), "it heals: " .. (hurt.hp - hp) / hurt.maxHp)
	assert(hurt.statuses.Shield == nil, "no Shield while it's hurt")
	assert(near(whole.statuses.Shield.value, 3 * 0.006 * whole.maxHp, 3), "a Shield for the others")
	advance(w, 20)
	assert(near(whole.statuses.Shield.value, 0.08 * whole.maxHp, 2), "8%: " .. whole.statuses.Shield.value)
	-- Somebody else's bigger Shield stays as it is.
	whole.statuses.Shield.value, whole.statuses.Shield.timer = 0.2 * whole.maxHp, 3
	advance(w, 2)
	assert(near(whole.statuses.Shield.timer, 1, 0.1), "and isn't kept up: " .. whole.statuses.Shield.timer)
end)
check("Evergreen Caesar: geysers, and a rain that heals 14% or shields", function()
	local w = setup("TyranHero", true)
	local hurt, whole, scratched = w.allies.Trunk, w.allies.ArrowHero, w.hero
	hurt.hp = math.round(0.5 * hurt.maxHp)
	scratched.hp = math.round(0.9 * scratched.maxHp)
	for _, f in { hurt, whole, scratched } do
		f.statuses.Shield = nil
	end
	local hp = hurt.hp
	expect(w, castOnly(w), 2.4, 5, "the geysers")
	assert(near(hurt.hp - hp, 0.14 * hurt.maxHp, 0.012 * hurt.maxHp), "14%: " .. (hurt.hp - hp) / hurt.maxHp)
	assert(hurt.statuses.Shield == nil, "it needed all of it")
	assert(near(whole.statuses.Shield.value, 0.14 * whole.maxHp, 3), "all of it a Shield")
	assert(scratched.hp == scratched.maxHp, "he's whole again")
	assert(near(scratched.statuses.Shield.value, 0.04 * scratched.maxHp, 0.02 * scratched.maxHp), "and 4% is left")
	for _, f in { hurt, whole, scratched } do
		assert(near(f.statuses.Haste.value, 0.15, 0.001) and near(f.statuses.Haste.timer, 5, 0.1), "Haste")
	end
end)
check("Evergreen Caesar: takes a debuff off the hero with the least HP every 8 s", function()
	local w = setup("TyranHero", true)
	local ally = w.allies.Trunk
	ally.hp = math.round(0.3 * ally.maxHp)
	for _, effect in { "Slow", "Weaken" } do
		sim.applyStatus(w.b, ally.id, effect, 100, 0.2, w.enemies[1].id)
	end
	local function debuffs()
		return (if ally.statuses.Slow then 1 else 0) + (if ally.statuses.Weaken then 1 else 0)
	end
	advance(w, 7.5)
	assert(debuffs() == 2, "not yet")
	advance(w, 0.6)
	assert(debuffs() == 1, "one of them")
end)

-- ---------------------------------------------------------------------------------------- Red Centuri
check("Red Centuri: the attacks they were about to make start over", function()
	local w = setup("RedCenturiHero", false)
	for i, e in w.enemies do
		e.cooldown = 0.2
		if i == 2 then
			e.action, e.target = "Dashing", w.hero
		end
	end
	-- (The one he has named takes 9% more.)
	local list = powers(w, castOnly(w))
	assert(#list == 5 and countOf(list, 3.2) == 4, "the arrows: " .. table.concat(list, " "))
	for i, e in w.enemies do
		assert(e.cooldown > e.attackInterval - 0.1, i .. ": " .. e.cooldown)
	end
	assert(w.enemies[2].action ~= "Dashing", "and the one on its way turns back")
end)
check("Red Centuri: names the weakest, goes after it, and was right when it falls", function()
	for _, ascended in { false, true } do
		local w = setup("RedCenturiHero", ascended)
		w.enemies[3].hp = 500000
		local ally = w.allies.ArrowHero
		mortal(w)
		w.hero.passive.spoiler.target = nil
		local events = advance(w, 0.1)
		assert(w.hero.passive.spoiler.target == w.enemies[3] and #cues(events, "Spoiler") == 1, "that one")
		assert(near(deals(w, ally, w.enemies[3]) - deals(w, ally, w.enemies[2]), 0.09, 0.001), "9% more from everyone")
		w.enemies[4].hp = 400000
		advance(w, 0.2)
		assert(w.hero.passive.spoiler.target == w.enemies[3], "until it falls")
		local shots = attackHits(attacks(w, 0.2), w.hero.id)
		w.hero.cooldown = 1000
		assert(#shots == 1 and shots[1].target == w.enemies[3].id, "he goes after it")
		events = fell(w, w.enemies[3], ally)
		assert(#cues(events, "SpoilerRight") == 1, "he was right")
		advance(w, 0.1)
		assert(w.hero.passive.spoiler.target == w.enemies[4], "the next one")
		local first = pass.beforeAttack(w.b, w.hero, w.enemies[4])
		assert(near(first - pass.beforeAttack(w.b, w.hero, w.enemies[4]), 0.4, 0.001), "40% once")
		-- (Not Arrow: ascended, its own passive changes from attack to attack.)
		local other = w.allies.Trunk
		first = pass.beforeAttack(w.b, other, w.enemies[4])
		local more = first - pass.beforeAttack(w.b, other, w.enemies[4])
		assert(near(more, if ascended then 0.12 else 0, 0.001), "the others: " .. more)
	end
end)
check("Zero-Hour Centurion: the hand goes round three times, then the time stops", function()
	local w = setup("RedCenturiHero", true)
	local hits = castOnly(w)
	-- (The named one takes 9% more.)
	assert(#hits == 15 and countOf(powers(w, hits), 1.25) == 12, table.concat(powers(w, hits), " "))
	for _, e in w.enemies do
		assert(e.statuses.TimeStop and near(e.statuses.TimeStop.timer, 1, 0.1), "1 s")
	end
end)

-- -------------------------------------------------------------------------------------- Wonder Skroll
check("Wonder Skroll: a fist from each side, and they're flat", function()
	local w = setup("WonderSkrollHero", false)
	expect(w, castOnly(w), 2.5, 10, "both fists")
	for _, e in w.enemies do
		assert(near(e.statuses.Flattened.value, 0.15, 0.001) and near(e.statuses.Flattened.timer, 3, 0.1), "15%")
	end
end)
check("Wonder Skroll: rock for one enemy, fire for more, a force field below half his HP", function()
	for _, ascended in { false, true } do
		local w = setup("WonderSkrollHero", ascended)
		local events = attacks(w, 0.6)
		w.hero.cooldown = 1000
		local fires = 0
		for _, h in events do
			fires += if h.passive and near(h.damage, 0.2 * w.hero.attack) then 1 else 0
		end
		assert(fires == 4, "fire on the four others: " .. fires)
		assert(near(deals(w, w.hero, w.enemies[1]), 1, 0.001), "no rock yet")
		assert(near(deals(w, w.enemies[1], w.hero), 1, 0.001), "no field yet")
		w.hero.hp = math.round(0.49 * w.hero.maxHp)
		local shown = cues(advance(w, 0.05), "Tool")
		assert(shown[1] and shown[1].count == 3, "the field shows")
		assert(near(deals(w, w.enemies[1], w.hero), if ascended then 1 else 0.7, 0.001), "30% less")
		-- (Ascended he healed over the half at once: the change of tools itself.)
		w.hero.hp = w.hero.maxHp
		advance(w, 0.1)
		w = setup("WonderSkrollHero", ascended, { dummies = 1 })
		assert(near(deals(w, w.hero, w.enemies[1]), 1.45, 0.001), "45% more on the last one")
	end
end)
check("Fourfold Emperor: arm, fire, and the rock twice; 1.5% for every change of tools", function()
	local w = setup("WonderSkrollHero", true)
	local list = powers(w, castOnly(w))
	assert(#list == 20 and countOf(list, 1.3) == 5 and countOf(list, 1.5) == 5, table.concat(list, " "))
	assert(countOf(list, 2.6) == 10, "2.6x twice")
	advance(w, 0.1)
	w.hero.hp = math.round(0.3 * w.hero.maxHp)
	local hp = w.hero.hp
	advance(w, 0.5)
	assert(near(w.hero.hp - hp, 0.015 * w.hero.maxHp), "once: " .. (w.hero.hp - hp) / w.hero.maxHp)
end)

-- ----------------------------------------------------------------------------------------------- Abom
check("Abom: six blows in 3 s, and one more for each hit he takes", function()
	local w = setup("AbomHero", false)
	assert(#castOnly(w) == 0, "nothing at once")
	assert(near(w.hero.statuses.Taunt.timer, 3, 0.1), "he Taunts")
	w.hero.cooldown = 0
	local events = advance(w, 3.1)
	expect(w, own(w, events, "ultimate"), 0.75, 30, "six blows")
	assert(#cues(events, "Tantrum") == 6 and #cues(events, "TantrumOver") == 1, "it shows")
	local others, over = 0, false
	for _, e in events do
		over = over or (e.kind == "FighterProc" and e.cue == "TantrumOver")
		others += if e.kind == "Hit" and e.source == w.hero.id and not e.ultimate and not over then 1 else 0
	end
	assert(others == 0, "he doesn't also attack")
	for _, taken in { 2, 6 } do
		w = setup("AbomHero", false)
		castOnly(w)
		fightBack(w, 1)
		w.hero.dodge = 0
		events = {}
		w.b.rangeEffects.tantrums[1].timer = 100
		for i = 1, taken do
			for _, e in enemyAttack(w, w.enemies[i % 5 + 1]) do
				table.insert(events, e)
			end
		end
		for _, e in w.enemies do
			e.cooldown = 1000
		end
		w.b.rangeEffects.tantrums[1].timer = 0.1
		for _, e in advance(w, 6) do
			table.insert(events, e)
		end
		local blows = 6 + math.min(4, taken)
		assert(#cues(events, "Tantrum") == blows, taken .. " hits: " .. #cues(events, "Tantrum"))
	end
end)
check("Abom: every enemy takes 12% of the damage he takes, 18% below half once he's ascended", function()
	for _, case in { { false, 0.9, 0.12 }, { false, 0.4, 0.12 }, { true, 0.9, 0.12 }, { true, 0.4, 0.18 } } do
		local w = setup("AbomHero", case[1])
		fightBack(w, 1000)
		bait(w.hero)
		w.hero.hp = case[2] * w.hero.maxHp
		local events = enemyAttack(w, w.enemies[2])
		local back = own(w, events, "passive")
		assert(
			#back == 5 and near(back[1].damage, 1000 * case[3]),
			#back .. ": " .. tostring(back[1] and back[1].damage)
		)
		assert(#cues(events, "Misery") == 1, "it shows")
	end
end)
check("Living Catastrophe: flips the table, and the rest of it comes down on them", function()
	local w = setup("AbomHero", true)
	expect(w, castOnly(w), 4.6, 5, "the table")
	for _, e in w.enemies do
		assert(near(e.statuses.Stun.timer, 1.2, 0.1), "1.2 s")
	end
	expect(w, own(w, advance(w, 1.3), "ultimate"), 1.2, 5, "the rest of it")
end)

-- ------------------------------------------------------------------------------------- Red Angry Hero
check("Red Angry Hero: twenty punches down the line", function()
	local w = setup("RedAngryHeroHero", false)
	local hits = castOnly(w)
	expect(w, hits, 1.05, 20, "twenty")
	for i, h in hits do
		assert(place(w, h.target) == (i - 1) % 5 + 1, "one after the other")
	end
end)
check("Red Angry Hero: the first to hit him has asked", function()
	for _, ascended in { false, true } do
		local w = setup("RedAngryHeroHero", ascended)
		fightBack(w, 100)
		bait(w.hero)
		w.hero.hp = 50000
		local events = enemyAttack(w, w.enemies[4])
		assert(w.hero.passive.grudge.target == w.enemies[4] and #cues(events, "Grudge") == 1, "that one")
		enemyAttack(w, w.enemies[1])
		assert(w.hero.passive.grudge.target == w.enemies[4], "nobody else")
		assert(near(deals(w, w.hero, w.enemies[4]), 1.4, 0.001), "40% more")
		assert(near(deals(w, w.hero, w.enemies[1]), 1, 0.001), "not on the others")
		local shots = attackHits(attacks(w, 0.8), w.hero.id)
		w.hero.cooldown = 1000
		assert(shots[1] and shots[1].target == w.enemies[4].id, "he goes after it")
		w.hero.hp = 50000
		fell(w, w.enemies[4])
		assert(near(w.hero.hp, if ascended then 55000 else 50000), "5% when it falls: " .. w.hero.hp)
		enemyAttack(w, w.enemies[2])
		assert(w.hero.passive.grudge.target == w.enemies[2], "then the next one to hit him")
	end
end)
check("Scorched General: shock, then awe", function()
	local w = setup("RedAngryHeroHero", true)
	expect(w, castOnly(w), 5.2, 5, "shock")
	for _, e in w.enemies do
		assert(near(e.statuses.Stun.timer, 0.7, 0.1), "0.7 s")
		assert(near(e.statuses.Weaken.value, 0.25, 0.001) and near(e.statuses.Weaken.timer, 3, 0.1), "25% less")
	end
	w = setup("RedAngryHeroHero", true, { dummies = 2 })
	expect(w, castOnly(w), 5.2, 2, "two of them, once each")
	w = setup("RedAngryHeroHero", true, { dummies = 1 })
	expect(w, castOnly(w), 5.2, 3, "one alone gets three eruptions")
	assert(near(w.enemies[1].statuses.Stun.timer, 0.7, 0.1), "and is stunned once")
end)

-- --------------------------------------------------------------------------------------------- Exudos
check("Exudos: up there no melee enemy reaches them", function()
	local w = setup("ExudosHero", false)
	assert(#castOnly(w) == 0, "no hits")
	for _, f in { w.hero, w.allies.Trunk, w.allies.ArrowHero } do
		assert(near(f.statuses.Might.value, 0.25, 0.001) and near(f.statuses.Might.timer, 4.5, 0.1), "Might")
	end
	fightBack(w, 100)
	local ally = w.allies.Trunk
	bait(ally)
	local lift = w.b.rangeEffects.lifts[1]
	w.enemies[1].ranged, w.enemies[2].ranged = false, true
	lift.remaining = 3
	local events = enemyAttack(w, w.enemies[1])
	assert(ally.hp == ally.maxHp and #cues(events, "LiftMiss") == 1, "it swings at the air")
	lift.remaining = 3
	enemyAttack(w, w.enemies[2])
	assert(ally.hp < ally.maxHp, "a shot still gets there")
	lift.remaining = 0.05
	assert(#cues(advance(w, 0.1), "LiftDown") == 1, "3.5 s, then he sets them down")
	local hp = ally.hp
	enemyAttack(w, w.enemies[1])
	assert(ally.hp < hp, "and it reaches them again")
	w = setup("ExudosHero", false)
	castOnly(w)
	assert(near(w.b.rangeEffects.lifts[1].remaining, 3.5, 0.1), "3.5 s")
end)
check("Exudos: 6% for everyone until it's tested, and then the others carry the one that falls", function()
	for _, ascended in { false, true } do
		local w = setup("ExudosHero", ascended)
		mortal(w)
		local ally, other = w.allies.Trunk, w.allies.ArrowHero
		assert(near(deals(w, other, w.enemies[1]), 1.06, 0.001), "6%: " .. deals(w, other, w.enemies[1]))
		ally.energy = 10
		ally.hp = 1
		sim.applyStatus(w.b, ally.id, "Burn", 1.1, 100, w.enemies[1].id)
		local events = advance(w, 1.2)
		assert(ally.alive and #cues(events, "Faith") == 1, "it stands")
		local gave = math.round(0.08 * other.maxHp) + math.round(0.08 * w.hero.maxHp)
		assert(near(ally.hp, gave, 3), ally.hp .. " of " .. gave)
		assert(near(other.hp, 0.92 * other.maxHp, 2) and near(w.hero.hp, 0.92 * w.hero.maxHp, 2), "8% each")
		assert(near(ally.energy, if ascended then 35 else 10, 3), "25 energy: " .. ally.energy)
		assert(near(deals(w, other, w.enemies[1]), 1, 0.001), "tested: no more 6%")
		ally.statuses.Burn = nil
		ally.hp = 1
		sim.applyStatus(w.b, ally.id, "Burn", 1.1, 100, w.enemies[1].id)
		advance(w, 1.2)
		assert(not ally.alive, "once a wave")
	end
end)
check("Exudos: alone there's nobody to believe in him", function()
	local w = setup("ExudosHero", false, { team = { "ExudosHero" } })
	mortal(w)
	w.hero.hp = 1
	sim.applyStatus(w.b, w.hero.id, "Burn", 1.1, 100, w.enemies[1].id)
	advance(w, 1.2)
	assert(not w.hero.alive, "he falls")
end)
check("Twilight Templar: a shield for everyone, and then the table", function()
	local w = setup("ExudosHero", true)
	assert(#castOnly(w) == 0, "nothing at once")
	for _, f in { w.hero, w.allies.Trunk, w.allies.ArrowHero } do
		assert(near(f.barrier, 0.14 * f.maxHp, 2) and near(f.barrierTimer, 5, 0.1), "14%")
		assert(near(f.statuses.Might.value, 0.2, 0.001) and near(f.statuses.Might.timer, 5, 0.1), "Might")
	end
	assert(#own(w, advance(w, 4.8), "ultimate") == 0, "not yet")
	local hits = own(w, advance(w, 0.4), "ultimate")
	assert(#hits == 5, #hits .. " hits")
	-- (With his passive's 6% and what's left of the Might.)
	for _, power in powers(w, hits) do
		assert(power > 3.35 and power < 4.1, "3.2x: " .. power)
	end
	w = setup("ExudosHero", true)
	castOnly(w)
	assert(#own(w, nextWave(w), "ultimate") == foesNow(w), "or in the next wave")
end)

-- --------------------------------------------------------------------------------- Mole Guy & Gaginto
check("Mole Guy & Gaginto: emeralds under all of them, and a Shield of 3% for each", function()
	for _, dummies in { 5, 2 } do
		local w = setup("MoleGuyGagintoHero", false, { dummies = dummies })
		local count = #w.enemies
		expect(w, castOnly(w), 4.7, count, "emeralds")
		assert(near(w.hero.statuses.Taunt.timer, 3, 0.1), "he Taunts")
		for _, f in { w.hero, w.allies.Trunk, w.allies.ArrowHero } do
			assert(near(f.statuses.Shield.value, count * 0.03 * f.maxHp, 2), "3% each: " .. f.statuses.Shield.value)
		end
	end
end)
check("Mole Guy shouts an order every 4 s", function()
	for _, ascended in { false, true } do
		local seen = {}
		for seed = 1, 6 do
			local w = setup("MoleGuyGagintoHero", ascended, { seed = seed })
			assert(#own(w, advance(w, 3.9), "passive") == 0, "not yet")
			for _ = 1, 3 do
				w.hero.mirageGuard = nil
				local events = advance(w, 4)
				local order = only(events, "Passive", "id", w.hero.id)
				assert(#order == 1, "one order: " .. #order)
				local name, hits = order[1].text, own(w, events, "passive")
				seen[name] = (seen[name] or 0) + 1
				if name == "BITE!" then
					expect(w, hits, 1.8, 1, "BITE!")
					assert(hits[1].target == w.enemies[1].id, "the one in front")
				elseif name == "STOMP!" then
					expect(w, hits, 0.6, 5, "STOMP!")
				else
					assert(name == "DUCK!" and #hits == 0 and w.hero.mirageGuard, tostring(name))
				end
				assert((#only(events, "Status", "effect", "Taunt") > 0) == ascended, "it Taunts too")
			end
		end
		assert(seen["BITE!"] and seen["STOMP!"] and seen["DUCK!"], "all three of them")
	end
end)
check("DUCK! The next hit on them does nothing", function()
	local w = setup("MoleGuyGagintoHero", false)
	w.hero.mirageGuard = w.hero
	fightBack(w, 100)
	bait(w.hero)
	w.hero.passive.per[1].timer = 100
	local events = enemyAttack(w, w.enemies[1])
	assert(w.hero.hp == w.hero.maxHp and #cues(events, "Ducked") == 1, "it goes over them")
	assert(#cues(events, "MirageBlock") == 0, "with a look of its own")
	enemyAttack(w, w.enemies[1])
	assert(w.hero.hp < w.hero.maxHp, "one hit")
end)
check("Kings of the Underworld: stuck in amber for 1.5 s, then he smashes it", function()
	local w = setup("MoleGuyGagintoHero", true)
	w.hero.passive.per[1].timer = 100
	expect(w, castOnly(w), 3, 5, "the amber")
	for _, e in w.enemies do
		assert(near(e.statuses.Stun.timer, 1.5, 0.1), "1.5 s")
	end
	expect(w, own(w, advance(w, 1.6), "ultimate"), 2.2, 5, "the smash")
end)

-- ------------------------------------------------------------------------------------------ All of them
check("the lasting ultimates and passives work in a duel", function()
	local marks = {
		BladetoothHero = { {}, {} },
		BBombHero = { {}, {} },
		WonderSkrollLieutenantHero = { {}, {} },
		AberrantCroHero = { { "Hugged" }, {} },
		TyranHero = { {}, {} },
		RedCenturiHero = { {}, {} },
		WonderSkrollHero = { {}, {} },
		AbomHero = { { "Tantrum", "TantrumMore", "Misery" }, { "Misery" } },
		RedAngryHeroHero = { {}, {} },
		ExudosHero = { { "LiftMiss", "LiftDown" }, {} },
		MoleGuyGagintoHero = { { "Ducked" }, { "Ducked" } },
	}
	for id, both in marks do
		for i, names in both do
			local events = duelWithGone(id, i == 2, false, 16, true)
			for _, name in names do
				assert(#cues(events, name) > 0, id .. (if i == 2 then " ascended: " else ": ") .. name)
			end
			duelWithGone(id, i == 2, true, 16, true)
		end
	end
end)
check("in a duel each passive works for its own side", function()
	local function team(ids)
		local list = {}
		for slot, id in ids do
			table.insert(list, { id = id, slot = slot, level = 100, grade = 5, ascended = true })
		end
		return list
	end
	local seen = {}
	for seed = 1, 4 do
		for _, pair in
			{
				{ { "BBombHero", "RedCenturiHero", "ArrowHero" }, { "RedAngryHeroHero", "TyranHero", "ArrowHero" } },
				{
					{ "AbomHero", "ExudosHero", "ArrowHero" },
					{ "WonderSkrollHero", "WonderSkrollLieutenantHero", "Trunk" },
				},
				{
					{ "RedAngryHeroHero", "WonderSkrollLieutenantHero", "RedCenturiHero" },
					{ "Trunk", "TyranHero", "ArrowHero" },
				},
			}
		do
			for _, order in { { 1, 2 }, { 2, 1 } } do
				local duel = sim.duel(team(pair[order[1]]), team(pair[order[2]]), nil, nil, Random.new(seed))
				for i = 1, 60 * 30 do
					for _, e in sim.duelStep(duel, FRAME, i % 2 == 0) do
						if e.kind == "FighterProc" then
							seen[e.cue] = (seen[e.cue] or 0) + 1
						end
					end
				end
			end
		end
	end
	for _, cue in { "Shelter", "Sheltered", "Spoiler", "SpoilerRight", "Grudge", "Misery", "Faith", "Tool", "Promoted" } do
		assert(seen[cue], "never seen: " .. cue)
	end
end)
check("two B-Bombs that cover each other don't pass a hit round for ever", function()
	local w = setup("BBombHero", false)
	fightBack(w, 100)
	local ally = w.allies.Trunk
	bait(ally)
	w.hero.damageCut, w.hero.dodge = 0, 0
	ally.shelter = { by = w.hero, remaining = 4, less = 0.3 }
	w.hero.shelter = { by = ally, remaining = 4, less = 0.3 }
	local hp = w.hero.hp
	enemyAttack(w, w.enemies[1])
	assert(near(hp - w.hero.hp, 70) and ally.hp == ally.maxHp, "70: " .. hp - w.hero.hp)
	assert(w.hero.shelter, "his own cover is still there")
end)
check("Grand Mimic can copy all 22 ultimates", function()
	local mimic = require(battle.Mimic)
	for id in S5 do
		for _, ascended in { false, true } do
			local copy = mimic.copy(stats.ultimateOf(id, ascended))
			if id == "ExudosHero" and not ascended then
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
				{ "BBombHero", "BladetoothHero", "RedCenturiHero", "TyranHero" },
				{ "AbomHero", "WonderSkrollHero", "RedCenturiHero", "ExudosHero" },
				{ "MoleGuyGagintoHero", "RedAngryHeroHero", "AberrantCroHero", "WonderSkrollLieutenantHero" },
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
