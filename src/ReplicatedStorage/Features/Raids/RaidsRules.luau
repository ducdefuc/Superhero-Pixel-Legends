--!strict
-- The Raids mode's rules (docs/RAIDS.md, RD4), shared by the server and the screens: what's open,
-- a raid team, a boss's fight at a difficulty, what a win pays and the gear roll. A limited event's
-- boss (RaidsDefinitions.EVENTS) follows them too, open by the event's dates instead of the ladder.
local Features = script.Parent.Parent
local BattleTypes = require(Features.Battle.BattleTypes)
local BossScaling = require(Features.Battle.BossScaling)
local EventClock = require(Features.Events.EventClock)
local HeroDefinitions = require(Features.Heroes.HeroDefinitions)
local PlayerDataTypes = require(Features.PlayerData.PlayerDataTypes)
local RewardsConfig = require(Features.Rewards.RewardsConfig)
local Config = require(script.Parent.RaidsConfig)
local Definitions = require(script.Parent.RaidsDefinitions)
local SecretBoss = require(Features.SecretBoss.SecretBoss)
type Save = PlayerDataTypes.RaidsSave
type Boss = Definitions.Boss

local LUCK = Config.LUCK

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

-- A difficulty's place (1 Normal, 2 Hard, 3 Nightmare, 4 an event boss's SUPER LUCK), or nil.
function Rules.difficultyIndex(name: unknown): number?
	if name == LUCK.NAME then
		return LUCK.INDEX
	end
	for index, difficulty in Config.DIFFICULTIES do
		if difficulty == name then
			return index
		end
	end
	return nil
end

-- A difficulty's name by its place.
function Rules.tierName(index: number): string
	return if index == LUCK.INDEX then LUCK.NAME else Config.DIFFICULTIES[index]
end

-- The names of a boss's difficulties, by their place.
function Rules.tiers(boss: Boss): { string }
	local names = table.clone(Config.DIFFICULTIES)
	if boss.superLuck then
		names[LUCK.INDEX] = LUCK.NAME
	end
	return names
end

-- The save's key for a boss on a difficulty ("RaidDeceptiveGod/Normal").
function Rules.key(id: string, index: number): string
	return id .. "/" .. Rules.tierName(index)
end

function Rules.newSave(): Save
	return {
		wins = {},
		highest = {},
		won = 0,
		auto = false,
		squad = {},
		pending = {},
		luck = { day = 0, used = 0, extra = 0 },
	}
end

local function count(value: any, limit: number): number
	return if typeof(value) == "number"
			and value == value
			and value < math.huge
		then math.clamp(math.floor(value), 0, limit)
		else 0
end

-- SUPER LUCK's fights left: today's and the bought ones. `now` is the server's time (the clock if nil).
function Rules.luckLeft(save: Save, now: number?): number
	local today = RewardsConfig.dayOf(now or workspace:GetServerTimeNow())
	local used = if save.luck.day == today then save.luck.used else 0
	return math.max(0, LUCK.DAILY - used) + save.luck.extra
end

-- A SUPER LUCK win uses one: today's first, then a bought one.
function Rules.useLuck(save: Save, now: number?)
	local luck = save.luck
	local today = RewardsConfig.dayOf(now or workspace:GetServerTimeNow())
	if luck.day ~= today then
		luck.day, luck.used = today, 0
	end
	if luck.used < LUCK.DAILY then
		luck.used += 1
	else
		luck.extra = math.max(0, luck.extra - 1)
	end
end

-- A refill's fights, on top of the day's.
function Rules.addLuck(save: Save, fights: number)
	save.luck.extra += fights
end

-- Seconds until the day's fights are back.
function Rules.luckResets(now: number?): number
	return RewardsConfig.secondsToNextDay(now or workspace:GetServerTimeNow())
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
	for _, boss in Definitions.byId do
		local best = count(highest[boss.id], #Config.DIFFICULTIES)
		if best > 0 then
			save.highest[boss.id] = best
		end
		for index in Rules.tiers(boss) do
			local key = Rules.key(boss.id, index)
			local won = count(wins[key], math.huge)
			if won > 0 then
				save.wins[key] = won
			end
		end
	end
	save.won = count(raw.won, math.huge)
	if typeof(raw.luck) == "table" then
		save.luck.day = count(raw.luck.day, math.huge)
		save.luck.used = count(raw.luck.used, LUCK.DAILY)
		save.luck.extra = count(raw.luck.extra, math.huge)
	end
	save.auto = raw.auto == true
	if typeof(raw.pending) == "table" then
		for _, piece in raw.pending do
			if
				typeof(piece) == "table"
				and typeof(piece.gearId) == "string"
				-- The secret boss's wait here for room too.
				and (Definitions.byPiece[piece.gearId] or SecretBoss.byPiece[piece.gearId])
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
-- ladder after a Normal win on the one before. An event's boss is open while the event runs instead,
-- his Normal to everyone, and his SUPER LUCK to everyone with a fight left. `now` is the server's time
-- (epoch seconds; the clock if nil).
function Rules.open(save: Save, id: string, index: number, now: number?): (boolean, string)
	local boss = Definitions.byId[id]
	if not boss or not Rules.tiers(boss)[index] then
		return false, "NO SUCH RAID"
	end
	if boss.event and not EventClock.on(boss.event, now) then
		return false, if EventClock.started(boss.event, now) then "THE EVENT IS OVER" else "THE EVENT HASN'T STARTED"
	end
	if index == LUCK.INDEX then
		if Rules.luckLeft(save, now) <= 0 then
			return false, "NO SUPER LUCK FIGHTS LEFT TODAY"
		end
		return true, ""
	end
	local rung = Definitions.rung[id]
	-- A guest can clear a later boss through the leader's unlocks. Keep that earned access.
	if
		rung
		and rung > 1
		and (save.highest[id] or 0) == 0
		and (save.highest[Definitions.BOSSES[rung - 1].id] or 0) < 1
	then
		return false, `BEAT {string.upper(Definitions.BOSSES[rung - 1].name)} ON NORMAL FIRST`
	end
	if index > (save.highest[id] or 0) + 1 then
		return false, `WIN ON {string.upper(Config.DIFFICULTIES[index - 1])} FIRST`
	end
	return true, ""
end

-- The limited event's boss who can be fought now, or nil: the battle screen's LIMITED EVENT button.
function Rules.eventBoss(now: number?): Boss?
	for _, boss in Definitions.EVENTS do
		if boss.event and EventClock.on(boss.event, now) then
			return boss
		end
	end
	return nil
end

-- Every boss and difficulty open now, as "id/Difficulty" keys. Not SUPER LUCK: no win opens it.
function Rules.openKeys(save: Save): { [string]: boolean }
	local keys = {}
	for _, boss in Definitions.byId do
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
		difficulty = Rules.tierName(index),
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

-- Fixed rate per piece on a win at that difficulty (no splitting by item count).
function Rules.dropChances(boss: Boss, index: number): { [string]: number }
	local odds = Config.ODDS[index]
	local chances = {}
	for _, piece in boss.items do
		chances[piece.id] = odds[piece.rarity] or 0
	end
	return chances
end

-- Single-drop gear roll: at most one piece per clear, rarest first, each item occupying its own
-- fixed rate slice.
-- `times` (2x DROPS: Passes.dropTimes, 1 if nil) multiplies every chance.
function Rules.rollDrop(boss: Boss, index: number, rng: Random, times: number?): string?
	local odds = Config.ODDS[index]
	local roll = rng:NextNumber() / (times or 1)
	local floor = 0
	for _, rarity in Config.RARITIES do
		local rate = odds[rarity] or 0
		if rate > 0 then
			for _, piece in boss.items do
				if piece.rarity == rarity then
					floor += rate
					if roll < floor then
						return piece.id
					end
				end
			end
		end
	end
	return nil
end

-- The chance that a win drops the boss's hero: 0 for a boss without one.
function Rules.heroChance(boss: Boss, index: number): number
	return if boss.dropHero then Config.HERO_ODDS[index] else 0
end

-- The hero's own roll, on top of the gear's (no pass changes it). The raids' bosses don't use the rng.
function Rules.rollHero(boss: Boss, index: number, rng: Random): string?
	if boss.dropHero and rng:NextNumber() < Rules.heroChance(boss, index) then
		return boss.dropHero
	end
	return nil
end

return Rules
