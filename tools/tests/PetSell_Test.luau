-- Selling pets (owner, 2026-12-31: "Add autosell to pets (this is now the paid feature), make
-- multiselling pets free"): by hand, one pet or many, is free; AUTO SELL needs the Auto Sell Pets pass
-- (the old Multi Sell Pets, whose id it keeps) and sells only what just hatched. Run in Studio's UnitTest
-- runner or on a playtest server; everything runs on plain saves.
return function(t)
	local server = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local Hatching = require(server.Pets.Hatching)
	local PetAutoSell = require(F.Pets.PetAutoSell)
	local PetConfig = require(F.Pets.PetConfig)
	local PetDefinitions = require(F.Pets.PetDefinitions)
	local PetStats = require(F.Pets.PetStats)
	local Progress = require(server.PlayerData.Progress)
	local ShopConfig = require(F.Shop.ShopConfig)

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

	t.test("the boxes need the pass, and only real boxes tick", function()
		local d = save()
		same("without the pass", Hatching.setAutoSell(d, { "Rare/D" }), false)
		same("nothing ticked", #d.petAutoSell, 0)
		same(
			"gear's pass isn't it",
			(function()
				d.passes.AutoSell = "Bought"
				return Hatching.setAutoSell(d, { "Rare/D" })
			end)(),
			false
		)
		d.passes.MultiSell = "Bought"
		same("the old Multi Sell pass", Hatching.setAutoSell(d, { "Rare/D", "Rare/D", "Epic/S" }), true)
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
		same("without the pass", PetAutoSell.sells(d, byRarity.Rare, 0.5), false)
		d.passes.MultiSell = "Gift"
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
		d.passes.MultiSell = "Bought"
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

	t.test("without the pass, or with no box ticked, every hatched pet stays", function()
		for _, owned in { false, true } do
			local d = save()
			d.passes.MultiSell = if owned then "Bought" else nil
			d.petAutoSell = if owned then {} else everyBox()
			d.eggs = 20
			local gems = d.gems
			Hatching.hatch(d, 10, Random.new(3))
			Hatching.hatch(d, 10, Random.new(4))
			same("pets", #d.pets, 20)
			same("gems", d.gems, gems)
		end
	end)

	t.test("pets already owned are never auto sold, and full storage still stops hatching", function()
		local d = save()
		for _ = 1, PetConfig.STORAGE do
			Hatching.give(d, byRarity.Rare, 0.1)
		end
		d.passes.MultiSell = "Bought"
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

	t.test("the shop sells it as AUTO SELL PETS, on the same pass and product as before", function()
		local pass = ShopConfig.PASSES[PetAutoSell.PASS]
		same("name", pass.name, "AUTO SELL PETS")
		same("price", pass.price, 39)
		same("game pass", pass.gamePassId, 2132748113)
		same("product", pass.productId, 3749742875)
		same("grade", PetStats.grade(0.1), "D")
	end)
end
