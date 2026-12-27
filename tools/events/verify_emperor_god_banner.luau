-- The Emperor God recruit banner (docs/EMPEROR_GOD.md, batch EG3). Run on a Studio playtest's Server,
-- with the longest timeout: it rolls ROLLS recruits on each tier, with and without 2x Recruit Luck.
-- Checks the dates, that ASGARDIAN RIVALS runs unchanged until it ends, the plan's table of odds, that
-- nothing else on the banner or on Standard moved, and that the server takes and refuses the right
-- recruits on each side of both dates.
local replicated = game:GetService("ReplicatedStorage")
local server = game:GetService("ServerScriptService").Server
local Config = require(replicated.Features.Summon.SummonConfig)
local Odds = require(replicated.Features.Summon.SummonOdds)
local Heroes = require(replicated.Features.Heroes.HeroDefinitions)
local LimitedEvents = require(replicated.Features.Events.LimitedEvents)
local Summoning = require(server.Summon.Summoning)
local Progress = require(server.PlayerData.Progress)

local ROLLS = 4000000
local CHUNK = 20000
-- How far a count may be from its expected value, in standard deviations.
local SIGMAS = 4.5
local HERO = "DrDemice"
-- The table under "The banner": 1 in this many recruits, alone and with 2x Recruit Luck.
local TABLE = {
	Standard = { 500000, 250000 },
	Gold = { 250000, 125000 },
	Diamond = { 100000, 50000 },
	Infinity = { 4545, 2273 },
}

local START = DateTime.fromUniversalTime(2026, 12, 27).UnixTimestamp
local FINISH = START + 14 * 24 * 60 * 60
local BEFORE, DURING, AFTER = START - 3600, START + 3600, FINISH + 3600

local checks, problems = 0, {}
local function check(passed, what)
	checks += 1
	if not passed then
		table.insert(problems, what)
	end
end
local function near(a, b, what)
	check(math.abs(a - b) < 1e-12, `{what}: {a}, not {b}`)
end

-- One Divine's share of the Divines on Standard.
local DIVINES = #Odds.heroesByRarity("Standard", DURING).Divine

-- What a tier gives on Standard, worked out here from its published odds.
local function published(tier, luck)
	local odds = table.clone(Config.BANNERS[tier].odds)
	if luck > 1 then
		for _, rarity in { "Legendary", "Mythic", "Secret", "Divine" } do
			odds.Rare -= odds[rarity] * (luck - 1)
			odds[rarity] *= luck
		end
	end
	return odds
end

local function sum(odds)
	local total = 0
	for _, chance in odds do
		total += chance
	end
	return total
end

-- 1. The dates, and what the LIMITED tab is on each side of them.
check(LimitedEvents.EmperorGod.startsAt == START, "the event doesn't start on 2026-12-27 at 00:00 UTC")
check(LimitedEvents.EmperorGod.endsAt == FINISH, "the event isn't 14 days long")
check(LimitedEvents.AsgardianRivals.endsAt == START, "ASGARDIAN RIVALS doesn't end when it did")
for _, case in
	{
		{ at = START - 1, id = "AsgardianRivals", active = true, remaining = 1 },
		{ at = START, id = "EmperorGod", active = true, remaining = FINISH - START },
		{ at = FINISH - 1, id = "EmperorGod", active = true, remaining = 1 },
		{ at = FINISH, id = "EmperorGod", active = false, remaining = 0 },
	}
do
	local state = Odds.eventState(case.at)
	check(state.banner.id == case.id, `{case.id} isn't the banner at {case.at}`)
	check(state.active == case.active, `{case.id} active is {state.active} at {case.at}`)
	check(state.remaining == case.remaining, `{case.id} has {state.remaining} s left at {case.at}`)
end

for tier, chances in TABLE do
	for index, luck in { 1, 2, 2.3, 3 } do
		local name = `{tier}{if luck > 1 then ` with {luck}x luck` else ""}`
		local base = published(tier, luck)

		-- 2. ASGARDIAN RIVALS as it was: its two Mythics share every Mythic, every Divine is in.
		local rivals = Odds.heroOdds(tier, "Event", BEFORE, luck)
		near(rivals.ThunderHero, base.Mythic / 2, `{name}: Thunder Hero before`)
		near(rivals.Hellene, base.Mythic / 2, `{name}: Hellene before`)
		near(rivals[HERO], base.Divine / DIVINES, `{name}: Dr Demise before`)
		check(
			Odds.heroOdds(tier, "Standard", BEFORE, luck).ThunderHero == nil,
			`{name}: Thunder Hero left LIMITED early`
		)
		check(
			Odds.heroOdds(tier, "Standard", DURING, luck).ThunderHero ~= nil,
			`{name}: Thunder Hero didn't join Standard`
		)

		-- 3. The table.
		local odds = Odds.heroOdds(tier, "Event", DURING, luck)
		-- The table has no luck and 2x; the upgrades in between are worked out.
		local expectedChance = chances[index] or math.round(1 / (base.Divine * 2))
		check(math.round(1 / odds[HERO]) == expectedChance, `{name}: Dr Demise is 1 in {1 / odds[HERO]}`)
		near(sum(odds), 1, `{name}: the banner's odds add up`)

		-- 4. Only Rare gave anything up, every rarity but Divine has Standard's heroes, evenly.
		local rates = Odds.rarityOdds(tier, "Event", DURING, luck)
		local usual = Odds.heroesByRarity("Standard", DURING)
		for _, rarity in Config.RARITY_ORDER do
			local expected = base[rarity]
			if rarity == "Rare" then
				expected -= base.Divine
			elseif rarity == "Divine" then
				expected *= 2
			end
			near(rates[rarity], expected, `{name}: {rarity} on the banner`)
			for _, heroId in usual[rarity] do
				local share = if rarity ~= "Divine"
					then expected / #usual[rarity]
					elseif heroId == HERO then expected
					else 0
				near(odds[heroId] or 0, share, `{name}: {heroId}`)
			end
		end

		-- 5. Standard is what it was, on every side of the dates.
		for _, now in { BEFORE, DURING, AFTER } do
			local standard = Odds.rarityOdds(tier, "Standard", now, luck)
			for _, rarity in Config.RARITY_ORDER do
				near(standard[rarity], base[rarity], `{name}: {rarity} on Standard at {now}`)
			end
			local his = Odds.heroOdds(tier, "Standard", now, luck)[HERO]
			near(his, base.Divine / DIVINES, `{name}: Dr Demise on Standard at {now}`)
		end
	end
end
check(Odds.pityRarity("Event", DURING) == "Mythic", "pity isn't a Mythic")

-- 6. The rolls. One recruit before the start first: the banner must not keep the old one's table.
local lines = {}
for _, tier in Config.BANNER_ORDER do
	for _, luck in { 1, 2, 3 } do
		local name = `{tier}{if luck > 1 then ` with {luck}x luck` else ""}`
		local rng = Random.new(20261227)
		Odds.roll(rng, nil, nil, tier, "Event", BEFORE, luck)
		Odds.roll(rng, nil, nil, tier, "Standard", BEFORE, luck)
		local counts = {}
		for done = 1, ROLLS do
			local heroId = Odds.roll(rng, nil, nil, tier, "Event", DURING, luck)
			counts[heroId] = (counts[heroId] or 0) + 1
			if done % CHUNK == 0 then
				task.wait()
			end
		end
		local byRarity = {}
		for heroId, count in counts do
			local rarity = Heroes[heroId].rarity
			byRarity[rarity] = (byRarity[rarity] or 0) + count
			check(rarity ~= "Divine" or heroId == HERO, `{name}: rolled {heroId}`)
		end
		local rates = Odds.rarityOdds(tier, "Event", DURING, luck)
		for rarity, chance in rates do
			local expected = chance * ROLLS
			local got = byRarity[rarity] or 0
			local spread = math.sqrt(expected * (1 - chance))
			check(math.abs(got - expected) <= SIGMAS * spread + 1, `{name}: {got} {rarity}, expected {expected}`)
		end
		table.insert(
			lines,
			`{name}: {counts[HERO] or 0} Dr Demise in {ROLLS}, expected {string.format("%.1f", rates.Divine * ROLLS)}`
		)
	end
end

-- 7. The server. He comes as the same sealed item as on Standard, and pity is still one counter.
local function save()
	local data = Progress.template()
	data.starterGiven = true
	data.gems = 100000
	data.infinityGems = 100000
	return data
end
-- A roll that lands in the middle of `heroId`'s share of the Event banner.
local function target(heroId, tier, now)
	local odds = Odds.heroOdds(tier, "Event", now)
	local pick = odds[heroId] / 2
	for other, chance in odds do
		if other < heroId then
			pick += chance
		end
	end
	return {
		NextNumber = function()
			return pick
		end,
	}
end
local data = save()
data.pity = 100
local pulled = Summoning.summon(data, 1, target(HERO, "Standard", DURING), "Standard", "Event", DURING)
check(pulled ~= nil and pulled[1].heroId == HERO and pulled[1].outcome == "Item", "he isn't pulled as a sealed item")
check(data.heroItems[HERO] ~= nil and data.heroItems[HERO].earned == 1, "he isn't in the bag")
check(data.pity == 101 and data.gems == 99900, "a recruit's pity or price moved")

data = save()
data.pity = Config.PITY_SUMMONS - 1
pulled = Summoning.summon(data, 1, Random.new(5), "Standard", "Event", DURING)
check(pulled ~= nil and pulled[1].pity and Heroes[pulled[1].heroId].rarity == "Mythic", "full pity isn't a Mythic")
check(data.pity == 0, "a Mythic doesn't empty pity")

for tier in TABLE do
	data = save()
	check(
		Summoning.summon(data, 10, Random.new(5), tier, "Event", START, "AsgardianRivals") == nil,
		`{tier}: a recruit sent to ASGARDIAN RIVALS is taken on this banner`
	)
	check(
		data.gems == 100000 and data.infinityGems == 100000 and data.pity == 0,
		`{tier}: a recruit sent too late cost something`
	)
	check(
		Summoning.summon(data, 10, Random.new(5), tier, "Event", START, "EmperorGod") ~= nil,
		`{tier}: a recruit sent to this banner is refused`
	)
	data = save()
	check(Summoning.summon(data, 10, Random.new(5), tier, "Event", FINISH) == nil, `{tier}: recruits after the end`)
	check(data.gems == 100000 and data.infinityGems == 100000, `{tier}: a refused recruit cost something`)
	check(Summoning.summon(data, 10, Random.new(5), tier, "Event", FINISH - 1) ~= nil, `{tier}: ends too early`)
end

local report = table.concat(lines, "\n")
if #problems > 0 then
	return `{#problems} of {checks} checks failed: {table.concat(problems, "; ")}\n{report}`
end
return `OK: {checks} checks\n{report}`
