--!strict
local F = game:GetService("ReplicatedStorage").Features
local Data = require(F.PlayerData.PlayerDataTypes)
local Config = require(F.Trade.TradeConfig)
local Passes = require(F.Shop.Passes)
local GearRolls = require(F.Gear.GearRolls)
local Tradeable = require(F.Auction.Tradeable)
local LootBags = require(F.Bag.LootBags)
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

function Inventory.list(data: Save): { Item }
	return Tradeable.list(data, false)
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

function Inventory.check(data: Save, offer: { Item }, incoming: { Item }): string?
	local bag = Inventory.list(data)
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

function Inventory.take(data: Save, item: Item)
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
		LootBags.add(data, item.id, -item.count)
	elseif item.kind == "Eggs" then
		data.eggs -= item.count
	elseif item.kind == "Skins" then
		local left = data.skinItems[item.id] - item.count
		data.skinItems[item.id] = if left > 0 then left else nil
	elseif item.kind == "Passes" then
		local left = data.passItems[item.id] - item.count
		data.passItems[item.id] = if left > 0 then left else nil
	else
		local stack = data.heroItems[item.id]
		stack.earned -= item.count
		if stack.earned == 0 then
			data.heroItems[item.id] = nil
		end
	end
end

function Inventory.grant(data: Save, item: Item, commit: boolean)
	if item.kind == "Gear" then
		local uid = if commit then data.nextGearId else item.uid :: number
		if commit then
			data.nextGearId += 1
		end
		table.insert(data.gear, {
			id = uid,
			gearId = item.id,
			hero = "",
			quality = item.quality :: number,
			-- (An item put up for auction before pieces had rolls gets the ones its quality rolls.)
			rolls = if item.rolls then table.clone(item.rolls) else GearRolls.roll(item.id, item.quality :: number),
			level = item.rank :: number,
		})
	elseif item.kind == "Pets" then
		local uid = if commit then data.nextPetId else item.uid :: number
		if commit then
			data.nextPetId += 1
		end
		table.insert(
			data.pets,
			{ id = uid, petId = item.id, quality = item.quality :: number, stars = item.rank :: number }
		)
		data.unlockedPets[item.id] = true
	elseif item.kind == "Bags" then
		LootBags.add(data, item.id, item.count)
	elseif item.kind == "Eggs" then
		data.eggs += item.count
	elseif item.kind == "Skins" then
		data.skinItems[item.id] = (data.skinItems[item.id] or 0) + item.count
	elseif item.kind == "Passes" then
		data.passItems[item.id] = (data.passItems[item.id] or 0) + item.count
	else
		local stack = data.heroItems[item.id] or { earned = 0 }
		stack.earned += item.count
		data.heroItems[item.id] = stack
	end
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
		Inventory.take(data, item)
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
		Inventory.grant(data, item, commit)
	end
	data.pendingTrade = nil
	return true
end
return Inventory
