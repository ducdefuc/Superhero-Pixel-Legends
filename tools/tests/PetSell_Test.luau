-- Selling pets (owner, 2026-12-31: "Add autosell to pets (this is now the paid feature), make
-- multiselling pets free"): by hand, one pet or many, is free, and so is AUTO SELL since
-- 2027-01-01 (owner): it sells only what just hatched. Run in Studio's UnitTest
-- runner or on a playtest server; everything runs on plain saves.
return function(t)
	local server = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local Hatching = require(server.Pets.Hatching)
	local PetAutoSell = require(F.Pets.PetAutoSell)
	local PetConfig = require(F.Pets.PetConfig)
	local PetDefinitions = require(F.Pets.PetDefinitions)
	local Progress = require(server.PlayerData.Progress)
	local ShopConfig = require(F.Shop.ShopConfig)
	local BagItems = require(F.Bag.BagItems)
	local Tradeable = require(F.Auction.Tradeable)

	local GEMS = PetConfig.SELL_GEMS
	local SOLD = { Rare = true, Epic = true, Legendary = true }

	local function save()
		local d = Progress.template()
		Progress.normalize(d)
		d.pets = {}
		d.equippedPet = 0
		return d
	end
	local function same(what, got, want)
		if got ~= want then
			error(`{what}: got {got}, want {want}`, 2)
		end
	end
	local function everyBox()
		local keys = {}
		for _, rarity in PetConfig.AUTO_SELL_RARITIES do
			for _, grade in PetConfig.AUTO_SELL_GRADES do
				table.insert(keys, PetAutoSell.key(rarity, grade))
			end
		end
		return keys
	end
	local function has(d, id)
		for _, pet in d.pets do
			if pet.id == id then
				return true
			end
		end
		return false
	end
	local byRarity = {}
	for petId, definition in PetDefinitions do
		byRarity[definition.rarity] = byRarity[definition.rarity] or petId
	end

	t.test("selling many pets at once needs no pass", function()
		local d = save()
		Hatching.give(d, byRarity.Rare, 0.5)
		local one, two = Hatching.give(d, byRarity.Rare, 0.5), Hatching.give(d, byRarity.Epic, 0.5)
		local gems = d.gems
		same("sold", Hatching.sell(d, { one.id, two.id }), GEMS.Rare + GEMS.Epic)
		same("gems", d.gems, gems + GEMS.Rare + GEMS.Epic)
		same("only the equipped one left", #d.pets, 1)
		same("the equipped one", Hatching.sell(d, { d.equippedPet }), nil)
	end)

	t.test("the boxes need no pass, and only real boxes tick", function()
		local d = save()
		same("without any pass", Hatching.setAutoSell(d, { "Rare/D", "Rare/D", "Epic/S" }), true)
		same("once each", table.concat(d.petAutoSell, " "), "Rare/D Epic/S")
		for _, bad in { "Mythic/D", "Secret/S", "Divine/S", "Rare/E", "Rare", "" } do
			same(`the box "{bad}"`, Hatching.setAutoSell(d, { "Rare/C", bad }), false)
		end
		same("a refusal changes nothing", table.concat(d.petAutoSell, " "), "Rare/D Epic/S")
		same("every box off", Hatching.setAutoSell(d, {}), true)
		same("none ticked", #d.petAutoSell, 0)
	end)

	t.test("only ticked boxes sell, and never Mythic or rarer", function()
		local d = save()
		d.petAutoSell = everyBox()
		for rarity, petId in byRarity do
			same(rarity, PetAutoSell.sells(d, petId, 0.5), SOLD[rarity] == true)
		end
		d.petAutoSell = { PetAutoSell.key("Rare", "D") }
		same("a D", PetAutoSell.sells(d, byRarity.Rare, 0.1), true)
		same("a C", PetAutoSell.sells(d, byRarity.Rare, 0.3), false)
		same("an Epic D", PetAutoSell.sells(d, byRarity.Epic, 0.1), false)
	end)

	t.test("hatching sells what's ticked, pays for it and keeps the rest", function()
		local d = save()
		d.petAutoSell = everyBox()
		d.eggs = 400
		local rng = Random.new(7)
		local first = Hatching.hatch(d, 1, rng)[1]
		same("the first pet is equipped", first.equipped, true)
		same("and never sold", first.soldGems, nil)
		same("it's owned", has(d, first.id), true)
		local gems, paid, soldCount, keptCount = d.gems, 0, 0, 0
		for _ = 1, 39 do
			for _, result in Hatching.hatch(d, 10, rng) do
				local rarity = PetDefinitions[result.petId].rarity
				same(`{rarity} {result.grade}`, result.soldGems, if SOLD[rarity] then GEMS[rarity] else nil)
				same("kept only if it wasn't sold", has(d, result.id), result.soldGems == nil)
				same("counts as unlocked", d.unlockedPets[result.petId], true)
				paid += result.soldGems or 0
				soldCount += if result.soldGems then 1 else 0
				keptCount += if result.soldGems then 0 else 1
			end
		end
		same("eggs used", d.eggs, 400 - 391)
		same("gems", d.gems, gems + paid)
		same("pets", #d.pets, 1 + keptCount)
		t.expect.truthy(soldCount > 300 and keptCount > 0)
		local last = d.petLog[#d.petLog]
		same("the log's last entry", last.kind, "Sell")
		same("after its hatch", d.petLog[#d.petLog - 1].kind, "Hatch")
	end)

	t.test("with no box ticked, every hatched pet stays", function()
		local d = save()
		d.eggs = 20
		local gems = d.gems
		Hatching.hatch(d, 10, Random.new(3))
		Hatching.hatch(d, 10, Random.new(4))
		same("pets", #d.pets, 20)
		same("gems", d.gems, gems)
	end)

	t.test("old boxes that did nothing are cleared once, a pass owner's stay", function()
		local d = save()
		d.autoSellFree = nil
		d.petAutoSell = everyBox()
		Progress.normalize(d)
		same("without the pass", #d.petAutoSell, 0)
		d.autoSellFree = nil
		d.passes.MultiSell = "Bought"
		d.petAutoSell = everyBox()
		Progress.normalize(d)
		same("with it", #d.petAutoSell, #everyBox())
	end)

	t.test("pets already owned are never auto sold, and full storage still stops hatching", function()
		local d = save()
		for _ = 1, PetConfig.STORAGE do
			Hatching.give(d, byRarity.Rare, 0.1)
		end
		Hatching.setAutoSell(d, everyBox())
		d.eggs = 5
		same("no room", Hatching.hatch(d, 1, Random.new(1)), nil)
		same("pets", #d.pets, PetConfig.STORAGE)
		Hatching.sell(d, { d.pets[#d.pets].id })
		local result = Hatching.hatch(d, 10, Random.new(1))
		same("as many as there's room for", #result, 1)
	end)

	t.test("an old save gets no boxes, and a bad one keeps only real boxes", function()
		local d = Progress.template()
		d.petAutoSell = nil
		Progress.normalize(d)
		same("an old save", #d.petAutoSell, 0)
		d.petAutoSell = { "Rare/D", "Mythic/S", 5, "Rare/D", "Legendary/A" }
		Progress.normalize(d)
		same("a bad one", table.concat(d.petAutoSell, " "), "Rare/D Legendary/A")
		d.petAutoSell = "Rare/D"
		Progress.normalize(d)
		same("not a list", #d.petAutoSell, 0)
	end)

	t.test("both old passes are out of the shop, and a sealed copy can't be used or traded", function()
		for _, passId in { "AutoSell", "MultiSell" } do
			same(`{passId} is free`, ShopConfig.PASSES[passId].free, true)
			same(`{passId} on sale`, table.find(ShopConfig.PASS_ORDER, passId), nil)
			local d = save()
			d.passItems[passId] = 2
			Progress.normalize(d)
			same(`{passId}'s copies`, d.passItems[passId], 2)
			same(`{passId} used`, Progress.usePassItem(d, passId), false)
			same(`{passId}'s copies after it`, d.passItems[passId], 2)
			for _, auction in { false, true } do
				for _, item in Tradeable.list(d, auction) do
					same(`{passId} offered`, item.kind == "Passes", false)
				end
			end
			local shown = 0
			for _, item in BagItems do
				if item.passId == passId then
					shown += 1
					same(`{passId} says it can be traded`, item.tradeable, false)
				end
			end
			same(`{passId} in the BAG`, shown, 1)
		end
		same("the others are still on sale", #ShopConfig.PASS_ORDER, 13)
	end)
end
