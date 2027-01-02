--!strict
local F = script.Parent.Parent
local Data = require(F.PlayerData.PlayerDataTypes)
local Types = require(script.Parent.AuctionTypes)
type Save = Data.SaveData
type Item = Types.Item
local Heroes = require(F.Heroes.HeroDefinitions)
local Summon = require(F.Summon.SummonConfig)
local LootBags = require(F.Bag.LootBags)
local Gear = require(F.Gear.GearDefinitions)
local Pets = require(F.Pets.PetDefinitions)
local PetStats = require(F.Pets.PetStats)
local SkinDefinitions = require(F.Skins.SkinDefinitions)
local Skins = require(F.Skins.Skins)
local ShopConfig = require(F.Shop.ShopConfig)
local high: { [string]: boolean } = { Legendary = true, Mythic = true, Secret = true, Divine = true }
local Tradeable = {}
function Tradeable.singleLot(item: Item): boolean
	return item.kind == "Gear" or item.kind == "Heroes" or item.kind == "Skins" or item.kind == "Passes"
end
-- Sealed skins are with the sealed heroes, as in the BAG.
function Tradeable.filter(item: Item): string
	return if item.kind == "Bags"
			or item.kind == "Eggs"
			or item.kind == "Passes"
		then "ITEMS"
		elseif item.kind == "Skins" then "HEROES"
		else string.upper(item.kind)
end
function Tradeable.describe(item: Item): (string, string, string)
	local id = item.id
	if item.kind == "Gear" then
		return Gear[id].name, Gear[id].rarity, "GEAR • " .. string.upper(Gear[id].slot)
	elseif item.kind == "Heroes" then
		return Heroes[id].name, Heroes[id].look, "HERO"
	elseif item.kind == "Skins" then
		local name, rarity = Skins.item(id)
		return name, rarity, "SKIN"
	elseif item.kind == "Pets" then
		return Pets[id].name, Pets[id].rarity, "PET"
	elseif item.kind == "Bags" then
		return LootBags.byId[id].name, "Legendary", "LOOT BAG"
	elseif item.kind == "Passes" then
		return ShopConfig.PASSES[id].name, ShopConfig.PASS_RARITY, "GAMEPASS"
	else
		return "Pet Egg", "Rare", "EGG"
	end
end
function Tradeable.list(data: Save, auction: boolean): { Item }
	local items: { Item } = {}
	for id, stack in data.heroItems do
		local def = Heroes[id]
		if def and Summon.isHeroItem(def.rarity) and stack.earned > 0 then
			table.insert(
				items,
				{ key = "H" .. id, kind = "Heroes", id = id, count = if auction then 1 else stack.earned }
			)
		end
	end
	for id, copies in data.skinItems do
		if SkinDefinitions[id] and copies > 0 then
			table.insert(items, { key = "S" .. id, kind = "Skins", id = id, count = if auction then 1 else copies })
		end
	end
	-- Sealed gamepasses only: one that's on is on for good. Not the ones that are free for everyone now.
	for id, copies in data.passItems do
		local pass = ShopConfig.PASSES[id]
		if pass and not pass.free and copies > 0 then
			table.insert(items, { key = "Pass" .. id, kind = "Passes", id = id, count = if auction then 1 else copies })
		end
	end
	for _, g in data.gear do
		local def = Gear[g.gearId]
		-- A locked piece can't be auctioned or traded until the player unlocks it.
		if def and not g.locked and g.id ~= data.reforgeId and (if auction then high[def.rarity] else g.hero == "") then
			table.insert(items, {
				key = "G" .. g.id,
				kind = "Gear",
				id = g.gearId,
				uid = g.id,
				equipped = if g.hero ~= "" then g.hero else nil,
				quality = g.quality,
				rank = g.level,
				rolls = if g.rolls then table.clone(g.rolls) else nil,
				count = 1,
			})
		end
	end
	for _, p in data.pets do
		-- The equipped pet can't be auctioned or traded, as it can't be sold (owner, 2026-12-23), and nor
		-- can a locked one until the player unlocks it (owner, 2026-12-31).
		if PetStats.canPart(p, data.equippedPet) and Pets[p.petId] then
			table.insert(items, {
				key = "P" .. p.id,
				kind = "Pets",
				id = p.petId,
				uid = p.id,
				quality = p.quality,
				rank = p.stars,
				count = 1,
			})
		end
	end
	if data.eggs > 0 then
		table.insert(items, { key = "Egg", kind = "Eggs", id = "Egg", count = data.eggs })
	end
	for id in LootBags.byId do
		local n = LootBags.held(data, id)
		if n > 0 then
			table.insert(items, { key = "L" .. id, kind = "Bags", id = id, count = n })
		end
	end
	return items
end

return Tradeable
