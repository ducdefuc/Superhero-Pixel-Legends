--!strict
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Http = game:GetService("HttpService")
local Market = game:GetService("MarketplaceService")
local Users = game:GetService("UserService")
local studio = game:GetService("RunService"):IsStudio()
local A = RS.Features.Auction
local C = require(A.AuctionConfig)
local Rules = require(A.AuctionRules)
local LISTED = "LISTED FOR "
local Tradeable = require(A.Tradeable)
local Products = require(RS.Features.Shop.ShopConfig)
local VipRules = require(RS.Features.Shop.VipRules)
local Server = script.Parent.Parent
local Data = require(Server.PlayerData.PlayerDataService)
local Shop = require(Server.Shop.ShopService)
local Battle = require(Server.Battle.BattleService)
local Progress = require(script.Parent.AuctionProgress)
local Store = require(script.Parent.AuctionStore)
local Mirror = require(script.Parent.AuctionMirror)
local remote = RS.Remotes.Auction
local Service = {}
local busy = "AUCTION HOUSE BUSY. TRY AGAIN"
local db = if studio then Store.standIn() else Store.roblox()
local store = Store.new(db, os.time, function(user, msg)
	task.spawn(Data.message, user, msg)
end)
local mirror = Mirror.new(db, os.time)
local viewers: { [Player]: any } = {}
local writing: { [Player]: boolean } = {}
local limits: { [Player]: any } = {}
local names: { [number]: string } = {}
local fetching: { [number]: boolean } = {}

local function notice(p: Player, message: string?)
	if message and p.Parent then
		remote:FireClient(p, "Notice", message)
	end
end
local function display(rows)
	local missing = {}
	for _, row in rows do
		for _, id in { row.seller, row.buyer } do
			if id == 0 then
				continue
			end
			local player = Players:GetPlayerByUserId(id)
			if player then
				names[id] = player.DisplayName
			elseif not studio and not names[id] and not fetching[id] then
				fetching[id] = true
				table.insert(missing, id)
			end
		end
	end
	if #missing > 0 then
		local ok, infos = pcall(function()
			return Users:GetUserInfosByUserIdsAsync(missing)
		end)
		if ok then
			for _, info in infos do
				names[info.Id] = info.DisplayName
			end
		end
		for _, id in missing do
			fetching[id] = nil
		end
	end
	for _, row in rows do
		row.owner = names[row.seller] or "Player " .. row.seller
		row.leader = names[row.buyer] or "Player " .. row.buyer
	end
end
local function show(p: Player)
	local v = viewers[p]
	local d = Data.get(p)
	if not v or not d then
		return
	end
	if d ~= Data.ownSave(p) or d.level < C.LEVEL or (v.tab ~= "MAIL" and not Shop.canTradePaid(p)) then
		viewers[p] = nil
		remote:FireClient(p, "Locked", "AUCTION HOUSE UNAVAILABLE")
		return
	end
	local a = d.auction
	local rows, page, pages = {}, 1, 1
	v.revision += 1
	local rev = v.revision
	if v.tab == "AUCTIONS" or v.tab == "MY LISTINGS" or v.tab == "CURRENT BIDS" then
		rows, page, pages = mirror.page(p.UserId, a.bidOn, v.tab, v.filter, v.query, v.page)
		display(rows)
	elseif v.tab ~= "HOW TO" then
		local source = {}
		if v.tab == "SELL" then
			for _, item in Tradeable.list(d, true) do
				if v.filter == "ALL" or Tradeable.filter(item) == v.filter then
					table.insert(source, item)
				end
			end
			table.sort(source, function(x, y)
				return x.key < y.key
			end)
		else
			source = if v.tab == "MAIL" then a.mail else a.log
		end
		pages = math.max(1, math.ceil(#source / C.PAGE))
		page = math.clamp(v.page, 1, pages)
		for i = (page - 1) * C.PAGE + 1, math.min(#source, page * C.PAGE) do
			table.insert(rows, source[i])
		end
	end
	if viewers[p] ~= v or rev ~= v.revision or d ~= Data.get(p) then
		return
	end
	remote:FireClient(p, "View", {
		tab = v.tab,
		rows = rows,
		page = page,
		pages = pages,
		used = Rules.used(a),
		slots = Rules.slots(a, VipRules.auctionSlots(d)),
		canBuySlot = Rules.slots(a) < C.MAX_SLOTS,
		mail = #a.mail,
		gems = d.gems,
	})
end
local failed = false
local function sync(forcePlayer: Player?)
	local cursor = mirror.cursor
	local ok = mirror.sync()
	if not ok and (not failed or forcePlayer) then
		for p in viewers do
			notice(p, busy)
		end
	end
	local changed = ok and (cursor ~= mirror.cursor or failed)
	failed = not ok
	for p, v in viewers do
		if p == forcePlayer or changed and (v.tab == C.TABS[1] or v.tab == C.TABS[2] or v.tab == C.TABS[4]) then
			task.spawn(show, p)
		end
	end
end

-- Don't expose a listing or a bid until its corresponding inventory change is
-- durable. An interrupted write is resolved by check(), never guessed at.
local function saved(p: Player, profile: any, id: string, token: string?): boolean
	local deadline = os.clock() + C.WRITE_WAIT
	profile:Save()
	repeat
		task.wait(0.1)
		if profile ~= Data.tradeProfile(p) then
			return false
		end
		local a = profile.LastSavedData.auction
		if a and (if token then a.holds[id] and a.holds[id].token == token else a.pending == id) then
			return true
		end
	until os.clock() >= deadline
	return false
end

local function reconcile(p: Player, initial: boolean?)
	if writing[p] then
		return
	end
	local d = Data.ownSave(p)
	if not d then
		return
	end
	local a = d.auction
	local ids = {}
	for id in a.listings do
		ids[id] = true
	end
	for id in a.holds do
		ids[id] = true
	end
	for id in a.bidOn do
		ids[id] = true
	end
	for id in ids do
		if writing[p] or d ~= Data.ownSave(p) then
			return
		end
		local hold = a.holds[id]
		local pending = a.pending == id
		-- With a fresh mirror wait for a change before spending a durable read.
		local copy = mirror.rows[id]
		if
			not initial
			and not pending
			and not (hold and hold.pending)
			and copy
			and mirror.last >= os.time() - C.POLL
			and copy.ends > os.time()
			and (not hold or copy.buyer == p.UserId)
		then
			continue
		end
		local row = store.check(id, hold, nil, pending or (hold and hold.pending))
		if d ~= Data.ownSave(p) then
			return
		end
		if pending then
			Progress.published(d, id, row.state ~= "Aborted", os.time())
		end
		local msg
		if hold and a.holds[id] == hold then
			if row.token == hold.token then
				Progress.placed(d, id, hold.token, true, os.time())
			elseif hold.pending then
				Progress.placed(d, id, hold.token, false, os.time())
			else
				msg = Progress.refund(d, id, hold.token, os.time())
			end
		end
		if row.state ~= "Live" then
			a.bidOn[id] = nil
			msg = Progress.deliver(d, p.UserId, row) or msg
		end
		if msg or pending or hold and not a.holds[id] then
			notice(p, msg)
			Data.changed(p)
			task.defer(show, p)
		end
	end
end

local function act(p: Player, op: string, arg: any, profile: any): string
	local d = profile.Data
	local id = arg.id
	if op == "Claim" then
		local n, full = Progress.claim(d, id, os.time())
		if full then
			return if n > 0 then "CLAIMED WHAT FIT • BAG FULL" else "BAG FULL"
		end
		return if n > 0 then "CLAIMED • " .. n else "NO MAIL TO CLAIM"
	elseif op == "Slot" then
		if Rules.slots(d.auction) >= C.MAX_SLOTS then
			return "MAX SLOTS REACHED"
		end
		if Products.AUCTION_SLOT_PRODUCT <= 0 then
			return "SLOT PURCHASES ARE NOT LIVE YET"
		end
		Market:PromptProductPurchase(p, Products.AUCTION_SLOT_PRODUCT)
		return ""
	elseif op == "List" or op == "Relist" then
		local key = Http:GenerateGUID(false)
		local lot, reason = Progress.reserve(
			d,
			p.UserId,
			key,
			id,
			arg.count,
			arg.price,
			arg.lasts,
			op == "Relist",
			os.time(),
			arg.wearer
		)
		if not lot then
			return reason or "ITEM UNAVAILABLE"
		end
		Data.changed(p)
		if lot.item.equipped then
			Battle.refresh(p)
		end
		local lasts = lot.ends - lot.at
		local ready = saved(p, profile, key)
		local accepted = ready and store.list(lot)
		if Data.ownSave(p) == d then
			Progress.published(d, key, accepted, os.time())
			if not accepted and lot.item.equipped then
				Battle.refresh(p)
			end
		end
		return if accepted
			then LISTED .. Rules.lasts(lasts)
			elseif not ready then busy
			else "AUCTION HOUSE FULL. TRY AGAIN"
	elseif op == "Cancel" then
		if not d.auction.listings[id] or d.auction.pending == id then
			return "LISTING UNAVAILABLE"
		end
		local row = store.check(id, nil, p.UserId)
		if row.state == "Live" then
			return "BIDS PLACED • CAN'T CANCEL"
		end
		if d == Data.ownSave(p) then
			notice(p, Progress.deliver(d, p.UserId, row))
		end
		return ""
	elseif op == "Bid" then
		local lot = mirror.rows[id]
		if not lot then
			return "AUCTION ENDED"
		end
		-- Listed before its pass became free for everyone: nobody should pay for it any more.
		local pass = if lot.item.kind == "Passes" then Products.PASSES[lot.item.id] else nil
		if pass and pass.free then
			return pass.blurb
		end
		local token = Http:GenerateGUID(false)
		local reason = Rules.canBid(lot, p.UserId, arg.amount, arg.version, os.time())
			or Progress.hold(d, lot, arg.amount, token)
		if reason then
			return reason
		end
		Data.changed(p)
		if not saved(p, profile, id, token) then
			Progress.placed(d, id, token, false, os.time())
			return busy
		end
		local latest, refused = store.bid(id, p.UserId, arg.amount, arg.version, token)
		if d == Data.ownSave(p) then
			Progress.placed(d, id, token, not refused, os.time())
		end
		if refused and latest and latest.state == "Live" and latest.version > lot.version then
			-- Repair the browse index after a missed feed write before asking for a new bid.
			if not mirror.rows[id] or mirror.rows[id].version < latest.version then
				store.check(id, nil, nil, true)
			end
		end
		return refused or "BID PLACED"
	end
	return "UNKNOWN ACTION"
end

local function request(p: Player, op: any, arg: any)
	if op == "Close" then
		viewers[p] = nil
		return
	end
	if type(arg) ~= "table" or type(op) ~= "string" then
		return
	end
	local profile = Data.tradeProfile(p)
	local allowed = Shop.canTradePaid(p)
	local reason = if not profile
		then "NOT IN ADMIN MODE"
		elseif profile.Data.level < C.LEVEL then "REACH LV " .. C.LEVEL
		elseif
			not allowed
			and op ~= "Claim"
			and not (op == "View" and arg.tab == "MAIL")
		then "NOT AVAILABLE IN YOUR REGION"
		else nil
	if reason or not profile then
		remote:FireClient(p, "Locked", reason)
		return
	end
	local now = os.clock()
	local limit = limits[p] or { read = 0, write = 0, bid = 0, refresh = 0 }
	limits[p] = limit
	if op == "View" then
		if now < limit.read then
			remote:FireClient(p, "Retry")
			return
		end
		if
			not table.find(C.TABS, arg.tab)
			or not table.find(C.FILTERS, arg.filter)
			or type(arg.query) ~= "string"
			or #arg.query > 128
			or not Rules.amount(arg.page)
		then
			return
		end
		if arg.refresh then
			if now < limit.refresh then
				notice(p, "REFRESH IN " .. math.ceil(limit.refresh - now) .. "S")
				return
			end
			limit.refresh = now + C.REFRESH
		end
		limit.read = now + 0.12
		viewers[p] = { tab = arg.tab, query = arg.query, page = arg.page, filter = arg.filter, revision = 0 }
		if mirror.last <= os.time() - C.POLL and not mirror.reading then
			sync(p)
		else
			show(p)
		end
		return
	end
	if not viewers[p] or type(arg.id) ~= "string" or #arg.id > 64 then
		return
	end
	if writing[p] or now < limit.write or op == "Bid" and now < limit.bid then
		remote:FireClient(p, "Done", "WAIT A MOMENT", false)
		return
	end
	limit.write = now + 0.25
	if op == "Bid" then
		limit.bid = now + C.BID_GAP
	end
	writing[p] = true
	local ok, result = pcall(act, p, op, arg, profile)
	writing[p] = nil
	if not ok then
		warn("[Auction] Operation interrupted", result)
		result = busy
	end
	if not p.Parent then
		return
	end
	Data.changed(p)
	local listed = string.sub(result, 1, #LISTED) == LISTED
	remote:FireClient(p, "Done", result, ok and (result == "BID PLACED" or listed or result == ""))
	if op == "Bid" or op == "List" or op == "Relist" or op == "Cancel" then
		sync(p)
	else
		show(p)
	end
end
local function run(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		warn("[Auction] Recovery delayed", err)
	end
end
function Service.start()
	Data.setAuctionHandler(function(p, d, msg, processed)
		local text = if msg.refund
			then Progress.refund(d, msg.refund, msg.token, os.time())
			else Progress.deliver(d, p.UserId, msg.result)
		processed()
		if text then
			Data.changed(p)
			notice(p, text)
			task.defer(show, p)
		end
	end)
	Data.onLoaded(function(p)
		task.defer(function()
			if Data.waitFor(p) then
				run(reconcile, p, true)
			end
		end)
	end)
	remote.OnServerEvent:Connect(request)
	Players.PlayerRemoving:Connect(function(p)
		viewers[p] = nil
		limits[p] = nil
		writing[p] = nil
	end)
	task.spawn(function()
		while true do
			if next(viewers) then
				sync(nil)
			end
			task.wait(C.POLL)
		end
	end)
	task.spawn(function()
		while true do
			run(store.sweep)
			task.wait(C.SWEEP)
		end
	end)
	task.spawn(function()
		while true do
			if db.presence then
				run(db.presence, #Players:GetPlayers())
			end
			task.wait(C.POPULATION)
			for _, p in Players:GetPlayers() do
				task.spawn(run, reconcile, p)
			end
		end
	end)
end
return Service
