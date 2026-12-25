-- SUPER LUCK, the Emperor God's own fourth difficulty (docs/EMPEROR_GOD.md, "SUPER LUCK"). Run on a Studio
-- playtest's Server: made-up saves, stand-in players and a pretend marketplace only. Checks his numbers and
-- odds, the three fights a day (only a win uses one, bought ones wait until they're used), that the raids don't
-- have it, that it opens nothing, the party's rules, the save, and the refill from the prompt to the receipt.
local replicated = game:GetService("ReplicatedStorage")
local server = game:GetService("ServerScriptService").Server
local features = replicated.Features
local Config = require(features.Raids.RaidsConfig)
local Definitions = require(features.Raids.RaidsDefinitions)
local Rules = require(features.Raids.RaidsRules)
local LimitedEvents = require(features.Events.LimitedEvents)
local EventOffers = require(features.Shop.EventOffers)
local VipRules = require(features.Shop.VipRules)
local Progress = require(server.PlayerData.Progress)
local RaidsProgress = require(server.Raids.RaidsProgress)
local RaidParty = require(server.Raids.RaidParty)
if Config.LUCK == nil then
	return "FAILED: there's no SUPER LUCK"
end

local ID, HERO, NAME, LUCK = "EmperorGodBoss", "DrDemice", "Super Luck", 4
local DAY = 86400
local NONE = "NO SUPER LUCK FIGHTS LEFT TODAY"
local SQUAD = { "Mpaku", "AgentHero", "ArrowHero", "NicholasFurios" }
local boss = Definitions.byId[ID]

local checks, problems = 0, {}
local function check(passed, what)
	checks += 1
	if not passed then
		table.insert(problems, what)
	end
end
local function equal(got, want, what)
	check(got == want, `{what}: {tostring(got)}, not {tostring(want)}`)
end
local function save()
	local data = Progress.template()
	Progress.giveAllHeroes(data)
	data.gear, data.heroItems = {}, {}
	return data
end
local function rolls(...)
	local list, index = { ... }, 0
	return {
		NextNumber = function()
			index = math.min(index + 1, #list)
			return list[index]
		end,
		NextInteger = function(_, low)
			return low
		end,
	}
end
local function win(data, index, rng, won)
	local run = { boss = boss, difficulty = index, squad = SQUAD, settled = false }
	return RaidsProgress.finish(data, run, won ~= false, 20, 0, rng or rolls(0.9))
end
local function left(data, now)
	return (Rules.luckLeft(data.raids, now))
end

local window = LimitedEvents.EmperorGod
local startsAt, endsAt = window.startsAt, window.endsAt
local function setEvent(on)
	local now = workspace:GetServerTimeNow()
	window.startsAt, window.endsAt = now - 40 * DAY, if on then now + 40 * DAY else now - 60
end

local ran, failure = pcall(function()
	setEvent(true)
	local now = workspace:GetServerTimeNow()

	-- 1. What it is: his alone, as strong as Normal, 50 times Nightmare's chance.
	equal(#Config.DIFFICULTIES, 3, "every raid's difficulties")
	equal(Rules.difficultyIndex(NAME), LUCK, "its place")
	equal(Rules.key(ID, LUCK), `{ID}/{NAME}`, "its key in the save")
	equal(table.concat(Rules.tiers(boss), " "), `Normal Hard Nightmare {NAME}`, "his difficulties")
	equal(Config.POWERS[ID][LUCK], Config.POWERS[ID][1], "its power")
	equal(Config.LEVELS[ID][LUCK], Config.LEVELS[ID][1], "its level")
	local normal, lucky = Rules.plan(boss, 1), Rules.plan(boss, LUCK)
	equal(lucky.hpScale, normal.hpScale, "his HP")
	equal(lucky.attackScale, normal.attackScale, "his attack")
	equal(lucky.difficulty, NAME, "the fight's name")
	for key, amount in Rules.pay(boss, 1) do
		equal(Rules.pay(boss, LUCK)[key], amount, `its {key}`)
	end
	for piece, chance in Rules.dropChances(boss, 1) do
		equal(Rules.dropChances(boss, LUCK)[piece], chance, `its odds of {piece}`)
	end
	local chance = Rules.heroChance(boss, LUCK)
	check(math.abs(chance / Rules.heroChance(boss, 3) - 50) < 1e-9, "it isn't 50 times Nightmare's chance")
	equal(math.round(1 / chance), 6667, "his odds, 1 in")
	equal(Rules.rollHero(boss, LUCK, rolls(chance * 0.999)), HERO, "the lucky roll")
	equal(Rules.rollHero(boss, LUCK, rolls(chance * 1.001)), nil, "an unlucky roll")

	-- 2. No raid has it.
	for _, raid in Definitions.BOSSES do
		local fresh = Rules.newSave()
		fresh.highest[raid.id] = 3
		check(not Rules.open(fresh, raid.id, LUCK), `{raid.id} has SUPER LUCK`)
		equal(#Rules.tiers(raid), 3, `{raid.id}'s difficulties`)
		equal(Rules.heroChance(raid, LUCK), 0, `{raid.id}'s hero`)
		check(RaidsProgress.prepare(save(), raid.id, NAME, SQUAD) == nil, `the server starts {raid.id} on it`)
	end

	-- 3. Open to a new player, three wins a day; a loss is free, and it opens nothing.
	local data = save()
	check(RaidsProgress.prepare(data, ID, NAME, SQUAD) ~= nil, "a new player can't start it")
	equal(left(data), 3, "fights at first")
	local result = win(data, LUCK, nil, false)
	equal(left(data), 3, "fights after a loss")
	equal(result.luckLeft, 3, "what the loss says is left")
	for count = 1, 3 do
		result = win(data, LUCK)
		equal(left(data), 3 - count, `fights after win {count}`)
		equal(result.luckLeft, 3 - count, `what win {count} says is left`)
		equal(result.gems, 30, `gems of win {count}`)
		equal(result.bossWins, count, `his wins after {count}`)
		equal(#result.opened, 0, `what win {count} opens`)
	end
	equal(data.raids.wins[Rules.key(ID, LUCK)], 3, "its wins in the save")
	equal(data.raids.highest[ID], nil, "the hardest win")
	check(not Rules.open(data.raids, ID, 2), "it opens Hard")
	local open, why = Rules.open(data.raids, ID, LUCK)
	check(not open and why == NONE, `with none left it says {why}`)
	local run, refused = RaidsProgress.prepare(data, ID, NAME, SQUAD)
	check(run == nil and refused == NONE, "the server starts a fourth fight")
	check(Rules.open(data.raids, ID, 1), "Normal closes with it")
	win(data, 1)
	equal(left(data), 0, "fights after a Normal win")
	equal(win(data, 1).luckLeft, nil, "a Normal win says how many are left")
	equal(win(save(), LUCK, rolls(0.9, 0)).hero, HERO, "the hero of a lucky win")

	-- 4. The next day (00:00 UTC, like the quests) brings three again, never more.
	local midnight = (now // DAY + 1) * DAY
	equal(left(data, midnight - 1), 0, "fights in the day's last second")
	equal(left(data, midnight), 3, "fights the next day")
	equal(left(data, midnight + 5 * DAY), 3, "fights after five days away")
	equal(Rules.luckResets(midnight - 60), 60, "seconds to the next day")

	-- 5. Bought ones come on top, are used last and wait for as long as it takes.
	local buyer = save()
	Rules.addLuck(buyer.raids, 3)
	equal(left(buyer), 6, "three free and three bought")
	win(buyer, LUCK)
	equal(left(buyer, midnight), 6, "the bought ones the next day")
	for _ = 1, 3 do
		win(buyer, LUCK)
	end
	equal(left(buyer), 2, "after four wins")
	equal(left(buyer, midnight), 5, "the next day, with two bought left")
	Rules.addLuck(buyer.raids, 3)
	equal(left(buyer), 5, "a second refill")

	-- 6. The save keeps them and drops nonsense.
	local loaded = Rules.normalize(buyer.raids, buyer.heroes)
	equal(left({ raids = loaded }), 5, "after loading")
	equal(loaded.wins[Rules.key(ID, LUCK)], 4, "its wins after loading")
	for _, junk in { 5, {}, { day = "x", used = -4, extra = 0 / 0 }, { day = 1e300, used = 2, extra = -3 } } do
		loaded = Rules.normalize({ luck = junk }, {})
		equal(left({ raids = loaded }), 3, "after loading nonsense")
	end
	local old = Progress.template()
	old.raids.luck = nil
	Progress.normalize(old)
	equal(left(old), 3, "a save from before")

	-- 7. The event's dates close it.
	setEvent(false)
	open, why = Rules.open(save().raids, ID, LUCK)
	check(not open and why == "THE EVENT IS OVER", `after the event it says {why}`)
	setEvent(true)

	-- 8. Solo only: no party can be made on it or changed to it, and a party's win uses none of its fights.
	local members, ended = { save(), save() }, {}
	for _, member in members do
		Progress.maxEverything(member)
		member.gear, member.settings.auto = {}, true
	end
	local party = RaidParty.new({
		get = function(id)
			return members[id]
		end,
		available = function()
			return true
		end,
		admin = function()
			return false
		end,
		name = tostring,
		send = function(id, key, value)
			if key == "RaidResult" then
				ended[id] = value
			elseif key == "RaidParty" and value then
				ended.name = value.difficulty
			end
		end,
		restore = function() end,
		changed = function() end,
		ultimate = function() end,
		force = function() end,
		began = function() end,
		ended = function() end,
		heroDropped = function() end,
	})
	local function ask(id, verb, a, b)
		local ok, reason = party.request(id, verb, a, b)
		check(ok, `{verb}: {reason}`)
	end
	local ok, reason = party.request(1, "Create", ID, NAME)
	check(not ok and reason == "SUPER LUCK IS SOLO ONLY", `a party is made on it: {reason}`)
	check(ended.name == nil, "a refused party is shown")
	ask(1, "Create", ID, "Normal")
	ok, reason = party.request(1, "Configure", ID, NAME)
	check(not ok and reason == "SUPER LUCK IS SOLO ONLY", `a party changes to it: {reason}`)
	equal(ended.name, "Normal", "the party's difficulty")
	ask(2, "Join", 1)
	for index, hero in SQUAD do
		ask(if index <= 2 then 1 else 2, "Place", index, hero)
	end
	local function ready()
		ask(1, "Ready", true)
		ask(2, "Ready", true)
	end
	party.request(1, "Pet", 1)
	ready()
	ok, reason = party.request(1, "Start")
	check(ok, `the party doesn't start: {reason}`)
	for _ = 1, 6000 do
		if ended[1] then
			break
		end
		party.step(0.1)
	end
	check(ended[1] ~= nil and ended[1].won, "the party doesn't win")
	equal(ended[1].luckLeft, nil, "a party result's fights left")
	equal(left(members[1]) + left(members[2]), 6, "their SUPER LUCK fights after it")
end)

-- 9. The refill: the real shop code with a pretend player, save and marketplace (like
-- verify_emperor_god_receipts.luau).
local refill = EventOffers.REFILL
local productId = refill.productId
local shopRan, shopFailure = pcall(function()
	equal(refill.price, 49, "its price")
	equal(refill.fights, 3, "its fights")
	local prompts, told, restricted = {}, {}, false
	local player = { UserId = -9, Name = "Ann", DisplayName = "Ann" }
	function player.SetAttribute() end
	local profile = { Data = save() }
	function profile.IsActive()
		return true
	end
	function profile:Save()
		self.LastSavedData = { receipts = table.clone(self.Data.receipts) }
	end
	profile.OnAfterSave = {
		Wait = function()
			error("waited for a save that never holds the receipt")
		end,
	}
	local TEST = {
		market = {
			PromptProductPurchase = function(_, _, id)
				table.insert(prompts, id)
			end,
		},
		players = {
			GetPlayerByUserId = function()
				return player
			end,
		},
		remote = {
			FireClient = function(_, _, kind, value)
				told = { kind, value }
			end,
		},
		battle = { refresh = function() end },
		saves = {
			profileOf = function()
				return profile
			end,
			ownSave = function()
				return profile.Data
			end,
			changed = function() end,
		},
		restricted = function()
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
	swap("require(script.Parent.Parent.Battle.BattleService)", "TEST.battle")
	swap("require(script.Parent.Parent.PlayerData.PlayerDataService)", "TEST.saves")
	swap(
		"\nreturn ShopService",
		"\nShopService.restricted = TEST.restricted\nreturn { receipt = processReceipt, buy = buyLuck }"
	)
	local copy = Instance.new("ModuleScript")
	copy.Name = "ZzLuckCheck"
	copy.Source = "--!nocheck\nreturn function(TEST)\n" .. source .. "\nend\n"
	copy.Parent = server.Shop
	local loaded, shop = pcall(function()
		return (require(copy) :: any)(TEST)
	end)
	copy:Destroy()
	assert(loaded, shop)
	local data = profile.Data

	refill.productId = 0
	shop.buy(player)
	equal(#prompts, 0, "prompts without a product")
	equal(told[2], "THIS ISN'T ON SALE YET", "what they're told without one")
	refill.productId = 906
	shop.buy(player)
	equal(prompts[1], 906, "its prompt")
	restricted = true
	shop.buy(player)
	equal(#prompts, 1, "prompts where paid random items are restricted")
	equal(told[2], "NOT AVAILABLE IN YOUR REGION", "what they're told there")
	restricted = false
	setEvent(false)
	shop.buy(player)
	equal(#prompts, 1, "prompts after the event")
	equal(told[2], "THE EVENT IS OVER", "what they're told after it")

	-- A paid one always gives, exactly once, also after the event.
	local vip = VipRules.xp(data)
	local function receipt(id)
		return shop.receipt({ PlayerId = -9, ProductId = 906, PurchaseId = id })
	end
	equal(receipt("r1"), Enum.ProductPurchaseDecision.PurchaseGranted, "its receipt")
	equal(left(data), 6, "fights after it")
	equal(told[1], "LuckGot", "what they're told")
	equal(told[2], 3, "how many they're told")
	equal(VipRules.xp(data) - vip, 49, "its VIP XP")
	equal(receipt("r1"), Enum.ProductPurchaseDecision.PurchaseGranted, "the same receipt again")
	equal(left(data), 6, "fights after the same receipt")
	receipt("r2")
	equal(left(data), 9, "fights after a second refill")
end)
refill.productId = productId
window.startsAt, window.endsAt = startsAt, endsAt

if not ran or not shopRan then
	return `FAILED: {if ran then shopFailure else failure}`
end
if #problems > 0 then
	return `FAILED {#problems} of {checks} checks:\n` .. table.concat(problems, "\n")
end
return `OK: {checks} checks`
