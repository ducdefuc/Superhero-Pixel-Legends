-- The pass upgrades (docs/MONETIZATION.md, "Pass upgrades"). Run on a Studio playtest's Server.
-- The rules run on plain saves. The purchases run the real ShopService code (its source, wrapped) with a
-- pretend player, save and Roblox marketplace, so nothing is bought and no save is touched.
local replicated = game:GetService("ReplicatedStorage")
local server = game:GetService("ServerScriptService").Server
local DoomTokens = require(replicated.Features.Events.DoomTokens)
local EventOffers = require(replicated.Features.Shop.EventOffers)
local OriginBossConfig = require(replicated.Features.OriginBoss.OriginBossConfig)
local Passes = require(replicated.Features.Shop.Passes)
local RaidsConfig = require(replicated.Features.Raids.RaidsConfig)
local RaidsDefinitions = require(replicated.Features.Raids.RaidsDefinitions)
local ShopConfig = require(replicated.Features.Shop.ShopConfig)
local StoryConfig = require(replicated.Features.Story.StoryConfig)
local SummonConfig = require(replicated.Features.Summon.SummonConfig)
local SummonOdds = require(replicated.Features.Summon.SummonOdds)
local VipRules = require(replicated.Features.Shop.VipRules)
local WorldBossRules = require(replicated.Features.WorldBoss.WorldBossRules)
local Progress = require(server.PlayerData.Progress)
local StoryProgress = require(server.Story.StoryProgress)
local WorldBossProgress = require(server.WorldBoss.WorldBossProgress)

local UPGRADES, MOST = ShopConfig.UPGRADES, ShopConfig.UPGRADES_MOST
local checks, problems = 0, {}
local function equal(got, want, what)
	checks += 1
	if got ~= want then
		table.insert(problems, `{what}: {tostring(got)}, not {tostring(want)}`)
	end
end
local function near(got, want, what)
	checks += 1
	if math.abs(got - want) > 1e-9 then
		table.insert(problems, `{what}: {got}, not {want}`)
	end
end
-- A save with `count` upgrades of `passId`, and the pass itself unless `without`.
local function save(passId, count, without)
	local data: any = Progress.template()
	Progress.normalize(data)
	if passId then
		data.passes[passId] = if without then nil else "Gift"
		data.passUpgrades[passId] = count
	end
	return data
end

-- 1. The owner's numbers (2026-12-27; gems' since 2027-01-01): 10 upgrades each, their prices, first and last totals.
equal(MOST, 10, "how many upgrades")
for passId, want in
	{
		DoubleGems = { 199, 3753306590, 2, 2.1, 3 },
		DoubleLuck = { 149, 3753315187, 2, 2.1, 3 },
		DoubleDrops = { 149, 3753315200, 2, 2.1, 3 },
		DoubleHeroXp = { 19, 3753315215, 2, 2.2, 4 },
		BiggerBag = { 19, 3753315234, 300, 320, 500 },
		BiggerPetBag = { 19, 3753315248, 200, 220, 400 },
	}
do
	equal(UPGRADES[passId].price, want[1], `{passId}'s upgrade price`)
	equal(UPGRADES[passId].productId, want[2], `{passId}'s upgrade product`)
	equal(Passes.total(passId, 0), want[3], `{passId} by itself`)
	equal(Passes.total(passId, 1), want[4], `{passId} with one upgrade`)
	equal(Passes.total(passId, MOST), want[5], `{passId} with all of them`)
	for count = 1, MOST do
		near(
			Passes.total(passId, count) - Passes.total(passId, count - 1),
			UPGRADES[passId].step,
			`{passId}'s step {count}`
		)
		equal(
			Passes.totalOf(save(passId, count), passId),
			Passes.total(passId, count),
			`{passId} in a save with {count}`
		)
	end
	local slots = Passes.countsSlots(passId)
	equal(Passes.totalOf(save(), passId), if slots then 100 else 1, `{passId} without the pass`)
	equal(Passes.totalOf(nil, passId), if slots then 100 else 1, `{passId} without a save`)
end

-- 2. What each one changes, and that it changes nothing else.
for count, want in { [0] = 2000, 2100, 2200, 2300, 2400, 2500, 2600, 2700, 2800, 2900, 3000 } do
	equal(Passes.gems(save("DoubleGems", count), 1000), want, `1,000 gems with {count}`)
end
for count, want in { [0] = 20, 22, 24, 26, 28, 30, 32, 34, 36, 38, 40 } do
	equal(Passes.heroXp(save("DoubleHeroXp", count), 10), want, `10 hero XP with {count}`)
end
do
	local function all(data)
		return {
			gems = Passes.gemTimes(data),
			luck = Passes.luckTimes(data),
			drops = Passes.dropTimes(data),
			heroXp = Passes.heroXpTimes(data),
			gear = Passes.gearBag(data),
			pets = Passes.petStorage(data),
			ore = Passes.ore(data, 100),
			playerXp = Passes.playerXp(data, 100),
		}
	end
	local free = all(save())
	for passId, key in
		{
			DoubleGems = "gems",
			DoubleLuck = "luck",
			DoubleDrops = "drops",
			DoubleHeroXp = "heroXp",
			BiggerBag = "gear",
			BiggerPetBag = "pets",
		}
	do
		for what, value in all(save(passId, MOST)) do
			equal(value, if what == key then Passes.total(passId, MOST) else free[what], `{what} with all of {passId}`)
		end
	end
	local top = save("DoubleGems", MOST)
	for passId in UPGRADES do
		top.passes[passId] = "Gift"
		top.passUpgrades[passId] = MOST
	end
	equal(Passes.totalWithVip(top, "DoubleGems"), nil, "a VIP total without VIP")
	top.passes.VIP = "Gift"
	top.vip.xp = 50000
	equal(Passes.gems(top, 1000), 4500, "1,000 gems with VIP 15 too")
	equal(Passes.totalWithVip(top, "DoubleGems"), 4.5, "gems' total with VIP 15")
	near(Passes.totalWithVip(top, "DoubleHeroXp"), 6.4, "hero XP's total with VIP 15")
	equal(Passes.totalWithVip(top, "BiggerBag"), 600, "the gear bag's total with VIP 15")
	equal(Passes.totalWithVip(top, "BiggerPetBag"), 460, "the pet bag's total with VIP 15")
	equal(Passes.totalWithVip(top, "DoubleLuck"), nil, "luck's total with VIP 15")
	equal(Passes.gearBag(top), Passes.LARGEST_GEAR_BAG, "the biggest gear bag")
	equal(Passes.petStorage(top), Passes.LARGEST_PET_STORAGE, "the biggest pet bag")
	top.friendsHere = 5
	equal(Passes.gems(top, 1000), 5625, "1,000 gems with VIP 15 and 5 friends too")
end

-- 3. Upgrades whose pass is gone (a refund).
equal(Passes.gems(save("DoubleGems", 1, true), 1000), 1050, "one of gems' without the pass")
equal(Passes.gems(save("DoubleGems", MOST, true), 1000), 1500, "ten without the pass")
near(Passes.luckTimes(save("DoubleLuck", MOST, true)), 1.5, "all of luck's without the pass")
equal(Passes.gearBag(save("BiggerBag", 3, true)), 160, "three of the bag's without the pass")

-- 4. Saves: from before, broken, over today's cap, and with Gem Multipliers from before the upgrades.
do
	local old: any = Progress.template()
	old.passUpgrades = nil
	old.worldBoss.part = nil
	Progress.normalize(old)
	equal(next(old.passUpgrades), nil, "a save from before")
	equal(old.worldBoss.part, 0, "its part of a bag")
	for _, bad in { "3", {}, true, -2, 0, 0.5, 0 / 0, math.huge, -math.huge } do
		local broken: any = save()
		broken.passes.DoubleGems = "Gift"
		broken.passUpgrades = { DoubleGems = bad, Nope = 3 }
		broken.gemBoosts = bad
		Progress.normalize(broken)
		equal(next(broken.passUpgrades), nil, `loading {tostring(bad)}`)
		equal(Passes.gems(broken, 1000), 2000, `gems with {tostring(bad)}`)
		broken.passUpgrades = bad
		Progress.normalize(broken)
		equal(next(broken.passUpgrades), nil, `loading {tostring(bad)} as the whole part`)
	end
	local over = save("DoubleLuck", 12)
	Progress.normalize(over)
	equal(over.passUpgrades.DoubleLuck, 12, "a save over the cap keeps what was paid for")
	equal(Passes.luckTimes(over), 3, "but counts the cap")
	equal(Progress.view(over).passUpgrades.DoubleLuck, MOST, "and the screens hear the cap")

	local sold = save()
	sold.gemBoosts = 3
	Progress.normalize(sold)
	equal(sold.passUpgrades.DoubleGems, 3, "Gem Multipliers carried over")
	equal(sold.gemBoosts, nil, "the old field")
	equal(Passes.gems(sold, 1000), 1600, "they pay what they were sold for")
	Progress.normalize(sold)
	equal(sold.passUpgrades.DoubleGems, 3, "carried over once")
	sold.passes.DoubleGems = "Bought"
	equal(Passes.gems(sold, 1000), 3200, "and with 2x Gems, 3.2x")
end

-- 4b. Gems' upgrades bought before they were lowered (2027-01-01) keep their 0.4x; the ones after add 0.1x.
do
	-- A save as it was before: no gemUpgradesOld, which Reconcile (ProfileStore's, with the template) must not add.
	equal((Progress.template() :: any).gemUpgradesOld, nil, "what Reconcile would add to older saves")
	local function before(count, without)
		local data = save("DoubleGems", count, without)
		data.gemUpgradesOld = nil
		Progress.normalize(data)
		return data
	end
	for count = 0, MOST do
		local data = before(count)
		equal(Passes.gems(data, 1000), 2000 + 400 * count, `1,000 gems with {count} from before`)
		equal(Passes.gems(before(count, true), 1000), 1000 + 200 * count, `{count} from before without the pass`)
		-- The rest bought now, loading the save again after each.
		for more = count + 1, MOST do
			equal(
				Passes.totalWith(data, "DoubleGems", more),
				math.round((2 + 0.4 * count + 0.1 * (more - count)) * 100) / 100,
				`NEXT at {more} with {count} from before`
			)
			data.passUpgrades.DoubleGems = more
			Progress.normalize(data)
			equal(data.gemUpgradesOld, count, `the old ones at {more}, {count} from before`)
			near(
				Passes.totalOf(data, "DoubleGems"),
				Passes.totalWith(data, "DoubleGems", more),
				`the total at {more}, {count} from before`
			)
		end
		-- The client works its numbers out from the view.
		equal(Passes.gemTimes(Progress.view(data) :: any), Passes.gemTimes(data), `the screens' gems, {count} from before`)
		equal(Passes.luckTimes(data), 1, `luck with {count} of gems' from before`)
	end
	local fresh = save()
	fresh.passes.DoubleGems = "Gift"
	equal(fresh.gemUpgradesOld, 0, "a new player's old ones")
	fresh.passUpgrades.DoubleGems = MOST
	Progress.normalize(fresh)
	equal(Passes.gems(fresh, 1000), 3000, "a new player with all 10, loaded again")
	for bad, want in { [-3] = 0, [0.5] = 0, [99] = 4, [math.huge] = 4, ["2"] = 4, [true] = 4 } do
		local data = save("DoubleGems", 4)
		data.gemUpgradesOld = bad
		Progress.normalize(data)
		equal(data.gemUpgradesOld, want, `loading {tostring(bad)} old ones of 4`)
	end
	local nan = save("DoubleGems", 4)
	nan.gemUpgradesOld = 0 / 0
	Progress.normalize(nan)
	equal(nan.gemUpgradesOld, 4, "loading nan old ones of 4")
end

-- 5. What fights really pay, with everything against nothing.
do
	local function maxed()
		local data = save("DoubleGems", MOST)
		data.passes.DoubleHeroXp, data.passUpgrades.DoubleHeroXp = "Gift", MOST
		return data
	end
	for _, wave in { 7, 10 } do
		local base, all = Progress.clearWave(save(), wave), Progress.clearWave(maxed(), wave)
		equal(base.gems > 0, true, `gems for wave {wave}`)
		equal(all.gems, base.gems * 3, `wave {wave}'s gems with all 10`)
		equal(math.abs(all.heroXp - base.heroXp * 4) < 4, true, `wave {wave}'s hero XP with all 10`)
		equal(all.xp, base.xp, `wave {wave}'s player XP`)
	end
	local base = StoryProgress.finish(save(), "1-1-1", "Normal", true, 0, 30, Random.new(1), {}, 0, 0)
	local all = StoryProgress.finish(maxed(), "1-1-1", "Normal", true, 0, 30, Random.new(1), {}, 0, 0)
	equal(all.gems, base.gems * 3, "Story 1-1-1's gems with all 10")
	equal(all.heroXp, base.heroXp * 4, "Story 1-1-1's hero XP with all 10")
	equal(all.ore, base.ore, "Story 1-1-1's ore with all 10")
end

-- 6. Recruit luck: every tier and pool still adds up to 100%, Rare never runs out, the lucky ones are exact.
for tier, banner in SummonConfig.BANNERS do
	for count = 0, MOST do
		local luck = Passes.luckTimes(save("DoubleLuck", count))
		local odds = Passes.luckyOdds(banner.odds, luck)
		local total = 0
		for rarity, chance in odds do
			total += chance
			local lucky = table.find(ShopConfig.LUCK_RARITIES, rarity) ~= nil
			if lucky then
				near(chance, banner.odds[rarity] * luck, `{tier} {rarity} at {luck}x`)
			end
		end
		near(total, 1, `{tier}'s odds at {luck}x`)
		equal(odds.Rare > 0, true, `{tier} still has Rare at {luck}x`)
		for _, pool in SummonConfig.POOL_ORDER do
			local shown = 0
			for _, chance in SummonOdds.heroOdds(tier, pool, nil, luck) do
				shown += chance
			end
			near(shown, 1, `{tier} {pool}'s heroes at {luck}x`)
		end
	end
end
do
	-- The roll uses them too: Legendary or better on Diamond at 3x, 60.15%.
	local rng, hits, rolls = Random.new(12), 0, 20000
	local Heroes = require(replicated.Features.Heroes.HeroDefinitions)
	for _ = 1, rolls do
		local id = SummonOdds.roll(rng, nil, nil, "Diamond", "Standard", nil, 3)
		hits += if table.find(ShopConfig.LUCK_RARITIES, Heroes[id].rarity) then 1 else 0
	end
	equal(math.abs(hits / rolls - 0.60165) < 0.015, true, `Diamond's lucky rolls at 3x ({hits / rolls})`)
end

-- 7. Drops: the chance the menus show is the chance of the roll (rarest first, one piece at most).
do
	local rng = Random.new(5)
	for _, count in { 0, 5, MOST } do
		local data = save("DoubleDrops", count)
		local times = Passes.dropTimes(data)
		for difficulty, rules in StoryConfig.RULES do
			for rank, chances in rules.drops do
				local rarer, shown = 0, 0
				for _, rarity in { "Mythic", "Legendary", "Epic", "Rare" } do
					local chance = chances[rarity] or 0
					shown += Passes.dropChance(data, chance, rarer)
					rarer += chance
				end
				near(shown, math.min(rarer * times, 1), `{difficulty} {rank}'s chances at {times}x`)
			end
		end
		for index, tier in OriginBossConfig.TIERS do
			local got = Passes.dropChance(data, tier.secret)
				+ Passes.dropChance(data, tier.mythic, tier.secret)
				+ Passes.dropChance(data, tier.legendary, tier.mythic + tier.secret)
			near(
				got,
				math.min((tier.secret + tier.mythic + tier.legendary) * times, 1),
				`Origin tier {index} at {times}x`
			)
		end
	end
	-- Raids share one roll among all of a boss's pieces: never past 100%, so what's shown is what's rolled.
	for _, boss in RaidsDefinitions.BOSSES do
		for index, odds in RaidsConfig.ODDS do
			local all = 0
			for _, piece in boss.items do
				all += odds[piece.rarity] or 0
			end
			equal(all * 3 < 1, true, `{boss.id}'s drops on {index} at 3x`)
		end
	end
	-- Story's roll itself, on a Nightmare boss at 3x: a piece every time.
	local OriginRules = require(replicated.Features.OriginBoss.OriginBossRules)
	local OriginDefinitions = require(replicated.Features.OriginBoss.OriginBossDefinitions)
	local boss, secret, mythic, rolls = OriginDefinitions.BOSSES[1], 0, 0, 40000
	for _ = 1, rolls do
		local id = OriginRules.rollDrop(boss, 3, rng, 3)
		equal(id ~= nil, true, "an Origin Nightmare win at 3x drops a piece")
		checks -= 1
		secret += if id == boss.items[5] then 1 else 0
		mythic += if id == boss.items[4] then 1 else 0
	end
	equal(math.abs(mythic / rolls - 0.03) < 0.005, true, `its Mythics at 3x ({mythic / rolls})`)
	equal(math.abs(secret / rolls - 0.006) < 0.0025, true, `its Secrets at 3x ({secret / rolls})`)
end

-- 8. World Boss bags: 2.1x pays the odd tenth later instead of losing it.
do
	local given, part = 0, 0
	for _ = 1, 10 do
		local bags
		bags, part = WorldBossRules.boostedBags(1, 2.1, part)
		given += bags
	end
	equal(given, 21, "ten 1-bag fights at 2.1x")
	equal(part, 0, "what's left over")
	equal((WorldBossRules.boostedBags(15, 3, 0)), 45, "#1 with every bag at 3x")
	equal((WorldBossRules.boostedBags(15, 2, 0)), 30, "#1 with every bag at 2x")
	equal((WorldBossRules.boostedBags(0, 3, 0.9)), 0, "no damage, no bags")
	local data = save("DoubleDrops", 3)
	local Definitions = require(replicated.Features.WorldBoss.WorldBossDefinitions)
	local totals = {}
	for window = 100, 103 do
		local bossId = WorldBossRules.bossOf(window).id
		WorldBossRules.addOwed(data.worldBoss, window, bossId, 1_000_000, false)
		local result = { boss = bossId, fell = true, top = {}, ranks = {} }
		local ok, paid = pcall(WorldBossProgress.pay, data, 7, { [window] = result }, false)
		table.insert(totals, if ok and paid[1] then paid[1].bags else tostring(paid))
		data.worldBoss = WorldBossRules.normalize(data.worldBoss)
	end
	equal(Definitions ~= nil and table.concat(totals, " "), "2 2 2 3", "four 1-bag fights paid at 2.3x")
	near(data.worldBoss.part, 0.2, "the part kept in the save")
end

-- 9. Purchases, through the real ShopService.
local GRANTED, LATER = Enum.ProductPurchaseDecision.PurchaseGranted, Enum.ProductPurchaseDecision.NotProcessedYet
local prompts, told = {}, {}
local player: any = { UserId = 7, Name = "Buyer", DisplayName = "Buyer", Parent = true }
function player.SetAttribute() end
local profile: any = { Data = save(), saves = 0 }
function profile.IsActive()
	return true
end
function profile:Save()
	self.saves += 1
	self.LastSavedData = {
		receipts = table.clone(self.Data.receipts),
		auction = { slotReceipts = table.clone(self.Data.auction.slotReceipts) },
	}
end
profile.OnAfterSave = {
	Wait = function()
		error("waited for a save that never holds the receipt")
	end,
}
local loaded, restricted = true, false
local TEST = {
	market = {
		PromptProductPurchase = function(_, _, productId)
			table.insert(prompts, productId)
		end,
	},
	players = {
		GetPlayerByUserId = function(_, id)
			return if id == 7 then player else nil
		end,
	},
	remote = {
		FireClient = function(_, _, kind, ...)
			table.insert(told, { kind = kind, args = { ... } })
		end,
	},
	saves = {
		profileOf = function()
			return if loaded then profile else nil
		end,
		ownSave = function()
			return if loaded then profile.Data else nil
		end,
		changed = function() end,
	},
	isRestricted = function()
		return restricted
	end,
}
local source = (server.Shop.ShopService.Source:gsub("\r\n", "\n"))
local function swap(from, to)
	local first, last = source:find(from, 1, true)
	assert(first, `ShopService has no "{from}" any more: update this check`)
	source = source:sub(1, first - 1) .. to .. source:sub(last + 1)
end
swap('game:GetService("MarketplaceService")', "TEST.market")
swap('game:GetService("Players")', "TEST.players")
swap("local remote: RemoteEvent? = nil", "local remote = TEST.remote")
swap("require(script.Parent.Parent.PlayerData.PlayerDataService)", "TEST.saves")
swap("	local value = restrictedFor[player]\n", "	local value = TEST.isRestricted()\n")
swap("\nreturn ShopService", "\nreturn { receipt = processReceipt, buy = buyUpgrade }")
local copy = Instance.new("ModuleScript")
copy.Name = "ZzPassUpgradesCheck"
copy.Source = "--!nocheck\nreturn function(TEST)\n" .. source .. "\nend\n"
copy.Parent = server.Shop
local made, shop = pcall(function()
	return (require(copy) :: any)(TEST)
end)
copy:Destroy()
if not made then
	return `FAILED: the shop's code didn't load: {shop}`
end
local function last()
	return told[#told] or { kind = "nothing", args = {} }
end
local function receipt(id, productId)
	return shop.receipt({ PlayerId = 7, PurchaseId = id, ProductId = productId })
end

for passId, upgrade in UPGRADES do
	profile.Data = save()
	local start = #prompts
	shop.buy(player, passId)
	equal(#prompts, start, `{passId}'s upgrade without the pass is prompted`)
	equal(last().args[1], `GET {ShopConfig.PASSES[passId].name} FIRST`, `{passId}'s refusal without the pass`)
	profile.Data.passes[passId] = "Gift"
	shop.buy(player, passId)
	equal(prompts[start + 1], upgrade.productId, `what {passId}'s UPGRADE prompts`)
	for count = 1, MOST do
		local id = `{passId}{count}`
		equal(receipt(id, upgrade.productId), GRANTED, `{id}`)
		equal(profile.Data.passUpgrades[passId], count, `upgrades after {id}`)
		equal(last().kind, "UpgradeGot", `the message after {id}`)
		equal(`{last().args[1]} {last().args[2]} {last().args[3]}`, `{passId} {count} 0`, `what it says after {id}`)
		-- Roblox may send a receipt again.
		equal(receipt(id, upgrade.productId), GRANTED, `{id} sent again`)
		equal(profile.Data.passUpgrades[passId], count, `upgrades after {id} sent again`)
	end
	equal(Passes.totalOf(profile.Data, passId), Passes.total(passId, MOST), `{passId}'s total after all 10`)
	equal(VipRules.xp(profile.Data), upgrade.price * MOST, `VIP XP after all of {passId}'s`)
	equal(profile.Data.infinityGems, 0, `Infinity Gems after all of {passId}'s`)
	-- Maxed: UPGRADE is refused, and an 11th that was paid for anyway comes back as Infinity Gems.
	start = #prompts
	shop.buy(player, passId)
	equal(#prompts, start, `{passId}'s upgrade once maxed is prompted`)
	equal(last().kind, "Refused", `{passId}'s UPGRADE once maxed`)
	equal(receipt(`{passId}11`, upgrade.productId), GRANTED, `an 11th of {passId}`)
	equal(profile.Data.passUpgrades[passId], MOST, `{passId}'s upgrades after an 11th`)
	equal(profile.Data.infinityGems, upgrade.price, `Infinity Gems for an 11th of {passId}`)
	-- Only that pass was raised.
	for other in UPGRADES do
		equal(profile.Data.passUpgrades[other], if other == passId then MOST else nil, `{other} after {passId}'s`)
	end
end

-- Luck's isn't sold where paid random items are restricted; the others are.
restricted = true
for passId in UPGRADES do
	profile.Data = save(passId, 1)
	local start = #prompts
	shop.buy(player, passId)
	equal(#prompts - start, if passId == "DoubleLuck" then 0 else 1, `{passId}'s upgrade where luck is restricted`)
end
restricted = false

-- Nonsense, passes without upgrades, no save, a player who left, an unknown product: nothing happens.
profile.Data = save("DoubleGems", 2)
profile.Data.passes.TripleSpeed = "Gift"
local before = #prompts
for _, bad in { "", "Nope", "TripleSpeed", 5, true, {} } do
	shop.buy(player, bad)
end
shop.buy(player, nil)
loaded = false
shop.buy(player, "DoubleGems")
equal(#prompts, before, "prompts for nonsense or without a save")
equal(receipt("early", UPGRADES.DoubleGems.productId), LATER, "a receipt before the save has loaded")
loaded = true
equal(
	shop.receipt({ PlayerId = 8, PurchaseId = "gone", ProductId = UPGRADES.DoubleGems.productId }),
	LATER,
	"a player who left"
)
equal(receipt("odd", 1), LATER, "an unknown product")
equal(profile.Data.passUpgrades.DoubleGems, 2, "gems' upgrades after all that")

-- Everything else the shop sells still goes through, and none of it is an upgrade.
local others = { [ShopConfig.AUCTION_SLOT_PRODUCT] = "the auction slot", [EventOffers.REFILL.productId] = "the refill" }
for _, pack in ShopConfig.PACKS do
	others[pack.productId] = pack.id
end
for passId, pass in ShopConfig.PASSES do
	others[pass.productId] = passId
end
for _, offer in EventOffers.LIST do
	if offer.productId ~= 0 then
		others[offer.productId] = offer.id
	end
end
for _, pack in DoomTokens.PACKS do
	others[pack.productId] = pack.id
end
for passId, upgrade in UPGRADES do
	equal(others[upgrade.productId], nil, `what else has {passId}'s upgrade product`)
end
for productId, what in others do
	equal(receipt(what, productId), GRANTED, what)
end
equal(profile.Data.auction.slots, 1, "auction slots")
equal(profile.Data.passUpgrades.DoubleGems, 2, "gems' upgrades after buying everything else")
equal(profile.Data.passUpgrades.DoubleLuck, nil, "luck's upgrades after buying everything else")

return `{checks} checks, {#problems} failed\n` .. table.concat(problems, "\n", 1, math.min(#problems, 25))
