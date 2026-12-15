--!strict
-- The Raids mode's rules (docs/RAIDS.md, RD4), shared by the server and the screens: what's open,
-- a raid team, a boss's fight at a difficulty, what a win pays and the gear roll.
local Features = script.Parent.Parent
local BattleTypes = require(Features.Battle.BattleTypes)
local BossScaling = require(Features.Battle.BossScaling)
local HeroDefinitions = require(Features.Heroes.HeroDefinitions)
local PlayerDataTypes = require(Features.PlayerData.PlayerDataTypes)
local Config = require(script.Parent.RaidsConfig)
local Definitions = require(script.Parent.RaidsDefinitions)
type Save = PlayerDataTypes.RaidsSave
type Boss = Definitions.Boss

local Rules = {}

-- A free slot is reserved for each member who has yet to place a hero.
-- Join and Place both use this check. A slot belongs to a player, not a hero id.
export type PartySlot = { ownerId: number, heroId: string }
function Rules.room(members: { number }, slots: { [number]: PartySlot }, newcomer: boolean): boolean
	local represented: { [number]: boolean } = {}
	local free = Config.TEAM_SIZE
	for _, slot in slots do
		represented[slot.ownerId] = true
		free -= 1
	end
	for _, id in members do
		if not represented[id] then
			free -= 1
		end
	end
	return free >= (if newcomer then 1 else 0)
end

-- A difficulty's place (1 Normal, 2 Hard, 3 Nightmare), or nil.
function Rules.difficultyIndex(name: unknown): number?
	for index, difficulty in Config.DIFFICULTIES do
		if difficulty == name then
			return index
		end
	end
	return nil
end

-- The save's key for a boss on a difficulty ("RaidDeceptiveGod/Normal").
function Rules.key(id: string, index: number): string
	return id .. "/" .. Config.DIFFICULTIES[index]
end

function Rules.newSave(): Save
	return { wins = {}, highest = {}, won = 0, auto = false, squad = {}, pending = {} }
end

local function count(value: any, limit: number): number
	return if typeof(value) == "number"
			and value == value
			and value < math.huge
		then math.clamp(math.floor(value), 0, limit)
		else 0
end

-- A solo raid team: exactly TEAM_SIZE owned heroes, no one twice, any origin. Don't use # or ipairs on an
-- untrusted, possibly sparse table.
function Rules.squad(owned: { [string]: PlayerDataTypes.HeroSave }, input: unknown): ({ string }?, string)
	if typeof(input) ~= "table" then
		return nil, "CHOOSE YOUR HEROES"
	end
	local ids: { string } = {}
	local seen: { [string]: boolean } = {}
	local total = 0
	for k, id in input :: { [any]: any } do
		if typeof(k) ~= "number" or k % 1 ~= 0 or k < 1 or k > Config.TEAM_SIZE or typeof(id) ~= "string" then
			return nil, `PICK {Config.TEAM_SIZE} HEROES`
		end
		if not HeroDefinitions[id] or not owned[id] then
			return nil, "HERO NOT OWNED"
		end
		if seen[id] then
			return nil, "DUPLICATE HERO"
		end
		seen[id] = true
		total += 1
		ids[k] = id
	end
	if total ~= Config.TEAM_SIZE then
		return nil, `PICK {Config.TEAM_SIZE} HEROES`
	end
	return ids, ""
end

-- Rebuilds just the known keys (old saves get the block on load). Also a deep copy for the view.
function Rules.normalize(raw: any, owned: { [string]: PlayerDataTypes.HeroSave }): Save
	local save = Rules.newSave()
	if typeof(raw) ~= "table" then
		return save
	end
	local wins = if typeof(raw.wins) == "table" then raw.wins else {}
	local highest = if typeof(raw.highest) == "table" then raw.highest else {}
	for _, boss in Definitions.BOSSES do
		local best = count(highest[boss.id], #Config.DIFFICULTIES)
		if best > 0 then
			save.highest[boss.id] = best
		end
		for index in Config.DIFFICULTIES do
			local key = Rules.key(boss.id, index)
			local won = count(wins[key], math.huge)
			if won > 0 then
				save.wins[key] = won
			end
		end
	end
	save.won = count(raw.won, math.huge)
	save.auto = raw.auto == true
	if typeof(raw.pending) == "table" then
		for _, piece in raw.pending do
			if
				typeof(piece) == "table"
				and typeof(piece.gearId) == "string"
				and Definitions.byPiece[piece.gearId]
				and typeof(piece.quality) == "number"
				and piece.quality >= 0
				and piece.quality <= 1
			then
				table.insert(save.pending, { gearId = piece.gearId, quality = piece.quality })
			end
		end
	end
	local squad = Rules.squad(owned, raw.squad)
	if squad then
		save.squad = squad
	end
	return save
end

-- Whether the boss is open on that difficulty, and why not: Deceptive God's Normal from the start,
-- a boss's Hard after a Normal win on him and Nightmare after a Hard win, and the next boss on the
-- ladder after a Normal win on the one before.
function Rules.open(save: Save, id: string, index: number): (boolean, string)
	local rung = Definitions.rung[id]
	if not rung or not Config.DIFFICULTIES[index] then
		return false, "NO SUCH RAID"
	end
	-- A guest can clear a later boss through the leader's unlocks. Keep that earned access.
	if rung > 1 and (save.highest[id] or 0) == 0 and (save.highest[Definitions.BOSSES[rung - 1].id] or 0) < 1 then
		return false, `BEAT {string.upper(Definitions.BOSSES[rung - 1].name)} ON NORMAL FIRST`
	end
	if index > (save.highest[id] or 0) + 1 then
		return false, `WIN ON {string.upper(Config.DIFFICULTIES[index - 1])} FIRST`
	end
	return true, ""
end

-- Every boss and difficulty open now, as "id/Difficulty" keys.
function Rules.openKeys(save: Save): { [string]: boolean }
	local keys = {}
	for _, boss in Definitions.BOSSES do
		for index in Config.DIFFICULTIES do
			if Rules.open(save, boss.id, index) then
				keys[Rules.key(boss.id, index)] = true
			end
		end
	end
	return keys
end

-- A boss's HP and attack at a power, as multiples of his base stats (RAIDS.md, "Tiers"): the attack
-- multiple climbs from ATTACK_LOW to ATTACK_HIGH between ATTACK_FROM and ATTACK_TO power.
function Rules.statScale(id: string, index: number): (number, number)
	local power = Config.POWERS[id][index]
	local scale = if id == "RaidDeceptiveGod" and index == 1 then Config.FIRST_SCALE else Config.SCALE[id]
	local share = math.clamp((power - Config.ATTACK_FROM) / (Config.ATTACK_TO - Config.ATTACK_FROM), 0, 1)
	local attack = Config.ATTACK_LOW + (Config.ATTACK_HIGH - Config.ATTACK_LOW) * share
	return BossScaling.forPower(power, scale.hp, attack * scale.attack)
end

-- The boss's fight on a difficulty: one round, the boss alone.
function Rules.plan(boss: Boss, index: number): BattleTypes.StagePlan
	local hp, attack = Rules.statScale(boss.id, index)
	return {
		key = "Raid",
		raidBoss = boss.id,
		difficulty = Config.DIFFICULTIES[index],
		rounds = { { boss.id } },
		hpScale = hp,
		attackScale = attack,
	}
end

export type Pay = { gems: number, scroll: string, scrolls: number, ore: number, tokens: number }

-- What a win on the boss pays each member: the difficulty's pay, gems and ore times his rung's factor.
function Rules.pay(boss: Boss, index: number): Pay
	local base = Config.PAY[index]
	local factor = Config.LADDER[boss.id] or 1
	return {
		gems = math.round(base.gems * factor),
		scroll = base.scroll,
		scrolls = base.scrolls,
		ore = math.round(base.ore * factor),
		tokens = base.tokens,
	}
end

-- The chance of each of the boss's pieces dropping on a win at that difficulty.
function Rules.dropChances(boss: Boss, index: number): { [string]: number }
	local odds = Config.ODDS[index]
	local perRarity: { [string]: number } = {}
	for _, piece in boss.items do
		perRarity[piece.rarity] = (perRarity[piece.rarity] or 0) + 1
	end
	local chances = {}
	for _, piece in boss.items do
		chances[piece.id] = (odds[piece.rarity] or 0) / perRarity[piece.rarity]
	end
	return chances
end

-- The gear roll: at most one piece, rarest first, the rarity's share split evenly among the set's
-- pieces of it.
function Rules.rollDrop(boss: Boss, index: number, rng: Random): string?
	local odds = Config.ODDS[index]
	local roll = rng:NextNumber()
	local floor = 0
	for _, rarity in Config.RARITIES do
		local pieces = {}
		for _, piece in boss.items do
			if piece.rarity == rarity then
				table.insert(pieces, piece.id)
			end
		end
		if #pieces > 0 then
			floor += odds[rarity] or 0
			if roll < floor then
				return pieces[rng:NextInteger(1, #pieces)]
			end
		end
	end
	return nil
end

return Rules
