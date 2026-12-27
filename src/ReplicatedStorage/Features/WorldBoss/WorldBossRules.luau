--!strict
-- The World Boss's rules on plain data (docs/WORLD_BOSS.md): the window and boss for a time, the
-- bags for a damage and a rank, halving, the piece roll, and the save's `worldBoss` block.

local Features = script.Parent.Parent
local PlayerDataTypes = require(Features.PlayerData.PlayerDataTypes)
local BattleTypes = require(Features.Battle.BattleTypes)
local BossScaling = require(Features.Battle.BossScaling)
local Config = require(script.Parent.WorldBossConfig)
local Definitions = require(script.Parent.WorldBossDefinitions)

type Save = PlayerDataTypes.WorldBossSave
type Boss = Definitions.Boss

local Rules = {}

-- The window a time is in: windows are numbered from the Unix epoch, 6 a UTC day.
function Rules.windowOf(time: number): number
	return math.floor(time / Config.WINDOW_SECONDS)
end

function Rules.windowStart(window: number): number
	return window * Config.WINDOW_SECONDS
end

function Rules.windowEnd(window: number): number
	return (window + 1) * Config.WINDOW_SECONDS
end

-- When the boss escapes if still alive (ALIVE_SECONDS after spawn, capped at windowEnd).
function Rules.escapeAt(window: number): number
	return math.min(Rules.windowStart(window) + Config.ALIVE_SECONDS, Rules.windowEnd(window))
end

-- The boss of a window (1 to 3 in WorldBossDefinitions.BOSSES): Galaxus, Infinity, The Above All in
-- turn, one step further on each UTC day, so over three days each boss comes at every hour, and no
-- boss comes twice in a row (also across midnight).
function Rules.bossIndex(window: number): number
	local perDay = Config.DAY_SECONDS // Config.WINDOW_SECONDS
	local day = window // perDay
	local count = #Definitions.BOSSES
	return (window % perDay + day) % count + 1
end

function Rules.bossOf(window: number): Boss
	return Definitions.BOSSES[Rules.bossIndex(window)]
end

-- His HP for a window, from the config as it is when the window starts.
function Rules.hpOf(boss: Boss): number
	return Config.HP[boss.id] or 0
end

-- An average team's damage a second at `power` (WorldBossConfig.TEAM_DPS_AT_30K), growing with power
-- as BossScaling grows a boss.
function Rules.teamDps(power: number): number
	local _, dps = BossScaling.forPower(math.max(power, 1), 1, Config.TEAM_DPS_AT_30K)
	return dps
end

-- The fight against `boss` for a team of `power`: his HP is the window's (`maxHp`), of which `hp` is
-- left, and his attack follows the team's power (ATTACK_AT_30K, ATTACK_BY_BOSS). His definition's
-- maxHp is a placeholder: hpScale makes it the pool.
function Rules.plan(boss: Boss, power: number, maxHp: number, hp: number): BattleTypes.StagePlan
	local attackScale = Config.ATTACK_AT_30K * (Config.ATTACK_BY_BOSS[boss.id] or 1)
	local _, attack = BossScaling.forPower(math.max(power, 1), 1, attackScale)
	return {
		key = "WorldBoss",
		worldBoss = boss.id,
		difficulty = "World",
		rounds = { { boss.id } },
		hpScale = 1,
		attackScale = attack,
		worldMaxHp = maxHp,
		worldHp = math.clamp(hp, 1, maxHp),
		teamDps = Rules.teamDps(power),
	}
end

-- Bags by damage alone (the highest step reached). `old`: by the amounts from before 2026-12-22, for a
-- fight saved without WorldBossConfig.BAG_RATES.
function Rules.damageBags(damage: number, old: boolean?): number
	local bags = 0
	for _, step in if old then Config.OLD_BAG_STEPS else Config.BAG_STEPS do
		if damage >= step.damage then
			bags = step.bags
		end
	end
	return bags
end

-- Extra bags for a final rank (1 to 10; nil or anything else gives none).
function Rules.rankBags(rank: number?, old: boolean?): number
	local extra = if old then Config.OLD_TOP_EXTRA else Config.TOP_EXTRA
	return if rank then extra[rank] or 0 else 0
end

-- The bags a player gets for a window: their damage's plus their rank's extras (always full bags).
function Rules.bagsFor(damage: number, rank: number?, fell: boolean, old: boolean?): number
	if damage <= 0 then
		return 0
	end
	local bags = Rules.damageBags(damage, old) + Rules.rankBags(rank, old)
	if not fell and Config.ESCAPE_SHARE < 1 then
		bags = math.ceil(bags * Config.ESCAPE_SHARE)
	end
	return bags
end

-- `bags` with the player's 2x DROPS (`times`, Passes.dropTimes) and the part of a bag left over from the last
-- pay: the whole bags, and the part left over now. Nothing of a 2.1x is lost, and none of it is luck.
function Rules.boostedBags(bags: number, times: number, part: number): (number, number)
	if bags <= 0 then
		return 0, part
	end
	local all = bags * times + part
	-- Rounded, so ten times 0.1 is a whole bag.
	local whole = math.floor(all + 1e-6)
	return whole, math.max(math.round((all - whole) * 100) / 100, 0)
end

-- A bag's piece: its rarity by the odds, then one of that rarity's pieces, each equally likely.
function Rules.rollPiece(boss: Boss, rng: Random): string
	local roll = rng:NextNumber()
	local rarity = Config.PIECE_ODDS[1].rarity
	local from = 0
	for _, odds in Config.PIECE_ODDS do
		from += odds.chance
		rarity = odds.rarity
		if roll < from then
			break
		end
	end
	local list = (boss.pieces :: any)[rarity] :: { string }
	return list[rng:NextInteger(1, #list)]
end

function Rules.newSave(): Save
	return { owed = {}, bags = {}, best = {}, part = 0 }
end

local function whole(value: any, limit: number): number
	return if typeof(value) == "number"
			and value == value
			and value < math.huge
		then math.clamp(math.floor(value), 0, limit)
		else 0
end

-- Rebuilds the block from just the known keys (old saves get it empty). Also a deep copy, for the
-- PlayerView.
function Rules.normalize(raw: any): Save
	local save = Rules.newSave()
	if typeof(raw) ~= "table" then
		return save
	end
	if typeof(raw.owed) == "table" then
		local seen: { [number]: boolean } = {}
		for _, entry in raw.owed do
			if typeof(entry) ~= "table" then
				continue
			end
			local window = whole(entry.window, math.huge)
			local damage = whole(entry.damage, 1e15)
			if window > 0 and damage > 0 and Definitions.byId[entry.boss] and not seen[window] then
				seen[window] = true
				table.insert(save.owed, {
					window = window,
					boss = entry.boss,
					damage = damage,
					studio = if entry.studio == true then true else nil,
					rates = if entry.rates == Config.BAG_RATES then Config.BAG_RATES else nil,
				})
			end
		end
		table.sort(save.owed, function(a, b)
			return a.window < b.window
		end)
		while #save.owed > Config.OWED_MAX do
			table.remove(save.owed, 1)
		end
	end
	if typeof(raw.part) == "number" and raw.part > 0 and raw.part < 1 then
		save.part = raw.part
	end
	for _, boss in Definitions.BOSSES do
		local bags = whole(if typeof(raw.bags) == "table" then raw.bags[boss.bag] else nil, 1e9)
		if bags > 0 then
			save.bags[boss.bag] = bags
		end
		local best = whole(if typeof(raw.best) == "table" then raw.best[boss.id] else nil, 1e15)
		if best > 0 then
			save.best[boss.id] = best
		end
	end
	return save
end

-- The save's unpaid entry for a window, if any.
function Rules.owedFor(save: Save, window: number): PlayerDataTypes.WorldBossOwed?
	for _, entry in save.owed do
		if entry.window == window then
			return entry
		end
	end
	return nil
end

-- Adds damage on a window's boss to the save (the store has already accepted it).
function Rules.addOwed(save: Save, window: number, boss: string, damage: number, studio: boolean)
	if damage <= 0 then
		return
	end
	local entry = Rules.owedFor(save, window)
	if entry then
		entry.damage += damage
		return
	end
	table.insert(save.owed, {
		window = window,
		boss = boss,
		damage = damage,
		studio = if studio then true else nil,
		rates = Config.BAG_RATES,
	})
	while #save.owed > Config.OWED_MAX do
		table.remove(save.owed, 1)
	end
end

return Rules
