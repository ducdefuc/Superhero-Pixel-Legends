-- Dark Bolt's, Masteros's and Happy Homan's kits (docs/NEW_SECRETS.md). Run on a Studio playtest's server (execute_luau, datamodel
-- Server): fights of its own that don't touch a player's save. Returns one line for each check and a total. Each
-- check has its own fight, so one that fails doesn't stop the rest.
local F = game.ReplicatedStorage.Features
local battle = game.ServerScriptService.Server.Battle
local config = require(F.Battle.BattleConfig)
local heroes = require(F.Heroes.HeroDefinitions)
local stats = require(F.Heroes.HeroStats)
local passives = require(F.Heroes.Passives)
local skins = require(F.Skins.SkinDefinitions)
local sheets = require(F.Sprites.SpriteSheets)
local sim = require(battle.BattleSim)
local pass = require(battle.PassiveRunner)
local mimic = require(battle.Mimic)
local spread = config.DAMAGE_SPREAD
config.DAMAGE_SPREAD = 0

local FRAME = 1 / 30
local lines, failed = {}, 0

local function setup(id, options)
	options = options or {}
	local team = {}
	for slot, name in options.team or { id, "Trunk", "ArrowHero" } do
		table.insert(team, { id = name, slot = slot, level = 1, grade = 0 })
	end
	local b = sim.new(team, Random.new(2026))
	sim.startLab(b, { kind = "Hero", id = id, dummies = options.dummies or 5, repeats = false }, team, nil)
	b.lab.fireIn = nil
	local w = { b = b, enemies = {}, allies = {} }
	for _, f in b.fighters do
		f.cooldown = 1000
		f.critChance = 0
		if f.side == "Enemy" then
			f.hp = 1000000
			f.maxHp = 1000000
			f.specialTimer = 1000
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

local function advance(w, seconds)
	local events = {}
	for _ = 1, math.ceil(seconds / FRAME - 1e-6) do
		for _, e in sim.step(w.b, FRAME) do
			table.insert(events, e)
		end
	end
	return events
end

-- Casts and stops at the cast: the hero's hits, and every event of that step.
local function cast(w, who)
	who = who or w.hero
	who.energy = config.ENERGY_MAX
	w.b.lab = nil
	assert(sim.requestUltimate(w.b, who.id), "the request is taken")
	for _ = 1, 300 do
		local events = sim.step(w.b, FRAME)
		for _, e in events do
			if e.kind == "Ultimate" and e.id == who.id then
				local hits = {}
				for _, h in events do
					if h.kind == "Hit" and h.source == who.id and h.ultimate then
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

local function byUltimate(events, id)
	return only(only(events, "Hit", "source", id), "Hit", "ultimate", true)
end

local function near(a, b, slack)
	assert(math.abs(a - b) <= (slack or math.max(2, b * 0.02)), `{a} instead of {b}`)
end

local function check(name, fn)
	local ok, problem = pcall(fn)
	if not ok then
		failed += 1
	end
	table.insert(lines, (if ok then "ok    " else "FAIL  ") .. name .. (if ok then "" else ": " .. tostring(problem)))
end

-- What one of the hero's hits of 1x attack does to an enemy of the same origin.
local function plain(w)
	for _, e in w.enemies do
		e.origin = w.hero.origin
	end
	return w.hero.attack * w.hero.special
end

-- Dark Bolt.
check("One Word hits everybody on the screen for 2.7x", function()
	local w = setup("DarkBolt")
	local one = plain(w)
	local hits = cast(w)
	assert(#hits == #w.enemies, `{#hits} hits on {#w.enemies}`)
	for _, h in hits do
		near(h.damage, 2.7 * one)
	end
end)
check("three echoes, 2 s apart, each half as strong", function()
	local w = setup("DarkBolt")
	local one = plain(w)
	cast(w)
	for i, share in { 0.5, 0.25, 0.125 } do
		local events = advance(w, if i == 1 then 2.1 else 2)
		local ticks = only(events, "PoolTick")
		assert(#ticks == 1, `echo {i}: {#ticks} ticks`)
		near(ticks[1].loud, share * 100, 1)
		assert((ticks[1].final == true) == (i == 3), "the last one says so")
		local hits = byUltimate(events, w.hero.id)
		assert(#hits == #w.enemies, `echo {i}: {#hits} hits`)
		near(hits[1].damage, 2.7 * share * one)
	end
	assert(#only(advance(w, 5), "PoolTick") == 0, "and no more")
end)
check("another hero's ultimate makes the next echo as loud as the word", function()
	local w = setup("DarkBolt")
	local one = plain(w)
	cast(w)
	advance(w, 2.5)
	local ally = w.allies.ArrowHero
	local _, events = cast(w, ally)
	assert(#only(events, "FighterProc", "cue", "EchoUp") == 1, "the screen hears of it")
	local later = advance(w, 4)
	local ticks = only(later, "PoolTick")
	assert(#ticks == 2, `{#ticks} echoes left`)
	near(ticks[1].loud, 100, 0)
	near(ticks[2].loud, 50, 0)
	local hits = byUltimate(later, w.hero.id)
	near(hits[1].damage, 2.7 * one)
end)
check("his own second word doesn't raise the first one's echoes", function()
	local w = setup("DarkBolt")
	plain(w)
	cast(w)
	advance(w, 2.5)
	local _, events = cast(w)
	assert(#only(events, "FighterProc", "cue", "EchoUp") == 0, "an echo went up")
end)
check("Not a Word: 1% stronger for every quiet second, 40% at most", function()
	for _, case in { { 20, 1.2 }, { 60, 1.4 } } do
		local w = setup("DarkBolt")
		local one = plain(w)
		w.b.lab = nil
		advance(w, case[1])
		local hits = cast(w)
		near(hits[1].damage, 2.7 * case[2] * one, 2.7 * one * 0.012)
		local again = cast(w)
		assert(again[1].damage < hits[1].damage, "the quiet starts over")
	end
end)
local function charged(w, enemy, defId)
	enemy.defId = defId
	enemy.specialTimer = 0
	enemy.attack = 1
end
check("Not a Word: an enemy's special stops in its throat, once every 45 s", function()
	local w = setup("DarkBolt")
	plain(w)
	w.b.lab = nil
	local enemy = w.enemies[1]
	charged(w, enemy, "Zapper")
	local events = advance(w, 3)
	assert(#only(events, "FighterProc", "cue", "Hush") == 1, "hushed")
	assert(#only(events, "Ultimate", "id", enemy.id) == 0, "nothing happens")
	assert(enemy.specialTimer > 0, "and its clock starts over")
	enemy.specialTimer = 0
	events = advance(w, 3)
	assert(#only(events, "Ultimate", "id", enemy.id) == 1, "the next one goes off")
	for _, f in w.b.fighters do
		if f.side == "Hero" then
			f.hp, f.maxHp = 1e7, 1e7
		end
	end
	enemy.specialTimer = 1000
	advance(w, 46)
	enemy.specialTimer = 0
	events = advance(w, 3)
	assert(#only(events, "FighterProc", "cue", "Hush") == 1, "ready again after 45 s")
end)
check("Not a Word waits for the boss's", function()
	local w = setup("DarkBolt")
	plain(w)
	w.b.lab = nil
	local small, boss = w.enemies[1], w.enemies[2]
	boss.defId = "RedSkeletonBoss"
	charged(w, small, "Zapper")
	boss.specialTimer = 1000
	local events = advance(w, 3)
	assert(#only(events, "FighterProc", "cue", "Hush") == 0, "not on the small one")
	charged(w, boss, "RedSkeletonBoss")
	small.specialTimer = 1000
	events = advance(w, 6)
	local hushed = only(events, "FighterProc", "cue", "Hush")
	assert(#hushed == 1 and hushed[1].target == boss.id, "but on the boss")
	assert(#only(events, "UltimateStart", "id", boss.id) == 1, "after its cut-in")
	assert(#only(events, "Ultimate", "id", boss.id) == 0, "and it doesn't happen")
end)

-- Masteros.
check("Until Something Breaks: five slams of 1.15x when nothing falls", function()
	local w = setup("Masteros")
	local one = plain(w)
	local hits, events = cast(w)
	local count = #hits
	assert(hits[count].pass == 5, `the last is slam {hits[count].pass}`)
	near(hits[1].damage, 1.15 * one)
	assert(#only(events, "FighterProc", "cue", "Broke") == 0, "it broke")
	assert(w.hero.energy < 1, `{w.hero.energy} energy`)
	local taunt, guard = w.hero.statuses.Taunt, w.hero.statuses.Guard
	assert(taunt and guard, "Taunt and Guard")
	near(guard.value, 0.4, 0.001)
end)
check("he stops when something falls, and gets 12 energy for each slam he didn't need", function()
	local w = setup("Masteros")
	local one = plain(w)
	w.enemies[1].hp = math.floor(1.15 * one * 1.5)
	local hits, events = cast(w)
	assert(hits[#hits].pass == 2, `slam {hits[#hits].pass}`)
	local broke = only(events, "FighterProc", "cue", "Broke")
	assert(#broke == 1 and broke[1].count == 2, "the screen hears of it")
	-- (Trophy Room and the kill can add nothing to it.)
	assert(w.hero.energy >= 36 and w.hero.energy < 60, `{w.hero.energy} energy`)
end)
check("Trophy Room: the first of an origin goes on the wall, 10% more damage to the next", function()
	local w = setup("Masteros")
	plain(w)
	w.b.origins = false
	for _, e in w.enemies do
		e.origin = "Tech"
	end
	local ally = w.allies.Trunk
	local target = w.enemies[2]
	local before = pass.damageScale(w.b, ally, target, false)
	w.enemies[1].hp = 1
	local _, events = cast(w)
	local trophies = only(events, "FighterProc", "cue", "Trophy")
	assert(#trophies == 1 and trophies[1].target == w.enemies[1].id, `{#trophies} trophies`)
	near(pass.damageScale(w.b, ally, target, false) - before, 0.1, 0.001)
	assert(pass.hasTrophy(w.b, "Tech") and not pass.hasTrophy(w.b, "Mystic"), "the wrong trophy")
	target.hp = 1
	local _, more = cast(w)
	assert(#only(more, "FighterProc", "cue", "Trophy") == 0, "one of each origin")
end)
check("Trophy Room: that origin has no upper hand any more", function()
	-- Skill beats Science, and Masteros is Science.
	for _, case in { { "Skill", "Strong", "Weak" } } do
		local w = setup("Masteros")
		w.b.lab = nil
		w.b.origins = true
		for _, e in w.enemies do
			e.origin = case[1]
			e.attack = 1
		end
		local function blow()
			local enemy = w.enemies[2]
			enemy.cooldown = 0
			w.hero.cooldown = 0
			w.hero.hp = w.hero.maxHp
			local events = advance(w, 4)
			enemy.cooldown, w.hero.cooldown = 1000, 1000
			local got, gave
			for _, h in only(events, "Hit") do
				if h.target == w.hero.id and h.source == enemy.id then
					got = h.matchup or "Even"
				elseif h.source == w.hero.id and not h.passive then
					gave = h.matchup or "Even"
				end
			end
			return got, gave
		end
		local got, gave = blow()
		assert(got == case[2] and gave == case[3], `before: {got} and {gave}`)
		local first = w.enemies[1]
		first.hp = 1
		cast(w)
		got, gave = blow()
		assert(got == "Even" and gave == "Even", `after: {got} and {gave}`)
	end
end)
check("Trophy Room: a boss's trophy goes up at three quarters of its HP", function()
	local w = setup("Masteros")
	local one = plain(w)
	w.b.origins = false
	local boss = w.enemies[1]
	boss.defId = "RedSkeletonBoss"
	boss.origin = "Science"
	boss.maxHp = math.floor(1.15 * one * 5 * 3)
	boss.hp = boss.maxHp
	local _, events = cast(w)
	assert(#only(events, "FighterProc", "cue", "Trophy") == 1, "five slams take a third of it")
	assert(pass.hasTrophy(w.b, "Science"))
end)

-- Happy Homan.
local function feasts(events)
	local fed, thrown = only(events, "FighterProc", "cue", "BoxFeed"), only(events, "FighterProc", "cue", "BoxThrow")
	return fed, thrown
end
local function hogan()
	local w = setup("HappyHogan")
	local one = plain(w)
	-- His own burgers come by the clock too: not in these.
	w.hero.passive = nil
	return w, one
end
check("Lunch Is on Me: four throws of 0.55x at the whole line, 12% HP and Might for the team", function()
	local w, one = hogan()
	for _, f in w.b.fighters do
		if f.side == "Hero" then
			f.maxHp, f.hp = 100000, 50000
		end
	end
	local hits = cast(w)
	assert(#hits == 4 * #w.enemies, `{#hits} hits`)
	for i, hit in hits do
		near(hit.damage, 0.55 * one)
		assert(hit.pass == math.ceil(i / #w.enemies), `hit {i} is of throw {hit.pass}`)
	end
	for _, e in w.enemies do
		assert(e.statuses.Flattened == nil, "nobody's flat")
	end
	for _, f in w.b.fighters do
		if f.side == "Hero" then
			near(f.hp, 62000, 200)
			near(f.statuses.Might.value, 0.2, 0.001)
		end
	end
end)
check("his box: a burger every 1.5 s for the hero who needs it most, five in all", function()
	local w = hogan()
	local tank = w.allies.Trunk
	for _, f in w.b.fighters do
		if f.side == "Hero" then
			f.maxHp, f.hp = 100000, 100000
		end
	end
	cast(w)
	tank.hp = 20000
	local fed, thrown = feasts(advance(w, 2.7))
	assert(#fed == 1 and #thrown == 0, `{#fed} eaten and {#thrown} thrown in 2.7 s`)
	assert(fed[1].target == tank.id and fed[1].count == 4, "for the tank, four left")
	near(tank.hp, 28000, 200)
	fed = feasts(advance(w, 3))
	assert(#fed == 2, `{#fed} in 3 s`)
	fed = feasts(advance(w, 10))
	assert(#fed == 2 and fed[2].count == 0, "the last two")
	assert(#w.b.boxes == 0, "the box is gone")
end)
check("nobody below 80%: he throws them, for 1x each", function()
	local w, one = hogan()
	for _, f in w.b.fighters do
		if f.side == "Hero" then
			f.maxHp, f.hp = 100000, 85000
		end
	end
	cast(w)
	local events = advance(w, 12)
	local fed, thrown = feasts(events)
	assert(#fed == 0 and #thrown == 5, `{#fed} eaten, {#thrown} thrown`)
	local hits = byUltimate(events, w.hero.id)
	assert(#hits == 5, `{#hits} hits`)
	-- (His own Might is on for the first two.)
	for i, hit in hits do
		near(hit.damage, if i <= 2 then 1.2 * one else one, one * 0.03)
	end
end)
check("a new lunch fills the box again, and it goes when he falls", function()
	local w = hogan()
	for _, f in w.b.fighters do
		if f.side == "Hero" then
			f.maxHp, f.hp = 100000, 100000
		end
	end
	cast(w)
	advance(w, 4.3)
	assert(w.b.boxes[1].left == 3, `{w.b.boxes[1].left} left`)
	cast(w)
	assert(#w.b.boxes == 1 and w.b.boxes[1].left == 5, "five again")
	w.hero.alive = false
	local events = advance(w, 0.1)
	assert(#only(events, "FighterProc", "cue", "BoxGone") == 1 and #w.b.boxes == 0, "gone")
end)
check("the box goes along into the next wave", function()
	local w = hogan()
	cast(w)
	local wave = w.b.wave
	for _, f in w.b.fighters do
		if f.side == "Hero" then
			f.maxHp, f.hp, f.cooldown = 1e8, 1e8, 0
		end
	end
	for _, e in w.enemies do
		e.hp = 1
	end
	local later = {}
	for _ = 1, 40 do
		for _, e in advance(w, 0.5) do
			table.insert(later, e)
		end
		if w.b.wave > wave and #w.b.boxes == 0 then
			break
		end
	end
	assert(w.b.wave > wave, "the next wave")
	assert(#only(later, "FighterProc", "cue", "BoxGone") == 0, "it isn't cleared away")
	local _, thrown = feasts(later)
	assert(#thrown == 5, `{#thrown} thrown in all`)
end)
check("Nobody Skips Lunch: every 5 s 5% HP and Might for whoever needs it most", function()
	local w = setup("HappyHogan")
	plain(w)
	for _, f in w.b.fighters do
		if f.side == "Hero" then
			f.maxHp, f.hp, f.attack = 100000, 100000, 10
		end
	end
	local tank, archer = w.allies.Trunk, w.allies.ArrowHero
	archer.attack = 50
	tank.hp = 40000
	w.b.lab = nil
	local events = advance(w, 5.1)
	local served = only(events, "FighterProc", "cue", "OrderUp")
	assert(#served == 1 and served[1].target == tank.id, `{#served} served`)
	near(tank.hp, 45000, 100)
	near(tank.statuses.Might.value, 0.2, 0.001)
	tank.hp = tank.maxHp
	served = only(advance(w, 5), "FighterProc", "cue", "OrderUp")
	assert(#served == 1 and served[1].target == archer.id, "nobody hurt: the strongest")
end)
check("Head of Security: a Shield below 35% HP and a Stun in front, once a wave", function()
	local w = setup("HappyHogan")
	plain(w)
	w.b.lab = nil
	local times = {}
	for try = 1, 2 do
		for _, f in w.b.fighters do
			if f.side == "Hero" then
				f.maxHp, f.hp = 100000, 40000
			end
		end
		-- (The second blow goes through the Shield.)
		local front = w.enemies[1]
		front.attack = if try == 1 then 12000 else 35000
		front.cooldown = 0
		local events = advance(w, 2.4)
		front.cooldown = 1000
		local saved = only(events, "FighterProc", "cue", "Bouncer")
		table.insert(times, #saved)
		if try == 1 then
			assert(#saved == 1, `{#saved} times`)
			local shielded
			for _, f in w.b.fighters do
				shielded = if f.id == saved[1].target then f else shielded
			end
			assert(shielded.hp < 35000 and shielded.statuses.Shield, "the one who was hit")
			local stunned = only(events, "Status", "effect", "Stun")
			assert(#stunned >= 1 and stunned[1].id == front.id, "the enemy at the front")
		else
			assert(#only(events, "Hit", "source", front.id) >= 1, "a second blow")
		end
	end
	assert(times[2] == 0, "not again this wave")
end)
check("he and his skin are only in the event", function()
	assert(heroes.HappyHogan.elsewhere, "not on a banner")
	assert(skins.HappyHoganNewYear.hero == "HappyHogan", "his skin")
	near(skins.HappyHoganNewYear.bonus, 0.25, 0)
end)

-- All of them.
check("in a duel he stops a rival's ultimate", function()
	local function team(id)
		return { { id = id, slot = 1, level = 1, grade = 0 }, { id = "Trunk", slot = 2, level = 1, grade = 0 } }
	end
	local left = sim.duel(team("DarkBolt"), team("Masteros"), nil, nil, Random.new(5))
	local rival, mine
	for _, f in left.fighters do
		f.hp, f.maxHp = 1e8, 1e8
		if f.defId == "Masteros" then
			rival = f
		elseif f.defId == "DarkBolt" then
			mine = f
		end
	end
	assert(rival and mine, "both are there")
	local events = {}
	rival.energy = 100
	for i = 1, 900 do
		for _, e in sim.duelStep(left, FRAME, i % 2 == 0) do
			table.insert(events, e)
		end
	end
	local hushed = only(events, "FighterProc", "cue", "Hush")
	assert(#hushed >= 1, "hushed")
	local starts, casts = 0, 0
	for _, e in events do
		if e.kind == "UltimateStart" and e.id == hushed[1].target then
			starts += 1
		elseif e.kind == "Ultimate" and e.id == hushed[1].target then
			casts += 1
		end
	end
	assert(starts == casts + 1, `{starts} started, {casts} went off`)
end)
check("Grand Mimic can copy them", function()
	for _, id in { "DarkBolt", "Masteros", "HappyHogan" } do
		local copy = mimic.copy(heroes[id].ultimate)
		assert(copy and copy.power > 0, id)
	end
end)
check("the menus have words for them, and none of the old ones", function()
	for _, id in { "DarkBolt", "Masteros", "HappyHogan" } do
		local d = heroes[id]
		local u = stats.describeUltimate(d.ultimate)
		local p = passives.describe(d.passive)
		assert(#u > 20 and #p > 20, id)
		table.insert(lines, `      {d.name}: {u}`)
		table.insert(lines, `      {d.name}: {p}`)
	end
end)
check("each skin has every piece its hero's scenes ask for", function()
	for id, hero in { DarkBoltSecret = "DarkBolt", MasterosSecret = "Masteros", HappyHoganNewYear = "HappyHogan" } do
		assert(skins[id] and skins[id].hero == hero, id)
		local own, worn = sheets.heroes[hero], sheets.heroes[skins[id].art]
		assert(own and worn, `{id} has a sheet`)
		for piece in own.ultimateEffects do
			assert(worn.ultimateEffects[piece], `{id} has no {piece}`)
		end
	end
end)

config.DAMAGE_SPREAD = spread
table.insert(lines, if failed == 0 then "ALL OK" else `{failed} FAILED`)
return table.concat(lines, "\n")
