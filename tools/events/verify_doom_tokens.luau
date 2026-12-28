-- Doom Tokens (docs/EMPEROR_GOD.md, batch EG8). Run on a Studio playtest's Server. Works on pretend saves with a
-- pretend clock and moves the event's dates while it runs, so no save is touched: the numbers, the day's quests,
-- the paid wins and their cap, the TOKEN SHOP's limits, the crystals' odds, and a player who does everything for
-- 14 days against one who misses a day.
local replicated = game:GetService("ReplicatedStorage")
local server = game:GetService("ServerScriptService").Server
local DoomTokens = require(replicated.Features.Events.DoomTokens)
local LimitedEvents = require(replicated.Features.Events.LimitedEvents)
local EventOffers = require(replicated.Features.Shop.EventOffers)
local ShopConfig = require(replicated.Features.Shop.ShopConfig)
local RewardsConfig = require(replicated.Features.Rewards.RewardsConfig)
local RaidsDefinitions = require(replicated.Features.Raids.RaidsDefinitions)
local Progress = require(server.PlayerData.Progress)
local RewardsProgress = require(server.Rewards.RewardsProgress)
local RaidsProgress = require(server.Raids.RaidsProgress)
local DoomProgress = require(server.Events.DoomProgress)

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

local DAY = RewardsConfig.DAY_SECONDS
local window = LimitedEvents[DoomTokens.EVENT]
local realStart, realEnd = window.startsAt, window.endsAt
local days = math.round((realEnd - realStart) / DAY)
-- A made-up run of the event, from a day's first second.
local START = 20000 * DAY
window.startsAt, window.endsAt = START, START + 14 * DAY
local BEFORE, AFTER = START - 10, START + 14 * DAY + 10

local giveSkin = Progress.giveSkinItem
local function newSave()
	local data = Progress.template()
	Progress.normalize(data)
	return data
end
local function item(id)
	return DoomTokens.item(id)
end

local ok, why = pcall(function()
	-- The numbers.
	local chances, ids = 0, {}
	for _, crystal in DoomTokens.CRYSTALS do
		chances += crystal.chance
		check(crystal.chance > 0 and not ids[crystal.id], `{crystal.id} has a chance and its own id`)
		ids[crystal.id] = true
		check(next(crystal.prize) ~= nil, `{crystal.id} holds something`)
	end
	check(math.abs(chances - 1) < 1e-9, `the crystals' chances add up to {chances}`)
	equal(DoomTokens.CRYSTALS[1].prize.skin, DoomTokens.SKIN, "the first crystal prize is the skin")
	check(DoomTokens.CRYSTALS[1].chance <= 0.0001, "the skin's odds are extremely bad")
	equal(DoomTokens.percent(0.00005), "0.005%", "the skin's odds as text")
	equal(DoomTokens.percent(0.21), "21%", "a round chance as text")
	equal(DoomTokens.percent(0.00995), "0.995%", "a small chance as text")
	equal(DoomTokens.percent(0.2), "20%", "a chance that ends in 0 as text")
	equal(days, 14, "the event's days in LimitedEvents")
	local most, skin = DoomTokens.dayMost(), item("Skin")
	check(skin.cost > (days - 1) * most, "missing a day leaves the skin out of reach")
	check(skin.cost <= days * most, "every day of the event is enough for the skin")
	local best = math.huge
	for _, pack in DoomTokens.PACKS do
		best = math.min(best, pack.price / pack.tokens)
	end
	check(
		best * skin.cost > 2 * EventOffers.get("EmperorGodSkin").price,
		"tokens for the skin cost over twice the skin"
	)
	for index = 2, #DoomTokens.PACKS do
		local small, big = DoomTokens.PACKS[index - 1], DoomTokens.PACKS[index]
		check(big.price / big.tokens < small.price / small.tokens, `{big.id} is a better deal than {small.id}`)
	end
	-- The owner's prices and the products they're sold as on Roblox.
	local products = {
		TokenPouch = { 49, 3751895332 },
		TokenSack = { 249, 3751895377 },
		TokenChest = { 499, 3751895381 },
		TokenVault = { 999, 3751895384 },
	}
	equal(#DoomTokens.PACKS, 4, "the packs")
	for _, pack in DoomTokens.PACKS do
		equal(pack.price, products[pack.id][1], `{pack.id}'s price`)
		equal(pack.productId, products[pack.id][2], `{pack.id}'s product`)
		equal(DoomTokens.product(pack.productId), pack, `what {pack.id}'s product sells`)
	end
	local stats = { [DoomTokens.FIGHTS] = true }
	for _, stat in RewardsConfig.STATS do
		stats[stat] = true
	end
	local seen = {}
	for day = 20000, 20035 do
		local quests, total, once = DoomTokens.questsForDay(day), DoomTokens.QUEST_BONUS, {}
		equal(#quests, 5, `day {day}'s quests`)
		for _, quest in quests do
			total += quest.tokens
			check(not once[quest.stat], `day {day} counts {quest.stat} once`)
			once[quest.stat] = true
			seen[quest.id] = true
			check(stats[quest.stat], `{quest.id} counts something the game counts`)
		end
		equal(total, DoomTokens.QUEST_DAY, `day {day} pays`)
	end
	for id in DoomTokens.questById do
		check(seen[id], `the quest {id} comes up`)
	end

	-- Outside the event nothing is earned, spent or shown.
	for _, now in { BEFORE, AFTER } do
		local data = newSave()
		data.doom.tokens = 100000
		RewardsProgress.track(data, "waves", 500, now)
		equal(DoomProgress.fought(data, true, 3, now), 0, "a win outside the event pays")
		equal((DoomProgress.claim(data, nil, now)), nil, "a claim outside the event")
		equal((DoomProgress.buy(data, "Gems", now, giveSkin)), nil, "the shop outside the event")
		equal((DoomProgress.open(data, 1, Random.new(1), now, giveSkin)), nil, "a crystal outside the event")
		equal(DoomProgress.view(data, now), nil, "the view outside the event")
		equal(data.gems, 0, "gems outside the event")
	end

	-- Quests: counted by the game's own counters, claimed once, the bonus after the fifth.
	local data = newSave()
	local now = START + 100
	local quests = DoomTokens.questsForDay(RewardsConfig.dayOf(now))
	equal((DoomProgress.claim(data, nil, now)), nil, "a claim with nothing done")
	for index, quest in quests do
		if quest.stat == DoomTokens.FIGHTS then
			DoomProgress.fought(data, false, 1, now)
			DoomProgress.fought(data, false, 1, now)
			equal((DoomProgress.claim(data, quest.id, now)), nil, "two of three fights")
			DoomProgress.fought(data, false, 1, now)
			equal(data.doom.tokens, 0, "lost fights pay no tokens")
		else
			RewardsProgress.track(data, quest.stat, quest.goal - 1, now)
			equal((DoomProgress.claim(data, quest.id, now)), nil, `{quest.id} one short`)
			RewardsProgress.track(data, quest.stat, 5, now)
		end
		local before = data.doom.tokens
		local got = DoomProgress.claim(data, quest.id, now)
		local bonus = if index == #quests then DoomTokens.QUEST_BONUS else 0
		equal(got, quest.tokens + bonus, `{quest.id} pays`)
		equal(data.doom.tokens - before, quest.tokens + bonus, `{quest.id} reaches the save`)
		equal((DoomProgress.claim(data, quest.id, now)), nil, `{quest.id} a second time`)
	end
	equal(data.doom.tokens, DoomTokens.QUEST_DAY, "a day of quests")
	equal((DoomProgress.claim(data, "nope", now)), nil, "a quest that isn't there")
	-- Another day's quest can't be claimed.
	local today = {}
	for _, quest in quests do
		today[quest.id] = true
	end
	for id in DoomTokens.questById do
		if not today[id] then
			data.doom.progress[id] = 1e6
			equal((DoomProgress.claim(data, id, now)), nil, `{id}, not today's`)
		end
	end
	-- What was finished but not claimed is paid as the day turns.
	data = newSave()
	for _, quest in quests do
		if quest.stat == DoomTokens.FIGHTS then
			for _ = 1, quest.goal do
				DoomProgress.fought(data, false, 1, now)
			end
		else
			RewardsProgress.track(data, quest.stat, quest.goal, now)
		end
	end
	equal(data.doom.tokens, 0, "nothing is paid before the claim")
	equal(DoomProgress.view(data, now).claimable, 5, "five quests to claim")
	local view = DoomProgress.view(data, now + DAY)
	equal(view.tokens, DoomTokens.QUEST_DAY, "unclaimed quests are paid the next day")
	equal(view.claimable, 0, "a new day starts at nothing")
	DoomProgress.refresh(data, now + DAY)
	equal(data.doom.tokens, DoomTokens.QUEST_DAY, "they're paid once")

	-- Wins: by difficulty, up to the day's cap.
	for index, want in { 10, 20, 30, 10 } do
		data = newSave()
		equal(DoomProgress.fought(data, true, index, now), want, `a win on difficulty {index}`)
		local paid = want
		for _ = 1, 400 do
			paid += DoomProgress.fought(data, true, index, now)
		end
		equal(paid, DoomTokens.WIN_CAP, `the day's cap on difficulty {index}`)
		equal(data.doom.tokens, DoomTokens.WIN_CAP, `the cap in the save on difficulty {index}`)
		equal(DoomProgress.fought(data, true, index, now + DAY), want, "the next day pays again")
	end
	-- The fight's own settling.
	local boss, raid = RaidsDefinitions.byId.EmperorGodBoss, RaidsDefinitions.BOSSES[1]
	window.startsAt, window.endsAt = os.time() - 5 * DAY, os.time() + 5 * DAY
	data = newSave()
	local function finish(against, difficulty, won)
		local run = { boss = against, difficulty = difficulty, squad = {}, settled = false }
		return RaidsProgress.finish(data, run, won, 30, 0, Random.new(7))
	end
	equal(finish(boss, 3, true).doomTokens, 30, "a Nightmare win's result")
	equal(data.doom.tokens, 30, "a Nightmare win in the save")
	equal(finish(boss, 3, false).doomTokens, 0, "a loss's result")
	equal(finish(raid, 3, true).doomTokens, 0, "a raid's result")
	equal(data.doom.tokens, 30, "losses and raids pay none")
	equal(data.doom.progress.fights, 2, "both fights against him count for the quest, the raid doesn't")
	check(Progress.view(data).doom ~= nil, "the player's view has the event's part")
	window.startsAt, window.endsAt = START, START + 14 * DAY

	-- The TOKEN SHOP.
	for _, entry in DoomTokens.SHOP do
		data = newSave()
		data.doom.run = DoomTokens.RUN
		data.doom.tokens = entry.cost - 1
		equal((DoomProgress.buy(data, entry.id, now, giveSkin)), nil, `{entry.id} one token short`)
		equal(data.doom.tokens, entry.cost - 1, `{entry.id} refused takes nothing`)
		-- The skin has no limit: three, and two more where the others are sold out.
		local endless = entry.limit == nil
		equal(endless, entry.id == "Skin", `{entry.id} without a limit`)
		local most = entry.limit or 3
		data.doom.tokens = entry.cost * (most + 3)
		for time = 1, most do
			check(DoomProgress.buy(data, entry.id, now, giveSkin) ~= nil, `{entry.id}, buy {time}`)
		end
		equal(data.doom.tokens, entry.cost * 3, `{entry.id} costs`)
		equal(DoomProgress.buy(data, entry.id, now, giveSkin) ~= nil, endless, `{entry.id} over its limit`)
		equal(data.doom.tokens, entry.cost * (if endless then 2 else 3), `{entry.id}'s tokens over its limit`)
		local tomorrow = DoomProgress.buy(data, entry.id, now + DAY, giveSkin)
		equal(tomorrow ~= nil, entry.daily or endless, `{entry.id} is back tomorrow`)
		local times = most + (if endless then 2 elseif entry.daily then 1 else 0)
		equal(data.gems, (entry.prize.gems or 0) * times, `{entry.id}'s gems`)
		equal(data.ore, (entry.prize.ore or 0) * times, `{entry.id}'s ore`)
		equal(data.luckyRecruits, (entry.prize.luckyRecruits or 0) * times, `{entry.id}'s Lucky Recruits`)
		equal(data.arenaTickets, (entry.prize.arenaTickets or 0) * times, `{entry.id}'s Arena Tickets`)
		equal(data.eggs, (entry.prize.eggs or 0) * times, `{entry.id}'s eggs`)
		equal(data.emblemTokens, (entry.prize.emblemTokens or 0) * times, `{entry.id}'s emblem tokens`)
		equal(data.mythicTokens, (entry.prize.mythicTokens or 0) * times, `{entry.id}'s Mythic tokens`)
		equal(data.skinItems[DoomTokens.SKIN], if entry.prize.skin then times else nil, `{entry.id}'s sealed skin`)
		equal(next(data.skins), nil, `{entry.id} used by itself`)
	end
	-- Someone who has the skin can still buy copies, to trade.
	data = newSave()
	Progress.giveSkin(data, DoomTokens.SKIN)
	DoomProgress.refresh(data, now)
	data.doom.tokens = 1e6
	check(DoomProgress.buy(data, "Skin", now, giveSkin) ~= nil, "the skin for someone who has it")
	equal(data.skinItems[DoomTokens.SKIN], 1, "their copy")
	check(DoomProgress.buy(data, "Skin", now, giveSkin) ~= nil, "a second one from the TOKEN SHOP")
	equal(data.skinItems[DoomTokens.SKIN], 2, "their copies")
	for _, bad in { "nope", 5, {}, true } do
		equal((DoomProgress.buy(data, bad, now, giveSkin)), nil, `buying {typeof(bad)} junk`)
	end

	-- What's a random hero or pet for bought tokens, and so isn't sold where paid random items are restricted.
	for _, entry in DoomTokens.SHOP do
		equal(
			DoomTokens.paidRandom(entry.id),
			entry.id == "Lucky" or entry.id == "Egg",
			`{entry.id} as a paid random item`
		)
	end
	for _, bad in { "nope", 5, {}, true } do
		equal(DoomTokens.paidRandom(bad), false, `{typeof(bad)} junk as a paid random item`)
	end
	-- The item isn't a cheaper way to an INFINITY recruit than Infinity Gems are, whatever the packs.
	local gemPrice = math.huge
	for _, pack in ShopConfig.PACKS do
		gemPrice = math.min(gemPrice, pack.price / pack.gems)
	end
	check(best * item("Lucky").cost > gemPrice * ShopConfig.INFINITY_RECRUIT_COST, "Doom Tokens undercut Infinity Gems")

	-- Crystals.
	data = newSave()
	DoomProgress.refresh(data, now)
	data.doom.tokens = 1999
	equal((DoomProgress.open(data, 10, Random.new(1), now, giveSkin)), nil, "ten crystals one token short")
	for _, bad in { 0, -1, 1.5, 2, 11, 1e9, 0 / 0, math.huge, "1", true } do
		equal((DoomProgress.open(data, bad, Random.new(1), now, giveSkin)), nil, `opening {tostring(bad)}`)
	end
	equal(data.doom.tokens, 1999, "refused crystals take nothing")
	local rng = Random.new(20261225)
	data.doom.tokens = 200 * 11
	equal(#DoomProgress.open(data, 1, rng, now, giveSkin), 1, "one crystal")
	equal(#DoomProgress.open(data, 10, rng, now, giveSkin), 10, "ten crystals")
	equal(data.doom.tokens, 0, "eleven crystals cost")
	equal(data.doom.opened, 11, "eleven crystals are counted")
	-- What's shown is what reaches the save.
	data = newSave()
	DoomProgress.refresh(data, now)
	data.doom.tokens = 200 * 10 * 200
	local want =
		{ gems = 0, ore = 0, eggs = 0, luckyRecruits = 0, arenaTickets = 0, emblemTokens = 0, mythicTokens = 0 }
	for _ = 1, 200 do
		for _, got in DoomProgress.open(data, 10, rng, now, giveSkin) do
			local prize = DoomTokens.CRYSTALS[got.index].prize
			for key in want do
				want[key] += prize[key] or 0
			end
		end
	end
	for key, amount in want do
		equal(data[key], amount, `2,000 crystals' {key}`)
	end
	-- The skin: every one is a copy.
	local first = {
		NextNumber = function()
			return 0
		end,
	}
	data = newSave()
	DoomProgress.refresh(data, now)
	data.doom.tokens = 2000
	local pulls = DoomProgress.open(data, 10, first, now, giveSkin)
	equal(pulls[1].index, 1, "the skin from a crystal")
	equal(data.skinItems[DoomTokens.SKIN], 10, "ten of them in the BAG")
	equal(data.mythicTokens, 0, "Mythic tokens in their place")
	-- The odds over four million rolls.
	local counts, rolls = table.create(#DoomTokens.CRYSTALS, 0), 4e6
	for roll = 1, rolls do
		counts[DoomTokens.crystalAt(rng:NextNumber())] += 1
		if roll % 500000 == 0 then
			task.wait()
		end
	end
	for index, crystal in DoomTokens.CRYSTALS do
		local expected = crystal.chance * rolls
		local spread = 5 * math.sqrt(expected * (1 - crystal.chance))
		check(
			math.abs(counts[index] - expected) <= spread,
			`{crystal.id} came {counts[index]} times in {rolls}, not about {expected}`
		)
	end
	equal(DoomTokens.crystalAt(0), 1, "the lowest roll")
	equal(DoomTokens.crystalAt(0.9999999999), #DoomTokens.CRYSTALS, "the highest roll")

	-- 14 days of everything buys the skin on the last day only; with one day missed it doesn't.
	local function play(missed)
		local save, bought = newSave(), nil
		for day = 0, 13 do
			if day ~= missed then
				local time = START + day * DAY + 3600
				for _, quest in DoomTokens.questsForDay(RewardsConfig.dayOf(time)) do
					if quest.stat ~= DoomTokens.FIGHTS then
						RewardsProgress.track(save, quest.stat, quest.goal, time)
					end
				end
				for _ = 1, 80 do
					DoomProgress.fought(save, true, 3, time)
				end
				DoomProgress.claim(save, nil, time)
				if not bought and DoomProgress.buy(save, "Skin", time, giveSkin) then
					bought = day + 1
				end
			end
		end
		return bought, save.doom.tokens
	end
	local on, left = play(nil)
	equal(on, 14, "the day the skin is earned")
	equal(left, 2000, "tokens left then")
	for missed = 0, 13 do
		equal((play(missed)), nil, `the skin with day {missed + 1} missed`)
	end

	-- Saves: junk is cleaned, a new run starts from nothing, a good save stays.
	for _, junk in
		{
			5,
			"x",
			{},
			{ tokens = -5 },
			{ tokens = 0 / 0 },
			{ tokens = 1 / 0, progress = 3, bought = { Skin = "x", nope = 4 } },
		}
	do
		data = newSave()
		data.doom = junk
		Progress.normalize(data)
		local doom = data.doom
		check(doom.tokens == doom.tokens and doom.tokens >= 0 and doom.tokens < 1e15, "junk tokens are cleaned")
		check(typeof(doom.progress) == "table" and typeof(doom.claimed) == "table", "junk quests are cleaned")
		check(doom.bought.nope == nil and doom.bought.Skin == nil, "junk purchases are cleaned")
	end
	data = newSave()
	DoomProgress.refresh(data, now)
	data.doom.tokens, data.doom.won, data.doom.opened = 1234, 50, 7
	data.doom.bought.Mythic, data.doom.stock.Ore, data.doom.progress.waves = 3, 2, 55
	Progress.normalize(data)
	equal(data.doom.tokens, 1234, "tokens after a rejoin")
	equal(data.doom.bought.Mythic, 3, "purchases after a rejoin")
	equal(data.doom.stock.Ore, 2, "the day's purchases after a rejoin")
	equal(data.doom.progress.waves, 55, "quest progress after a rejoin")
	equal(data.doom.won, 50, "paid wins after a rejoin")
	data.doom.run = DoomTokens.RUN - 1
	DoomProgress.refresh(data, now)
	equal(data.doom.tokens, 0, "another run of the event starts from nothing")
	equal(next(data.doom.bought), nil, "with nothing bought")
	-- Something the shop no longer sells goes from the save, and today's eggs stay counted.
	data = newSave()
	DoomProgress.refresh(data, now)
	data.doom.stock.Gone, data.doom.stock.Egg = 5, 4
	Progress.normalize(data)
	equal(data.doom.stock.Gone, nil, "the stock of something that's gone")
	equal(data.doom.stock.Egg, 4, "the day's eggs after a rejoin")
	-- Two full rows of four with the way to the crystals (DoomPages.shopPage).
	local rows = { event = 1, daily = 0 }
	for _, entry in DoomTokens.SHOP do
		if not entry.prize.skin then
			rows[if entry.daily then "daily" else "event"] += 1
		end
	end
	equal(rows.event, 4, "the TOKEN SHOP's top row")
	equal(rows.daily, 4, "the TOKEN SHOP's bottom row")
	-- A save from before the event has no such field.
	data = newSave()
	data.doom = nil
	Progress.normalize(data)
	equal(data.doom.tokens, 0, "a save from before the event")
	-- Admin mode's throwaway save is another table: nothing is shared with the template.
	local one, two = newSave(), newSave()
	check(one.doom ~= two.doom and one.doom.bought ~= two.doom.bought, "two saves share nothing")
end)
window.startsAt, window.endsAt = realStart, realEnd
if not ok then
	table.insert(problems, `stopped: {why}`)
end
if #problems > 0 then
	return `FAILED {#problems} of {checks}:\n` .. table.concat(problems, "\n", 1, math.min(#problems, 25))
end
return `OK: {checks} Doom Token checks pass`
