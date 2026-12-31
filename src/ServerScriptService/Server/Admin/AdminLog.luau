--!strict
-- The admin log (docs/ADMIN_PANEL.md): who gave what to whom, when, and what became of it. One DataStore entry a month,
-- shared by every server and kept for good. A grant is only sent once it's in here (GrantDesk), so none goes unlogged.
-- Studio's test save has a stand-in in the server's memory.

local DataStoreService = game:GetService("DataStoreService")

export type State = "Sent" | "Waiting" | "Given" | "Failed"

export type Entry = {
	id: string,
	at: number,
	by: number,
	byName: string,
	to: number,
	toName: string,
	kind: string,
	item: string,
	count: number,
	grade: string?,
	-- On its way, waiting for room in their bag, given, or not given (`why` says why).
	state: State,
	why: string?,
	-- When the state last changed.
	changed: number,
}

export type Log = {
	add: (entry: Entry) -> boolean,
	mark: (id: string, at: number, state: State, why: string?) -> boolean,
	list: (month: string) -> { Entry }?,
}

local AdminLog = {}

AdminLog.STORE = "AdminLog_v1"
-- The most a month holds: about 1 MB of DataStore's 4. Past it nothing can be given until the next one.
AdminLog.MONTH_MOST = 4000
local TRIES = 3

-- The month `at` is in, "2026-12", `back` months earlier.
function AdminLog.month(at: number, back: number?): string
	local date = os.date("!*t", at)
	local months = date.year * 12 + date.month - 1 - (back or 0)
	return string.format("%04d-%02d", months // 12, months % 12 + 1)
end

-- `update` and `read` as DataStore's UpdateAsync and GetAsync: they may fail and yield.
function AdminLog.new(update: (key: string, change: (old: any) -> any) -> any, read: (key: string) -> any): Log
	local function try(work: () -> any): (boolean, any)
		local ok, result = false, nil :: any
		for attempt = 1, TRIES do
			ok, result = pcall(work)
			if ok then
				return true, result
			end
			if attempt < TRIES then
				task.wait(0.5 * 2 ^ (attempt - 1))
			end
		end
		warn(`[Admin] The admin log couldn't be reached: {result}`)
		return false, nil
	end

	local log = {}

	-- Returns whether it's in the log.
	function log.add(entry: Entry): boolean
		local written = false
		local ok = try(function()
			return update(AdminLog.month(entry.at), function(old: any): any
				local entries: { Entry } = if typeof(old) == "table" then old else {}
				written = false
				for _, other in entries do
					-- A try before this one got through after all.
					if other.id == entry.id then
						written = true
						return nil
					end
				end
				if #entries >= AdminLog.MONTH_MOST then
					return nil
				end
				table.insert(entries, entry)
				written = true
				return entries
			end)
		end)
		return ok and written
	end

	-- `at`: when the grant was made, which says the month.
	function log.mark(id: string, at: number, state: State, why: string?): boolean
		local found = false
		local ok = try(function()
			return update(AdminLog.month(at), function(old: any): any
				found = false
				for _, entry in if typeof(old) == "table" then old else {} do
					if entry.id == id then
						found = true
						if entry.state == state and entry.why == why then
							return nil
						end
						entry.state, entry.why, entry.changed = state, why, os.time()
						return old
					end
				end
				return nil
			end)
		end)
		return ok and found
	end

	-- A month's grants, oldest first; nil if they can't be read.
	function log.list(month: string): { Entry }?
		local ok, entries = try(function()
			return read(month)
		end)
		if not ok then
			return nil
		end
		return if typeof(entries) == "table" then entries else {}
	end

	return log
end

-- The real one, or with `memory` the stand-in.
function AdminLog.open(memory: boolean): Log
	if memory then
		local months: { [string]: any } = {}
		return AdminLog.new(function(key, change)
			local new = change(months[key])
			if new ~= nil then
				months[key] = new
			end
			return months[key]
		end, function(key)
			return months[key]
		end)
	end
	local store: DataStore? = nil
	local function open(): DataStore
		local opened = store or DataStoreService:GetDataStore(AdminLog.STORE)
		store = opened
		return opened
	end
	return AdminLog.new(function(key, change)
		return open():UpdateAsync(key, change)
	end, function(key)
		return open():GetAsync(key)
	end)
end

return AdminLog
