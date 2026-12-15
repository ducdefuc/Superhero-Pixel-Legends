-- Controlled long fights on a local Studio playtest server. An asterisk selects ascension.
local f = game.ReplicatedStorage.Features
local defs = require(f.Heroes.HeroDefinitions)
local sim = require(game.ServerScriptService.Server.Battle.BattleSim)
local dt = 1 / require(f.Battle.BattleConfig).TICK_RATE
local seeds = 16
local ids = {
	"ProfessorMagnet",
	"RedWitch",
	"Onslay",
	"DrDemice",
	"Hellene",
	"Hellene*",
	"MadRobot*",
	"StormMutant*",
	"EbonyMao",
	"EbonyMao*",
	"WingedHero",
	"WingedHero*",
	"ElectricHero*",
	"SorcererHero",
	"SorcererHero*",
	"JeanGravy*",
	"Oracle",
	"InvisibleHero",
	"RockHero",
	"RockHero*",
	"JuggTitan*",
	"StoneGiant*",
	"ClawMutant",
	"ClawMutant*",
	"PantherHero*",
	"SpiderHero*",
	"RingHero*",
	"ThunderHero*",
	"SymbioteFather",
	"AzureMarvel",
	"Athena",
}
-- Neutral matchups. Each fixture supplies enemies, HP scale and attack scale.
local scenarios = {
	{ { "Hob", "Hob", "Hob" }, 100, 12 },
	{ { "GreenImpBoss" }, 150, 21 },
}
local function party(id, ascended)
	local team = {}
	for i, other in { "Mpaku", "AgentHero", "ArrowHero", "NicholasFurios" } do
		local match = defs[id].role == defs[other].role
		team[i] = { id = if match then id else other, slot = i, level = 60, grade = 2, ascended = match and ascended }
	end
	return team
end
local function run(team, plan, seed)
	local b = sim.new(team, Random.new(seed), 1, false, nil, plan)
	b.auto = true
	local specials = 0
	for _ = 1, math.ceil(600 / dt) do
		for _, e in sim.step(b, dt) do
			if e.kind == "UltimateStart" and e.id > #team then
				specials += 1
			end
			if e.kind == "StageOver" then
				return e, specials
			end
		end
	end
	error("Stalled stage")
end
-- Infinite with the same team. Stop on the first defeat, wave 80 or the clock.
local function waves(team)
	local clears, defeats, full = 0, 0, 0
	for seed = 1, 32 do
		local b = sim.new(team, Random.new(seed), 75, false)
		b.auto = true
		local best = 74
		local dead = false
		for _ = 1, math.ceil(600 / dt) do
			for _, e in sim.step(b, dt) do
				if e.kind == "WaveCleared" then
					best = math.max(best, e.wave)
				elseif e.kind == "Defeat" then
					dead = true
				end
			end
			if dead or best >= 80 or b.elapsed >= 90 then
				break
			end
		end
		assert(dead or best >= 80 or b.elapsed >= 90, "Stalled Infinite fight")
		clears += best - 74
		if dead then
			defeats += 1
		end
		if best >= 80 then
			full += 1
		end
		if seed % 4 == 0 then
			task.wait()
		end
	end
	return { clears, defeats, full }
end
-- Per form, return wins, mean winning seconds and total falls for each
-- fixture, then boss cut-ins and Infinite clears, defeats and full runs.
local rows = {}
for _, name in ids do
	local id, n = string.gsub(name, "%*$", "")
	local team = party(id, n == 1)
	local row = { name }
	for _, scenario in scenarios do
		local plan = {
			key = "balance",
			difficulty = "Normal",
			rounds = { scenario[1] },
			hpScale = scenario[2],
			attackScale = scenario[3],
		}
		local wins, seconds, falls, specials = 0, 0, 0, 0
		for seed = 1, seeds do
			local e, count = run(team, plan, seed)
			if e.won then
				wins += 1
				seconds += e.seconds
			end
			falls += e.falls
			specials += count
			if seed % 4 == 0 then
				task.wait()
			end
		end
		table.insert(row, wins)
		table.insert(row, math.round(seconds * 10 / math.max(wins, 1)) / 10)
		table.insert(row, falls)
		if #scenario[1] == 1 then
			table.insert(row, specials)
		end
	end
	for _, v in waves(team) do
		table.insert(row, v)
	end
	table.insert(rows, row)
end
return rows
