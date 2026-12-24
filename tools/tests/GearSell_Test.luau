-- Selling gear (owner, 2026-12-24): by hand, one piece or many, is free; AUTO SELL needs its pass in
-- every mode that drops gear. Run in Studio's UnitTest runner or on a playtest server; everything runs
-- on plain saves.
return function(t)
	local server = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local Armory = require(server.Gear.Armory)
	local BossRushDefinitions = require(F.BossRush.BossRushDefinitions)
	local BossRushProgress = require(server.BossRush.BossRushProgress)
	local Forge = require(server.Gear.Forge)
	local GearConfig = require(F.Gear.GearConfig)
	local GearDefinitions = require(F.Gear.GearDefinitions)
	local GearStats = require(F.Gear.GearStats)
	local GearUpgrade = require(F.Gear.GearUpgrade)
	local Progress = require(server.PlayerData.Progress)
	local WorldBossProgress = require(server.WorldBoss.WorldBossProgress)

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
	-- A piece of each rarity AUTO SELL can sell, and a Mythic.
	local byRarity = {}
	for gearId, definition in GearDefinitions do
		byRarity[definition.rarity] = byRarity[definition.rarity] or gearId
	end
	local function everyBox()
		local keys = {}
		for _, rarity in GearConfig.AUTO_SELL_RARITIES do
			for _, grade in GearConfig.AUTO_SELL_GRADES do
				table.insert(keys, GearUpgrade.autoSellKey(rarity, grade))
			end
		end
		return keys
	end

	t.test("many pieces sell in one go without any pass", function()
		local d = save()
		local ids, want = {}, 0
		for _, rarity in { "Rare", "Rare", "Epic", "Legendary", "Mythic" } do
			table.insert(ids, Armory.give(d, byRarity[rarity], 0.5).id)
			want += GearConfig.SELL_GEMS[rarity]
		end
		local kept = Armory.give(d, byRarity.Rare, 0.5)
		local gems = d.gems
		same("gems", Armory.sell(d, ids), want)
		same("the save's gems", d.gems - gems, want)
		same("pieces left", #d.gear, 1)
		same("the piece not sold", d.gear[1].id, kept.id)
	end)

	t.test("a sale with a worn, missing or repeated piece sells nothing", function()
		local d = save()
		local a, b = Armory.give(d, byRarity.Rare, 0.5), Armory.give(d, byRarity.Epic, 0.5)
		local gems = d.gems
		same("repeated", Armory.sell(d, { a.id, a.id }), nil)
		same("missing", Armory.sell(d, { a.id, 999999 }), nil)
		b.hero = "Anyone"
		same("worn", Armory.sell(d, { a.id, b.id }), nil)
		same("pieces left", #d.gear, 2)
		same("gems", d.gems, gems)
	end)

	t.test("AUTO SELL's boxes need the pass, and only real boxes tick", function()
		local d = save()
		same("without the pass", Forge.setAutoSell(d, { "Rare/D" }), false)
		same("nothing ticked", #d.gearAutoSell, 0)
		d.passes.AutoSell = "Bought"
		same("with the pass", Forge.setAutoSell(d, { "Rare/D" }), true)
		same("ticked", d.gearAutoSell[1], "Rare/D")
		same("a Mythic box", Forge.setAutoSell(d, { "Mythic/D" }), false)
	end)

	t.test("boxes ticked before the pass existed do nothing until it's owned", function()
		local d = save()
		d.gearAutoSell = everyBox()
		for _, rarity in GearConfig.AUTO_SELL_RARITIES do
			same(`{rarity} without the pass`, GearUpgrade.autoSells(d, byRarity[rarity], 0.5), false)
		end
		Progress.normalize(d)
		same("the boxes stay in the save", #d.gearAutoSell, #everyBox())
		d.passes.AutoSell = "Gift"
		for _, rarity in GearConfig.AUTO_SELL_RARITIES do
			same(`{rarity} with it`, GearUpgrade.autoSells(d, byRarity[rarity], 0.5), true)
		end
		same("a Mythic with it", GearUpgrade.autoSells(d, byRarity.Mythic, 0.5), false)
		d.gearAutoSell = { GearUpgrade.autoSellKey("Rare", GearStats.grade(0.01)) }
		same("a grade that isn't ticked", GearUpgrade.autoSells(d, byRarity.Rare, 0.99), false)
	end)

	t.test("Boss Rush and the World Boss follow the pass", function()
		for _, owned in { false, true } do
			local d = save()
			d.gearAutoSell = everyBox()
			d.passes.AutoSell = if owned then "Bought" else nil
			local drop = { gearId = byRarity.Legendary, quality = 0.5 }
			local rush = BossRushProgress.finish(d, "Cleared", #BossRushDefinitions.BOSSES, { drop }, 20, 0, os.time())
			same("Boss Rush sold", rush.gearSold, if owned then 1 else 0)
			same("Boss Rush kept", #d.gear, if owned then 0 else 1)

			d.gear = {}
			d.worldBoss.bags.EternitysLootBag = 20
			local bags = WorldBossProgress.open(d, "EternitysLootBag", 20, Random.new(4))
			local sold, legendaries = 0, 0
			for _, piece in bags.pieces do
				if GearDefinitions[piece.gearId].rarity == "Legendary" then
					legendaries += 1
				end
				if piece.soldGems > 0 then
					sold += 1
				end
			end
			t.expect.truthy(legendaries > 0)
			same("World Boss sold", sold, if owned then legendaries else 0)
		end
	end)
end
