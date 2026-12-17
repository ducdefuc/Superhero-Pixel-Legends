--!strict
-- A session is shared by exactly two players. Only the server builds its
-- offers. A stale packet may cancel its own trade, never approve a new one.
local Config = require(game:GetService("ReplicatedStorage").Features.Trade.TradeConfig)
local Inventory = require(script.Parent.TradeInventory)
local Session = {}
type Item = Config.Item
type Side = { player: Player, profile: any, offer: { Item }, bag: { Item }, ready: boolean, confirmed: boolean }
type Trade = {
	id: string,
	a: Side,
	b: Side,
	phase: string,
	version: number,
	expires: number,
	unlock: number,
	paid: boolean,
}
type Adapter = {
	now: () -> number,
	guid: () -> string,
	find: (number) -> Player?,
	profile: (Player) -> any,
	challenged: ((Player) -> boolean)?,
	paid: (Player) -> boolean,
	send: (Player, string, any) -> (),
	changed: (Player) -> (),
	settle: (string, any, any) -> boolean?,
}

local function side(player: Player, profile: any): Side
	return { player = player, profile = profile, offer = {}, bag = {}, ready = false, confirmed = false }
end

function Session.new(api: Adapter)
	local active: { [Player]: Trade } = {}
	local requested: { [Player]: number } = {}
	local throttled: { [Player]: number } = {}

	local function tell(player: Player, reason: string)
		api.send(player, "Notice", reason)
	end
	local function finish(t: Trade, message: string)
		for _, s in { t.a, t.b } do
			if active[s.player] == t then
				active[s.player] = nil
				api.send(s.player, "End", { id = t.id, message = message })
			end
		end
	end
	local function send(t: Trade, me: Side, other: Side, inventory: boolean?)
		api.send(me.player, "State", {
			id = t.id,
			version = t.version,
			phase = t.phase,
			expires = t.expires,
			unlock = t.unlock,
			partner = other.player.Name,
			display = other.player.DisplayName,
			sent = me == t.a,
			paid = t.paid,
			mine = me.offer,
			theirs = other.offer,
			ready = me.ready,
			partnerReady = other.ready,
			confirmed = me.confirmed,
			partnerConfirmed = other.confirmed,
			bag = if inventory then me.bag else nil,
		})
	end
	local function sync(t: Trade, inventory: boolean?)
		send(t, t.a, t.b, inventory)
		send(t, t.b, t.a, inventory)
	end
	local function valid(t: Trade): boolean
		if t.phase == "Saving" then
			return false
		end
		if api.now() >= t.expires then
			finish(t, "TRADE EXPIRED")
			return false
		end
		for _, s in { t.a, t.b } do
			if api.profile(s.player) ~= s.profile then
				finish(t, "PLAYER UNAVAILABLE")
				return false
			end
			local problem = Inventory.eligible(s.profile.Data)
			if problem then
				finish(t, problem)
				return false
			end
		end
		return true
	end
	local function request(player: Player, target: unknown)
		if type(target) ~= "number" or target % 1 ~= 0 or math.abs(target) > 2 ^ 53 or target == player.UserId then
			return
		end
		local now = api.now()
		if now < (requested[player] or 0) then
			tell(player, "PLEASE WAIT BEFORE INVITING AGAIN")
			return
		end
		local partner = api.find(target)
		if not partner then
			tell(player, "PLAYER LEFT")
			return
		end
		if api.challenged and (api.challenged(player) or api.challenged(partner)) then
			tell(player, "FINISH THE CHALLENGE FIRST")
			return
		end
		if active[player] or active[partner] then
			tell(player, "ALREADY IN A TRADE")
			return
		end
		local a, b = api.profile(player), api.profile(partner)
		if not a or not b or a == b then
			tell(player, "TRADING UNAVAILABLE IN ADMIN MODE OR WHILE LOADING")
			return
		end
		local reason = Inventory.eligible(a.Data) or Inventory.eligible(b.Data)
		if reason then
			tell(player, reason)
			return
		end
		requested[player] = now + Config.REQUEST_GAP
		local t: Trade = {
			id = api.guid(),
			a = side(player, a),
			b = side(partner, b),
			phase = "Invite",
			version = 1,
			expires = now + Config.INVITE_SECONDS,
			unlock = 0,
			paid = false,
		}
		active[player], active[partner] = t, t
		sync(t)
	end
	local function check(t: Trade): string?
		local a, b = t.a, t.b
		local paid = t.paid and api.paid(a.player) and api.paid(b.player)
		return Inventory.check(a.profile.Data, a.offer, b.offer, paid)
			or Inventory.check(b.profile.Data, b.offer, a.offer, paid)
	end
	local function exchange(t: Trade)
		local a, b = t.a, t.b
		-- Last confirmation, ownership check and debits all run in one turn.
		local problem = check(t)
		if problem then
			finish(t, problem)
			return
		end
		t.phase = "Saving"
		Inventory.reserve(a.profile.Data, t.id, a.offer, b.offer)
		Inventory.reserve(b.profile.Data, t.id, b.offer, a.offer)
		sync(t)
		api.changed(a.player)
		api.changed(b.player)
		local ok, commit = pcall(api.settle, t.id, a.profile, b.profile)
		if not ok or commit == nil then
			-- Neither profile is usable until its durable decision is known.
			for _, s in { a, b } do
				if s.profile:IsActive() then
					s.player:Kick("Trade verification delayed. Rejoin to recover your items.")
				end
			end
			finish(t, "REJOIN TO VERIFY YOUR TRADE")
			return
		end
		for _, s in { a, b } do
			if s.profile:IsActive() then
				Inventory.resolve(s.profile.Data, t.id, commit)
				s.profile:Save()
				api.changed(s.player)
			end
		end
		finish(t, if commit then "TRADE COMPLETE" else "TRADE CANCELLED • ITEMS RETURNED")
	end
	local function handle(p: Player, action: unknown, id: unknown, version: unknown, key: unknown, count: unknown)
		local now = api.now()
		local t = active[p]
		if t and action == "Cancel" and id == t.id and t.phase ~= "Saving" then
			finish(t, if t.phase == "Invite" and p == t.b.player then "TRADE DECLINED" else "TRADE CANCELLED")
			return
		end
		if now < (throttled[p] or 0) then
			return
		end
		throttled[p] = now + 0.075
		if action == "Request" then
			request(p, id)
			return
		end
		if not t or t.id ~= id or not valid(t) then
			return
		end
		local me = if p == t.a.player then t.a else t.b
		local other = if me == t.a then t.b else t.a
		if version ~= t.version then
			send(t, me, other)
			return
		end
		if t.phase == "Invite" then
			if action ~= "Accept" or me ~= t.b then
				return
			end
			t.paid = api.paid(p) and api.paid(other.player)
			t.phase = "Offer"
			for _, s in { me, other } do
				s.bag = Inventory.list(s.profile.Data, t.paid)
			end
		elseif action == "Edit" and t.phase == "Offer" then
			if not Inventory.edit(me.offer, me.bag, key, count) then
				tell(p, `CHOOSE UP TO {Config.SLOTS} SLOTS FROM YOUR BAG`)
				return
			end
			me.ready, other.ready = false, false
		elseif action == "Unlock" and me.ready then
			t.phase = "Offer"
			t.unlock = 0
			me.ready, other.ready = false, false
			me.confirmed, other.confirmed = false, false
		elseif action == "Ready" and t.phase == "Offer" and not me.ready then
			if #me.offer + #other.offer == 0 then
				tell(p, "ADD AN ITEM FIRST")
				return
			end
			local problem = check(t)
			if problem then
				if string.find(problem, "SPACE") then
					tell(p, problem)
				else
					finish(t, problem)
				end
				return
			end
			me.ready = true
			if other.ready then
				t.phase = "Review"
				t.unlock = now + Config.REVIEW_SECONDS
			end
		elseif action == "Confirm" and t.phase == "Review" and now >= t.unlock and not me.confirmed then
			me.confirmed = true
			if other.confirmed then
				exchange(t)
				return
			end
		else
			return
		end
		-- Ready/Confirm votes do not change the offer. Allow simultaneous votes,
		-- but invalidate every old vote when the phase or either offer changes.
		if action ~= "Confirm" and (action ~= "Ready" or t.phase == "Review") then
			t.version += 1
		end
		t.expires = now + Config.IDLE_SECONDS
		sync(t, action == "Accept")
	end

	local function remove(p: Player)
		local t = active[p]
		if t and t.phase ~= "Saving" then
			finish(t, "PLAYER LEFT • TRADE CANCELLED")
		end
		requested[p], throttled[p] = nil, nil
	end
	local function tickSessions()
		for p, t in active do
			if p == t.a.player then
				valid(t)
			end
		end
	end
	return {
		handle = handle,
		remove = remove,
		tick = tickSessions,
		busy = function(p: Player)
			return active[p] ~= nil
		end,
	}
end
return Session
