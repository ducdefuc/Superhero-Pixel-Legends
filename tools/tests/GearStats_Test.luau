-- Gear stats by rarity and a reforge's random extra stats (owner, 2026-12-22, docs/GEAR_PLAN.md).
-- Run in Studio's UnitTest runner with the in-memory test save.
return function(t)
	local server = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local Config = require(F.Gear.GearConfig)
	local Definitions = require(F.Gear.GearDefinitions)
	local Rolls = require(F.Gear.GearRolls)
	local Stats = require(F.Gear.GearStats)
	local Tradeable = require(F.Auction.Tradeable)
	local Armory = require(server.Gear.Armory)
	local Forge = require(server.Gear.Forge)
	local Inventory = require(server.Trade.TradeInventory)
	local Progress = require(server.PlayerData.Progress)

	local COUNTS = { Rare = 1, Epic = 2, Legendary = 3, Mythic = 4, Secret = 5, Divine = 6 }
	local QUALITIES = { 0, 0.03, 0.2, 0.449, 0.55, 0.7, 0.9, 0.97, 0.999, 1 }

	local function size(map): number
		local count = 0
		for _ in map do
			count += 1
		end
		return count
	end
	local function same(a, b): boolean
		if size(a) ~= size(b) then
			return false
		end
		for key, value in a do
			if b[key] ~= value then
				return false
			end
		end
		return true
	end
	local function first(rarity: string, slot: string?): string
		local ids = {}
		for id, definition in Definitions do
			if definition.rarity == rarity and (slot == nil or definition.slot == slot) then
				table.insert(ids, id)
			end
		end
		table.sort(ids)
		return ids[1]
	end
	-- What a piece's stats are worth, in points.
	local function points(gearId: string, quality: number, rolls): number
		local total = 0
		for stat, value in Stats.stats(gearId, quality, 0, rolls) do
			total += value / Config.POINT[stat]
		end
		return total
	end

	t.test("every piece has its rarity's number of stats, its main one among them", function()
		for id, definition in Definitions do
			for _, quality in QUALITIES do
				local rolls = Rolls.roll(id, quality)
				assert(size(rolls) == COUNTS[definition.rarity], `{id}: {size(rolls)} stats`)
				assert(rolls[definition.main], `{id}: no main stat`)
				assert(Rolls.valid(id, rolls), `{id} at {quality}: not valid`)
				if definition.always then
					assert(rolls[definition.favored], `{id}: always has {definition.favored}`)
				end
			end
		end
	end)

	t.test("a piece is worth what its quality says, however its stats rolled", function()
		for id, definition in Definitions do
			for _, quality in QUALITIES do
				local want = Config.RARITY_POINTS[definition.rarity]
					* Config.STAT_TOTAL[definition.rarity]
					* Stats.strength(quality)
				local got = points(id, quality, Rolls.roll(id, quality))
				assert(math.abs(got - want) < want * 0.002, `{id} at {quality}: {got} points, not {want}`)
			end
		end
	end)

	t.test("the same quality rolls the same stats, and another one rolls others", function()
		local id = first("Mythic", "Weapon")
		assert(same(Rolls.roll(id, 0.61234), Rolls.roll(id, 0.61234)), "not the same")
		local sets, numbers = {}, {}
		for index = 1, 200 do
			local rolls = Rolls.roll(id, 0.5 + index / 1000)
			local names = {}
			for stat in rolls do
				table.insert(names, stat)
			end
			table.sort(names)
			sets[table.concat(names, " ")] = true
			numbers[rolls[Definitions[id].main]] = true
		end
		assert(size(sets) >= 15, `only {size(sets)} sets of extra stats`)
		assert(size(numbers) >= 100, `only {size(numbers)} main rolls`)
	end)

	t.test("every extra stat of the pool comes, the favored one most", function()
		local id = first("Legendary", "Weapon")
		local rng = Random.new(5)
		local seen = {}
		for _ = 1, 4000 do
			for stat in Rolls.roll(id, rng:NextNumber()) do
				seen[stat] = (seen[stat] or 0) + 1
			end
		end
		local favored = Definitions[id].favored
		for _, stat in Rolls.pool(id) do
			assert((seen[stat] or 0) > 400, `{stat} came {seen[stat] or 0} times`)
			assert(stat == favored or seen[favored] > seen[stat] * 1.5, `{favored} isn't favored over {stat}`)
		end
		assert(seen[Definitions[id].main] == 4000, "its main stat went missing")
	end)

	t.test("a drop, a craft's piece and the test save get stats", function()
		local data = Progress.template()
		data.gear = {}
		local piece = Armory.give(data, first("Secret"), 0.42)
		assert(piece and size(piece.rolls) == 5, "drop")
		Progress.maxEverything(data)
		for _, owned in data.gear do
			assert(Rolls.valid(owned.gearId, owned.rolls), `{owned.gearId}: not valid`)
			for stat, roll in owned.rolls do
				assert(roll == 1, `{owned.gearId}: {stat} isn't at its best`)
			end
		end
	end)

	t.test("an old save's pieces keep their grade and get the same stats every load", function()
		local id = first("Mythic")
		local function load()
			local data = Progress.template()
			data.gear = {
				{ id = 7, gearId = id, quality = 0.58, hero = "", level = 6 },
				{ id = 8, gearId = id, quality = 0.58, hero = "", level = 0, rolls = { attack = 5, junk = 1 } },
			}
			Progress.normalize(data)
			return data.gear
		end
		local a, b = load(), load()
		assert(a[1].quality == 0.58 and a[1].level == 6, "grade or level changed")
		assert(Rolls.valid(id, a[1].rolls) and same(a[1].rolls, b[1].rolls), "not the same stats")
		assert(Rolls.valid(id, a[2].rolls), "bad stats were kept")
		local kept = table.clone(a[1].rolls)
		local data = Progress.template()
		data.gear = { { id = 7, gearId = id, quality = 0.31, hero = "", level = 0, rolls = kept } }
		Progress.normalize(data)
		assert(same(data.gear[1].rolls, kept), "good stats were changed")
	end)

	t.test("a reforge rolls new stats; KEEP OLD keeps them all and TAKE NEW takes them all", function()
		local id = first("Divine")
		local data = Progress.template()
		data.gear = {}
		data.ore = 1e6
		local piece = Armory.give(data, id, 0.5)
		local rng = Random.new(3)
		local old = table.clone(piece.rolls)
		assert(Forge.reforge(data, piece.id, rng), "refused")
		Forge.choose(data, false)
		assert(piece.quality == 0.5 and same(piece.rolls, old), "KEEP OLD changed the piece")
		local quality = Forge.reforge(data, piece.id, rng)
		Forge.choose(data, true)
		assert(piece.quality == quality, "TAKE NEW kept the grade")
		assert(same(piece.rolls, Rolls.roll(id, quality)), "the piece didn't get the stats the screen showed")
		assert(not same(piece.rolls, old), "the same stats came back")
	end)

	t.test("AUTO keeps a better grade with its stats and nothing else", function()
		local data = Progress.template()
		data.gear = {}
		data.ore = 1e6
		local piece = Armory.give(data, first("Legendary"), 0.3)
		local rng = Random.new(11)
		for _ = 1, 200 do
			local quality, rolls = piece.quality, table.clone(piece.rolls)
			local rolled, kept = Forge.autoReforge(data, piece.id, rng)
			if kept then
				assert(rolled > quality and same(piece.rolls, Rolls.roll(piece.gearId, rolled)), "kept wrong")
			else
				assert(piece.quality == quality and same(piece.rolls, rolls), "a worse roll changed it")
			end
		end
	end)

	t.test("a reforge without the ore, or of someone else's piece, changes nothing", function()
		local data = Progress.template()
		data.gear = {}
		data.ore = 499
		local piece = Armory.give(data, first("Divine"), 0.5)
		local old = table.clone(piece.rolls)
		assert(Forge.reforge(data, piece.id, Random.new(1)) == nil, "rolled without the ore")
		assert(Forge.reforge(data, 999, Random.new(1)) == nil, "rolled a piece that isn't theirs")
		assert(data.ore == 499 and same(piece.rolls, old), "something changed")
	end)

	t.test("a trade and an auction carry the exact stats", function()
		local from, to = Progress.template(), Progress.template()
		from.gear, to.gear = {}, {}
		local piece = Armory.give(from, first("Mythic"), 0.77)
		-- Stats of its own, not the ones its quality rolls, as after a pool changes.
		for stat in piece.rolls do
			piece.rolls[stat] = 0.123
		end
		for _, auction in { false, true } do
			local item = Tradeable.list(from, auction)[1]
			assert(item.kind == "Gear" and same(item.rolls, piece.rolls), "not on the item")
			Inventory.grant(to, item, true)
			local got = to.gear[#to.gear]
			assert(same(got.rolls, piece.rolls), "not on the new owner's piece")
			assert(got.rolls ~= item.rolls and item.rolls ~= piece.rolls, "shared with the old piece")
		end
		-- An auction from before pieces had stats of their own.
		Inventory.grant(to, { key = "x", kind = "Gear", id = piece.gearId, count = 1, quality = 0.4, rank = 2 }, true)
		assert(same(to.gear[#to.gear].rolls, Rolls.roll(piece.gearId, 0.4)), "an old listing has no stats")
	end)

	t.test("a worn piece's bonus is its own rolls, and a level still adds 10%", function()
		local id = first("Epic", "Weapon")
		local rolls = Rolls.roll(id, 0.5)
		local piece = { id = 1, gearId = id, quality = 0.5, rolls = rolls, hero = "H", level = 0 }
		local bonus = Stats.bonus({ piece }, "H")
		local share = Config.MAIN_SHARE.Epic
		local want = 15 * Config.STAT_TOTAL.Epic * share * Stats.strength(rolls.attack) * 0.01
		assert(math.abs(bonus.attack - want) < 1e-9, `{bonus.attack}, not {want}`)
		piece.level = 10
		assert(math.abs(Stats.bonus({ piece }, "H").attack - want * 2) < 1e-9, "+10 isn't double")
	end)

	t.test("the menus' words", function()
		local rare, mythic = first("Rare", "Weapon"), first("Mythic", "Weapon")
		assert(table.concat(Stats.preview(rare), "|") == "+13% ATTACK", table.concat(Stats.preview(rare), "|"))
		assert(
			table.concat(Stats.preview(mythic), "|") == "+20.6% ATTACK|+3 RANDOM STATS",
			table.concat(Stats.preview(mythic), "|")
		)
		local lines = Stats.describePiece({ id = 1, gearId = mythic, quality = 1, hero = "", level = 0 })
		assert(#lines == 4 and lines[1] == "+20.6% ATTACK", table.concat(lines, "|"))
	end)
end
