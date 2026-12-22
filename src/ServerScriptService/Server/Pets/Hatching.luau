--!strict
-- Pets, worked out on plain save data (no Roblox instances) so they can be tested on their own:
-- hatching eggs (rolling the rarity, the pet and its quality), equipping a pet, selling pets, and
-- the pet log. The eggs themselves come from cleared waves (PlayerData/Progress).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetConfig = require(ReplicatedStorage.Features.Pets.PetConfig)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PetTypes = require(ReplicatedStorage.Features.Pets.PetTypes)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)

type SaveData = PlayerDataTypes.SaveData
type HatchResult = PetTypes.HatchResult
type PetSave = PetTypes.PetSave

local Hatching = {}

-- The pets of each rarity, sorted by id so the same roll always gives the same pet.
local petsByRarity: { [string]: { string } } = {}
for petId, pet in PetDefinitions do
	petsByRarity[pet.rarity] = petsByRarity[pet.rarity] or {}
	table.insert(petsByRarity[pet.rarity], petId)
end
for _, ids in petsByRarity do
	table.sort(ids)
end

-- Rolls an egg's rarity by PetConfig.EGG_ODDS. A rarity with no pets passes its chance on to the
-- ones that have pets, in proportion to theirs (none does today: every rarity has pets).
function Hatching.rollRarity(rng: Random): string
	local total = 0
	for _, rarity in SummonConfig.RARITY_ORDER do
		if petsByRarity[rarity] then
			total += PetConfig.EGG_ODDS[rarity] or 0
		end
	end
	local roll = rng:NextNumber() * total
	local last = "Rare"
	for _, rarity in SummonConfig.RARITY_ORDER do
		if petsByRarity[rarity] then
			roll -= PetConfig.EGG_ODDS[rarity] or 0
			last = rarity
			if roll < 0 then
				return rarity
			end
		end
	end
	-- Only if rounding leaves the roll just past the end.
	return last
end

-- Rolls the pet an egg gives: its rarity, then one of that rarity's pets, each equally likely.
function Hatching.rollPet(rng: Random): string
	local ids = petsByRarity[Hatching.rollRarity(rng)]
	return ids[rng:NextInteger(1, #ids)]
end

local function find(data: SaveData, id: number): (PetSave?, number?)
	for index, pet in data.pets do
		if pet.id == id then
			return pet, index
		end
	end
	return nil, nil
end

local function log(data: SaveData, kind: string, pets: { PetSave }, gems: number)
	local petIds = {}
	local grades = {}
	for _, pet in pets do
		table.insert(petIds, pet.petId)
		table.insert(grades, PetStats.grade(pet.quality))
	end
	table.insert(data.petLog, { time = os.time(), kind = kind, pets = petIds, grades = grades, gems = gems })
	while #data.petLog > PetConfig.LOG_LENGTH do
		table.remove(data.petLog, 1)
	end
end

-- Hatches `count` eggs (1 or PetConfig.HATCH_MANY), or as many as the player has, or as many as
-- storage has room for, whichever is fewest. Each egg gives a pet with a quality rolled from 0 to 1.
-- If no pet is equipped, the first one hatched is. Nil, and nothing changes, if there are no eggs
-- or storage is full.
function Hatching.hatch(data: SaveData, count: number, rng: Random): { HatchResult }?
	if count ~= 1 and count ~= PetConfig.HATCH_MANY then
		return nil
	end
	local room = Passes.petStorage(data) - #data.pets
	local hatching = math.min(count, data.eggs, room)
	if hatching <= 0 then
		return nil
	end
	local results: { HatchResult } = {}
	local hatched: { PetSave } = {}
	for _ = 1, hatching do
		local pet: PetSave =
			{ id = data.nextPetId, petId = Hatching.rollPet(rng), quality = rng:NextNumber(), stars = 0 }
		data.nextPetId += 1
		data.eggs -= 1
		table.insert(data.pets, pet)
		data.unlockedPets[pet.petId] = true
		table.insert(hatched, pet)
		local equipped = data.equippedPet == 0
		if equipped then
			data.equippedPet = pet.id
		end
		table.insert(results, {
			id = pet.id,
			petId = pet.petId,
			quality = pet.quality,
			grade = PetStats.grade(pet.quality),
			equipped = equipped,
		})
	end
	log(data, "Hatch", hatched, 0)
	return results
end

-- Equips the pet with this id. False, and nothing changes, if the player doesn't own it.
function Hatching.equip(data: SaveData, id: number): boolean
	if find(data, id) == nil then
		return false
	end
	data.equippedPet = id
	return true
end

-- Sells the pets with these ids for gems (PetConfig.SELL_GEMS, by rarity). Returns the gems. Nil,
-- and nothing is sold, if any id isn't an owned pet, is listed twice or is the equipped pet, or if
-- there's more than one without the Multi Sell pass.
function Hatching.sell(data: SaveData, ids: { number }): number?
	if #ids == 0 or #ids > Passes.petStorage(data) then
		return nil
	end
	if #ids > 1 and not Passes.has(data, "MultiSell") then
		return nil
	end
	local seen: { [number]: boolean } = {}
	local selling: { PetSave } = {}
	local gems = 0
	for _, id in ids do
		local pet = find(data, id)
		if pet == nil or seen[id] or id == data.equippedPet then
			return nil
		end
		seen[id] = true
		table.insert(selling, pet)
		local definition = PetDefinitions[pet.petId]
		gems += if definition then PetConfig.SELL_GEMS[definition.rarity] or 0 else 0
	end
	for _, pet in selling do
		local _, index = find(data, pet.id)
		if index then
			table.remove(data.pets, index)
		end
	end
	data.gems += gems
	log(data, "Sell", selling, gems)
	return gems
end

-- Fuses duplicate `fodderId` into `targetId`: raises `targetId`'s stars by 1 (plus any stars on
-- `fodderId`, capped at PetConfig.MAX_STARS), keeps the higher quality/grade of the two, and
-- removes `fodderId`. Nil, and nothing changes, if either pet isn't owned, they aren't the same
-- pet, `fodderId` is equipped, or `targetId` is already at MAX_STARS.
function Hatching.fuse(data: SaveData, targetId: number, fodderId: number): PetSave?
	if targetId == fodderId or fodderId == data.equippedPet then
		return nil
	end
	local target = find(data, targetId)
	local fodder, fodderIndex = find(data, fodderId)
	if target == nil or fodder == nil or fodderIndex == nil then
		return nil
	end
	if target.petId ~= fodder.petId then
		return nil
	end
	local currentStars = target.stars or 0
	if currentStars >= PetConfig.MAX_STARS then
		return nil
	end
	local gain = 1 + (fodder.stars or 0)
	target.stars = math.min(PetConfig.MAX_STARS, currentStars + gain)
	target.quality = math.max(target.quality, fodder.quality)
	table.remove(data.pets, fodderIndex)
	log(data, "Fuse", { target, fodder }, 0)
	return target
end

return Hatching
