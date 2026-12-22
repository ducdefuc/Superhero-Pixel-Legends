-- Unlocked pets stay unlocked (docs/PETS.md, "Unlocked pets"). Run in Studio's UnitTest runner or on a
-- playtest server; everything runs on plain saves.
return function(t)
	local server = game.ServerScriptService.Server
	local Hatching = require(server.Pets.Hatching)
	local Progress = require(server.PlayerData.Progress)
	local TradeInventory = require(server.Trade.TradeInventory)

	local function save()
		local d = Progress.template()
		Progress.normalize(d)
		return d
	end
	local function unlocked(d, petId)
		return Progress.view(d).unlockedPets[petId] == true
	end

	t.test("a new save has none", function()
		t.expect.truthy(next(Progress.view(save()).unlockedPets) == nil)
	end)

	t.test("a hatched pet stays unlocked once it's sold, and after loading again", function()
		local d = save()
		d.eggs = 2
		Hatching.hatch(d, 1, Random.new(1))
		local pet = Hatching.hatch(d, 1, Random.new(2))[1]
		t.expect.truthy(unlocked(d, pet.petId))
		t.expect.truthy(Hatching.sell(d, { pet.id }) ~= nil)
		t.expect.truthy(#d.pets == 1 and unlocked(d, pet.petId))
		d.petLog = {}
		Progress.normalize(d)
		t.expect.truthy(unlocked(d, pet.petId))
	end)

	t.test("a traded pet unlocks for who gets it and stays for who gave it", function()
		local from, to = save(), save()
		from.pets = { { id = 1, petId = "Toofs", quality = 0.5, stars = 0 } }
		Progress.normalize(from)
		local item = { key = "Pet1", kind = "Pets", id = "Toofs", uid = 1, count = 1, quality = 0.5, rank = 0 }
		TradeInventory.take(from, item)
		TradeInventory.grant(to, item, true)
		t.expect.truthy(#from.pets == 0 and unlocked(from, "Toofs"))
		t.expect.truthy(#to.pets == 1 and unlocked(to, "Toofs"))
	end)

	t.test("an old save gets back owned and logged pets, and nothing that isn't a pet", function()
		local d = save()
		d.unlockedPets = nil
		d.pets = { { id = 1, petId = "Toofs", quality = 0.5, stars = 0 } }
		d.petLog = { { time = 0, kind = "Sell", pets = { "Jeffy", "NotAPet" }, grades = { "C", "C" }, gems = 40 } }
		Progress.normalize(d)
		t.expect.truthy(unlocked(d, "Toofs") and unlocked(d, "Jeffy"))
		t.expect.truthy(not unlocked(d, "NotAPet") and not unlocked(d, "Phoenix"))
	end)
end
