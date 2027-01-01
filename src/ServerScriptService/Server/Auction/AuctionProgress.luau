--!strict
-- The listing or bid hold in the owner's profile is the single-use delivery
-- receipt. A duplicate (or a delayed refund for an earlier bid) does nothing.
local F = game:GetService("ReplicatedStorage").Features
local Data = require(F.PlayerData.PlayerDataTypes)
local Rules = require(F.Auction.AuctionRules)
local C = require(F.Auction.AuctionConfig)
local T = require(F.Auction.AuctionTypes)
local Tradeable = require(F.Auction.Tradeable)
local Passes = require(F.Shop.Passes)
local VipRules = require(F.Shop.VipRules)
local Inventory = require(script.Parent.Parent.Trade.TradeInventory)
local GemFlow = require(script.Parent.Parent.Analytics.GemFlow)
type Save = Data.SaveData
local Progress = {}

local function log(a: T.Save, kind: string, item: T.Item, amount: number, at: number)
	table.insert(a.log, 1, { kind = kind, item = item, amount = amount, at = at })
	if #a.log > C.LOGS then
		table.remove(a.log)
	end
end
local function room(data: Save, item: T.Item): boolean
	if item.kind == "Gear" then
		return #data.gear + #data.raids.pending < Passes.gearBag(data)
	end
	if item.kind == "Pets" then
		return #data.pets < Passes.petStorage(data)
	end
	return true
end
function Progress.reserve(
	data: Save,
	user: number,
	id: string,
	key: string,
	count: number,
	price: number,
	lasts: number,
	relist: boolean,
	now: number,
	wearer: string?
): (T.Lot?, string?)
	local a = data.auction
	if a.pending or data.pendingTrade then
		return nil, "WAIT FOR THE PREVIOUS SAVE"
	end
	if Rules.used(a) >= Rules.slots(a, VipRules.auctionSlots(data)) then
		return nil, "ALL SLOTS IN USE"
	end
	local item: T.Item? = nil
	if relist then
		for i, mail in a.mail do
			if mail.id == key and mail.kind == "UNSOLD" then
				if Tradeable.singleLot(mail.item) and mail.item.count ~= 1 then
					return nil, "CLAIM FIRST AND LIST INDIVIDUALLY"
				end
				item = mail.item
				price = mail.start
				lasts = Rules.relistLasts(mail)
				a.relist = table.remove(a.mail, i)
				break
			end
		end
	else
		if not Rules.amount(price) or not Rules.amount(count) then
			return nil, "ENTER A WHOLE PRICE AND QUANTITY"
		end
		if not Rules.canLast(lasts) then
			return nil, "PICK HOW LONG IT RUNS"
		end
		for _, pick in Tradeable.list(data, true) do
			if pick.key == key and count <= pick.count and pick.equipped == wearer then
				item = pick
				pick.count = count
				Inventory.take(data, pick)
				break
			end
		end
	end
	if not item then
		return nil, "ITEM CHANGED. REFRESH YOUR INVENTORY"
	end
	local lot = Rules.lot(id, user, item, price, lasts, now)
	a.listings[id] = lot
	a.pending = id
	return lot, nil
end
function Progress.published(data: Save, id: string, accepted: boolean, now: number)
	local a = data.auction
	local lot = a.listings[id]
	if not lot or a.pending ~= id then
		return
	end
	if accepted then
		log(a, if a.relist then "RELISTED" else "LISTED", lot.item, lot.start, now)
	else
		a.listings[id] = nil
		if a.relist then
			table.insert(a.mail, 1, a.relist)
		elseif room(data, lot.item) then
			Inventory.grant(data, lot.item, false)
			if lot.item.kind == "Gear" and lot.item.equipped then
				local gear = data.gear[#data.gear]
				local defs = require(F.Gear.GearDefinitions)
				local wearer = lot.item.equipped
				local free = data.heroes[wearer] ~= nil
				for _, piece in data.gear do
					if piece.hero == wearer and defs[piece.gearId].slot == defs[gear.gearId].slot then
						free = false
					end
				end
				if free then
					gear.hero = wearer
				end
			end
		else
			table.insert(
				a.mail,
				1,
				{ id = id, kind = "CANCELLED", item = lot.item, at = now, start = lot.start, bid = 0 }
			)
		end
	end
	a.relist = nil
	a.pending = nil
end
function Progress.hold(data: Save, lot: T.Lot, amount: number, token: string): string?
	local a = data.auction
	if a.holds[lot.id] then
		return "PREVIOUS BID STILL HELD"
	end
	if not Rules.amount(amount) or data.gems < amount then
		return "NOT ENOUGH GEMS"
	end
	data.gems -= amount
	GemFlow.note(data, "Gems", -amount, "Auction House")
	a.holds[lot.id] = { token = token, amount = amount, version = lot.version, item = lot.item, pending = true }
	return nil
end
function Progress.placed(data: Save, id: string, token: string, accepted: boolean, now: number)
	local a = data.auction
	local h = a.holds[id]
	if not h or h.token ~= token or not h.pending then
		return
	end
	if accepted then
		h.pending = false
		a.bidOn[id] = h.amount
		log(a, "BID", h.item, h.amount, now)
	else
		data.gems += h.amount
		GemFlow.note(data, "Gems", h.amount, "Auction House")
		a.holds[id] = nil
	end
end
function Progress.refund(data: Save, id: string, token: string, now: number): string?
	local a = data.auction
	local h = a.holds[id]
	if not h or h.token ~= token then
		return nil
	end
	Progress.placed(data, id, token, true, now)
	data.gems += h.amount
	GemFlow.note(data, "Gems", h.amount, "Auction House")
	a.holds[id] = nil
	log(a, "OUTBID", h.item, h.amount, now)
	local name = Tradeable.describe(h.item)
	return `OUTBID ON {string.upper(name)} • {h.amount} GEMS BACK`
end
function Progress.deliver(data: Save, user: number, lot: T.Lot): string?
	local a = data.auction
	if lot.state == "Live" then
		return nil
	end
	local id, kind = lot.id, lot.state
	local lasts: number? = nil
	if user == lot.seller and a.listings[id] then
		-- From the seller's own copy: the ended lot's `at` is when it ended.
		lasts = a.listings[id].ends - a.listings[id].at
		Progress.published(data, id, true, lot.at)
		a.listings[id] = nil
	elseif user == lot.buyer and kind == "SOLD" and a.holds[id] and a.holds[id].token == lot.token then
		Progress.placed(data, id, lot.token, true, lot.at)
		a.holds[id] = nil
		kind = "WON"
	else
		return nil
	end
	a.bidOn[id] = nil
	local mail: T.Mail = {
		id = id,
		kind = kind,
		item = lot.item,
		at = lot.at,
		start = lot.start,
		bid = lot.bid,
		lasts = lasts,
	}
	table.insert(a.mail, 1, mail)
	log(a, kind, lot.item, if kind == "SOLD" then Rules.net(lot.bid) else lot.bid, lot.at)
	local name = Tradeable.describe(lot.item)
	return if kind == "SOLD"
		then `SOLD FOR {Rules.net(lot.bid)} GEMS • CHECK MAIL`
		else `{kind} • {string.upper(name)} IN MAIL`
end
function Progress.claim(data: Save, id: string, now: number): (number, boolean)
	local a = data.auction
	local n, full = 0, false
	for i = #a.mail, 1, -1 do
		local m = a.mail[i]
		if id ~= "All" and m.id ~= id then
			continue
		end
		local payout = 0
		if m.kind == "SOLD" then
			payout = Rules.net(m.bid)
			data.gems += payout
			GemFlow.note(data, "Gems", payout, "Auction House")
		elseif room(data, m.item) then
			Inventory.grant(data, m.item, true)
		else
			full = true
			continue
		end
		log(a, "CLAIMED", m.item, payout, now)
		table.remove(a.mail, i)
		n += 1
	end
	return n, full
end
return Progress
