--!strict
-- The pets' AUTO SELL (owner, 2026-12-31), like gear's (GearUpgrade.autoSells): a pet whose rarity and
-- grade box is ticked is sold for its gems the moment it hatches. It needs the Auto Sell Pets pass;
-- selling pets by hand, one or many, is free. The server does it (Server/Pets/Hatching).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetConfig = require(ReplicatedStorage.Features.Pets.PetConfig)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)

local PetAutoSell = {}

-- The Auto Sell Pets pass (ShopConfig.PASSES). It was sold as Multi Sell Pets until 2026-12-31, and
-- saves keep passes by this id, so everyone who bought that one has this.
PetAutoSell.PASS = "MultiSell"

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

-- Whether AUTO SELL sells a pet that just hatched for `owner` (the save): they have the pass and its
-- box is ticked.
function PetAutoSell.sells(owner: Passes.Owner & { petAutoSell: { string } }, petId: string, quality: number): boolean
	local definition = PetDefinitions[petId]
	if definition == nil or not Passes.has(owner, PetAutoSell.PASS) then
		return false
	end
	return table.find(owner.petAutoSell, PetAutoSell.key(definition.rarity, PetStats.grade(quality))) ~= nil
end

return PetAutoSell
