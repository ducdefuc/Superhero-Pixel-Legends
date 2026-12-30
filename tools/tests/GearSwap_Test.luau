--!strict
-- Every chapter has a Rare weapon, armor and accessory (docs/GEAR_PLAN.md, "Three Rares a chapter"), and Act 1
-- lost its fourth: the chapters as they are now, and what becomes of players' copies. Run in Studio's UnitTest runner or on a playtest
-- server; everything runs on plain saves.
return function(t)
	local server = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local Progress = require(server.PlayerData.Progress)
	local ReplacedGear = require(server.Gear.ReplacedGear)
	local Forge = require(server.Gear.Forge)
	local TradeInventory = require(server.Trade.TradeInventory)
	local StoryProgress = require(server.Story.StoryProgress)
	local GearDefinitions = require(F.Gear.GearDefinitions)
	local GearRolls = require(F.Gear.GearRolls)
	local StoryDefinitions = require(F.Story.StoryDefinitions)
	local StoryRules = require(F.Story.StoryRules)

	-- The slot and the one stat each of them had.
	local OLD: { [string]: { slot: string, stat: string, chapter: number } } = {
		BrassKnuckles = { slot = "Weapon", stat = "attack", chapter = 1 },
		BodyguardVest = { slot = "Armor", stat = "maxHp", chapter = 2 },
		RiotShield = { slot = "Accessory", stat = "damageReduction", chapter = 3 },
		HydraCombatHelmet = { slot = "Armor", stat = "maxHp", chapter = 4 },
		EnergyCell = { slot = "Accessory", stat = "energyGain", chapter = 5 },
		IndustrialHelmet = { slot = "Armor", stat = "maxHp", chapter = 6 },
		ElectricalResistanceBoots = { slot = "Armor", stat = "dodge", chapter = 7 },
		RepairModule = { slot = "Accessory", stat = "maxHp", chapter = 8 },
		DemonLanternCharm = { slot = "Accessory", stat = "special", chapter = 9 },
		OscorpHazardSuit = { slot = "Armor", stat = "maxHp", chapter = 10 },
	}

	local function same(what, got, want)
		if got ~= want then
			error(`{what}: got {got}, want {want}`, 2)
		end
	end
	local function heroOf(save): string
		local id = next(save.heroes)
		return assert(id, "the template save has no hero")
	end
	-- A save as it was before: these pieces, `worn` by its first hero or in the bag.
	local function saveWith(ids: { string }, worn: boolean): any
		local save: any = Progress.template()
		if next(save.heroes) == nil then
			save.heroes.Magika = { level = 1, xp = 0, grade = 0 }
		end
		for index, id in ids do
			table.insert(save.gear, {
				id = index,
				gearId = id,
				quality = 0.1 * index,
				rolls = { [if OLD[id] then OLD[id].stat else GearDefinitions[id].main] = 0.1 * index },
				hero = if worn then heroOf(save) else "",
				level = index,
			})
		end
		save.nextGearId = #ids + 1
		return save
	end

	-- Acts 1 and 2: a Rare for each slot, two Epics, two Legendaries and a Mythic. Act 3 (owner, 2026-12-29): an
	-- Epic for each slot, two Legendaries, two Mythics and a Secret.
	local SHAPES = {
		{ Rare = 3, Epic = 2, Legendary = 2, Mythic = 1 },
		{ Rare = 3, Epic = 2, Legendary = 2, Mythic = 1 },
		{ Epic = 3, Legendary = 2, Mythic = 2, Secret = 1 },
	}
	t.test("every story chapter has its act's pieces, the lowest rarity in each slot", function()
		for actNumber, act in StoryDefinitions.ACTS do
			local shape = SHAPES[actNumber] :: { [string]: number }
			local lowest = if shape.Rare then "Rare" else "Epic"
			for _, chapter in act.chapters do
				if not chapter.playable then
					continue
				end
				local count: { [string]: number } = {}
				local slots: { [string]: boolean } = {}
				for _, id in StoryRules.chapterGear(actNumber, chapter.number) do
					local gear = GearDefinitions[id]
					count[gear.rarity] = (count[gear.rarity] or 0) + 1
					if gear.rarity == lowest then
						same(`{actNumber}-{chapter.number}: a second {lowest} {gear.slot}`, slots[gear.slot], nil)
						slots[gear.slot] = true
					end
				end
				local what = `{actNumber}-{chapter.number}`
				for _, rarity in { "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine" } do
					same(`{what} {rarity}`, count[rarity], shape[rarity])
				end
			end
		end
	end)

	t.test("each deleted piece becomes a Rare one of its slot", function()
		local count = 0
		for old, new in ReplacedGear do
			count += 1
			same(`{old} in the game`, GearDefinitions[old], nil)
			same(`{new}'s rarity`, GearDefinitions[new].rarity, "Rare")
			same(`{old} -> {new}, the slot`, GearDefinitions[new].slot, OLD[old].slot)
			same(`{old} -> {new}, the chapter`, GearDefinitions[new].act, OLD[old].chapter)
		end
		same("pieces", count, 10)
	end)

	t.test("a copy keeps its number, grade, level and wearer", function()
		for old, new in ReplacedGear do
			for _, worn in { true, false } do
				local save = saveWith({ old }, worn)
				local hero = if worn then heroOf(save) else ""
				save.gear[1].quality, save.gear[1].level = 0.73, 4
				save.gear[1].rolls = { [OLD[old].stat] = 0.73 }
				Progress.normalize(save)
				local piece = save.gear[1]
				same(`{old}'s pieces`, #save.gear, 1)
				same(`{old} is now`, piece.gearId, new)
				same(`{old}'s number`, piece.id, 1)
				same(`{old}'s quality`, piece.quality, 0.73)
				same(`{old}'s level`, piece.level, 4)
				same(`{old}'s wearer`, piece.hero, hero)
				same(`{old}'s stats fit`, GearRolls.valid(new, piece.rolls), true)
				same(`{old}'s stat`, math.round(piece.rolls[GearDefinitions[new].main] * 1000), 730)
			end
		end
	end)

	t.test("a hero in three deleted pieces still wears three", function()
		local save = saveWith({ "BrassKnuckles", "BodyguardVest", "RiotShield" }, true)
		local hero = heroOf(save)
		Progress.normalize(save)
		for index, want in { "BaseballBat", "MafiaSuit", "CombatMedicPouch" } do
			same(`piece {index}`, save.gear[index].gearId, want)
			same(`{want}'s wearer`, save.gear[index].hero, hero)
		end
	end)

	t.test("a waiting reforge and the other pieces stay", function()
		local save = saveWith({ "BaseballBat", "RiotShield", "TommyGun" }, false)
		save.reforgeId, save.reforgeQuality = 2, 0.9
		Progress.normalize(save)
		same("the first", save.gear[1].gearId, "BaseballBat")
		same("the second", save.gear[2].gearId, "CombatMedicPouch")
		same("the third", save.gear[3].gearId, "TommyGun")
		same("the reforge's piece", save.reforgeId, 2)
		same("the reforge's roll", save.reforgeQuality, 0.9)
	end)

	t.test("one an older server drops later is swapped too", function()
		local save = saveWith({ "EnergyCell" }, false)
		Progress.normalize(save)
		Progress.normalize(save)
		same("loaded twice", save.gear[1].gearId, "ScientistsGoggles")
		local late = { id = 2, gearId = "RepairModule", quality = 0.5, rolls = { maxHp = 0.5 }, hero = "", level = 0 }
		table.insert(save.gear, late)
		Progress.normalize(save)
		same("the late one", save.gear[2].gearId, "TargetingVisor")
	end)

	t.test("one a trade cut short gives back is swapped", function()
		local save = saveWith({}, false)
		local item = {
			key = "G7",
			kind = "Gear",
			id = "IndustrialHelmet",
			uid = 7,
			quality = 0.6,
			rank = 3,
			rolls = { maxHp = 0.6 },
			count = 1,
		}
		save.pendingTrade = { id = "T", outgoing = { item }, incoming = {}, gearSlots = 1, petSlots = 0 }
		-- As a save loads: the trade first, then the clean-up (PlayerDataService).
		same("given back", TradeInventory.resolve(save, "T", false), true)
		Progress.normalize(save)
		same("the piece", save.gear[1].gearId, "ReinforcedSteelVest")
		same("its number", save.gear[1].id, 7)
		same("its level", save.gear[1].level, 3)
	end)

	t.test("nothing drops or crafts a deleted piece, and Rares drop as often as before", function()
		local rng, rares, rolls = Random.new(20261224), {} :: { [string]: number }, 20000
		for _ = 1, rolls do
			local id = StoryProgress.rollDrop(rng, "1-1-1", "StreetPunk", "Normal", 1)
			if id then
				same(`{id} dropped`, ReplacedGear[id], nil)
				if GearDefinitions[id].rarity == "Rare" then
					rares[id] = (rares[id] or 0) + 1
				end
			end
		end
		-- 30% of a goon's drops on Normal are Rare, a third of them each piece.
		for _, id in { "BaseballBat", "StreetFighterJacket", "GangBandana" } do
			local share = (rares[id] or 0) / rolls
			if math.abs(share - 0.1) > 0.01 then
				error(`{id} dropped {share} of the time, not 0.1`)
			end
		end
		local save = saveWith({}, false)
		save.materials = { StreetScrap = 1000, MaskShard = 1000 }
		for old in ReplacedGear do
			same(`crafting {old}`, Forge.craft(save, old, rng), nil)
		end
		same("materials left", save.materials.MaskShard, 1000)
	end)
end
