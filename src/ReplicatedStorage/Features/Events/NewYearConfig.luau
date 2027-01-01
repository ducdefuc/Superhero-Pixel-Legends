--!strict
-- The New Year event (docs/NEW_YEAR_EVENT.md): FIREWORKS to shoot into the sky, each with a reward, and the LIMITED
-- skins it sells (EventOffers.NEW_YEAR). The server rolls and gives everything (Server/Events/NewYearProgress); the
-- event's window shows it (Client/NewYear). It only works while the event runs.
--
-- The owner's (2026-12-31): 30 fireworks on the first visit, then one every 10 seconds online, more for Robux; every Mythic
-- hero as a very lucky reward, the New Year skins as a nearly impossible one, the event's own hero and his skin at 1 in
-- 2,000,000 each, else the reward the player picked (gems, ore or emblem tokens). Every other number is Claude's
-- proposal.
local EventClock = require(script.Parent.EventClock)

export type RewardId = "gems" | "ore" | "emblemTokens"

-- How big a normal firework's reward is: `times` the reward's amount, with this chance among the normal ones.
export type Size = { name: string, times: number, chance: number }

-- What a lucky firework can hold: the event's hero, his skin, another of the event's skins, or a Mythic hero.
export type Lucky = "Hero" | "HeroSkin" | "Skin" | "Mythic"

export type Pack = { id: string, fireworks: number, price: number, productId: number, tag: string? }

local NewYearConfig = {}

NewYearConfig.EVENT = "NewYear"
-- Fireworks belong to one run of the event. Raise this when it comes back, and everyone gets their first ones again.
NewYearConfig.RUN = 1

-- Fireworks on the first visit; then one every EVERY seconds in the game (none while away: the owner's), until FULL are
-- waiting (an hour's). Bought ones come on top of that, and are only used once the free ones are gone.
NewYearConfig.START = 30
NewYearConfig.EVERY = 10
NewYearConfig.FULL = 360

-- How many go up with one tap.
NewYearConfig.SHOTS = { 1, 10, 50 } :: { number }

-- The event's own limited hero and his skin, which LIMITED HERO sells together (EventOffers).
NewYearConfig.HERO = "HappyHogan"
NewYearConfig.HERO_SKIN = "HappyHoganNewYear"

-- For each firework, always on the screen under PRIZES. A Mythic is any of them, a skin any of the event's but the
-- event hero's, which has a chance of its own.
NewYearConfig.HERO_CHANCE = 1 / 2_000_000
NewYearConfig.HERO_SKIN_CHANCE = 1 / 2_000_000
NewYearConfig.SKIN_CHANCE = 1 / 1_000_000
NewYearConfig.MYTHIC_CHANCE = 1 / 10_000
-- The rest of them. The chances add up to 1.
NewYearConfig.SIZES = {
	{ name = "NORMAL", times = 1, chance = 0.8 },
	{ name = "BIG", times = 3, chance = 0.17 },
	{ name = "GIANT", times = 10, chance = 0.03 },
} :: { Size }

-- What a normal firework pays of the reward the player picked. At 360 fireworks an hour each is a good deal less than
-- its best farm pays (Infinite for gems, Story for ore and emblem tokens), and comes on top of it.
NewYearConfig.REWARDS = { "gems", "ore", "emblemTokens" } :: { RewardId }
NewYearConfig.AMOUNT = { gems = 50, ore = 2, emblemTokens = 1 } :: { [RewardId]: number }
NewYearConfig.NAME = { gems = "GEMS", ore = "ORE", emblemTokens = "EMBLEM TOKENS" } :: { [RewardId]: string }

-- The chance that a firework holds one of the lucky ones; SIZES share the rest.
NewYearConfig.LUCKY_CHANCE = NewYearConfig.HERO_CHANCE
	+ NewYearConfig.HERO_SKIN_CHANCE
	+ NewYearConfig.SKIN_CHANCE
	+ NewYearConfig.MYTHIC_CHANCE

-- For Robux: developer products, on Roblox since 2026-12-31 (the owner's yes to the prices). 0 would be one that isn't
-- there yet, and the screen says so. A firework can hold a random hero or
-- skin, so to Roblox a pack is a paid random item: it isn't sold where those are restricted, and the odds are shown.
NewYearConfig.PACKS = {
	{ id = "Fireworks100", fireworks = 100, price = 19, productId = 3757183140 },
	{ id = "Fireworks500", fireworks = 500, price = 79, productId = 3757183169, tag = "POPULAR" },
	{ id = "Fireworks1500", fireworks = 1500, price = 199, productId = 3757183190 },
	{ id = "Fireworks5000", fireworks = 5000, price = 499, productId = 3757183218, tag = "BEST VALUE" },
} :: { Pack }
-- Infinity Gems for each Robux of a pack that was paid for after the event ended (like DoomTokens).
NewYearConfig.LATE_INFINITY_GEMS = 11
-- Infinity Gems for each bought firework still there when the event ends.
NewYearConfig.LEFT_INFINITY_GEMS = 1

local rewards: { [string]: RewardId } = {}
for _, id in NewYearConfig.REWARDS do
	rewards[id] = id
end

-- The reward with this id (anything), or nil.
function NewYearConfig.reward(id: unknown): RewardId?
	return if typeof(id) == "string" then rewards[id] else nil
end

-- The pack with this id (anything), or nil.
function NewYearConfig.pack(id: unknown): Pack?
	for _, pack in NewYearConfig.PACKS do
		if pack.id == id then
			return pack
		end
	end
	return nil
end

-- The pack a developer product sells, or nil.
function NewYearConfig.product(productId: number): Pack?
	if productId ~= 0 then
		for _, pack in NewYearConfig.PACKS do
			if pack.productId == productId then
				return pack
			end
		end
	end
	return nil
end

-- What a firework holds if `pick` (0 to 1) falls on a lucky one, else nil.
function NewYearConfig.luckyAt(pick: number): Lucky?
	for _, lucky in
		{
			{ "Hero", NewYearConfig.HERO_CHANCE },
			{ "HeroSkin", NewYearConfig.HERO_SKIN_CHANCE },
			{ "Skin", NewYearConfig.SKIN_CHANCE },
			{ "Mythic", NewYearConfig.MYTHIC_CHANCE },
		} :: { { any } }
	do
		pick -= lucky[2]
		if pick < 0 then
			return lucky[1]
		end
	end
	return nil
end

-- The free fireworks waiting at `now`, and since when the next one counts, from `free` at `at`.
function NewYearConfig.refill(free: number, at: number, now: number): (number, number)
	if free >= NewYearConfig.FULL then
		return free, now
	end
	-- Two servers' clocks can be a moment apart.
	local gained = math.max(0, (now - at) // NewYearConfig.EVERY)
	if free + gained >= NewYearConfig.FULL then
		return NewYearConfig.FULL, now
	end
	return free + gained, at + gained * NewYearConfig.EVERY
end

-- The size `pick` (0 to 1) falls on.
function NewYearConfig.sizeAt(pick: number): number
	for index, size in NewYearConfig.SIZES do
		pick -= size.chance
		if pick < 0 then
			return index
		end
	end
	return 1
end

function NewYearConfig.on(now: number?): boolean
	return EventClock.on(NewYearConfig.EVENT, now)
end

function NewYearConfig.offReason(now: number?): string
	return if EventClock.started(NewYearConfig.EVENT, now) then "THE EVENT IS OVER" else "THE EVENT HASN'T STARTED"
end

-- Why this pack can't be sold, or nil if it can. `restricted`: paid random items are, for this player.
function NewYearConfig.refusal(pack: Pack, restricted: boolean, now: number?): string?
	if not NewYearConfig.on(now) then
		return NewYearConfig.offReason(now)
	elseif restricted then
		return "NOT AVAILABLE IN YOUR REGION"
	elseif pack.productId == 0 then
		return "THIS PACK ISN'T ON SALE YET"
	end
	return nil
end

return NewYearConfig
