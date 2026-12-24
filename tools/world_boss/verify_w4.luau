-- W4's checks (docs/WORLD_BOSS.md, "Testing"). Run on the Server in a Studio playtest of the main
-- place: execute_luau's requires are its own fresh copies, so changing WorldBossConfig.HP here
-- doesn't reach the game. Synthetic saves and stand-in stores only, no live players or stores.
local r = game.ReplicatedStorage.Features
local server = game.ServerScriptService.Server
local Config = require(r.WorldBoss.WorldBossConfig)
local Defs = require(r.WorldBoss.WorldBossDefinitions)
local Rules = require(r.WorldBoss.WorldBossRules)
local GearDefinitions = require(r.Gear.GearDefinitions)
local GearConfig = require(r.Gear.GearConfig)
local GearUpgrade = require(r.Gear.GearUpgrade)
local Store = require(server.WorldBoss.WorldBossStore)
local Progress = require(server.WorldBoss.WorldBossProgress)
local SaveProgress = require(server.PlayerData.Progress)

local out = {}
local fails = 0
local function check(ok: boolean, label: string)
	if not ok then
		fails += 1
		table.insert(out, "FAIL " .. label)
	end
end
local function eq(a: any, b: any, label: string)
	check(a == b, `{label}: got {tostring(a)}, want {tostring(b)}`)
end

-- 1. The clock and rotation.
local W, D = Config.WINDOW_SECONDS, Config.DAY_SECONDS
eq(Rules.windowOf(W - 1), 0, "window just before an edge")
eq(Rules.windowOf(W), 1, "window at an edge")
eq(Rules.windowEnd(5), D, "day's last window ends at midnight")
local day0, day1 = {}, {}
for w = 0, 5 do
	table.insert(day0, Rules.bossIndex(w))
	table.insert(day1, Rules.bossIndex(w + 6))
end
eq(table.concat(day0, ","), "1,2,3,1,2,3", "day 0's order")
eq(table.concat(day1, ","), "2,3,1,2,3,1", "day 1 moves on one step")
local repeats = 0
local base = Rules.windowOf(os.time())
for w = base, base + 6 * 400 do
	if Rules.bossIndex(w) == Rules.bossIndex(w + 1) then
		repeats += 1
	end
end
eq(repeats, 0, "no boss twice in a row over 400 days (midnights included)")
local slots = {}
for w = 0, 17 do
	slots[`{Rules.bossIndex(w)}/{w % 6}`] = true
end
local slotCount = 0
for _ in slots do
	slotCount += 1
end
eq(slotCount, 18, "over 3 days each boss comes at every hour")

-- 2. The bags.
eq(Rules.bagsFor(999_999, nil, true), 0, "under 1M")
eq(Rules.bagsFor(1_000_000, nil, true), 1, "1M")
eq(Rules.bagsFor(20_000_000, nil, true), 2, "20M")
eq(Rules.bagsFor(649_999_999, nil, true), 4, "just under 650M")
eq(Rules.bagsFor(650_000_000, nil, true), 5, "650M")
eq(Rules.bagsFor(650_000_000, 1, true), 15, "650M and #1")
eq(Rules.bagsFor(650_000_000, 1, false), 15, "650M and #1, full bags even if escaped")
eq(Rules.bagsFor(1_000_000, nil, false), 1, "1M escaped keeps full bags")
eq(Rules.bagsFor(20_000_000, nil, false), 2, "20M escaped keeps full bags")
eq(Rules.bagsFor(75_000_000, 4, false), 7, "75M and #4, full bags: 3+4")
eq(Rules.bagsFor(1, 10, true), 2, "#10 with little damage gets the extra")
eq(Rules.bagsFor(1, 11, true), 0, "#11 gets nothing extra")
eq(Rules.bagsFor(0, 1, true), 0, "no damage, no bags")

-- A save as one would load.
local function save()
	local data = SaveProgress.template()
	SaveProgress.normalize(data)
	return data
end

-- 3. Two servers on one boss, a fall mid-fight, both closing at once, paid once.
Config.HP.Galaxus, Config.HP.Infinity, Config.HP.TheAboveAll = 1e9, 1e9, 1e9
local backend = Store.standIn()
local clock = 0
local function now()
	return clock
end
local A = Store.new(backend, now, true)
local B = Store.new(backend, now, true)
local w = base
clock = Rules.windowStart(w) + 100
eq(Store.addDamage(A, w, 1, "one", 300e6), 300e6, "A: first hit")
eq(Store.result(A, w), nil, "an open window has no result")
eq(Store.addDamage(B, w, 2, "two", 600e6), 600e6, "B: second hit")
eq(Store.addDamage(A, w, 1, "one", 400e6), 100e6, "A: the falling hit is capped at the HP left")
eq(Store.addDamage(B, w, 2, "two", 5), 0, "B: nothing after the fall")
local saveOne, saveTwo = save(), save()
Progress.credit(saveOne, w, 300e6, true)
Progress.credit(saveTwo, w, 600e6, true)
Progress.credit(saveOne, w, 100e6, true)
eq(#saveOne.worldBoss.owed, 1, "one entry per window")
eq(saveOne.worldBoss.owed[1].damage, 400e6, "the save adds up the accepted damage")
local stateB = Store.state(B, w)
check(stateB ~= nil, "B reads the state")
if stateB then
	eq(stateB.damage, 1e9, "shared damage")
	eq(stateB.fell, true, "he fell")
	eq(stateB.open, false, "damage no longer counts")
	eq(stateB.top[1].userId, 2, "#1 on the board")
	eq(stateB.top[2].damage, 400e6, "#2's damage on the board")
end
eq(Store.result(A, w), nil, "not closed before CLOSE_AFTER")
clock += Config.CLOSE_AFTER
local resultA = Store.result(A, w)
-- Damage slipped into the backend after A's result: B must still get A's record.
backend.updateTotal(w, function(old)
	old.damage = 123
	return old
end)
local resultB = Store.result(B, w)
check(resultA ~= nil and resultB ~= nil, "both servers get a result")
if resultA and resultB then
	eq(resultA.fell, true, "result: fell")
	eq(resultB.damage, 1e9, "B gets the record A wrote, not a new one")
	eq(table.concat(resultB.top, ","), "2,1", "result's top")
end
eq(#backend.top(w, 10), 0, "the closed board was cleared")
local final = Store.state(B, w)
eq(final.top[1].userId, 2, "the final board survives cleanup")
eq(final.open, false, "the defeated boss stays closed")
local results = { [w] = resultA }
local paidTwo = Progress.pay(saveTwo, 2, results, true)
eq(#paidTwo, 1, "two is paid")
eq(paidTwo[1].bags, 14, "600M and #1: 4 + 10")
eq(saveTwo.worldBoss.bags[Rules.bossOf(w).bag], 14, "bags in the save")
local paidOne = Progress.pay(saveOne, 1, results, true)
eq(paidOne[1].bags, 12, "400M and #2: 4 + 8")
eq(#Progress.pay(saveOne, 1, results, true), 0, "paid once")
eq(saveOne.worldBoss.bags[Rules.bossOf(w).bag], 12, "still 12 after a second pay")

-- 4. The 1-hour alive timer expires mid-fight: he escapes; late damage counts only up to LATE_SECONDS.
local w2 = w + 1
local C = Store.new(backend, now, true)
clock = Rules.escapeAt(w2) - 1
eq(Store.addDamage(C, w2, 3, "three", 600_000), 600_000, "hit just before the 1h escape")
clock = Rules.escapeAt(w2) + Config.LATE_SECONDS - 1
eq(Store.addDamage(C, w2, 3, "three", 600_000), 600_000, "a late batch still counts")
clock = Rules.escapeAt(w2) + Config.LATE_SECONDS
eq(Store.addDamage(C, w2, 3, "three", 600_000), 0, "too late")
clock = Rules.escapeAt(w2) + Config.LATE_SECONDS + Config.CLOSE_AFTER - 1
eq(Store.result(C, w2), nil, "not closed yet")
clock += 1
local escaped = Store.result(C, w2)
check(escaped ~= nil and escaped.fell == false, "he escaped after 1 hour")
local saveThree = save()
Progress.credit(saveThree, w2, 1_200_000, true)
local paidThree = Progress.pay(saveThree, 3, { [w2] = escaped :: any }, true)
eq(paidThree[1].bags, 11, "1.2M and #1, escaped: 1 + 10")

-- A window ends while a fight runs: the next window's damage goes to the next boss.
clock = Rules.windowStart(w2 + 1) + 5
eq(Store.addDamage(C, w2 + 1, 3, "three", 10), 10, "next window takes damage")
eq(Store.addDamage(C, w2 + 2, 3, "three", 10), 0, "a window that hasn't started refuses")

-- 5. Admin: end now.
local w3 = w2 + 1
eq(Store.endNow(C, w3, false), true, "admin ends the window")
eq(Store.endNow(C, w3, true), false, "it's already ended")
eq(Store.addDamage(C, w3, 3, "three", 10), 0, "no damage after the admin end")
clock += Config.CLOSE_AFTER
local ended = Store.result(C, w3)
check(ended ~= nil and ended.fell == false and ended.damage == 10, "admin escape's result")
local w4 = w3 + 1
clock = Rules.windowStart(w4) + 5
eq(Store.endNow(C, w4, true), true, "admin fell")
clock += Config.CLOSE_AFTER
local fell = Store.result(C, w4)
check(fell ~= nil and fell.fell == true and fell.damage == 1e9 and #fell.top == 0, "admin fall's result")
-- A window long past with nothing left in MemoryStore (expired): it closes as escaped, no top 10.
clock = Rules.windowEnd(w4 + 50)
local expired = Store.result(C, w4 + 10)
check(expired ~= nil and expired.fell == false and #expired.top == 0, "an expired window closes as escaped")

-- 6. Offline: the next join's save, from raw data, is paid; live and Studio damage kept apart.
local raw = save()
raw.worldBoss = {
	owed = {
		{ window = w, boss = Rules.bossOf(w).id, damage = 400e6, studio = true },
		{ window = w, boss = Rules.bossOf(w).id, damage = 5, studio = true },
		{ window = w2, boss = Rules.bossOf(w2).id, damage = 1e6 },
		{ window = "x", boss = "Galaxus", damage = 5 },
		{ window = 7, boss = "Nobody", damage = 5 },
		"junk",
	},
	bags = { CosmicLootBag = 2.7, Nope = 4, EternitysLootBag = -3 },
	best = { Galaxus = 1e6 },
}
SaveProgress.normalize(raw)
eq(#raw.worldBoss.owed, 2, "normalize keeps the good entries, one per window")
eq(raw.worldBoss.bags.CosmicLootBag, 2, "bags are whole")
eq(raw.worldBoss.bags.EternitysLootBag, nil, "no negative bags")
eq(raw.worldBoss.bags.Nope, nil, "unknown bags dropped")
local standInPaid = Progress.pay(raw, 1, { [w] = resultA, [w2] = escaped :: any }, true)
eq(#standInPaid, 1, "the stand-in pays only its own damage")
eq(#raw.worldBoss.owed, 1, "the live entry waits for the live game")
local liveSave = save()
Rules.addOwed(liveSave.worldBoss, w, Rules.bossOf(w).id, 5, true)
Progress.pay(liveSave, 1, { [w] = resultA }, false)
eq(#liveSave.worldBoss.owed, 0, "a live server drops Studio damage")
eq(liveSave.worldBoss.bags[Rules.bossOf(w).bag], nil, "and pays nothing for it")
local capped = save()
for i = 1, Config.OWED_MAX + 5 do
	Rules.addOwed(capped.worldBoss, i, "Galaxus", 1, false)
end
eq(#capped.worldBoss.owed, Config.OWED_MAX, "owed list capped")
eq(capped.worldBoss.owed[1].window, 6, "the oldest went first")

-- Fights saved before the 2026-12-22 update (no `rates` on the entry) pay the amounts the game showed then.
-- Every save goes through normalize on its way in, so a new fight's mark must come through it too.
do
	local OLD = { { 499_999, 0 }, { 5e5, 1 }, { 5e6, 2 }, { 25e6, 3 }, { 100e6, 4 }, { 250e6, 5 } }
	local NEW = { { 999_999, 0 }, { 1e6, 1 }, { 20e6, 2 }, { 75e6, 3 }, { 225e6, 4 }, { 650e6, 5 } }
	local OLD_TOP, NEW_TOP = { 10, 8, 6, 4, 3, 3, 3, 3, 3, 3 }, { 10, 8, 6, 4, 2, 2, 2, 2, 2, 2 }
	local top = {}
	for i = 1, 10 do
		top[i] = i
	end
	local closed: any = table.clone(resultA :: any)
	closed.top = top
	local function paid(damage: number, userId: number, old: boolean): number
		local data = save()
		if old then
			data.worldBoss.owed = { { window = w, boss = Rules.bossOf(w).id, damage = damage, studio = true } }
		else
			Progress.credit(data, w, damage, true)
		end
		SaveProgress.normalize(data)
		SaveProgress.normalize(data)
		return Progress.pay(data, userId, { [w] = closed }, true)[1].bags
	end
	for _, step in OLD do
		eq(paid(step[1], 99, true), step[2], `an old fight's bags at {step[1]}`)
	end
	for _, step in NEW do
		eq(paid(step[1], 99, false), step[2], `a new fight's bags at {step[1]}`)
	end
	for rank = 1, 10 do
		eq(paid(1, rank, true), OLD_TOP[rank], `an old fight's extra for #{rank}`)
		eq(paid(1, rank, false), NEW_TOP[rank], `a new fight's extra for #{rank}`)
	end
	-- A window fought on both sides of the update keeps the old amounts.
	local both = save()
	both.worldBoss.owed = { { window = w, boss = Rules.bossOf(w).id, damage = 200e6, studio = true } }
	SaveProgress.normalize(both)
	Progress.credit(both, w, 60e6, true)
	eq(#both.worldBoss.owed, 1, "still one entry")
	eq(Progress.pay(both, 1, { [w] = closed }, true)[1].bags, 15, "260M and #1 across the update: 5 + 10")
	-- A mark nobody writes counts as none.
	local odd = save()
	odd.worldBoss.owed = { { window = w, boss = Rules.bossOf(w).id, damage = 5e5, studio = true, rates = "x" } :: any }
	SaveProgress.normalize(odd)
	eq(odd.worldBoss.owed[1].rates, nil, "a bad mark is dropped")
end

-- 7. Opening bags.
local rng = Random.new(7)
local opener = save()
opener.worldBoss.bags.CosmicLootBag = 3
local gems, ore, tokens, gear = opener.gems, opener.ore, opener.emblemTokens, #opener.gear
local one = Progress.open(opener, "CosmicLootBag", 1, rng)
check(one ~= nil, "OPEN opens")
if one then
	eq(opener.gems - gems, 5000, "gems")
	eq(opener.ore - ore, Config.BAG_ORE, "ore")
	eq(opener.emblemTokens - tokens, 20, "emblem tokens")
	eq(#opener.gear - gear, 1, "a piece in the gear bag")
	eq(opener.worldBoss.bags.CosmicLootBag, 2, "a bag used")
	eq(Defs.byBag.CosmicLootBag.id, "Galaxus", "Cosmic is Galaxus's")
	local piece = opener.gear[#opener.gear]
	local galaxus = Defs.byId.Galaxus.pieces
	local all = {}
	for _, list in galaxus do
		for _, id in list do
			all[id] = true
		end
	end
	check(all[piece.gearId] == true, "the piece is Galaxus's")
end
while #opener.gear < GearConfig.BAG - 1 do
	table.insert(opener.gear, { id = 1e6 + #opener.gear, gearId = "BaseballBat", quality = 0.5, hero = "", level = 0 })
end
local most = Progress.open(opener, "CosmicLootBag", 99, rng)
check(
	most ~= nil and most.opened == 1 and most.stopped == "YOUR BAG IS FULL" and most.left == 1,
	"OPEN ALL stops at a full bag"
)
local none, why = Progress.open(opener, "CosmicLootBag", 1, rng)
check(none == nil and why == "YOUR BAG IS FULL", "OPEN refused on a full bag")
eq(opener.worldBoss.bags.CosmicLootBag, 1, "the refused bag stays")
local _, noBags = Progress.open(save(), "CosmicLootBag", 1, rng)
eq(noBags, "NO BAGS TO OPEN", "no bags")
local _, notBag = Progress.open(save(), "Egg", 1, rng)
eq(notBag, "NOT A LOOT BAG", "not a loot bag")
local seller = save()
seller.passes.AutoSell = "Gift"
seller.worldBoss.bags.EternitysLootBag = 20
for _, grade in GearConfig.AUTO_SELL_GRADES do
	table.insert(seller.gearAutoSell, GearUpgrade.autoSellKey("Legendary", grade))
end
local before = #seller.gear
local sold = Progress.open(seller, "EternitysLootBag", 20, rng)
check(sold ~= nil and sold.opened == 20, "OPEN ALL of 20")
if sold then
	local soldCount, kept = 0, 0
	for _, piece in sold.pieces do
		local rarity = GearDefinitions[piece.gearId].rarity
		if piece.soldGems > 0 then
			soldCount += 1
			check(rarity == "Legendary", "only Legendary auto-sold")
		else
			kept += 1
		end
	end
	eq(#seller.gear - before, kept, "kept pieces in the gear bag")
	check(soldCount > 0, "AUTO SELL sold the ticked Legendaries")
	eq(seller.worldBoss.bags.EternitysLootBag, nil, "all 20 used")
end

-- 8. The piece roll's odds, and every piece is in the game.
local counts = {}
local rolls = 400_000
local roller = Random.new(11)
for _ = 1, rolls do
	local id = Rules.rollPiece(Defs.BOSSES[3], roller)
	counts[id] = (counts[id] or 0) + 1
end
local byRarity = {}
for id, n in counts do
	local rarity = GearDefinitions[id].rarity
	byRarity[rarity] = (byRarity[rarity] or 0) + n
end
local lines = {}
for _, odds in Config.PIECE_ODDS do
	table.insert(lines, `{odds.rarity} {string.format("%.4f", (byRarity[odds.rarity] or 0) / rolls)}`)
end
table.insert(out, "rolls: " .. table.concat(lines, ", "))
check(math.abs((byRarity.Legendary or 0) / rolls - 0.9978) < 0.001, "Legendary near 99.78%")
check(math.abs((byRarity.Mythic or 0) / rolls - 0.002) < 0.0005, "Mythic near 0.2%")
check((byRarity.Secret or 0) > 0, "a Secret came up")
local a, b = counts.GenesisBlade or 0, counts.StaffOfCreation or 0
check(math.abs(a / (a + b) - 0.5) < 0.01, "the two Legendaries half and half")
for _, boss in Defs.BOSSES do
	for rarity, list in boss.pieces do
		for _, id in list do
			local piece = GearDefinitions[id]
			check(piece ~= nil and piece.rarity == rarity and piece.act == 0, `{id} is a {rarity} piece`)
		end
	end
end

Config.HP.Galaxus, Config.HP.Infinity, Config.HP.TheAboveAll = 25e9, 25e9, 25e9
table.insert(out, `{fails} failed`)
return table.concat(out, "\n")
