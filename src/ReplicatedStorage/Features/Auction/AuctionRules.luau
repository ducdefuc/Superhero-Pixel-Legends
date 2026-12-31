--!strict
local C = require(script.Parent.AuctionConfig)
local T = require(script.Parent.AuctionTypes)
local Rules = {}
function Rules.new(): T.Save
	return { listings = {}, holds = {}, bidOn = {}, slots = 0, mail = {}, log = {}, slotReceipts = {} }
end
-- How long an auction of this many seconds lasts, for the screens.
function Rules.lasts(seconds: number): string
	if seconds < 3600 then
		return `{seconds // 60} MIN`
	end
	local hours = seconds // 3600
	return if hours == 1 then "1 HOUR" else `{hours} HOURS`
end
-- Whether a seller can pick this time.
function Rules.canLast(seconds: unknown): boolean
	return type(seconds) == "number" and table.find(C.DURATIONS, seconds) ~= nil
end
-- How long RELIST puts a mail's item up for: as long as the last time.
function Rules.relistLasts(mail: T.Mail): number
	return if mail.lasts and Rules.canLast(mail.lasts) then mail.lasts else C.OLD_DURATION
end
function Rules.amount(n: unknown): boolean
	return type(n) == "number" and n % 1 == 0 and n >= 1 and n <= C.MAX_PRICE
end
function Rules.cap(players: number): number
	return math.min(C.CAP, C.BASE + C.PER_PLAYER * players)
end
-- Listing slots: the free one, the bought ones and the VIP level's (`vip`, VipRules.auctionSlots), which
-- come on top of C.MAX_SLOTS.
function Rules.slots(a: T.Save, vip: number?): number
	return C.FREE + a.slots + (vip or 0)
end
function Rules.used(a: T.Save): number
	local n = 0
	for _ in a.listings do
		n += 1
	end
	return n
end
function Rules.net(n: number): number
	return n - math.floor(n * C.CUT / 100)
end
function Rules.minimum(row: T.Lot, quick: boolean?): number
	return if row.bids == 0
		then row.start
		else row.bid + math.ceil(row.bid * (if quick then C.QUICK_RAISE else C.MIN_RAISE) / 100)
end
function Rules.canBid(row: T.Lot, user: number, amount: number, version: number, now: number): string?
	if row.state ~= "Live" or row.ends <= now then
		return "AUCTION ENDED"
	end
	if row.seller == user then
		return "THIS IS YOUR LISTING"
	end
	if row.buyer == user then
		return "YOU'RE ON TOP"
	end
	if row.version ~= version then
		return "SOMEONE BID FIRST. TRY AGAIN"
	end
	if not Rules.amount(amount) or amount < Rules.minimum(row) then
		return "CHECK THE MINIMUM BID"
	end
	return nil
end
function Rules.lot(id: string, user: number, item: T.Item, start: number, lasts: number, now: number): T.Lot
	return {
		id = id,
		seller = user,
		item = item,
		start = start,
		ends = now + lasts,
		bid = 0,
		bids = 0,
		buyer = 0,
		token = "",
		version = 1,
		state = "Live",
		at = now,
	}
end
function Rules.bid(row: T.Lot, user: number, amount: number, token: string, now: number): T.Lot
	local nextRow = table.clone(row)
	nextRow.buyer = user
	nextRow.token = token
	nextRow.bid = amount
	nextRow.bids += 1
	nextRow.version += 1
	nextRow.ends = math.max(row.ends, now + C.EXTEND)
	return nextRow
end
function Rules.finish(row: T.Lot, cancel: boolean, now: number): T.Lot
	local result = table.clone(row)
	result.state = if cancel then "CANCELLED" elseif row.bids == 0 then "UNSOLD" else "SOLD"
	result.at = if cancel then now else row.ends
	result.version += 1
	return result
end
return Rules
