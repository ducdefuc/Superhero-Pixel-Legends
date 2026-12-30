-- The five boss-fight bosses' rules (docs/BOSS_FIGHTS.md): run on a Studio playtest's server (execute_luau,
-- datamodel Server). Fights of its own that don't touch a player's save. Returns one line for each check and
-- a total. Each check has its own fight.
local F = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server.Battle
local config = require(F.Battle.BattleConfig)
local fights = require(F.Bosses.BossFights)
local enemies = require(F.Enemies.EnemyDefinitions)
local heroes = require(F.Heroes.HeroDefinitions)
local sheets = require(F.Sprites.SpriteSheets)
local sim = require(server.BattleSim)
local spread = config.DAMAGE_SPREAD
config.DAMAGE_SPREAD = 0

local FRAME = 1 / 30
local SQUAD = { "Trunk", "ArrowHero", "AgentHero", "Mpaku" }
local lines, failed = {}, 0

-- A fight where nobody does anything by itself: heroes with 1000 attack who can't fall, a boss with 100,000
-- HP and 100 attack.
local function setup(id, squad)
	local team = {}
	for slot, name in squad or SQUAD do
		team[slot] = { id = name, slot = slot, level = 1, grade = 0 }
	end
	local b = sim.new(team, Random.new(7), 1, false, nil, fights.plan(id))
	local w = { b = b, boss = b.raid.boss, view = b.raid.view, heroes = {}, kit = fights.KITS[id], events = {} }
	for _, f in b.fighters do
		f.critChance, f.dodge, f.passive, f.damageCut = 0, 0, nil, 0
		if f.side == "Hero" then
			f.hp, f.maxHp, f.attack, f.energyRate, f.chargeInterval, f.energy = 1e6, 1e6, 1000, 0, 0, 0
			f.special = 1
			w.heroes[f.slot] = f
		end
	end
	w.boss.hp, w.boss.maxHp, w.boss.attack = 100000, 100000, 100
	-- (He's in his place already.)
	w.boss.action, w.boss.x = "Home", w.boss.homeX
	return w
end

local function quiet(w)
	for _, f in w.b.fighters do
		if not (f.staged and w.shoots) then
			f.cooldown = 1000
		end
	end
	if not w.casts then
		w.boss.specialTimer = 1000
	end
end

local function advance(w, seconds)
	local events = {}
	for _ = 1, math.ceil(seconds / FRAME - 1e-6) do
		quiet(w)
		for _, e in sim.step(w.b, FRAME) do
			table.insert(events, e)
			table.insert(w.events, e)
		end
	end
	return events
end

local function cues(events, what)
	local list = {}
	for _, e in events do
		if e.kind == "RaidCue" and e.what == what then
			table.insert(list, e)
		end
	end
	return list
end
local function hits(events, source, target)
	local list = {}
	for _, e in events do
		if e.kind == "Hit" and e.source == source and (target == nil or e.target == target) and not e.status then
			table.insert(list, e)
		end
	end
	return list
end

-- One attack of a fighter, now.
local function swing(w, f)
	quiet(w)
	f.cooldown = 0
	local events = {}
	for i = 1, 45 do
		if i > 1 then
			quiet(w)
		end
		for _, e in sim.step(w.b, FRAME) do
			table.insert(events, e)
		end
		if f.action == "Home" and i > 1 then
			break
		end
	end
	return events
end

-- A hero's ultimate: every event until `after` seconds later.
local function cast(w, hero, after)
	w.b.ultimateGap = 0
	hero.energy = config.ENERGY_MAX
	assert(sim.requestUltimate(w.b, hero.id), "the request is taken")
	local events = {}
	for _ = 1, 300 do
		quiet(w)
		local done = false
		for _, e in sim.step(w.b, FRAME) do
			table.insert(events, e)
			done = done or (e.kind == "Ultimate" and e.id == hero.id)
		end
		if done then
			for _, e in advance(w, after or 0.1) do
				table.insert(events, e)
			end
			return events
		end
	end
	error(hero.defId .. " doesn't cast")
end

-- The boss's ultimate: every event until `after` seconds later.
local function special(w, after)
	w.casts = true
	w.boss.specialTimer = 0
	local events, done = {}, false
	for _ = 1, 200 do
		quiet(w)
		for _, e in sim.step(w.b, FRAME) do
			table.insert(events, e)
			done = done or (e.kind == "Ultimate" and e.id == w.boss.id)
		end
		if done then
			break
		end
	end
	assert(done, "he doesn't cast")
	w.casts = false
	for _, e in advance(w, after or 0) do
		table.insert(events, e)
	end
	return events
end

-- His HP to the line, with one hit.
local function toLine(w)
	w.boss.hp = math.ceil(w.boss.maxHp * w.boss.staged.line) + 1
	w.boss.staged.duckAt = nil
	local before = w.view.part
	swing(w, w.heroes[2])
	for _ = 1, 20 do
		if w.view.part > before then
			break
		end
		swing(w, w.heroes[2])
	end
	assert(w.view.part == before + 1, "the next part starts")
	advance(w, fights.SWITCH + 0.05)
end

local function near(a, b, what)
	assert(math.abs(a - b) <= math.max(1.5, math.abs(b) * 0.012), `{what or "value"}: {a} instead of {b}`)
end

local function check(name, fn)
	local ok, problem = xpcall(fn, function(e)
		return tostring(e) .. " @ " .. debug.traceback("", 2):gsub("\n", " "):sub(1, 160)
	end)
	if not ok then
		failed += 1
	end
	table.insert(lines, (if ok then "ok    " else "FAIL  ") .. name .. (if ok then "" else ": " .. problem))
end

for _, boss in fights.BOSSES do
	check(`{boss.name}: his sheet, stats, texts and a fight from start to end`, function()
		local definition, art = enemies[boss.id], sheets.enemies[boss.id]
		assert(definition and definition.boss and definition.name == boss.name, "assert 182")
		assert(art and sheets.backgrounds[boss.background], "a sheet and a background")
		for _, field in { "story", "tip", "traitName", "trait", "specialName", "special", "twistName", "twist" } do
			assert(#boss[field] > 2, field)
		end
		assert((boss.last ~= nil) == (#fights.KITS[boss.id].LINES == 2), "a third part")
		local w = setup(boss.id)
		local b = w.b
		for _, f in b.fighters do
			f.cooldown = 0
		end
		local parts, over, longest = 0, false, 0
		for _ = 1, 30 * 240 do
			for _, hero in w.heroes do
				hero.energy = math.min(100, hero.energy + 100 / 12 * FRAME)
				if hero.energy >= 100 then
					sim.requestUltimate(b, hero.id)
				end
			end
			for _, e in sim.step(b, FRAME) do
				if e.kind == "RaidCue" and e.what == "Part" then
					parts += 1
				elseif e.kind == "StageOver" then
					over = e.won
				end
			end
			longest = b.elapsed
			if over then
				break
			end
		end
		assert(over, "the heroes win")
		assert(parts == #fights.KITS[boss.id].LINES, `{parts} parts`)
		for _, hero in w.heroes do
			assert(not hero.dust, "nobody stays gone")
			assert(not hero.soulCut, "every soul is back")
		end
		table.insert(lines, `      {boss.name}: {math.floor(longest)} s`)
	end)
end

-- Every boss: the line.
check("a part starts at its line: HP stops there and nothing hurts him for 1.5 s", function()
	local w = setup("DunphyBoss")
	w.boss.hp = 60050
	local events = swing(w, w.heroes[2])
	assert(w.view.part == 2, `part {w.view.part}`)
	assert(#cues(events, "Part") == 1, "assert 229")
	near(w.boss.hp, 60000, "his HP")
	swing(w, w.heroes[2])
	near(w.boss.hp, 60000, "his HP a moment later")
	advance(w, 1.6)
	swing(w, w.heroes[2])
	assert(w.boss.hp < 60000, "and then it hurts again")
end)

-- ---- Dunphy ----
check("Dunphy: six shots of 0.7x, then 3 s of reloading and 30% more damage", function()
	local w = setup("DunphyBoss")
	w.shoots = true
	w.boss.cooldown = 0
	advance(w, 0.7 * 5 + 0.1)
	local shots = hits(w.events, w.boss.id)
	assert(#shots == 6, `{#shots} shots`)
	near(shots[1].damage, 70, "a shot")
	assert(w.view.staged.count == 0 and #cues(w.events, "Reload") == 1, "he reloads")
	near(w.boss.staged.taken, 1.3, "what he takes")
	advance(w, 2.8)
	assert(#hits(w.events, w.boss.id) == 6, "no shots meanwhile")
	advance(w, 0.4)
	assert(#hits(w.events, w.boss.id) == 7, "then he goes on")
	near(w.boss.staged.taken, 1, "what he takes")
end)
check("Dunphy: Flying South lands 1.5 s later, 1.6x on everybody, and burns", function()
	local w = setup("DunphyBoss")
	local events = special(w, 1.4)
	assert(#hits(events, w.boss.id) == 0, "not yet")
	events = advance(w, 0.3)
	local landed = hits(events, w.boss.id)
	assert(#landed == 4 and #cues(events, "Drop") == 1, `{#landed} hits`)
	near(landed[1].damage, 160, "a rocket")
	assert(w.heroes[1].statuses.Burn, "Burn")
end)
check("Dunphy: he ducks the first ultimate, then not for 7 s, and never while he reloads", function()
	local w = setup("DunphyBoss")
	toLine(w)
	assert(w.view.staged.up and #cues(w.events, "DuckReady") == 1, "ready")
	local archer = w.heroes[2]
	local hp = w.boss.hp
	local events = cast(w, archer, 3)
	assert(#cues(events, "Ducked") == 1 and w.boss.hp == hp, `{hp - w.boss.hp} damage`)
	assert(not w.view.staged.up, "used up")
	cast(w, archer, 1)
	assert(w.boss.hp < hp, "the next one hits")
	advance(w, 4)
	assert(w.view.staged.up, "ready again")
	w.boss.staged.shots = 1
	w.boss.cooldown = 0
	w.shoots = true
	sim.step(w.b, FRAME)
	w.shoots = false
	assert(not w.view.staged.up and w.boss.staged.reloading, "not while he reloads")
	hp = w.boss.hp
	cast(w, archer, 0.5)
	assert(w.boss.hp < hp, "so it hits")
end)
check("Dunphy: Sitting Duck: crosshair and rocket, 20% more damage, no shots, Quackmageddon", function()
	local w = setup("DunphyBoss")
	toLine(w)
	toLine(w)
	assert(w.view.part == 3 and not w.view.staged.up, "assert 292")
	near(w.boss.staged.taken, 1.2, "what he takes")
	w.shoots = true
	w.events = {}
	advance(w, 1.1)
	local marks = cues(w.events, "Mark")
	assert(#marks == 1 and w.view.staged.held[1] == marks[1].targets[1], "a crosshair")
	local events = advance(w, 2)
	local rocket = cues(events, "Rocket")
	assert(#rocket == 1 and rocket[1].targets[1] == marks[1].targets[1], "its rocket")
	near(hits(events, w.boss.id, rocket[1].targets[1])[1].damage, 220, "the marked hero")
	near(hits(events, w.boss.id, rocket[1].targets[2])[1].damage, 80, "its neighbor")
	assert(#hits(events, w.boss.id) == #rocket[1].targets, "nobody else")
	w.boss.staged.markAt = math.huge
	w.boss.staged.mark = nil
	events = special(w, 2.8)
	assert(#cues(events, "Wave") == 3, `{#cues(events, "Wave")} waves`)
	local all = hits(events, w.boss.id)
	assert(#all == 12, `{#all} hits`)
	near(all[1].damage, 90, "a wave")
	near(w.boss.staged.cooldown, 9, "its cooldown")
end)

-- ---- Grandganto ----
check("Grandganto: open 6 s (25% less, a stare for whoever casts), then a blink of 3 s (35% more)", function()
	local w = setup("GrandgantoBoss")
	assert(w.view.staged.up, "assert 318")
	local hp = w.boss.hp
	swing(w, w.heroes[2])
	near(hp - w.boss.hp, 750, "an arrow with the eye open")
	cast(w, w.heroes[2], 0)
	assert(w.heroes[2].statuses.Stun and #cues(w.events, "Stare") <= 1, "Stunned")
	near(w.heroes[2].statuses.Stun.timer, 2, "for 2 s")
	w = setup("GrandgantoBoss")
	advance(w, 6.05)
	assert(not w.view.staged.up and #cues(w.events, "Blink") == 1, "it blinks")
	hp = w.boss.hp
	swing(w, w.heroes[2])
	near(hp - w.boss.hp, 1350, "an arrow while it blinks")
	cast(w, w.heroes[2], 0)
	assert(not w.heroes[2].statuses.Stun, "no stare")
	advance(w, 3)
	assert(w.view.staged.up and #cues(w.events, "Open") == 1, "it opens again")
end)
check("Grandganto: Arms Race: 1.7x and Slow, 25% less for nobody", function()
	local w = setup("GrandgantoBoss")
	local events = special(w)
	local all = hits(events, w.boss.id)
	assert(#all == 4 and w.heroes[1].statuses.Slow, `{#all} hits`)
	near(all[1].damage, 170, "an arm")
end)
check("Grandganto: Come Closer: the most energy, squeezed, thrown; 10 hits or an ultimate free it", function()
	local w = setup("GrandgantoBoss")
	toLine(w)
	assert(not w.view.staged.up, "assert 346")
	near(w.boss.staged.taken, 1, "no guard")
	w.heroes[3].energy = 60
	local events = advance(w, 2.1)
	assert(#cues(events, "Grab") == 1 and w.view.staged.held[1] == w.heroes[3].id, "it grabs")
	assert(w.heroes[3].statuses.Stun, "held")
	events = advance(w, 6)
	assert(#cues(events, "Squeeze") == 5 and #cues(events, "Throw") == 1, `{#cues(events, "Squeeze")} squeezes`)
	local taken = hits(events, w.boss.id, w.heroes[3].id)
	near(taken[1].damage, 25, "a squeeze")
	near(taken[#taken].damage, 150, "the throw")
	assert(not w.heroes[3].statuses.Stun and #w.view.staged.held == 0, "free")
	events = advance(w, 3)
	assert(#cues(events, "Grab") == 1, "again 9 s after the first")
	for _ = 1, 10 do
		assert(#w.view.staged.held == 1, "still held")
		swing(w, w.heroes[2])
	end
	assert(#w.view.staged.held == 0 and not w.heroes[3].statuses.Stun, "10 hits free it")
	w.boss.staged.grabAt = 0
	advance(w, 0.1)
	assert(#w.view.staged.held == 1, "assert 367")
	cast(w, w.heroes[2], 0)
	assert(#w.view.staged.held == 0, "so does an ultimate")
	for _, slot in { 1, 2, 4 } do
		w.heroes[slot].hp = 0
		w.heroes[slot].alive = false
	end
	w.boss.staged.grabAt = 0
	advance(w, 0.5)
	assert(#w.view.staged.held == 0, "never the last one")
end)

-- ---- Apilfisk ----
check("Apilfisk: 40% less from plain hits; a crit opens the hide for 2 s", function()
	local w = setup("ApilfiskBoss")
	local archer = w.heroes[2]
	local hp = w.boss.hp
	swing(w, archer)
	near(hp - w.boss.hp, 600, "a plain arrow")
	archer.critChance = 1
	hp = w.boss.hp
	swing(w, archer)
	near(hp - w.boss.hp, 1000 * archer.critDamage, "a critical one")
	assert(not w.view.staged.up, "the hide is open")
	archer.critChance = 0
	hp = w.boss.hp
	swing(w, archer)
	near(hp - w.boss.hp, 1000, "a plain one through it")
	advance(w, 2)
	assert(w.view.staged.up, "shut again")
end)
check("Apilfisk: Morning Breath: 1.6x and 15 energy", function()
	local w = setup("ApilfiskBoss")
	for _, hero in w.heroes do
		hero.energy = 50
	end
	local all = hits(special(w), w.boss.id)
	assert(#all == 4, "assert 404")
	near(all[1].damage, 160, "the breath")
	near(w.heroes[1].energy, 35, "its energy")
end)
check("Apilfisk: Swallowed Whole: gone 6 s, 3% a second, 2.5x from inside, and back", function()
	local w = setup("ApilfiskBoss")
	toLine(w)
	local events = advance(w, 3.05)
	local first = cues(events, "Swallow")
	assert(#first == 1, "it swallows")
	local hero
	for _, f in w.heroes do
		if f.id == first[1].targets[1] then
			hero = f
		end
	end
	assert(hero.dust and w.view.staged.held[1] == hero.id, "assert 420")
	local hp = hero.hp
	events = advance(w, 5.8)
	near(hp - hero.hp, hero.maxHp * 0.15, "five bites")
	local inside = hits(events, hero.id, w.boss.id)
	assert(#inside >= 3, `{#inside} hits from inside`)
	near(inside[1].damage, 2500, "a hit from inside")
	advance(w, 0.3)
	assert(not hero.dust and hero.alive and #cues(w.events, "Spit") == 1, "spat out")
	events = advance(w, 6)
	assert(#cues(events, "Swallow") == 1, "again 12 s after the first")
	for _, f in w.heroes do
		if not f.dust then
			f.hp, f.alive = 0, false
		end
	end
	advance(w, 0.1)
	assert(not cues(w.events, "Spit")[3] and #cues(w.events, "Spit") == 2, "spat out when the others fell")
end)
check("Apilfisk: a hero can fall in there", function()
	local w = setup("ApilfiskBoss")
	toLine(w)
	advance(w, 3.05)
	for _, f in w.heroes do
		if f.dust then
			f.hp = 5
		end
	end
	local events = advance(w, 1.1)
	local fell = 0
	for _, e in events do
		fell += if e.kind == "Death" then 1 else 0
	end
	assert(fell == 1 and #w.view.staged.held == 0, `{fell} fell`)
	advance(w, 3)
end)

-- ---- Dwelleran ----
check("Dwelleran: a piece of soul every 4th claw: 8% less for the hero, 8% more for him, 6 at most", function()
	local w = setup("DwelleranBoss")
	local events = {}
	for _ = 1, 4 do
		events = swing(w, w.boss)
	end
	assert(#cues(events, "Bite") == 1 and w.view.staged.count == 1, `{w.view.staged.count} pieces`)
	local bitten = cues(events, "Bite")[1].targets[1]
	local hero
	for _, f in w.heroes do
		if f.id == bitten then
			hero = f
		end
	end
	near(hero.soulCut * 100, 8, "less damage")
	near(hits(swing(w, w.boss), w.boss.id)[1].damage, 108, "his next claw")
	local hp = w.boss.hp
	w.heroes[2].soulCut = 0.24
	swing(w, w.heroes[2])
	near(hp - w.boss.hp, 760, "an arrow with three pieces gone")
	w.heroes[2].soulCut = nil
	for _ = 1, 28 do
		swing(w, w.boss)
	end
	assert(w.view.staged.count == 6, `{w.view.staged.count} pieces`)
	near(hits(special(w), w.boss.id)[1].damage, 100 * (1.6 + 0.15 * 6), "Dinner Is Served")
	events = cast(w, w.heroes[2], 0)
	assert(w.view.staged.count == 4 and #cues(events, "SoulsBack")[1].targets == 2, "two shaken loose")
end)
check("Dwelleran: After Dark: souls back, half the attacks miss, an ultimate lights it for 4 s", function()
	local w = setup("DwelleranBoss")
	for _ = 1, 8 do
		swing(w, w.boss)
	end
	toLine(w)
	assert(w.view.staged.count == 0 and w.view.staged.up, "dark, and no souls")
	for _, hero in w.heroes do
		assert(not hero.soulCut, "assert 495")
	end
	near(hits(swing(w, w.boss), w.boss.id)[1].damage, 140, "a claw in the dark")
	local missed = 0
	for _ = 1, 120 do
		w.boss.hp = 50000
		for _, e in swing(w, w.heroes[2]) do
			missed += if e.kind == "Miss" and e.target == w.boss.id then 1 else 0
		end
	end
	assert(missed > 40 and missed < 80, `{missed} of 120 missed`)
	w.boss.hp = 50000
	local events = cast(w, w.heroes[2], 0)
	assert(#cues(events, "Light") == 1 and not w.view.staged.up, "light")
	near(w.boss.staged.taken, 1.2, "what he takes")
	near(hits(swing(w, w.boss), w.boss.id)[1].damage, 100, "a claw in the light")
	advance(w, 4)
	assert(w.view.staged.up and #cues(w.events, "Dark") == 1, "dark again")
end)

-- ---- Hydra ----
check("Hydra: every head has its own hero; more heads than heroes go round again", function()
	local w = setup("HydraBoss")
	local events = swing(w, w.boss)
	local all = hits(events, w.boss.id)
	assert(#all == 3 and #cues(events, "Breath")[1].targets == 2, `{#all} hits`)
	near(all[1].damage, 36, "a head")
	w.boss.staged.heads = 6
	all = hits(swing(w, w.boss), w.boss.id)
	local sum, struck = 0, {}
	for _, h in all do
		sum += h.damage
		struck[h.target] = true
	end
	near(sum, 6 * 36, "six heads")
	local count = 0
	for _ in struck do
		count += 1
	end
	assert(count == 4, `{count} heroes`)
	near(hits(special(w), w.boss.id)[1].damage, 6 * 36, "All Together Now")
	assert(w.heroes[1].statuses.Burn, "Burn")
end)
check("Hydra: 8% cuts a head, two grow back after 3 s, one if an ultimate burns the stump", function()
	local w = setup("HydraBoss")
	w.heroes[2].attack = 8100
	local events = swing(w, w.heroes[2])
	assert(#cues(events, "Cut") == 1 and w.view.staged.count == 2 and w.view.staged.up, "a head is off")
	events = advance(w, 3.05)
	assert(#cues(events, "Regrown") == 1 and w.view.staged.count == 4 and not w.view.staged.up, "two grew")
	swing(w, w.heroes[2])
	assert(w.view.staged.count == 3, "assert 546")
	w.heroes[3].attack = 1
	events = cast(w, w.heroes[3], 0)
	assert(#cues(events, "Burned") == 1 and w.view.staged.count == 4, `{w.view.staged.count} heads`)
	for _ = 1, 3 do
		w.boss.hp = 90000
		swing(w, w.heroes[2])
		advance(w, 3.1)
	end
	assert(w.view.staged.count == 6, `{w.view.staged.count} heads, 6 at most`)
	w = setup("HydraBoss")
	w.heroes[2].attack = 4000
	cast(w, w.heroes[2], 0.5)
	assert(w.view.staged.count == 2 and #cues(w.events, "Burned") == 0, "the ultimate that cut it doesn't burn it")
end)
check("Hydra: the last head heals half of what it lost in 6 s, or chokes on more than 20%", function()
	local w = setup("HydraBoss")
	toLine(w)
	assert(w.view.staged.count >= 3 and not w.view.staged.up, `{w.view.staged.count} heads`)
	local hp = w.boss.hp
	w.heroes[2].attack = 4000
	swing(w, w.heroes[2])
	near(hp - w.boss.hp, 4000, "an arrow")
	local events = advance(w, 6)
	assert(#cues(events, "Regrow") == 1, "it heals")
	near(hp - w.boss.hp, 2000, "half of it")
	near(hits(swing(w, w.boss), w.boss.id)[1].damage, 44, "a head now")
	w.heroes[2].attack = 21000
	w.boss.staged.regrowAt = w.b.elapsed + 2
	swing(w, w.heroes[2])
	hp = w.boss.hp
	events = advance(w, 2.1)
	assert(#cues(events, "Choke") == 1 and w.boss.statuses.Stun and w.boss.hp == hp, "it chokes")
	assert(#hits(swing(w, w.boss), w.boss.id) == 0, "and does nothing")
	advance(w, 1.6)
	assert(not w.boss.statuses.Stun, "assert 581")
end)

check("the state goes with a rejoin, on its own copy", function()
	local w = setup("DwelleranBoss")
	for _ = 1, 4 do
		swing(w, w.boss)
	end
	local view = sim.snapshot(w.b).stage
	assert(view.raidBoss == "DwelleranBoss" and view.raidState.staged.count == 1, "assert 590")
	assert(view.raidState.staged ~= w.view.staged and view.raidState.staged.held ~= w.view.staged.held, "assert 591")
end)
check("they're neutral: no origin, and nobody is Strong or Weak while origins count", function()
	-- One hero of each origin.
	local squads, seen = { {}, {} }, {}
	local ids = {}
	for id in heroes do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ids do
		local origin = heroes[id].origin
		if heroes[id].rarity == "Rare" and not seen[origin] then
			seen[origin] = true
			table.insert(squads[if #squads[1] < 3 then 1 else 2], id)
		end
	end
	assert(#squads[1] == 3 and #squads[2] == 3, "six origins")
	-- The hits of 25 s that weren't Even, and whether both sides hit at all.
	local function uneven(id, squad, origin)
		local w = setup(id, squad)
		w.b.origins = true
		w.boss.origin = origin or w.boss.origin
		local count, dealt, taken = 0, false, false
		for _ = 1, 30 * 25 do
			for _, f in w.b.fighters do
				f.hp = f.maxHp
			end
			for _, e in sim.step(w.b, FRAME) do
				if e.matchup and e.matchup ~= "Even" then
					count += 1
				end
				if e.kind == "Attack" or e.kind == "UltimateHit" or e.damage then
					taken = taken or e.source == w.boss.id
					dealt = dealt or e.source ~= w.boss.id
				end
			end
		end
		assert(dealt and taken, `{id}: both sides hit`)
		return count
	end
	for _, boss in fights.BOSSES do
		assert(boss.origin == nil and enemies[boss.id].origin == nil, boss.id)
		for _, squad in squads do
			local count = uneven(boss.id, squad)
			assert(count == 0, `{boss.id}: {count} uneven hits`)
		end
	end
	-- (With an origin there would be some.)
	assert(uneven("HydraBoss", squads[1], "Tech") + uneven("HydraBoss", squads[2], "Tech") > 0, "origins count here")
end)

check("Dark Bolt stops their ultimates too", function()
	for _, boss in fights.BOSSES do
		local w = setup(boss.id, { "Trunk", "DarkBolt", "AgentHero", "Mpaku" })
		w = nil
		local team = {}
		for slot, name in { "Trunk", "DarkBolt", "AgentHero", "Mpaku" } do
			team[slot] = { id = name, slot = slot, level = 1, grade = 0 }
		end
		local b = sim.new(team, Random.new(7), 1, false, nil, fights.plan(boss.id))
		local him = b.raid.boss
		for _, f in b.fighters do
			f.hp, f.maxHp = 1e8, 1e8
		end
		local starts, casts, hushed = 0, 0, 0
		for _ = 1, 30 * 26 do
			for _, e in sim.step(b, FRAME) do
				if e.kind == "UltimateStart" and e.id == him.id then
					starts += 1
				elseif e.kind == "Ultimate" and e.id == him.id then
					casts += 1
				elseif e.kind == "FighterProc" and e.cue == "Hush" then
					hushed += 1
				end
			end
		end
		assert(hushed == 1 and starts >= 2 and casts == starts - 1, `{boss.id}: {starts} {casts} {hushed}`)
	end
end)

config.DAMAGE_SPREAD = spread
table.insert(lines, if failed == 0 then "ALL OK" else `{failed} FAILED`)
return table.concat(lines, "\n")
