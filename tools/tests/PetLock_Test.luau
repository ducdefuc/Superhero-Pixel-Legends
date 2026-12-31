-- Locking pets (owner, 2026-12-31: "Lock/unlock pets like in gear"): a locked pet can't be sold, used
-- up by a fuse, traded or auctioned, whatever the client asks for, until the player unlocks it. It can
-- still be equipped and gain stars. Run in Studio's UnitTest runner or on a playtest server; everything
-- runs on plain saves.
return function(t)
	local server = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local AuctionProgress = require(server.Auction.AuctionProgress)
	local Hatching = require(server.Pets.Hatching)
	local PetConfig = require(F.Pets.PetConfig)
	local PetDefinitions = require(F.Pets.PetDefinitions)
	local PetStats = require(F.Pets.PetStats)
	local Progress = require(server.PlayerData.Progress)
	local Tradeable = require(F.Auction.Tradeable)
	local TradeInventory = require(server.Trade.TradeInventory)

	local PET, OTHER = "Toofs", "Jeffy"
	local GEMS = PetConfig.SELL_GEMS

	-- A save whose equipped pet is one the tests leave alone.
	local function save()
		local d = Progress.template()
		Progress.normalize(d)
		d.pets = {}
		d.equippedPet = 0
		Hatching.give(d, OTHER, 0.5)
		return d
	end
	local function same(what, got, want)
		if got ~= want then
			error(`{what}: got {got}, want {want}`, 2)
		end
	end
	local function has(d, id)
		for _, pet in d.pets do
			if pet.id == id then
				return true
			end
		end
		return false
	end
	local function listed(items, id)
		for _, item in items do
			if item.kind == "Pets" and item.uid == id then
				return item
			end
		end
		return nil
	end

	t.test("a pet locks and unlocks, and only an owned one", function()
		local d = save()
		local pet = Hatching.give(d, PET, 0.5)
		same("new pet", pet.locked, nil)
		same("lock", Hatching.setLocked(d, pet.id, true), true)
		same("locked", pet.locked, true)
		same("lock again", Hatching.setLocked(d, pet.id, true), true)
		same("still locked", pet.locked, true)
		same("unlock", Hatching.setLocked(d, pet.id, false), true)
		same("unlocked", pet.locked, nil)
		same("someone else's", Hatching.setLocked(d, 999999, true), false)
	end)

	t.test("a locked pet can't be sold, alone or in a list, until it's unlocked", function()
		local d = save()
		local kept, other = Hatching.give(d, PET, 0.5), Hatching.give(d, OTHER, 0.5)
		Hatching.setLocked(d, kept.id, true)
		local gems, count = d.gems, #d.pets
		same("the rule", PetStats.canPart(kept, d.equippedPet), false)
		same("alone", Hatching.sell(d, { kept.id }), nil)
		same("with another", Hatching.sell(d, { other.id, kept.id }), nil)
		same("pets left", #d.pets, count)
		same("gems", d.gems, gems)
		same("the unlocked one", Hatching.sell(d, { other.id }), GEMS[PetDefinitions[OTHER].rarity])
		Hatching.setLocked(d, kept.id, false)
		same("unlocked", Hatching.sell(d, { kept.id }), GEMS[PetDefinitions[PET].rarity])
		same("gone", has(d, kept.id), false)
	end)

	t.test("a fuse never uses up a locked copy, and a locked pet can still gain stars", function()
		local d = save()
		local target, copy = Hatching.give(d, PET, 0.2), Hatching.give(d, PET, 0.9)
		Hatching.setLocked(d, copy.id, true)
		same("a locked copy", Hatching.fuse(d, target.id, copy.id), nil)
		same("no star", target.stars, 0)
		same("no grade", target.quality, 0.2)
		same("the copy stays", has(d, copy.id), true)
		Hatching.setLocked(d, copy.id, false)
		Hatching.setLocked(d, target.id, true)
		same("into a locked pet", Hatching.fuse(d, target.id, copy.id), target)
		same("its star", target.stars, 1)
		same("still locked", target.locked, true)
		same("the copy is used up", has(d, copy.id), false)
	end)

	t.test("a locked pet can be equipped and stays locked; the equipped pet still can't be sold", function()
		local d = save()
		local pet = Hatching.give(d, PET, 0.5)
		Hatching.setLocked(d, pet.id, true)
		same("equip", Hatching.equip(d, pet.id), true)
		same("after equipping", pet.locked, true)
		Hatching.setLocked(d, pet.id, false)
		same("equipped, unlocked", Hatching.sell(d, { pet.id }), nil)
		local copy = Hatching.give(d, PET, 0.5)
		same("the equipped pet as a copy", Hatching.fuse(d, copy.id, pet.id), nil)
	end)

	t.test("the lock is saved and shown, and older or broken saves load unlocked", function()
		local d = save()
		local kept, old = Hatching.give(d, PET, 0.5), Hatching.give(d, PET, 0.5)
		Hatching.setLocked(d, kept.id, true)
		-- Through JSON, as the data store keeps it.
		local http = game:GetService("HttpService")
		local back = save()
		back.pets = http:JSONDecode(http:JSONEncode({ pets = d.pets })).pets
		table.insert(back.pets, { id = 50, petId = PET, quality = 0.5, stars = 0, locked = false })
		table.insert(back.pets, { id = 51, petId = PET, quality = 0.5, stars = 0, locked = "yes" })
		table.insert(back.pets, { id = 52, petId = PET, quality = 0.5, stars = 0 })
		Progress.normalize(back)
		local locks = {}
		for _, pet in Progress.view(back).pets do
			locks[pet.id] = pet.locked
		end
		same("locked", locks[kept.id], true)
		same("never locked", locks[old.id], nil)
		same("false", locks[50], nil)
		same("nonsense", locks[51], nil)
		same("an old save's pet", locks[52], nil)
	end)

	t.test("a locked pet can't be traded, even one locked after it was offered", function()
		local d = save()
		local pet = Hatching.give(d, PET, 0.5)
		local item = listed(TradeInventory.list(d), pet.id)
		t.expect.truthy(item)
		same("offered", TradeInventory.check(d, { item }, {}), nil)
		Hatching.setLocked(d, pet.id, true)
		same("listed to trade", listed(TradeInventory.list(d), pet.id), nil)
		t.expect.truthy(TradeInventory.check(d, { item }, {}))
		same("still owned", has(d, pet.id), true)
		Hatching.setLocked(d, pet.id, false)
		same("unlocked", TradeInventory.check(d, { item }, {}), nil)
	end)

	t.test("a locked pet can't be auctioned until it's unlocked", function()
		local d = save()
		local pet = Hatching.give(d, PET, 0.5)
		Hatching.setLocked(d, pet.id, true)
		same("listed", listed(Tradeable.list(d, true), pet.id), nil)
		local lot, why = AuctionProgress.reserve(d, 1, "lot", `P{pet.id}`, 1, 100, 3600, false, 1)
		same("reserved", lot, nil)
		t.expect.truthy(why)
		same("still owned", has(d, pet.id), true)
		Hatching.setLocked(d, pet.id, false)
		t.expect.truthy(AuctionProgress.reserve(d, 1, "lot", `P{pet.id}`, 1, 100, 3600, false, 1))
		same("listed and gone from storage", has(d, pet.id), false)
	end)
end
