--!strict
-- Where a save's gems and Infinity Gems come from and go to, for the Economy page (docs/ANALYTICS.md). Whatever changes
-- them says so here with the place's name (AnalyticsConfig.FLOWS), and PlayerAnalytics takes the sums every minute. A
-- change nobody named comes out as "Other", so the totals are right even then. It only counts: nothing in the game
-- depends on it, and a save that's let go takes its counts with it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnalyticsConfig = require(ReplicatedStorage.Features.Analytics.AnalyticsConfig)

export type Currency = "Gems" | "Infinity Gems"
export type Flow = {
	currency: Currency,
	place: string,
	-- What came in, or what went out as a negative number, and the balance after it.
	amount: number,
	balance: number,
}
type Purse = { gems: number, infinityGems: number }
type Count = {
	-- The balance when it was last taken.
	from: number,
	came: { [string]: number },
	went: { [string]: number },
}

local GemFlow = {}

local counts: { [Purse]: { [Currency]: Count } } = setmetatable({}, { __mode = "k" }) :: any

local FIELDS: { [Currency]: string } = { Gems = "gems", ["Infinity Gems"] = "infinityGems" }

local function balanceOf(data: Purse, currency: Currency): number
	return (data :: any)[FIELDS[currency]] or 0
end

-- Starts counting for a save, from what it holds now.
function GemFlow.watch(data: Purse)
	counts[data] = {
		Gems = { from = data.gems, came = {}, went = {} },
		["Infinity Gems"] = { from = data.infinityGems, came = {}, went = {} },
	}
end

-- `amount` gems came from `place`, or went there if it's negative. Nothing on a save that isn't watched.
function GemFlow.note(data: Purse, currency: Currency, amount: number, place: string)
	local watched = counts[data]
	if watched == nil or amount == 0 then
		return
	end
	local count = watched[currency]
	local side = if amount > 0 then count.came else count.went
	side[place] = (side[place] or 0) + amount
end

-- Everything since the last time, each place once a direction, and starts again. The balances run on from the one
-- before, so the last is what the save holds.
function GemFlow.take(data: Purse): { Flow }
	local watched = counts[data]
	local flows: { Flow } = {}
	if watched == nil then
		return flows
	end
	for _, currency: Currency in { "Gems", "Infinity Gems" } :: { Currency } do
		local count = watched[currency]
		local balance, now = count.from, balanceOf(data, currency)
		local function add(place: string, amount: number)
			balance += amount
			table.insert(flows, { currency = currency, place = place, amount = amount, balance = balance })
		end
		for place, amount in count.came do
			add(place, amount)
		end
		for place, amount in count.went do
			add(place, amount)
		end
		if now ~= balance then
			add(AnalyticsConfig.OTHER, now - balance)
		end
		count.from = now
		count.came, count.went = {}, {}
	end
	return flows
end

return GemFlow
