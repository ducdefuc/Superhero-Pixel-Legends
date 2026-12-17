--!strict
local F = game:GetService("ReplicatedStorage").Features
local Data = require(F.PlayerData.PlayerDataTypes)
local Config = require(F.Trade.TradeConfig)
local Passes = require(F.Shop.Passes)
local Heroes = require(F.Heroes.HeroDefinitions)
local Summon = require(F.Summon.SummonConfig)
local Bosses = require(F.WorldBoss.WorldBossDefinitions)
local Gear = require(F.Gear.GearDefinitions)
local Pets = require(F.Pets.PetDefinitions)
type Save = Data.SaveData
type Item = Config.Item

local Inventory = {}

function Inventory.eligible(data: Save?): string?
	if not data then
		return "PLAYER UNAVAILABLE"
	end
	if data.level < Config.LEVEL then
		return `BOTH PLAYERS MUST BE LEVEL {Config.LEVEL}+`
	end
	if data.pendingTrade then
		return "A TRADE IS STILL SAVING"
	end
	if data.settings.tradeRequests == false then
		return "TRADE REQUESTS ARE OFF"
	end
	return nil
end

function Inventory.list(data: Save, allowPaid: boolean): { Item }
	local items: { Item } = {}
	for id, stack in data.heroItems do
		local def = Heroes[id]
		if def and Summon.isHeroItem(def.rarity) then
			if stack.earned > 0 then
				table.insert(items, { key = "H" .. id, kind = "Heroes", id = id, count = stack.earned })
			end
			if allowPaid and stack.paid > 0 then
				table.insert(items, { key = "B" .. id, kind = "Heroes", id = id, count = stack.paid, paid = true })
			end
		end
	end
	for _, g in data.gear do
		if g.hero == "" and Gear[g.gearId] then
			table.insert(items, {
				key = "G" .. g.id,
				kind = "Gear",
				id = g.gearId,
				uid = g.id,
				quality = g.quality,
				rank = g.level,
				count = 1,
			})
		end
	end
	for _, p in data.pets do
		if p.id ~= data.equippedPet and Pets[p.petId] then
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
	for id, n in data.worldBoss.bags do
		if n > 0 and Bosses.byBag[id] then
			table.insert(items, { key = "L" .. id, kind = "Bags", id = id, count = n })
		end
	end
	return items
end

local function find(items: { Item }, key: string): (Item?, number?)
	for i, item in items do
		if item.key == key then
			return item, i
		end
	end
	return nil, nil
end

-- Selection always comes from the server's inventory snapshot. Never accept
-- tables, item attributes, negative deltas, or the other player's selection.
function Inventory.edit(offer: { Item }, bag: { Item }, key: unknown, count: unknown): boolean
	if type(key) ~= "string" or #key > 96 or type(count) ~= "number" or count < 0 or count % 1 ~= 0 then
		return false
	end
	local item = find(bag, key)
	if not item or count > item.count then
		return false
	end
	local old, index = find(offer, key)
	if old and index then
		if count == old.count then
			return false
		end
		if count == 0 then
			table.remove(offer, index)
		else
			old.count = count
		end
	elseif count > 0 and #offer < Config.SLOTS then
		local copy = table.clone(item)
		copy.count = count
		table.insert(offer, copy)
	else
		return false
	end
	return true
end

local function slots(items: { Item }, kind: string): number
	local n = 0
	for _, item in items do
		if item.kind == kind then
			n += 1
		end
	end
	return n
end

function Inventory.check(data: Save, offer: { Item }, incoming: { Item }, paid: boolean): string?
	local bag = Inventory.list(data, paid)
	local seen: { [string]: boolean } = {}
	if #offer > Config.SLOTS then
		return "TOO MANY ITEMS"
	end
	for _, item in offer do
		local live = find(bag, item.key)
		if
			not live
			or seen[item.key]
			or live.id ~= item.id
			or live.kind ~= item.kind
			or live.uid ~= item.uid
			or live.paid ~= item.paid
			or live.quality ~= item.quality
			or live.rank ~= item.rank
			or item.count % 1 ~= 0
			or item.count < 1
			or live.count < item.count
		then
			return "ITEMS CHANGED. PLEASE TRADE AGAIN."
		end
		seen[item.key] = true
	end
	local gear = slots(incoming, "Gear") - slots(offer, "Gear")
	local pets = slots(incoming, "Pets") - slots(offer, "Pets")
	if gear > 0 and #data.gear + #data.raids.pending + gear > Passes.gearBag(data) then
		return "NOT ENOUGH GEAR SPACE"
	end
	if pets > 0 and #data.pets + pets > Passes.petStorage(data) then
		return "NOT ENOUGH PET SPACE"
	end
	return nil
end

-- Both saves have been checked without yielding. Keep the two possible
-- outcomes on each save and remove the outgoing assets before saving either.
function Inventory.reserve(data: Save, id: string, give: { Item }, get: { Item })
	local pending: Config.Pending = {
		id = id,
		outgoing = give,
		incoming = get,
		gearSlots = math.max(slots(give, "Gear"), slots(get, "Gear")),
		petSlots = math.max(slots(give, "Pets"), slots(get, "Pets")),
	}
	for _, item in give do
		if item.kind == "Gear" then
			for i, g in data.gear do
				if g.id == item.uid then
					table.remove(data.gear, i)
					break
				end
			end
		elseif item.kind == "Pets" then
			for i, p in data.pets do
				if p.id == item.uid then
					table.remove(data.pets, i)
					break
				end
			end
		elseif item.kind == "Bags" then
			local bags = data.worldBoss.bags
			local left = bags[item.id] - item.count
			bags[item.id] = if left > 0 then left else nil
		elseif item.kind == "Eggs" then
			data.eggs -= item.count
		else
			local stack = data.heroItems[item.id]
			if item.paid then
				stack.paid -= item.count
			else
				stack.earned -= item.count
			end
			if stack.paid + stack.earned == 0 then
				data.heroItems[item.id] = nil
			end
		end
	end
	data.pendingTrade = pending
end

-- A saved pending record is replayable. Applying it and clearing it is one
-- non-yielding change to the profile. A refund preserves the original ids.
function Inventory.resolve(data: Save, id: string, commit: boolean): boolean
	local pending = data.pendingTrade
	if not pending or pending.id ~= id then
		return false
	end
	local contents = if commit then pending.incoming else pending.outgoing
	for _, item in contents do
		if item.kind == "Gear" then
			local uid = if commit then data.nextGearId else item.uid :: number
			if commit then
				data.nextGearId += 1
			end
			table.insert(
				data.gear,
				{ id = uid, gearId = item.id, hero = "", quality = item.quality :: number, level = item.rank :: number }
			)
		elseif item.kind == "Pets" then
			local uid = if commit then data.nextPetId else item.uid :: number
			if commit then
				data.nextPetId += 1
			end
			table.insert(
				data.pets,
				{ id = uid, petId = item.id, quality = item.quality :: number, stars = item.rank :: number }
			)
		elseif item.kind == "Bags" then
			local bags = data.worldBoss.bags
			bags[item.id] = (bags[item.id] or 0) + item.count
		elseif item.kind == "Eggs" then
			data.eggs += item.count
		else
			local stack = data.heroItems[item.id] or { paid = 0, earned = 0 }
			if item.paid then
				stack.paid += item.count
			else
				stack.earned += item.count
			end
			data.heroItems[item.id] = stack
		end
	end
	data.pendingTrade = nil
	return true
end
return Inventory
