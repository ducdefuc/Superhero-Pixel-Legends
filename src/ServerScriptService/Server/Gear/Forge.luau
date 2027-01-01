--!strict
-- Heroes > UPGRADE > GEAR (owner, 2026-12-11), worked out on plain save data (no Roblox instances)
-- so it can be tested on its own:
-- - POWER UP: +0 to +5 with gems, then LIMIT BREAK to +10, each level using up a copy of the same
--   piece (GearUpgrade.nextStep, spareCopy).
-- - REFORGE: ore rolls a piece's quality again (D to S), and with it its extra stats and every
--   stat's number (GearRolls); the new roll waits in the save until the player keeps the old one or
--   takes the new one.
-- - CRAFT: a chapter's material makes the piece of its gear the player picks, Rare to Legendary,
--   with its grade rolled as a drop's is.
-- - AUTO SELL: which rarities and grades story drops sell on the spot (PlayerDataService.storyDrop).
-- The numbers are in GearConfig.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearRolls = require(ReplicatedStorage.Features.Gear.GearRolls)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local GearUpgrade = require(ReplicatedStorage.Features.Gear.GearUpgrade)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Armory = require(script.Parent.Armory)
local GemFlow = require(script.Parent.Parent.Analytics.GemFlow)

type SaveData = PlayerDataTypes.SaveData
type GearSave = GearTypes.GearSave

local Forge = {}

local function find(data: SaveData, id: number): (GearSave?, number?)
	for index, piece in data.gear do
		if piece.id == id then
			return piece, index
		end
	end
	return nil, nil
end

-- The piece waiting on a reforge choice and its new roll, if there's one. A choice whose piece is
-- gone (sold, or used up by a limit break) is dropped.
function Forge.pending(data: SaveData): (GearSave?, number)
	if data.reforgeId == 0 then
		return nil, 0
	end
	local piece = find(data, data.reforgeId)
	if piece == nil then
		data.reforgeId = 0
		data.reforgeQuality = 0
		return nil, 0
	end
	return piece, data.reforgeQuality
end

-- Takes the piece with this id up one level: gems up to +GEM_LEVELS, then a spare copy of the same
-- piece (LIMIT BREAK) up to +MAX_LEVEL; a locked copy is never used up. Returns the new level, or nil
-- (and nothing changes) if the player doesn't own it, it's maxed, or they can't pay.
function Forge.powerUp(data: SaveData, id: number): number?
	local piece = find(data, id)
	if piece == nil or GearDefinitions[piece.gearId] == nil then
		return nil
	end
	local step, gems = GearUpgrade.nextStep(piece)
	if step == "Max" then
		return nil
	elseif step == "Gems" then
		if data.gems < gems then
			return nil
		end
		data.gems -= gems
		GemFlow.note(data, "Gems", -gems, "Power Up")
	else
		local pendingPiece = Forge.pending(data)
		local copy = GearUpgrade.spareCopy(data.gear, piece, if pendingPiece then pendingPiece.id else nil)
		if copy == nil then
			return nil
		end
		local _, index = find(data, copy.id)
		if index == nil then
			return nil
		end
		table.remove(data.gear, index)
		Armory.log(data, "LimitBreak", { copy }, 0)
	end
	piece.level = math.min((piece.level or 0) + 1, GearConfig.MAX_LEVEL)
	return piece.level
end

-- Puts a new roll on the piece: its quality, and the stats that quality rolls (GearRolls).
local function setQuality(piece: GearSave, quality: number)
	piece.quality = quality
	piece.rolls = GearRolls.roll(piece.gearId, quality)
end

-- A reforge's new quality for `piece`, by the reforge odds or, on its rarity's REFORGE_PITY-th
-- reforge without an S, an S; moves that rarity's pity (an S empties it).
local function rollQuality(data: SaveData, piece: GearSave, rng: Random): number
	local rarity = GearDefinitions[piece.gearId].rarity
	local count = (data.reforgePity[rarity] or 0) + 1
	local quality = if count >= GearConfig.REFORGE_PITY
		then GearUpgrade.gradeQuality("S", rng:NextNumber())
		else GearUpgrade.reforgeQuality(rng:NextNumber(), rng:NextNumber())
	data.reforgePity[rarity] = if GearStats.grade(quality) == "S" then nil else count
	return quality
end

-- Spends the ore to roll the piece's quality again: a grade from D to S by the reforge odds
-- (GearConfig.REFORGE_ODDS). The roll waits in the save (reforgeId, reforgeQuality) for `choose`.
-- Returns the new quality, or nil (and nothing changes) if the player doesn't own the piece, can't
-- pay, or a choice is already waiting.
function Forge.reforge(data: SaveData, id: number, rng: Random): number?
	local piece = find(data, id)
	if piece == nil or GearDefinitions[piece.gearId] == nil or Forge.pending(data) ~= nil then
		return nil
	end
	local cost = GearUpgrade.reforgeCost(piece.gearId)
	if cost <= 0 or data.ore < cost then
		return nil
	end
	data.ore -= cost
	-- A grade by GearConfig.REFORGE_ODDS (or the pity's S), then a quality inside it; never a perfect roll.
	local quality = rollQuality(data, piece, rng)
	data.reforgeId = piece.id
	data.reforgeQuality = quality
	return quality
end

-- One roll of AUTO REFORGE: spends the ore, rolls as `reforge` does, and keeps the new roll only if
-- it's better than the piece's, so the piece never gets worse and no choice waits. The screen rolls
-- again until the grade it aims for. Returns the new roll's quality and whether it was kept, or nil
-- (and nothing changes) if the player doesn't own the piece, can't pay, or a choice is waiting.
function Forge.autoReforge(data: SaveData, id: number, rng: Random): (number?, boolean)
	local piece = find(data, id)
	if piece == nil or GearDefinitions[piece.gearId] == nil or Forge.pending(data) ~= nil then
		return nil, false
	end
	local cost = GearUpgrade.reforgeCost(piece.gearId)
	if cost <= 0 or data.ore < cost then
		return nil, false
	end
	data.ore -= cost
	local quality = rollQuality(data, piece, rng)
	local kept = quality > piece.quality
	if kept then
		setQuality(piece, quality)
	end
	return quality, kept
end

-- Settles the waiting reforge: `takeNew` puts the new roll on the piece, otherwise it keeps its old
-- one. Returns the piece, or nil if no choice is waiting.
function Forge.choose(data: SaveData, takeNew: boolean): GearSave?
	local piece, quality = Forge.pending(data)
	if piece == nil then
		return nil
	end
	if takeNew then
		setQuality(piece, quality)
	end
	data.reforgeId = 0
	data.reforgeQuality = 0
	return piece
end

-- Spends the chapter's material on a new `gearId` in the bag, its quality rolled as a drop's is
-- (Armory.rollQuality). Returns the piece, or nil (and nothing changes) if it can't be crafted
-- (Mythic and rarer), the player doesn't have the material, or the bag is full.
function Forge.craft(data: SaveData, gearId: string, rng: Random): GearSave?
	local cost, material = GearUpgrade.craftCost(gearId)
	if cost == nil or material == nil or #data.gear >= Passes.gearBag(data) then
		return nil
	end
	local have = data.materials[material.id] or 0
	if have < cost then
		return nil
	end
	local piece = Armory.give(data, gearId, Armory.rollQuality(rng))
	if piece == nil then
		return nil
	end
	data.materials[material.id] = if have - cost > 0 then have - cost else nil
	-- The log has it as crafted rather than as a drop.
	local last = data.gearLog[#data.gearLog]
	if last and last.kind == "Gain" then
		last.kind = "Craft"
	end
	return piece
end

-- Sets AUTO SELL's ticked boxes to `keys` (GearUpgrade.autoSellKey). False, and nothing changes, if
-- the player doesn't have the Auto Sell pass or any key isn't a box that can be ticked.
function Forge.setAutoSell(data: SaveData, keys: { string }): boolean
	if not Passes.has(data, "AutoSell") then
		return false
	end
	local ticked: { string } = {}
	for _, key in keys do
		if not GearUpgrade.isAutoSellKey(key) then
			return false
		end
		if not table.find(ticked, key) then
			table.insert(ticked, key)
		end
	end
	data.gearAutoSell = ticked
	return true
end

return Forge
