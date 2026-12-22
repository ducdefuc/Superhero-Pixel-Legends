-- The standard hero comparison (owner, 2026-12-22): everyone at level 100, first as a new pull (+0,
-- not ascended), then maxed (+5, and ascended if they can). A new pull should beat a maxed hero of the
-- rarity below (HeroStats.RARITY_STATS). Run on a local Studio playtest server. No gear, emblem, Bond
-- or pet. Each hero takes its class's place beside maxed Rares. Returns one line per hero: class,
-- rarity, id, then for new and for maxed: power, the mean last wave cleared from wave 80 to the first
-- defeat (24 seeds) and mean seconds to beat a boss with light attacks (8 seeds).
local f = game.ReplicatedStorage.Features
local stats = require(f.Heroes.HeroStats)
local defs = require(f.Heroes.HeroDefinitions)
local config = require(f.Battle.BattleConfig)
local sim = require(game.ServerScriptService.Server.Battle.BattleSim)
local dt = 1 / config.TICK_RATE
local LEVEL, MAX_GRADE, START = 100, 5, 80
local WAVE_SEEDS, BOSS_SEEDS = 24, 8
local ROLES = { "Tank", "Fighter", "Range", "Support" }
local others = { Tank = "Mpaku", Fighter = "AgentHero", Range = "ArrowHero", Support = "NicholasFurios" }
local plan = {
	key = "balance",
	difficulty = "Normal",
	rounds = { { "GreenImpBoss" } },
	hpScale = 420,
	attackScale = 12,
}

local function party(id, maxed)
	local team = {}
	for i, role in ROLES do
		local mine = defs[id].role == role
		local who = if mine then id else others[role]
		local full = maxed or not mine
		team[i] = {
			id = who,
			slot = i,
			level = LEVEL,
			grade = if full then MAX_GRADE else 0,
			ascended = full and stats.canAscend(who),
		}
	end
	return team
end

local function waves(id, maxed, seed)
	local battle = sim.new(party(id, maxed), Random.new(seed), START, false)
	battle.auto = true
	local best = START - 1
	for _ = 1, math.ceil(1500 / dt) do
		for _, e in sim.step(battle, dt) do
			if e.kind == "WaveCleared" then
				best = math.max(best, e.wave)
			elseif e.kind == "Defeat" then
				return best
			end
		end
	end
	error("Stalled Infinite fight")
end

local function boss(id, maxed, seed)
	local battle = sim.new(party(id, maxed), Random.new(seed), 1, false, nil, plan)
	battle.auto = true
	for _ = 1, math.ceil(900 / dt) do
		for _, e in sim.step(battle, dt) do
			if e.kind == "StageOver" then
				assert(e.won, "Lost to the boss: " .. id)
				return e.seconds
			end
		end
	end
	error("Stalled boss fight")
end

local ids = {}
for id in defs do
	table.insert(ids, id)
end
table.sort(ids)
local rows = {}
for _, id in ids do
	local row = `{defs[id].role},{defs[id].rarity},{id}`
	for _, maxed in { false, true } do
		local cleared, seconds = 0, 0
		for seed = 1, WAVE_SEEDS do
			cleared += waves(id, maxed, seed)
			if seed % 6 == 0 then
				task.wait()
			end
		end
		for seed = 1, BOSS_SEEDS do
			seconds += boss(id, maxed, seed)
		end
		task.wait()
		local power = stats.power(id, LEVEL, if maxed then MAX_GRADE else 0, nil, maxed and stats.canAscend(id))
		row ..= string.format(",%d,%.1f,%.0f", power, cleared / WAVE_SEEDS, seconds / BOSS_SEEDS)
	end
	table.insert(rows, row)
end
return table.concat(rows, "\n")
