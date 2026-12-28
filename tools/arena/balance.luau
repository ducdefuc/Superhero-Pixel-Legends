-- How often the arena's attacker wins, by tier, and how long the fights last (docs/ARENA.md). Run on a local Studio
-- playtest server. Each fight is four random heroes at some level against four others at a share of their power, with
-- origins on and a week's rule in turn, both sides on AUTO and the arena's time limit.
-- Returns one line for each level and share: wins, mean seconds, fights that ran out of time.
-- `SHARES` are the middles of SAFE, EVEN and RISKY and of SAFE's help after two losses.
local f = game.ReplicatedStorage.Features
local Config = require(f.Arena.ArenaConfig)
local Teams = require(f.Arena.ArenaTeams)
local Weeks = require(f.Arena.ArenaWeeks)
local BattleConfig = require(f.Battle.BattleConfig)
local sim = require(game.ServerScriptService.Server.Battle.BattleSim)
local Samples = require(game.ServerScriptService.Server.Arena.ArenaSamples)
local dt = 1 / BattleConfig.TICK_RATE
local FIGHTS = 40
-- A level each, then a grade each (101 to 105), then ascended (106).
local STEPS = { 5, 25, 60, 100, 106 }
local LAST = 106
local function middle(rules)
	return (rules.low + rules.high) / 2
end
local SHARES = {
	{ "HELP", middle(Config.HELP) },
	{ "SAFE", middle(Config.RULES.Safe) },
	{ "EVEN", middle(Config.RULES.Even) },
	{ "RISKY", middle(Config.RULES.Risky) },
}

local function health(battle)
	local hp, total = 0, 0
	for index = 1, #battle.team do
		hp += math.max(0, battle.fighters[index].hp)
		total += battle.fighters[index].maxHp
	end
	return hp / total
end

-- Four random heroes as near to this power as levels and grades get, within 6%.
local function teamAt(random, power)
	for _ = 1, 60 do
		local seed = random:NextInteger(1, 1e6)
		local low, high = 1, LAST
		while low < high do
			local middle = (low + high + 1) // 2
			if Teams.power(Samples.team(Random.new(seed), middle)) <= power then
				low = middle
			else
				high = middle - 1
			end
		end
		local team = Samples.team(Random.new(seed), low)
		if math.abs(Teams.power(team) / power - 1) < 0.06 then
			return team
		end
	end
	return nil
end

local rows = {}
for _, step in STEPS do
	for _, share in SHARES do
		local wins, seconds, late, fights, total = 0, 0, 0, 0, 0
		for seed = 1, FIGHTS do
			local random = Random.new(seed * 7 + step * 1000)
			local mine = Samples.team(random, step)
			local theirs = teamAt(random, Teams.power(mine) * share[2])
			if theirs == nil then
				continue
			end
			fights += 1
			total += Teams.power(mine)
			local battle = sim.duel(
				Teams.members(mine),
				Teams.members(theirs),
				nil,
				nil,
				random,
				{ origins = true, week = Weeks.rule(1 + seed % 2, 1 + seed // 2 % 4), health = Config.HEALTH }
			)
			local second = seed % 2 == 0
			local alive, theirsAlive = true, true
			while alive and theirsAlive and battle.elapsed < Config.FIGHT_SECONDS do
				local _
				_, alive, theirsAlive = sim.duelStep(battle, dt, second)
				second = not second
			end
			if alive and theirsAlive then
				late += 1
				alive = health(battle) > health(battle.rival)
			end
			wins += if alive then 1 else 0
			seconds += battle.elapsed
		end
		table.insert(
			rows,
			string.format(
				"%dK %s x%.2f: %d%% won of %d, %.0fs, %d out of time",
				total / fights / 1000,
				share[1],
				share[2],
				math.round(wins / fights * 100),
				fights,
				seconds / fights,
				late
			)
		)
		task.wait()
	end
end
return table.concat(rows, "\n")
