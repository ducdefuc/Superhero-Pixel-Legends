-- The 28 new heroes (docs/NEW_HEROES.md), base and ascended, in every mode with a fight: story bosses, Boss
-- Rush, their origin's Origin Boss on Nightmare, the four raids (alone, and as a party of four with two of the same hero), Emperor God,
-- the three World Bosses, Infinite and duels. Run on a Studio playtest server; synthetic saves only, AUTO on.
-- Every tick it checks that HP, energy and damage are real numbers in their range and that events name
-- fighters that exist; every fight has to end, and every hero has to fire its ultimate in every mode.
-- ServerStorage's attributes pick what runs: "ModesIds" (a comma list, all 28 by default) and "ModesSeeds"
-- (2 by default). Returns one line for each form: wins/fights (mean seconds of the wins) for each mode, the
-- World Boss damage in seconds of an average team's (WorldBossRules.teamDps), then what was wrong.
local ServerStorage = game:GetService("ServerStorage")
local f = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local sim = require(server.Battle.BattleSim)
local progress = require(server.PlayerData.Progress)
local armory = require(server.Gear.Armory)
local stats = require(f.Heroes.HeroStats)
local pets = require(f.Pets.PetStats)
local heroes = require(f.Heroes.HeroDefinitions)
local story = require(f.Story.StoryRules)
local rush = require(f.BossRush.BossRushRules)
local originRules = require(f.OriginBoss.OriginBossRules)
local origins = require(f.OriginBoss.OriginBossDefinitions)
local raidRules = require(f.Raids.RaidsRules)
local raids = require(f.Raids.RaidsDefinitions)
local worldRules = require(f.WorldBoss.WorldBossRules)
local worlds = require(f.WorldBoss.WorldBossDefinitions)
local dt = 1 / require(f.Battle.BattleConfig).TICK_RATE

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
local picked = ServerStorage:GetAttribute("ModesIds")
local ids = if picked and picked ~= "" then string.split(picked, ",") else NEW
local SEEDS = ServerStorage:GetAttribute("ModesSeeds") or 2

local ROLES = { "Tank", "Fighter", "Range", "Support" }
local OTHERS = { Tank = "AngryHero", Fighter = "ThunderHero", Range = "StormMutant", Support = "JeanGravy" }

-- The balance scripts' ten benchmark Mythics, S quality at +10, with Bond 10, an emblem and a 5-star Allyoth.
local GEAR = {
	{ "BosspinsEnergyCane", "CrimsonConquerorsGauntlet", "ElectricsLightningCore" },
	{ "ColdSoldiersBionicArm", "MakersCerebralHelmet", "GreenImpsGlider" },
	{ "CowseyesAdamantiumSai", "InfernalSovereignsCrown", "Draupnir" },
	{ "DrSquidsMechanicalArms" },
}
local PET: any = { petId = "Allyoth", quality = 1, stars = 5 }

-- One hero as the server builds it from a save: level 100 and +5, ascended if it's asked for and can be.
local function member(data, id, slot, ascended)
	data.emblems[id] = "Avengers"
	for _, gearId in GEAR[slot] do
		local piece = assert(armory.give(data, gearId, 1), "No gear " .. gearId)
		piece.hero = id
		piece.level = 10
	end
	local hero = data.heroes[id]
	hero.level, hero.grade, hero.bondLevel = stats.MAX_LEVEL, 5, 10
	hero.ascended = if ascended and stats.ascendProblem(id, hero, 1e6) == nil then true else nil
	return assert(progress.battleMember(data, id, slot), "Invalid hero " .. id)
end

local function powerOf(team)
	local passive = pets.passive(PET.petId, PET.quality, PET.stars)
	local power = 0
	for _, m in team do
		power += stats.power(m.id, m.level, m.grade, stats.addBonuses(m.gear, passive), m.ascended)
	end
	return power
end

-- The hero in its class's place, with three Mythics; or with the best three others of its origin.
local function squad(id, ascended, origin: string?)
	local data = progress.template()
	progress.giveAllHeroes(data)
	data.gear = {}
	local team = {}
	if origin then
		team[1] = member(data, id, 1, ascended)
		for _, other in progress.bestTeam(data, origin) do
			if other ~= id and #team < 4 then
				table.insert(team, (member(data, other, #team + 1, true)))
			end
		end
		return team
	end
	for slot, role in ROLES do
		local mine = heroes[id].role == role
		team[slot] = member(data, if mine then id else OTHERS[role], slot, ascended or not mine)
	end
	return team
end

-- Four players: two of them bring this hero, one of them ascended if it can be.
local function party(id, ascended)
	local team = {}
	local others = {}
	for _, role in ROLES do
		if role ~= heroes[id].role then
			table.insert(others, OTHERS[role])
		end
	end
	for owner, who in { id, id, others[1], others[2] } do
		local data = progress.template()
		progress.giveAllHeroes(data)
		data.gear = {}
		local m = member(data, who, owner, ascended or owner > 2)
		m.ownerId = owner
		m.ownerEmblem = data.emblems[who]
		team[owner] = m
	end
	return team
end

local function real(x): boolean
	return typeof(x) == "number" and x == x and math.abs(x) <= 1e15
end

-- Watches one battle: what's wrong goes in `bad`, once each.
local function watcher(bad, where)
	-- (The pet's hits come from 0.)
	local known = { [0] = true }
	local function note(text)
		bad[`{where}: {text}`] = true
	end
	return function(battle, events)
		for _, unit in battle.fighters do
			known[unit.id] = true
			if not real(unit.hp) or not real(unit.maxHp) then
				note(`{unit.defId} HP {unit.hp}/{unit.maxHp}`)
			elseif unit.hp < 0 or unit.hp > unit.maxHp + 0.001 then
				note(`{unit.defId} HP out of range {unit.hp}/{unit.maxHp}`)
			elseif unit.alive ~= (unit.hp > 0) then
				note(`{unit.defId} alive {unit.alive} at {unit.hp} HP`)
			end
			if unit.side == "Hero" and not real(unit.energy) then
				note(`{unit.defId} energy {unit.energy}`)
			end
			if not real(unit.x) then
				note(`{unit.defId} x {unit.x}`)
			end
		end
		for _, e in events do
			if e.kind == "Hit" and (not real(e.damage) or e.damage < 0) then
				note(`a hit for {e.damage}`)
			end
			if e.kind == "Hit" or e.kind == "FighterProc" then
				if not known[e.target] then
					note(`{e.kind} {e.cue or ""} on nobody ({e.target})`)
				elseif not known[e.source] then
					note(`{e.kind} {e.cue or ""} by nobody ({e.source})`)
				end
			end
		end
	end
end

-- Plays a battle to its end. Returns whether it was won, its seconds and how often fighters `mine` cast.
local function play(battle, mine, bad, where, done)
	local watch = watcher(bad, where)
	local casts = 0
	for frame = 1, math.ceil(700 / dt) do
		local events = sim.step(battle, dt)
		watch(battle, events)
		if frame % 97 == 0 then
			-- A player who rejoins gets this.
			sim.snapshot(battle)
		end
		for _, e in events do
			if e.kind == "Ultimate" and mine[e.id] then
				casts += 1
			end
			local result = done(e)
			if result ~= nil then
				return result, frame * dt, casts
			end
		end
		if frame % 1500 == 0 then
			task.wait()
		end
	end
	bad[`{where}: didn't end in 700 s`] = true
	return false, 700, casts
end

local function stageDone(e)
	if e.kind == "StageOver" then
		return e.won == true
	end
	return nil
end

local rows, failed = {}, 0
for _, id in ids do
	for _, ascended in if stats.canAscend(id) then { false, true } else { false } do
		local bad = {}
		local row = { id .. (if ascended then "+" else "") }
		-- `make(seed)` returns the battle and the places of the heroes to count casts for.
		local function mode(name, make, done)
			local wins, seconds, casts, fights = 0, 0, 0, 0
			for seed = 1, SEEDS do
				local ok, problem = pcall(function()
					local battle, slots = make(seed)
					local mine = {}
					for _, slot in slots do
						mine[battle.fighters[slot].id] = true
					end
					local won, took, cast = play(battle, mine, bad, name, done or stageDone)
					fights += 1
					casts += cast
					if won then
						wins += 1
						seconds += took
					end
				end)
				if not ok then
					bad[`{name}: ERROR {problem}`] = true
				end
				task.wait()
			end
			if casts == 0 then
				bad[`{name}: never cast`] = true
			end
			table.insert(
				row,
				string.format("%s %d/%d(%.0f)", name, wins, fights, if wins > 0 then seconds / wins else 0)
			)
		end
		local team = squad(id, ascended)
		local place = table.find(ROLES, heroes[id].role)
		local function solo(plan)
			return function(seed)
				local battle: any = sim.new(team, Random.new(seed), 1, true, PET, plan)
				battle.auto = true
				return battle, { place }
			end
		end
		mode("story1", solo(assert(story.plan("1-10-6", "Hard"))))
		mode("story2", solo(assert(story.plan("2-10-4", "Normal"))))
		mode("rush", solo(rush.plan()))
		for _, boss in origins.BOSSES do
			if boss.origin == heroes[id].origin then
				local own = squad(id, ascended, boss.origin)
				mode("origin", function(seed)
					local battle: any = sim.new(own, Random.new(seed), 1, true, PET, originRules.plan(boss, 3))
					battle.auto = true
					return battle, { 1 }
				end)
			end
		end
		for index, boss in raids.BOSSES do
			mode("raid" .. index, solo(raidRules.plan(boss, 2)))
		end
		mode("emperor", solo(raidRules.plan(raids.byId.EmperorGodBoss, 2)))
		local four = party(id, ascended)
		mode("party", function(seed)
			local battle: any =
				sim.new(four, Random.new(seed), 1, true, PET, raidRules.plan(raids.BOSSES[1 + seed % #raids.BOSSES], 2))
			battle.ownerAuto = { true, true, true, true }
			return battle, { 1, 2 }
		end)
		local power = powerOf(team)
		local dealt = {}
		for index, boss in worlds.BOSSES do
			local sum = 0
			mode("world" .. index, function(seed)
				local battle: any =
					sim.new(team, Random.new(seed), 1, false, PET, worldRules.plan(boss, power, 1e15, 1e15))
				battle.auto = true
				dealt.battle = battle
				return battle, { place }
			end, function(e)
				if e.kind == "StageOver" then
					sum += dealt.battle.world.view.dealt
					return true
				end
				return nil
			end)
			table.insert(row, string.format("=%.0f", sum / SEEDS / worldRules.teamDps(power)))
		end
		mode("infinite", function(seed)
			local battle: any = sim.new(team, Random.new(seed), 78, false, PET)
			battle.auto = true
			return battle, { place }
		end, function(e)
			if e.kind == "Defeat" or (e.kind == "WaveCleared" and e.wave == 90) then
				return e.kind == "WaveCleared"
			end
			return nil
		end)
		-- A duel against the other form.
		for seed = 1, SEEDS do
			local ok, problem = pcall(function()
				local battle: any = sim.duel(team, squad(id, not ascended), PET, PET, Random.new(seed))
				local watch = watcher(bad, "duel")
				for frame = 1, math.ceil(300 / dt) do
					local events, a, b = sim.duelStep(battle, dt, frame % 2 == 0)
					watch(battle, events)
					if not a or not b then
						break
					end
					if frame % 1500 == 0 then
						task.wait()
					end
				end
			end)
			if not ok then
				bad[`duel: ERROR {problem}`] = true
			end
		end
		local list = {}
		for text in bad do
			table.insert(list, text)
		end
		table.sort(list)
		failed += #list
		table.insert(
			rows,
			table.concat(row, " ") .. (if #list > 0 then "\n  BAD " .. table.concat(list, "\n  BAD ") else "")
		)
		ServerStorage:SetAttribute("Modes", #rows)
		task.wait()
	end
end
return `{failed} problems\n{table.concat(rows, "\n")}`
