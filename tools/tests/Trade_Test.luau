-- Run in Studio's UnitTest runner with the in-memory test save.
return function(t)
	local server = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local Config = require(F.Trade.TradeConfig)
	local Inventory = require(server.Trade.TradeInventory)
	local Journal = require(server.Trade.TradeJournal)
	local Session = require(server.Trade.TradeSession)
	local Progress = require(server.PlayerData.Progress)
	local Passes = require(F.Shop.Passes)
	local gear = next(require(F.Gear.GearDefinitions))
	local pet = next(require(F.Pets.PetDefinitions))
	local bags = require(F.WorldBoss.WorldBossDefinitions).byBag
	local heroes = {}
	for id, h in require(F.Heroes.HeroDefinitions) do
		heroes[h.rarity] = id
	end
	local secret, divine = heroes.Secret, heroes.Divine
	local skin = "EmperorGod"
	local function guid()
		return game:GetService("HttpService"):GenerateGUID(false)
	end

	local function save()
		local d = Progress.template()
		d.level = 30
		d.eggs = 10
		d.gear = { { id = 1, gearId = gear, level = 4, hero = "", quality = 0.93 } }
		d.nextGearId = 2
		d.pets = { { id = 1, petId = pet, stars = 3, quality = 0.77 } }
		d.nextPetId = 2
		for id in bags do
			d.worldBoss.bags[id] = 7
		end
		for _, id in { secret, divine } do
			d.heroItems[id] = { earned = 3 }
		end
		d.skinItems[skin] = 3
		return d
	end
	local function mock()
		local profile = { Data = save(), active = true }
		function profile:IsActive()
			return self.active
		end
		function profile:Save()
			self.LastSavedData = table.clone(self.Data)
		end
		return profile
	end
	local function pair()
		local a = { Name = "Alice", UserId = 1 }
		local b = { Name = "Bo", UserId = 2 }
		local profiles = { [a] = mock(), [b] = mock() }
		local h = { a = a, b = b, x = profiles[a].Data, y = profiles[b].Data, now = 10, settled = 0 }
		local session = Session.new({
			now = function()
				return h.now
			end,
			guid = guid,
			profile = function(p)
				return profiles[p]
			end,
			find = function(id)
				return if id == 2 then b elseif id == 1 then a else nil
			end,
			changed = function() end,
			send = function(p, k, v)
				p[k] = v
			end,
			settle = function(id, u, v)
				t.expect.truthy(u.Data.pendingTrade.id == id and v.Data.pendingTrade.id == id)
				h.settled += 1
				return true
			end,
		})
		h.session = session
		function h.send(p, action, key, n, version)
			h.now += 0.1
			session.handle(
				p,
				action,
				if action == "Request" then 2 else p.State.id,
				version or (p.State and p.State.version),
				key,
				n
			)
		end
		function h.start()
			h.send(a, "Request")
			h.send(b, "Accept")
			t.expect.truthy(a.State.phase == "Offer" and b.State.phase == "Offer")
		end
		function h.review()
			h.send(a, "Edit", "Egg", 3)
			h.send(a, "Ready")
			h.send(b, "Ready")
			t.expect.truthy(a.State.phase == "Review")
		end
		return h, a, b
	end

	t.test("both players must be level 30 and allow requests", function()
		local h, a, b = pair()
		for _, d in { h.x, h.y } do
			d.level = 29
			h.send(a, "Request")
			t.expect.truthy(not b.State and string.find(a.Notice, "30"))
			d.level = 30
			d.settings.tradeRequests = false
			h.send(a, "Request")
			t.expect.truthy(not b.State and string.find(a.Notice, "OFF"))
			d.settings.tradeRequests = true
		end
		h.start()
	end)
	t.test("sender cannot accept and declining releases both players with cooldown", function()
		local h, a, b = pair()
		h.send(a, "Request")
		h.send(a, "Accept")
		t.expect.truthy(a.State.phase == "Invite")
		h.send(b, "Cancel")
		t.expect.truthy(a.End and b.End)
		h.send(a, "Request")
		t.expect.truthy(string.find(a.Notice, "WAIT"))
		h.now += Config.REQUEST_GAP
		h.start()
	end)
	t.test("reject spoofed keys, fractional, negative and oversized stacks and repeated slots", function()
		local bag = Inventory.list(save())
		local offer = {}
		for _, n in { -1, 1.5, 11, 0 / 0, math.huge, "1", {} } do
			t.expect.truthy(not Inventory.edit(offer, bag, "Egg", n))
		end
		t.expect.truthy(not Inventory.edit(offer, bag, "G99", 1))
		t.expect.truthy(not Inventory.edit(offer, bag, {}, 1))
		for i = 1, Config.SLOTS do
			t.expect.truthy(Inventory.edit(offer, bag, bag[i].key, 1))
		end
		t.expect.truthy(not Inventory.edit(offer, bag, bag[7].key, 1))
		t.expect.truthy(not Inventory.edit(offer, bag, bag[1].key, 1))
		t.expect.truthy(Inventory.edit(offer, bag, bag[1].key, 0))
		t.expect.truthy(#offer == Config.SLOTS - 1)
	end)
	t.test("equipped gear and pets, and bound heroes stay out", function()
		local d = save()
		d.gear[1].hero = secret
		d.equippedPet = 1
		d.heroItems[heroes.Legendary] = { earned = 1 }
		local bag = Inventory.list(d)
		local keys = {}
		for _, item in bag do
			keys[item.key] = true
		end
		t.expect.truthy(not keys.G1 and not keys.P1 and not keys["H" .. heroes.Legendary])
		t.expect.truthy(keys["H" .. secret] and keys["H" .. divine])
	end)
	t.test("a trade saved while paid copies were kept apart still pays out every copy", function()
		local d = save()
		d.heroItems[secret] = { earned = 1, paid = 1 }
		d.pendingTrade = {
			id = "old",
			outgoing = {},
			incoming = {
				{ key = "B" .. secret, kind = "Heroes", id = secret, count = 2, paid = true },
				{ key = "B" .. divine, kind = "Heroes", id = divine, count = 1, paid = true },
			},
			gearSlots = 0,
			petSlots = 0,
		}
		t.expect.truthy(Inventory.resolve(d, "old", true))
		Progress.normalize(d)
		t.expect.truthy(d.heroItems[secret].earned == 4 and d.heroItems[divine].earned == 4)
	end)
	t.test("a partner only sees offers and edits invalidate both votes", function()
		local h, a, b = pair()
		h.y.eggs = 0
		h.start()
		t.expect.truthy(#a.State.bag == #b.State.bag + 1)
		h.send(b, "Edit", "Egg", 1)
		t.expect.truthy(#a.State.theirs == 0)
		h.send(a, "Edit", "Egg", 1)
		t.expect.truthy(b.State.bag == nil)
		h.send(b, "Ready")
		local old = a.State.version
		h.send(a, "Edit", "Egg", 2)
		h.send(b, "Ready", nil, nil, old)
		t.expect.truthy(not b.State.ready and not a.State.ready)
	end)
	t.test("both confirmations required after review delay, unlocking revokes consent", function()
		local h, a, b = pair()
		h.start()
		h.review()
		h.send(a, "Confirm")
		t.expect.truthy(not a.State.confirmed)
		local old = a.State.version
		h.now += Config.REVIEW_SECONDS
		h.send(a, "Confirm")
		t.expect.truthy(a.State.confirmed and h.settled == 0)
		h.send(b, "Unlock")
		t.expect.truthy(not a.State.confirmed and a.State.phase == "Offer")
		h.send(b, "Confirm", nil, nil, old)
		t.expect.truthy(h.settled == 0)
	end)
	t.test("all three loot bags, eggs, pets, gear and both hero rarities exchange exactly once", function()
		local h, a, b = pair()
		h.start()
		for id in bags do
			h.send(a, "Edit", "L" .. id, 3)
		end
		h.send(a, "Edit", "H" .. secret, 1)
		h.send(a, "Edit", "H" .. divine, 2)
		h.send(a, "Edit", "Egg", 4)
		h.send(b, "Edit", "G1", 1)
		h.send(b, "Edit", "P1", 1)
		h.send(a, "Ready")
		h.send(b, "Ready")
		h.now += Config.REVIEW_SECONDS
		h.send(a, "Confirm")
		h.send(b, "Confirm")
		h.send(b, "Confirm")
		t.expect.truthy(h.settled == 1 and a.End.message == "TRADE COMPLETE")
		t.expect.truthy(h.x.eggs == 6 and h.y.eggs == 14)
		for id in bags do
			t.expect.truthy(h.x.worldBoss.bags[id] == 4 and h.y.worldBoss.bags[id] == 10)
		end
		t.expect.truthy(h.y.heroItems[secret].earned == 4 and h.y.heroItems[divine].earned == 5)
		t.expect.truthy(#h.y.gear == 0 and #h.y.pets == 0)
		t.expect.truthy(h.x.gear[2].id == 2 and h.x.gear[2].quality == 0.93 and h.x.gear[2].level == 4)
		t.expect.truthy(h.x.pets[2].id == 2 and h.x.pets[2].stars == 3 and h.x.pets[2].quality == 0.77)
	end)
	t.test("sealed skins trade by the copy, used ones stay", function()
		local h, a, b = pair()
		h.x.skins[skin] = true
		h.start()
		h.send(a, "Edit", "S" .. skin, 4)
		t.expect.truthy(#a.State.mine == 0)
		h.send(a, "Edit", "S" .. skin, 3)
		h.send(b, "Edit", "Egg", 1)
		h.send(a, "Ready")
		h.send(b, "Ready")
		h.now += Config.REVIEW_SECONDS
		h.send(a, "Confirm")
		h.send(b, "Confirm")
		t.expect.truthy(h.settled == 1 and a.End.message == "TRADE COMPLETE")
		t.expect.truthy(h.x.skinItems[skin] == nil and h.x.skins[skin] == true)
		t.expect.truthy(h.y.skinItems[skin] == 6 and next(h.y.skins) == nil)
		t.expect.truthy(h.y.heroItems[skin] == nil and h.x.eggs == 11)
	end)
	t.test("sealed gamepasses change hands sealed, and one that's on stays", function()
		local h, a, b = pair()
		h.x.passes.VIP, h.x.passItems.VIP, h.x.passItems.SkipFight = "Gift", 2, 1
		h.y.passItems.VIP = 1
		h.start()
		h.send(a, "Edit", "PassVIP", 3)
		t.expect.truthy(#a.State.mine == 0)
		h.send(a, "Edit", "PassVIP", 2)
		h.send(a, "Edit", "PassSkipFight", 1)
		h.send(b, "Edit", "Egg", 1)
		h.send(a, "Ready")
		h.send(b, "Ready")
		h.now += Config.REVIEW_SECONDS
		h.send(a, "Confirm")
		h.send(b, "Confirm")
		t.expect.truthy(h.settled == 1 and a.End.message == "TRADE COMPLETE")
		t.expect.truthy(next(h.x.passItems) == nil and h.x.passes.VIP == "Gift")
		t.expect.truthy(h.y.passItems.VIP == 3 and h.y.passItems.SkipFight == 1 and next(h.y.passes) == nil)
		t.expect.truthy(h.y.heroItems.VIP == nil and h.y.skinItems.VIP == nil and h.x.eggs == 11)
		local d = save()
		d.passes.VIP = "Bought"
		for _, item in Inventory.list(d) do
			t.expect.truthy(item.kind ~= "Passes")
		end
	end)
	t.test("a sealed gamepass whose trade falls through comes back", function()
		local d = save()
		d.passItems.VIP = 1
		local item = { key = "PassVIP", kind = "Passes", id = "VIP", count = 1 }
		t.expect.truthy(Inventory.check(d, { item }, {}) == nil)
		Inventory.reserve(d, "off", { item }, {})
		t.expect.truthy(d.passItems.VIP == nil and not Progress.usePassItem(d, "VIP"))
		t.expect.truthy(Inventory.resolve(d, "off", false) and d.passItems.VIP == 1)
		t.expect.truthy(Progress.usePassItem(d, "VIP") and Inventory.check(d, { item }, {}) ~= nil)
	end)
	t.test("a sealed skin whose trade falls through comes back", function()
		local d = save()
		local item = { key = "S" .. skin, kind = "Skins", id = skin, count = 2 }
		t.expect.truthy(Inventory.check(d, { item }, {}) == nil)
		Inventory.reserve(d, "off", { item }, {})
		t.expect.truthy(d.skinItems[skin] == 1)
		t.expect.truthy(Inventory.resolve(d, "off", false) and d.skinItems[skin] == 3)
		t.expect.truthy(Inventory.check(d, { { key = "S" .. skin, kind = "Heroes", id = skin, count = 1 } }, {}) ~= nil)
	end)
	t.test("ownership is rechecked on final confirmation", function()
		for _, key in { "G1", "P1", "Egg", "H" .. secret, "S" .. skin } do
			local h, a, b = pair()
			h.start()
			h.send(b, "Edit", key, 1)
			h.review()
			h.now += Config.REVIEW_SECONDS
			h.send(a, "Confirm")
			h.y.gear[1].quality = 0.4
			h.y.equippedPet = 1
			h.y.eggs = 0
			h.y.heroItems[secret] = nil
			h.y.skinItems[skin] = nil
			h.send(b, "Confirm")
			t.expect.truthy(a.End and h.settled == 0 and h.x.eggs == 10)
		end
	end)
	t.test("full storage blocks incoming pieces but allows a swap", function()
		local d = save()
		d.gear = table.create(Passes.gearBag(d), d.gear[1])
		d.pets = table.create(Passes.petStorage(d), d.pets[1])
		local offer = {}
		local bag = Inventory.list(save())
		for _, key in { "G1", "P1" } do
			table.clear(offer)
			t.expect.truthy(Inventory.edit(offer, bag, key, 1))
			t.expect.truthy(Inventory.check(d, {}, offer))
			t.expect.truthy(not Inventory.check(d, offer, offer))
		end
	end)
	t.test("expiry, cancel and disconnect do not debit either player", function()
		for _, mode in { "expire", "cancel", "leave" } do
			local h, a, b = pair()
			h.start()
			h.review()
			if mode == "expire" then
				h.now += Config.IDLE_SECONDS
				h.session.tick()
			elseif mode == "cancel" then
				h.send(a, "Cancel")
			else
				h.session.remove(b)
			end
			t.expect.truthy(a.End and b.End and h.settled == 0 and h.x.eggs == 10)
		end
	end)
	t.test("a stale invitation or trade id never approves the next trade", function()
		local h, a, b = pair()
		h.start()
		local id = a.State.id
		h.send(b, "Cancel")
		h.now += Config.REQUEST_GAP
		h.start()
		h.send(b, "Edit", "Egg", 2)
		h.now += 1
		h.session.handle(a, "Ready", id, a.State.version)
		t.expect.falsy(a.State.ready)
		t.expect.truthy(id ~= a.State.id)
	end)
	t.test("a gift requires two votes and leaves other items untouched", function()
		local h, a, b = pair()
		h.start()
		h.send(a, "Ready")
		t.expect.falsy(a.State.ready)
		h.review()
		h.now += Config.REVIEW_SECONDS
		h.send(b, "Confirm")
		t.expect.equal(h.settled, 0)
		h.send(a, "Confirm")
		t.expect.equal(h.settled, 1)
		t.expect.equal(h.x.eggs, 7)
		t.expect.equal(h.y.eggs, 13)
		t.expect.equal(#h.y.pets, 1)
	end)
	t.test("an interrupted exchange refunds once, retaining original ids and reserved slots", function()
		local d = save()
		local items = Inventory.list(d)
		local n = Passes.gearBag(d)
		Inventory.reserve(d, "refund", items, {})
		t.expect.truthy(#d.gear == 0 and Passes.gearBag(d) == n - 1)
		t.expect.truthy(Inventory.resolve(d, "refund", false))
		t.expect.truthy(not Inventory.resolve(d, "refund", false))
		t.expect.truthy(d.eggs == 10 and d.gear[1].id == 1 and d.nextGearId == 2 and d.pets[1].id == 1)
	end)
	if game:GetService("RunService"):IsStudio() and require(F.PlayerData.PlayerDataConfig).STUDIO_TEST_SAVE then
		t.test("saved decision survives reconnect and the first decision always wins", function()
			for _, commit in { true, false } do
				local id, a, b = guid(), mock(), mock()
				local offer = {}
				t.expect.truthy(Inventory.edit(offer, Inventory.list(a.Data), "Egg", 2))
				Inventory.reserve(a.Data, id, offer, {})
				Inventory.reserve(b.Data, id, {}, offer)
				if not commit then
					b.active = false
				end
				t.expect.truthy(Journal.settle(id, a, b) == commit)
				t.expect.truthy(Journal.recover(a.Data) and Journal.recover(b.Data))
				t.expect.truthy(
					a.Data.eggs == (if commit then 8 else 10) and b.Data.eggs == (if commit then 12 else 10)
				)
			end
		end)
	end
end
