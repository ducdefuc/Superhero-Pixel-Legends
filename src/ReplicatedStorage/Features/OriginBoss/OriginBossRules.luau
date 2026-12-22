--!strict
local Features = script.Parent.Parent
local BattleTypes = require(Features.Battle.BattleTypes)
local BossScaling = require(Features.Battle.BossScaling)
local HeroDefinitions = require(Features.Heroes.HeroDefinitions)
local PlayerDataTypes = require(Features.PlayerData.PlayerDataTypes)
local Config = require(script.Parent.OriginBossConfig)
local Definitions = require(script.Parent.OriginBossDefinitions)
type Save = PlayerDataTypes.OriginBossSave
type Boss = Definitions.Boss
local Rules = {}

function Rules.tierIndex(name: unknown): number?
	-- Accept the former Easy tier name from an older client.
	if name == "Normal" then
		return 1
	end
	for i, tier in Config.TIERS do
		if tier.name == name then
			return i
		end
	end
	return nil
end

-- Don't use # or ipairs to validate an untrusted, possibly sparse table.
function Rules.squad(boss: Boss, owned: { [string]: PlayerDataTypes.HeroSave }, input: unknown): ({ string }?, string)
	if typeof(input) ~= "table" then
		return nil, "CHOOSE A SQUAD"
	end
	local ids: { string } = {}
	local seen: { [string]: boolean } = {}
	local count, last = 0, 0
	for k, id in input :: { [any]: any } do
		if typeof(k) ~= "number" or k % 1 ~= 0 or k < 1 or k > 4 or typeof(id) ~= "string" then
			return nil, "PICK 1 TO 4 HEROES"
		end
		local hero = HeroDefinitions[id]
		if not hero or not owned[id] then
			return nil, "HERO NOT OWNED"
		end
		if hero.origin ~= boss.origin then
			return nil, string.upper(boss.origin) .. " HEROES ONLY"
		end
		if seen[id] then
			return nil, "DUPLICATE HERO"
		end
		seen[id] = true
		count += 1
		last = math.max(last, k)
		ids[k] = id
	end
	if count == 0 or count ~= last then
		return nil, "PICK 1 TO 4 HEROES"
	end
	return ids, ""
end

function Rules.hourOf(time: number): number
	return math.floor(time / Config.HOUR_SECONDS)
end

function Rules.secondsToReset(time: number): number
	return math.ceil(Config.HOUR_SECONDS - time % Config.HOUR_SECONDS)
end

function Rules.newSave(): Save
	return { hour = Rules.hourOf(os.time()), wins = {}, highest = {}, firstPaid = {}, squads = {} }
end

local function amount(value: any, limit: number): number
	return if typeof(value) == "number"
			and value == value
			and value < math.huge
		then math.clamp(math.floor(value), 0, limit)
		else 0
end

-- Reconstruct just the known keys. This also deep copies the save for PlayerView.
function Rules.normalize(raw: any, owned: { [string]: PlayerDataTypes.HeroSave }): Save
	local save = Rules.newSave()
	if typeof(raw) ~= "table" then
		return save
	end
	local function field(name: string, key: string): any
		return if typeof(raw[name]) == "table" then raw[name][key] else nil
	end
	for _, boss in Definitions.BOSSES do
		local id, origin = boss.id, boss.origin
		save.highest[id] = amount(field("highest", id), #Config.TIERS)
		if raw.day == nil and raw.hour == save.hour then
			save.wins[id] = amount(field("wins", id), Config.WINS_PER_HOUR)
		end
		local squad = Rules.squad(boss, owned, field("squads", origin))
		if squad then
			save.squads[origin] = squad
		end
		for _, tier in Config.TIERS do
			local key = id .. "/" .. tier.name
			if
				field("firstPaid", key) == true
				or (tier.name == "Easy" and field("firstPaid", id .. "/Normal") == true)
			then
				save.firstPaid[key] = true
			end
		end
	end
	return save
end

function Rules.winsLeft(save: Save, id: string, now: number?): number
	local used = if save.hour == Rules.hourOf(now or os.time()) then save.wins[id] or 0 else 0
	return math.max(0, Config.WINS_PER_HOUR - used)
end

function Rules.allowed(save: Save, id: string, tier: number, now: number?): (boolean, string)
	if not Definitions.byId[id] or not Config.TIERS[tier] then
		return false, "INVALID BOSS OR TIER"
	end
	if tier > (save.highest[id] or 0) + 1 then
		return false, "TIER LOCKED"
	end
	if Rules.winsLeft(save, id, now) == 0 then
		return false, "ALREADY WON THIS HOUR"
	end
	return true, ""
end

function Rules.plan(boss: Boss, index: number): BattleTypes.StagePlan
	local tier = Config.TIERS[index]
	local attackScale = tier.attackScale * (Config.ATTACK_BY_BOSS[boss.id] or 1)
	if tier.name == "Nightmare" then
		attackScale *= Config.NIGHTMARE_ATTACK[boss.id] or 1
	end
	local hp, attack = BossScaling.forPower(tier.power, Config.HP_SCALE, attackScale)
	return {
		key = "OriginBoss",
		originBoss = boss.id,
		difficulty = tier.name,
		rounds = { { boss.id } },
		hpScale = hp,
		attackScale = attack,
	}
end

-- `times` (2x DROPS: Passes.dropTimes, 1 if nil) multiplies every chance.
function Rules.rollDrop(boss: Boss, index: number, rng: Random, times: number?): string?
	local tier = Config.TIERS[index]
	local roll = rng:NextNumber() / (times or 1)
	if roll < tier.secret then
		return boss.items[5]
	end
	if roll < tier.secret + tier.mythic then
		return boss.items[4]
	end
	if roll < tier.secret + tier.mythic + tier.legendary then
		return boss.items[rng:NextInteger(1, 3)]
	end
	return nil
end

return Rules
