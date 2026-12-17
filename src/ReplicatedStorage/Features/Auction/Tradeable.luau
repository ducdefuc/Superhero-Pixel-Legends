--!strict
local F = script.Parent.Parent
local Data = require(F.PlayerData.PlayerDataTypes)
local Types = require(script.Parent.AuctionTypes)
type Save = Data.SaveData
type Item = Types.Item
local Heroes = require(F.Heroes.HeroDefinitions)
local Summon = require(F.Summon.SummonConfig)
local Bosses = require(F.WorldBoss.WorldBossDefinitions)
local Gear = require(F.Gear.GearDefinitions)
local Pets = require(F.Pets.PetDefinitions)
local high: { [string]: boolean } = { Legendary = true, Mythic = true, Secret = true, Divine = true }
local Tradeable = {}
function Tradeable.singleLot(item: Item): boolean
	return item.kind == "Gear" or item.kind == "Heroes"
end
function Tradeable.filter(item: Item): string
	return if item.kind == "Bags" or item.kind == "Eggs" then "ITEMS" else string.upper(item.kind)
end
function Tradeable.describe(item: Item): (string, string, string)
	local id = item.id
	if item.kind == "Gear" then
		return Gear[id].name, Gear[id].rarity, "GEAR • " .. string.upper(Gear[id].slot)
	elseif item.kind == "Heroes" then
		return Heroes[id].name, Heroes[id].rarity, "HERO"
	elseif item.kind == "Pets" then
		return Pets[id].name, Pets[id].rarity, "PET"
	elseif item.kind == "Bags" then
		return Bosses.byBag[id].bagName, "Legendary", "LOOT BAG"
	else
		return "Pet Egg", "Rare", "EGG"
	end
end
function Tradeable.list(data: Save, allowPaid: boolean, auction: boolean): { Item }
	local items: { Item } = {}
	for id, stack in data.heroItems do
		local def = Heroes[id]
		if def and Summon.isHeroItem(def.rarity) then
			if stack.earned > 0 then
				table.insert(
					items,
					{ key = "H" .. id, kind = "Heroes", id = id, count = if auction then 1 else stack.earned }
				)
			end
			if allowPaid and not auction and stack.paid > 0 then
				table.insert(items, { key = "B" .. id, kind = "Heroes", id = id, count = stack.paid, paid = true })
			end
		end
	end
	for _, g in data.gear do
		local def = Gear[g.gearId]
		if def and g.id ~= data.reforgeId and (if auction then high[def.rarity] else g.hero == "") then
			table.insert(items, {
				key = "G" .. g.id,
				kind = "Gear",
				id = g.gearId,
				uid = g.id,
				equipped = if g.hero ~= "" then g.hero else nil,
				quality = g.quality,
				rank = g.level,
				count = 1,
			})
		end
	end
	for _, p in data.pets do
		if (auction or p.id ~= data.equippedPet) and Pets[p.petId] then
			table.insert(items, {
				key = "P" .. p.id,
				kind = "Pets",
				id = p.petId,
				uid = p.id,
				equipped = if data.equippedPet == p.id then "PET" else nil,
				quality = p.quality,
				rank = p.stars,
				count = 1,
			})
		end
	end
	if data.eggs > 0 then
		table.insert(items, { key = "Egg", kind = "Eggs", id = "Egg", count = data.eggs })
	end
	for id, n in data.worldBoss.bags do
		if n > 0 and Bosses.byBag[id] then
			table.insert(items, { key = "L" .. id, kind = "Bags", id = id, count = n })
		end
	end
	return items
end

return Tradeable
