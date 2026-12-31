-- Locking gear (owner, 2026-12-28): a locked piece can't be sold, used up by a limit break, traded or
-- auctioned, whatever the client asks for, until the player unlocks it. It can still be worn, powered
-- up and reforged. Run in Studio's UnitTest runner or on a playtest server; everything runs on plain
-- saves.
return function(t)
	local server = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local Armory = require(server.Gear.Armory)
	local AuctionProgress = require(server.Auction.AuctionProgress)
	local Forge = require(server.Gear.Forge)
	local GearConfig = require(F.Gear.GearConfig)
	local GearDefinitions = require(F.Gear.GearDefinitions)
	local GearUpgrade = require(F.Gear.GearUpgrade)
	local Passes = require(F.Shop.Passes)
	local Progress = require(server.PlayerData.Progress)
	local Tradeable = require(F.Auction.Tradeable)
	local TradeInventory = require(server.Trade.TradeInventory)

	local function save()
		local d = Progress.template()
		Progress.normalize(d)
		d.gear = {}
		return d
	end
	local function same(what, got, want)
		if got ~= want then
			error(`{what}: got {got}, want {want}`, 2)
		end
	end
	local byRarity = {}
	for gearId, definition in GearDefinitions do
		byRarity[definition.rarity] = byRarity[definition.rarity] or gearId
	end
	local LEGENDARY = byRarity.Legendary
	local function has(d, id)
		for _, piece in d.gear do
			if piece.id == id then
				return true
			end
		end
		return false
	end
	local function listed(items, id)
		for _, item in items do
			if item.kind == "Gear" and item.uid == id then
				return item
			end
		end
		return nil
	end
	-- A piece whose next level is a limit break.
	local function atLimit(d, gearId)
		local piece = Armory.give(d, gearId, 0.5)
		piece.level = GearConfig.GEM_LEVELS
		return piece
	end

	t.test("a piece locks and unlocks, and only an owned one", function()
		local d = save()
		local piece = Armory.give(d, LEGENDARY, 0.5)
		same("new gear", piece.locked, nil)
		same("lock", Armory.setLocked(d, piece.id, true), true)
		same("locked", piece.locked, true)
		same("lock again", Armory.setLocked(d, piece.id, true), true)
		same("still locked", piece.locked, true)
		same("unlock", Armory.setLocked(d, piece.id, false), true)
		same("unlocked", piece.locked, nil)
		same("someone else's", Armory.setLocked(d, 999999, true), false)
	end)

	t.test("a locked piece can't be sold, alone or in a list, until it's unlocked", function()
		local d = save()
		local kept, other = Armory.give(d, LEGENDARY, 0.5), Armory.give(d, byRarity.Rare, 0.5)
		Armory.setLocked(d, kept.id, true)
		local gems = d.gems
		same("alone", Armory.sell(d, { kept.id }), nil)
		same("with another", Armory.sell(d, { other.id, kept.id }), nil)
		same("pieces left", #d.gear, 2)
		same("gems", d.gems, gems)
		same("the unlocked one", Armory.sell(d, { other.id }), GearConfig.SELL_GEMS.Rare)
		Armory.setLocked(d, kept.id, false)
		same("unlocked", Armory.sell(d, { kept.id }), GearConfig.SELL_GEMS.Legendary)
		same("the bag", #d.gear, 0)
	end)

	t.test("AUTO SELL and a full bag sell the new drop, never a locked piece", function()
		local d = save()
		d.passes.AutoSell = "Bought"
		for _, rarity in GearConfig.AUTO_SELL_RARITIES do
			for _, grade in GearConfig.AUTO_SELL_GRADES do
				table.insert(d.gearAutoSell, GearUpgrade.autoSellKey(rarity, grade))
			end
		end
		local kept = Armory.give(d, LEGENDARY, 0.5)
		Armory.setLocked(d, kept.id, true)
		same("the drop sells", GearUpgrade.autoSells(d, LEGENDARY, 0.5), true)
		Armory.sellDrop(d, LEGENDARY, 0.5)
		same("after AUTO SELL", has(d, kept.id), true)
		while #d.gear < Passes.gearBag(d) do
			Armory.give(d, byRarity.Rare, 0.5)
		end
		same("a drop on a full bag", Armory.give(d, LEGENDARY, 0.9), nil)
		Armory.sellDrop(d, LEGENDARY, 0.9)
		same("after a full bag", has(d, kept.id), true)
		same("still locked", kept.locked, true)
	end)

	t.test("a limit break never uses up a locked copy", function()
		local d = save()
		local piece = atLimit(d, LEGENDARY)
		-- The locked copy is the worst one: the copy a limit break would pick.
		local kept, spare = Armory.give(d, LEGENDARY, 0.01), Armory.give(d, LEGENDARY, 0.9)
		Armory.setLocked(d, kept.id, true)
		same("the copy shown", GearUpgrade.spareCopy(d.gear, piece, nil).id, spare.id)
		same("the spares counted", GearUpgrade.spareCount(d.gear, piece, nil), 1)
		same("limit break", Forge.powerUp(d, piece.id), GearConfig.GEM_LEVELS + 1)
		same("the spare", has(d, spare.id), false)
		same("the locked copy", has(d, kept.id), true)

		same("only a locked copy left", Forge.powerUp(d, piece.id), nil)
		same("no level gained", piece.level, GearConfig.GEM_LEVELS + 1)
		same("the locked copy stays", has(d, kept.id), true)
		same("the screen can say why", GearUpgrade.hasLockedCopy(d.gear, piece, nil), true)
		Armory.setLocked(d, kept.id, false)
		same("not locked", GearUpgrade.hasLockedCopy(d.gear, piece, nil), false)
		same("unlocked", Forge.powerUp(d, piece.id), GearConfig.GEM_LEVELS + 2)
		same("used up", has(d, kept.id), false)
	end)

	t.test("a locked piece can be worn, powered up, limit broken and reforged, and stays locked", function()
		local d = save()
		local piece = Armory.give(d, LEGENDARY, 0.1)
		Armory.setLocked(d, piece.id, true)
		d.gems, d.ore = 1e9, 1e9
		for level = 1, GearConfig.GEM_LEVELS do
			same(`level {level}`, Forge.powerUp(d, piece.id), level)
		end
		Armory.give(d, LEGENDARY, 0.5)
		same("limit break", Forge.powerUp(d, piece.id), GearConfig.GEM_LEVELS + 1)
		same("after power ups", piece.locked, true)
		local rng = Random.new(7)
		t.expect.truthy(Forge.reforge(d, piece.id, rng))
		same("reforged", Forge.choose(d, true), piece)
		t.expect.truthy(Forge.autoReforge(d, piece.id, rng))
		same("after reforges", piece.locked, true)
		local heroId = next(d.heroes)
		if heroId == nil then
			heroId = next(require(F.Heroes.HeroDefinitions))
			d.heroes[heroId] = { level = 1, xp = 0, grade = 0 }
		end
		same("equip", Armory.equip(d, piece.id, heroId), true)
		same("unequip", Armory.unequip(d, piece.id), true)
		same("after being worn", piece.locked, true)
	end)

	t.test("the lock is saved, and older or broken saves load unlocked", function()
		local d = save()
		local kept, old = Armory.give(d, LEGENDARY, 0.5), Armory.give(d, LEGENDARY, 0.5)
		Armory.setLocked(d, kept.id, true)
		-- Through JSON, as the data store keeps it.
		local http = game:GetService("HttpService")
		local loaded = http:JSONDecode(http:JSONEncode({ gear = d.gear })).gear
		local back = save()
		back.gear = loaded
		table.insert(back.gear, { id = 50, gearId = LEGENDARY, quality = 0.5, hero = "", level = 0, locked = false })
		table.insert(back.gear, { id = 51, gearId = LEGENDARY, quality = 0.5, hero = "", level = 0, locked = "yes" })
		table.insert(back.gear, { id = 52, gearId = LEGENDARY, quality = 0.5, hero = "", level = 0 })
		Progress.normalize(back)
		local locks = {}
		for _, piece in back.gear do
			locks[piece.id] = piece.locked
		end
		same("pieces", #back.gear, 5)
		same("locked", locks[kept.id], true)
		same("never locked", locks[old.id], nil)
		same("false", locks[50], nil)
		same("nonsense", locks[51], nil)
		same("an old save's piece", locks[52], nil)
	end)

	t.test("a locked piece can't be traded, even one locked after it was offered", function()
		local d = save()
		local piece = Armory.give(d, LEGENDARY, 0.5)
		local item = listed(TradeInventory.list(d), piece.id)
		t.expect.truthy(item)
		same("offered", TradeInventory.check(d, { item }, {}), nil)
		Armory.setLocked(d, piece.id, true)
		same("listed to trade", listed(TradeInventory.list(d), piece.id), nil)
		t.expect.truthy(TradeInventory.check(d, { item }, {}))
		same("still owned", has(d, piece.id), true)
		Armory.setLocked(d, piece.id, false)
		same("unlocked", TradeInventory.check(d, { item }, {}), nil)
	end)

	t.test("a locked piece can't be auctioned until it's unlocked", function()
		local d = save()
		local piece = Armory.give(d, LEGENDARY, 0.5)
		Armory.setLocked(d, piece.id, true)
		same("listed", listed(Tradeable.list(d, true), piece.id), nil)
		local lot, why = AuctionProgress.reserve(d, 1, "lot", `G{piece.id}`, 1, 100, 3600, false, 1)
		same("reserved", lot, nil)
		t.expect.truthy(why)
		same("still owned", has(d, piece.id), true)
		Armory.setLocked(d, piece.id, false)
		t.expect.truthy(AuctionProgress.reserve(d, 1, "lot", `G{piece.id}`, 1, 100, 3600, false, 1))
		same("listed and gone from the bag", has(d, piece.id), false)
	end)
end
