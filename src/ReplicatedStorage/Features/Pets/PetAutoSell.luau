--!strict
-- The pets' AUTO SELL (owner, 2026-12-31), like gear's (GearUpgrade.autoSells): a pet whose rarity and
-- grade box is ticked is sold for its gems the moment it hatches. Free for everyone since 2027-01-01 (owner).
-- The server does it (Server/Pets/Hatching).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetConfig = require(ReplicatedStorage.Features.Pets.PetConfig)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)

local PetAutoSell = {}

-- The key of a rarity and grade box: "Rare/D".
function PetAutoSell.key(rarity: string, grade: string): string
	return `{rarity}/{grade}`
end

-- Whether `key` is a box that can be ticked.
function PetAutoSell.isKey(key: string): boolean
	for _, rarity in PetConfig.AUTO_SELL_RARITIES do
		for _, grade in PetConfig.AUTO_SELL_GRADES do
			if key == PetAutoSell.key(rarity, grade) then
				return true
			end
		end
	end
	return false
end

-- Whether AUTO SELL sells a pet that just hatched for `owner` (the save): its box is ticked.
function PetAutoSell.sells(owner: { petAutoSell: { string } }, petId: string, quality: number): boolean
	local definition = PetDefinitions[petId]
	if definition == nil then
		return false
	end
	return table.find(owner.petAutoSell, PetAutoSell.key(definition.rarity, PetStats.grade(quality))) ~= nil
end

return PetAutoSell
