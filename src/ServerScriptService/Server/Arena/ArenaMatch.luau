--!strict
-- Picks a player's three rivals (docs/ARENA.md). They're always other players: one for each tier by the power of
-- their DEFENSE team, those near the player's own points first. Where a tier has nobody, the nearest player in power
-- stands in, and with too few players around the list is shorter. Worked out on plain data, so the tests can try it
-- on made-up players.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local ArenaRules = require(ReplicatedStorage.Features.Arena.ArenaRules)
local ArenaTeams = require(ReplicatedStorage.Features.Arena.ArenaTeams)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local ArenaStore = require(script.Parent.ArenaStore)

type Tier = ArenaConfig.Tier
type ArenaRival = PlayerDataTypes.ArenaRival

export type Ask = {
	userId: number,
	season: number,
	points: number,
	-- The power rivals are measured against.
	power: number,
	-- Losses in a row.
	losses: number,
	-- Players who only come up when nobody else is left: fought lately, or on the list before.
	avoid: { [number]: boolean },
	random: Random,
	-- Players from some power on, up or down (ArenaStore.near), and a way to get their cards. Both may yield.
	near: (power: number, up: boolean) -> { ArenaStore.Near },
	cards: ({ number }) -> { [number]: ArenaTeams.Card },
}

local ArenaMatch = {}

-- How many cards are read at a time.
local BATCH = 5

-- The shares of the asker's power that count for a tier: from where it starts to where the next one does.
local function range(place: number, losses: number): (number, number)
	local low, high = ArenaRules.band(ArenaConfig.TIERS[place], losses)
	local following = ArenaConfig.TIERS[place + 1]
	if following and losses < ArenaConfig.LOSSES_FOR_HELP then
		high = ArenaConfig.RULES[following].low
	end
	return low, high
end

-- Up to three rivals, weakest first. May yield.
function ArenaMatch.pick(ask: Ask): { ArenaRival }
	local mine = math.max(ask.power, 1)
	local rivals: { ArenaRival } = {}
	-- Everyone seen so far with their share of the asker's power; the ones listed or without a team are out.
	local seen: { [number]: number } = {}
	local out: { [number]: boolean } = { [ask.userId] = true }
	local function look(share: number, up: boolean)
		for _, player in ask.near(mine * share, up) do
			seen[player.userId] = player.power / mine
		end
	end

	-- Lists the first of `ids` whose card is in the range, or in each batch the one nearest in points.
	local function list(ids: { number }, low: number, high: number): boolean
		for start = 1, math.min(#ids, ArenaConfig.CARDS_TRIED), BATCH do
			local some = table.move(ids, start, math.min(#ids, start + BATCH - 1), 1, {})
			local cards = ask.cards(some)
			local best: ArenaTeams.Card? = nil
			local bestPower, bestGap = 0, math.huge
			for _, userId in some do
				local card = cards[userId]
				if card == nil then
					out[userId] = true
					continue
				end
				-- The card can be newer than the ladder's power.
				local power = ArenaTeams.power(card.team)
				seen[userId] = power / mine
				-- A card from another season: they have 0 points in this one.
				local gap = math.abs((if card.season == ask.season then card.points else 0) - ask.points)
				if seen[userId] >= low and seen[userId] < high and gap < bestGap then
					best, bestPower, bestGap = card, power, gap
				end
			end
			if best then
				out[best.userId] = true
				table.insert(rivals, {
					userId = best.userId,
					name = best.name,
					power = bestPower,
					tier = ArenaRules.tierOf(bestPower, mine),
				})
				return true
			end
		end
		return false
	end

	local open: { number } = {}
	for place in ArenaConfig.TIERS do
		local low, high = range(place, ask.losses)
		local function fitting(): { number }
			local ids: { number } = {}
			for userId, share in seen do
				if share >= low and share < high and not out[userId] and not ask.avoid[userId] then
					table.insert(ids, userId)
				end
			end
			-- In an order of its own first: a table's is never the same twice.
			table.sort(ids)
			ask.random:Shuffle(ids)
			return ids
		end
		local ids = fitting()
		if #ids == 0 then
			-- What was read for the tiers before often holds this one too.
			look(ask.random:NextNumber(low, high), true)
			ids = fitting()
		end
		if not list(ids, low, high) then
			table.insert(open, place)
		end
	end

	-- Nobody there: the nearest who's left, fought lately last.
	if #open > 0 then
		look(ArenaConfig.RULES.Even.low, false)
	end
	for _, place in open do
		local low, high = range(place, ask.losses)
		local middle = (low + high) / 2
		local ids: { number } = {}
		for userId, share in seen do
			if share > 0 and share <= ArenaConfig.FARTHEST and not out[userId] then
				table.insert(ids, userId)
			end
		end
		table.sort(ids, function(a: number, b: number): boolean
			local lateA, lateB = ask.avoid[a] == true, ask.avoid[b] == true
			if lateA ~= lateB then
				return lateB
			end
			local farA, farB = math.abs(math.log(seen[a] / middle)), math.abs(math.log(seen[b] / middle))
			return if farA ~= farB then farA < farB else a < b
		end)
		-- One at a time: they're in order already.
		for index = 1, math.min(#ids, ArenaConfig.CARDS_TRIED) do
			if list({ ids[index] }, 0, ArenaConfig.FARTHEST) then
				break
			end
		end
	end
	table.sort(rivals, function(a: ArenaRival, b: ArenaRival): boolean
		return a.power < b.power
	end)
	return rivals
end

return ArenaMatch
