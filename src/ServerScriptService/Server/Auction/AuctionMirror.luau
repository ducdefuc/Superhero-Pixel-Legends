--!strict
local A = game:GetService("ReplicatedStorage").Features.Auction
local Tradeable = require(A.Tradeable)
local C = require(A.AuctionConfig)
local T = require(A.AuctionTypes)
local Mirror = {}
function Mirror.new(db: any, now: () -> number)
	local self = { rows = {} :: { [string]: T.Lot }, last = 0, cursor = -1, reading = false }
	local function load()
		local cursor = db.cursor()
		if self.cursor == cursor and now() - self.last < C.FEED_LIFE then
			self.last = now()
			return
		end
		local changes = if self.cursor >= 0
				and now() - self.last < C.FEED_LIFE
				and cursor > self.cursor
			then db.changes(self.cursor)
			else nil
		if not changes or #changes + self.cursor < cursor then
			local rows = db.scan()
			for id, row in rows do
				if not row.version then
					rows[id] = nil
				end
			end
			self.rows = rows
			self.cursor = cursor
		else
			for _, change in changes do
				local old = self.rows[change.id]
				if not old or not change.row or change.row.version >= old.version then
					self.rows[change.id] = change.row
				end
			end
			self.cursor += #changes
		end
		self.last = now()
	end
	function self.sync()
		if self.reading then
			return self.cursor >= 0
		end
		self.reading = true
		local ok, err = pcall(load)
		self.reading = false
		if not ok then
			warn("[Auction] Mirror unavailable", err)
		end
		return ok
	end
	function self.page(
		user: number,
		bids: { [string]: number },
		tab: string,
		filter: string,
		query: string,
		page: number
	)
		local rows = {}
		local search = string.lower(query)
		for id, row in self.rows do
			if row.ends <= now() then
				continue
			end
			if tab == "MY LISTINGS" and row.seller ~= user or tab == "CURRENT BIDS" and not bids[id] then
				continue
			end
			if tab == "AUCTIONS" then
				if filter ~= "ALL" and Tradeable.filter(row.item) ~= filter then
					continue
				end
				local name = Tradeable.describe(row.item)
				if not string.find(string.lower(name), search, 1, true) then
					continue
				end
			end
			table.insert(rows, row)
		end
		table.sort(rows, function(a, b)
			return if a.ends == b.ends then a.id < b.id else a.ends < b.ends
		end)
		local pages = math.max(1, math.ceil(#rows / C.PAGE))
		local selected = math.clamp(page, 1, pages)
		local result = {}
		for i = (selected - 1) * C.PAGE + 1, math.min(#rows, selected * C.PAGE) do
			local row = table.clone(rows[i]) :: any
			row.mine = bids[row.id]
			row.token = nil
			table.insert(result, row)
		end
		return result, selected, pages
	end
	return self
end
return Mirror
