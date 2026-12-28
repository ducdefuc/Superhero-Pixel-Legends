-- How long arena fights last and who wins them when both teams' health is times something (ArenaConfig.HEALTH,
-- docs/ARENA.md). Run on a Studio playtest's Server as `require(module)(healths, live, pairs)`.
-- `live`: the teams are real players' DEFENSE teams, read from the live game's stores. It only reads, and only totals
-- come out, no names. Otherwise they're ArenaSamples' made-up teams.
-- One line for each health: battle seconds (median, and from the 10th to the 90th of 100), seconds watched (with the
-- pauses of the ultimates), ultimates a fight, fights where nobody used one, fights out of time, and the attacker's
-- wins on SAFE, EVEN and RISKY.
local replicated = game:GetService("ReplicatedStorage")
local server = game:GetService("ServerScriptService").Server
local features = replicated.Features
local Config = require(features.Arena.ArenaConfig)
local Teams = require(features.Arena.ArenaTeams)
local Weeks = require(features.Arena.ArenaWeeks)
local BattleConfig = require(features.Battle.BattleConfig)
local HeroStats = require(features.Heroes.HeroStats)
local Samples = require(server.Arena.ArenaSamples)
local Store = require(server.Arena.ArenaStore)
local BattleSim = require(server.Battle.BattleSim)

local TICK = 1 / BattleConfig.TICK_RATE
local MOST_CARDS = 90

local function liveTeams()
	local backend = Store.roblox()
	local DataStoreService = game:GetService("DataStoreService")
	local ids = {}
	local pages = DataStoreService:GetOrderedDataStore(Config.POWER_STORE):GetSortedAsync(true, 100)
	for _ = 1, 10 do
		for _, entry in pages:GetCurrentPage() do
			table.insert(ids, tonumber(entry.key))
		end
		if pages.IsFinished then
			break
		end
		pages:AdvanceToNextPageAsync()
	end
	local teams = {}
	local gap = math.max(1, #ids / MOST_CARDS)
	for index = 1, MOST_CARDS do
		local id = ids[math.floor((index - 1) * gap) + 1]
		if id == nil then
			break
		end
		local ok, value = pcall(backend.getCard, id)
		local card = if ok then Teams.cleanCard(value) else nil
		if card and #card.team.heroes > 0 then
			table.insert(teams, card.team)
		end
	end
	return teams, #ids
end

local function sampleTeams()
	local random = Random.new(11)
	local teams = {}
	for step = 1, HeroStats.MAX_LEVEL + 6 do
		for _ = 1, 3 do
			table.insert(teams, Samples.team(random, step))
		end
	end
	return teams, #teams
end

local function share(battle)
	local hp, total = 0, 0
	for index = 1, #battle.team do
		hp += math.max(0, battle.fighters[index].hp)
		total += battle.fighters[index].maxHp
	end
	return hp / total
end

return function(healths, live, pairsWanted)
	local teams, known = (if live then liveTeams else sampleTeams)()
	local powers = {}
	for index, team in teams do
		powers[index] = Teams.power(team)
	end
	-- The same fights for every health.
	local random = Random.new(5)
	local fights = {}
	local counts = { Safe = 0, Even = 0, Risky = 0 }
	for _ = 1, 200000 do
		local a, b = random:NextInteger(1, #teams), random:NextInteger(1, #teams)
		if a ~= b and #teams[a].heroes == 4 and #teams[b].heroes == 4 then
			local ratio = powers[b] / powers[a]
			for _, tier in Config.TIERS do
				local rules = Config.RULES[tier]
				if ratio >= rules.low and ratio <= rules.high and counts[tier] < pairsWanted then
					counts[tier] += 1
					table.insert(fights, { a = a, b = b, tier = tier, seed = random:NextInteger(1, 1e9) })
				end
			end
		end
	end
	local lines = { `{#teams} teams of {known}, {#fights} fights` }
	local since = os.clock()
	for _, health in healths do
		local seconds, watched, casts, without, late = {}, 0, 0, 0, 0
		local wins = { Safe = 0, Even = 0, Risky = 0 }
		for _, fight in fights do
			local seed = fight.seed
			local battle = BattleSim.duel(
				Teams.members(teams[fight.a]),
				Teams.members(teams[fight.b]),
				teams[fight.a].pet,
				teams[fight.b].pet,
				Random.new(seed),
				{ origins = true, week = Weeks.rule(1, 1 + seed % 4), health = health }
			)
			local second = seed % 2 == 0
			local mine, theirs, used, ticks = true, true, 0, 0
			while mine and theirs and battle.elapsed < Config.FIGHT_SECONDS and ticks < 6000 do
				local events
				events, mine, theirs = BattleSim.duelStep(battle, TICK, second)
				second = not second
				ticks += 1
				for _, event in events do
					if event.kind == "UltimateStart" then
						used += 1
					end
				end
			end
			if mine and theirs then
				late += 1
				mine = share(battle) > share(battle.rival)
			end
			wins[fight.tier] += if mine then 1 else 0
			table.insert(seconds, battle.elapsed)
			watched += ticks * TICK
			casts += used
			without += if used == 0 then 1 else 0
			if os.clock() - since > 0.2 then
				task.wait()
				since = os.clock()
			end
		end
		table.sort(seconds)
		local count = #seconds
		table.insert(
			lines,
			string.format(
				"x%.2f: %.0fs (%.0f to %.0f), watched %.0fs, %.1f ultimates, %d%% without, %d%% out of time | SAFE %d%%, EVEN %d%%, RISKY %d%%",
				health,
				seconds[math.ceil(count / 2)],
				seconds[math.ceil(count * 0.1)],
				seconds[math.ceil(count * 0.9)],
				watched / count,
				casts / count,
				math.round(without / count * 100),
				math.round(late / count * 100),
				math.round(wins.Safe / math.max(1, counts.Safe) * 100),
				math.round(wins.Even / math.max(1, counts.Even) * 100),
				math.round(wins.Risky / math.max(1, counts.Risky) * 100)
			)
		)
	end
	return table.concat(lines, "\n")
end
