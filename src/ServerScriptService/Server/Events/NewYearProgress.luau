--!strict
-- The New Year event in a player's save (docs/NEW_YEAR_EVENT.md): the fireworks waiting, the reward picked, and what
-- each firework gives, worked out on plain save data. The numbers are in NewYearConfig. NewYearService asks for the
-- shots, ShopService for the packs. (Progress and Summoning use or need this module's callers, so what gives a skin or
-- a hero comes in as functions.)
local Features = game:GetService("ReplicatedStorage").Features
local EventOffers = require(Features.Shop.EventOffers)
local NewYearConfig = require(Features.Events.NewYearConfig)
local PlayerDataTypes = require(Features.PlayerData.PlayerDataTypes)
local SummonTypes = require(Features.Summon.SummonTypes)
local GemFlow = require(script.Parent.Parent.Analytics.GemFlow)

type SaveData = PlayerDataTypes.SaveData
type NewYearSave = PlayerDataTypes.NewYearSave
type NewYearView = PlayerDataTypes.NewYearView

export type Give = {
	skin: (data: SaveData, skinId: string) -> (),
	mythic: (data: SaveData, rng: Random, now: number) -> SummonTypes.SummonResult?,
	-- One sealed copy of the limited hero.
	hero: (data: SaveData, heroId: string) -> (),
}

-- What a tap's fireworks gave: the size of each (NewYearConfig.SIZES), in the order they go up, how much of `reward` in
-- all, and the special ones by their place in that order (the event's hero is a `hero` too, whose outcome is "Item").
export type Shot = {
	sizes: { number },
	reward: NewYearConfig.RewardId,
	amount: number,
	specials: { { index: number, skin: string?, hero: SummonTypes.SummonResult? } },
}

local NewYearProgress = {}

function NewYearProgress.newSave(): NewYearSave
	return { run = 0, free = 0, bought = 0, at = 0, reward = "gems", shot = 0 }
end

local function whole(value: unknown): number
	-- 2^53: past it a number isn't exact any more. NaN fails the first test.
	return if typeof(value) == "number" and value >= 0 and value < 2 ^ 53 then math.floor(value) else 0
end

-- A save's event part (anything), filled in and cleaned.
function NewYearProgress.normalize(raw: unknown): NewYearSave
	local loose = (if typeof(raw) == "table" then raw else {}) :: { [string]: any }
	return {
		run = whole(loose.run),
		free = math.min(whole(loose.free), NewYearConfig.FULL),
		bought = whole(loose.bought),
		at = whole(loose.at),
		reward = NewYearConfig.reward(loose.reward) or "gems",
		shot = whole(loose.shot),
	}
end

-- While the event runs: the free fireworks up to `now`. Once it's over: the bought ones left become Infinity Gems, so
-- nobody loses what they paid for. Returns those gems.
function NewYearProgress.refresh(data: SaveData, now: number): number
	local save = data.newYear
	if NewYearConfig.on(now) and save.run == NewYearConfig.RUN then
		save.free, save.at = NewYearConfig.refill(save.free, save.at, now)
	elseif save.bought > 0 and not NewYearConfig.on(now) then
		local gems = save.bought * NewYearConfig.LEFT_INFINITY_GEMS
		save.bought = 0
		data.infinityGems += gems
		GemFlow.note(data, "Infinity Gems", gems, "Purchase")
		return gems
	end
	return 0
end

-- The first visit: the first fireworks, and the clock starts. Returns whether it was.
function NewYearProgress.enter(data: SaveData, now: number): boolean
	local save = data.newYear
	if not NewYearConfig.on(now) or save.run == NewYearConfig.RUN then
		return false
	end
	-- Fireworks bought before it (or given by the team) stay.
	save.run = NewYearConfig.RUN
	save.free = NewYearConfig.START
	save.at = math.floor(now)
	save.shot = 0
	return true
end

-- A player joins: the clock starts again from now, so the time away gives none (the owner's). Before anything refreshes
-- the save. What was earned in the game was counted as they left (NewYearService).
function NewYearProgress.join(data: SaveData, now: number)
	data.newYear.at = math.floor(now)
end

-- Picks what the fireworks pay (`id`: anything a client sent).
function NewYearProgress.pick(data: SaveData, id: unknown): boolean
	local reward = NewYearConfig.reward(id)
	if reward == nil then
		return false
	end
	data.newYear.reward = reward
	return true
end

-- Shoots `count` fireworks (anything a client sent; one of NewYearConfig.SHOTS), or what there is of them, and gives
-- what they pay. Nil and why not if there are none.
function NewYearProgress.shoot(data: SaveData, count: unknown, rng: Random, now: number, give: Give): (Shot?, string)
	if typeof(count) ~= "number" or not table.find(NewYearConfig.SHOTS, count) then
		return nil, "THAT CAN'T BE SHOT"
	elseif not NewYearConfig.on(now) then
		return nil, NewYearConfig.offReason(now)
	end
	NewYearProgress.enter(data, now)
	NewYearProgress.refresh(data, now)
	local save = data.newYear
	local shots = math.min(count, save.free + save.bought)
	if shots < 1 then
		return nil, "NO FIREWORKS LEFT"
	end
	local free = math.min(shots, save.free)
	save.free -= free
	save.bought -= shots - free
	save.shot += shots

	-- The skins any skin can be. The event hero's has a chance of its own.
	local skins: { string } = {}
	for _, offer in EventOffers.inTab(EventOffers.NEW_YEAR_TAB, now) do
		if offer.skin and offer.skin ~= NewYearConfig.HERO_SKIN then
			table.insert(skins, offer.skin)
		end
	end
	local reward = save.reward
	local shot: Shot = { sizes = {}, reward = reward, amount = 0, specials = {} }
	for index = 1, shots do
		local lucky = NewYearConfig.luckyAt(rng:NextNumber())
		local size = NewYearConfig.sizeAt(rng:NextNumber())
		if lucky == "Hero" then
			give.hero(data, NewYearConfig.HERO)
			table.insert(shot.specials, {
				index = index,
				hero = { heroId = NewYearConfig.HERO, outcome = "Item", grade = 0, pity = false },
			})
			size = #NewYearConfig.SIZES
		elseif lucky == "HeroSkin" or lucky == "Skin" then
			local skin = if lucky == "Skin" then skins[rng:NextInteger(1, #skins)] else NewYearConfig.HERO_SKIN
			give.skin(data, skin)
			table.insert(shot.specials, { index = index, skin = skin })
			size = #NewYearConfig.SIZES
		elseif lucky == "Mythic" then
			local hero = give.mythic(data, rng, now)
			if hero then
				table.insert(shot.specials, { index = index, hero = hero })
			end
			size = #NewYearConfig.SIZES
		else
			shot.amount += NewYearConfig.AMOUNT[reward] * NewYearConfig.SIZES[size].times
		end
		table.insert(shot.sizes, size)
	end
	if reward == "gems" then
		data.gems += shot.amount
		GemFlow.note(data, "Gems", shot.amount, "Event")
	elseif reward == "ore" then
		data.ore += shot.amount
	else
		data.emblemTokens += shot.amount
	end
	return shot, ""
end

-- Fireworks on top of the free ones: a pack's, or the team's gift.
function NewYearProgress.add(data: SaveData, fireworks: number)
	data.newYear.bought += fireworks
end

-- A pack bought with Robux. Returns its fireworks and the Infinity Gems that come instead once the event is over.
function NewYearProgress.bought(data: SaveData, pack: NewYearConfig.Pack, now: number): (number, number)
	if not NewYearConfig.on(now) then
		local gems = pack.price * NewYearConfig.LATE_INFINITY_GEMS
		data.infinityGems += gems
		GemFlow.note(data, "Infinity Gems", gems, "Purchase")
		return 0, gems
	end
	NewYearProgress.add(data, pack.fireworks)
	return pack.fireworks, 0
end

-- What the event's window shows, or nil while it's off.
function NewYearProgress.view(data: SaveData, now: number): NewYearView?
	NewYearProgress.refresh(data, now)
	if not NewYearConfig.on(now) then
		return nil
	end
	local save = data.newYear
	local entered = save.run == NewYearConfig.RUN
	return {
		entered = entered,
		free = if entered then save.free else NewYearConfig.START,
		bought = save.bought,
		at = if entered then save.at else now,
		reward = save.reward,
	}
end

return NewYearProgress
