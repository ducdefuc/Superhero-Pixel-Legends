--!strict
-- Which stats a piece of gear has and how well each one rolled (owner, 2026-12-22: a stat more for
-- each rarity, Rare 1 to Divine 6, the main stat fixed and the extra ones random).
--
-- - The main stat is always the piece's own (GearDefinitions.main): attack on a weapon, max HP on
--   armor. The extra ones come from its slot's pool (GearConfig.EXTRA_POOL), its favored stat more
--   often than the others.
-- - Each stat has its own roll, 0 to 1. The piece's quality, which its grade comes from, is their
--   average, each counted by its share of the piece's points (GearRolls.shares). So a piece's
--   quality still says how strong it is in all, and the rolls say where.
--
-- A quality is itself a random number, so the stats are rolled from it (`GearRolls.roll`): the same
-- piece at the same quality always gets the same ones, on the server and on the screen. A drop or a
-- waiting reforge only needs its quality, and a piece from before this (or whose stats no longer
-- fit the game) gets the same stats every time it loads. An owned piece keeps its rolls in the save,
-- so changing a pool later doesn't change it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)

type Rolls = GearTypes.Rolls
type Stat = GearTypes.Stat

local GearRolls = {}

-- How many stats a piece of this rarity has.
function GearRolls.count(rarity: string): number
	return GearConfig.STAT_COUNT[rarity] or 1
end

-- The share of the piece's points its main stat gets, and the share each extra stat gets. They add
-- up to 1.
function GearRolls.shares(rarity: string): (number, number)
	local extras = GearRolls.count(rarity) - 1
	if extras <= 0 then
		return 1, 0
	end
	local main = GearConfig.MAIN_SHARE[rarity] or 1
	return main, (1 - main) / extras
end

-- The extra stats the piece can roll: its slot's pool without its main stat.
function GearRolls.pool(gearId: string): { Stat }
	local definition = GearDefinitions[gearId]
	local pool: { Stat } = {}
	if definition then
		for _, stat in GearConfig.EXTRA_POOL[definition.slot] do
			if stat ~= definition.main then
				table.insert(pool, stat)
			end
		end
	end
	return pool
end

-- A whole number from the piece's id and quality, to seed its stats.
local function seedOf(gearId: string, quality: number): number
	local seed = math.floor(quality * 2 ^ 30)
	for index = 1, #gearId do
		seed = (seed * 31 + string.byte(gearId, index)) % 2 ^ 31
	end
	return seed
end

-- Picks `count` different stats from `pool`, `favored` GearConfig.FAVORED_WEIGHT times as likely as
-- another. With `always`, `favored` is one of them.
local function pickExtras(pool: { Stat }, count: number, favored: Stat?, always: boolean, rng: Random): { Stat }
	local left = table.clone(pool)
	local picked: { Stat } = {}
	local certain = if always and favored then table.find(left, favored) else nil
	if certain and count > 0 then
		table.insert(picked, table.remove(left, certain) :: Stat)
	end
	while #picked < count and #left > 0 do
		local total = 0
		for _, stat in left do
			total += if stat == favored then GearConfig.FAVORED_WEIGHT else 1
		end
		local at = rng:NextNumber() * total
		local index = #left
		for i, stat in left do
			at -= if stat == favored then GearConfig.FAVORED_WEIGHT else 1
			if at < 0 then
				index = i
				break
			end
		end
		table.insert(picked, table.remove(left, index) :: Stat)
	end
	return picked
end

-- Rolls for stats with these shares (adding up to 1) whose average is `quality`. Each starts from an
-- even roll, and they all shift together until the average fits, so none leaves 0 to 1.
local function rollValues(shares: { number }, quality: number, rng: Random): { number }
	local starts: { number } = {}
	for index in shares do
		local even = rng:NextNumber(0.02, 0.98)
		starts[index] = math.log(even / (1 - even))
	end
	local function shifted(start: number, shift: number): number
		return 1 / (1 + math.exp(-(start + shift)))
	end
	local low, high = -30, 30
	for _ = 1, 40 do
		local middle = (low + high) / 2
		local average = 0
		for index, share in shares do
			average += share * shifted(starts[index], middle)
		end
		if average < quality then
			low = middle
		else
			high = middle
		end
	end
	local values: { number } = {}
	for index in shares do
		values[index] = math.round(shifted(starts[index], (low + high) / 2) * 1000) / 1000
	end
	return values
end

-- The piece's stats at this quality and their rolls (see above). Empty for gear not in the game.
function GearRolls.roll(gearId: string, quality: number): Rolls
	local definition = GearDefinitions[gearId]
	local rolls: Rolls = {}
	if definition == nil then
		return rolls
	end
	local q = math.clamp(quality, 0, 1)
	local rng = Random.new(seedOf(gearId, q))
	local stats: { Stat } = { definition.main }
	local extras = GearRolls.count(definition.rarity) - 1
	for _, stat in pickExtras(GearRolls.pool(gearId), extras, definition.favored, definition.always == true, rng) do
		table.insert(stats, stat)
	end
	-- One stat, the worst roll or a perfect one: nothing to share out.
	if #stats == 1 or q <= 0 or q >= 1 then
		for _, stat in stats do
			rolls[stat] = q
		end
		return rolls
	end
	local mainShare, extraShare = GearRolls.shares(definition.rarity)
	local shares: { number } = {}
	for index in stats do
		shares[index] = if index == 1 then mainShare else extraShare
	end
	for index, value in rollValues(shares, q, rng) do
		rolls[stats[index]] = value
	end
	return rolls
end

-- Whether `rolls` (from a save) are stats this piece can have: its main stat and the right number of
-- extra ones from its pool, each rolled 0 to 1.
function GearRolls.valid(gearId: string, rolls: unknown): boolean
	local definition = GearDefinitions[gearId]
	if definition == nil or typeof(rolls) ~= "table" then
		return false
	end
	local pool = GearRolls.pool(gearId)
	local count = 0
	for stat, roll in rolls :: { [any]: any } do
		if stat ~= definition.main and not table.find(pool, stat) then
			return false
		end
		-- (roll == roll: not a NaN.)
		if typeof(roll) ~= "number" or roll ~= roll or roll < 0 or roll > 1 then
			return false
		end
		count += 1
	end
	return (rolls :: any)[definition.main] ~= nil and count == GearRolls.count(definition.rarity)
end

return GearRolls
