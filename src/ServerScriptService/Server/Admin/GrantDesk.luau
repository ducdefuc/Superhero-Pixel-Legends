--!strict
-- The admin panel's grants from start to finish (docs/ADMIN_PANEL.md), without Roblox's services: they come in as `Deps`,
-- so all of it can be tested with made-up ones (tools/tests/AdminGive_Test.luau). GrantService hands in the real ones.
--
-- A grant always goes the same way, whether the player is here, on another server or not playing: it's checked, written in
-- the admin log, and sent to their save as a message (ProfileStore's, PlayerDataService.message). Their save hands it to
-- `arrive`, at once or when they next join, which checks it again and gives it. So it always lands in their own save, never
-- admin mode's throwaway one, and leaving or a crash can neither lose it nor give it twice.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GrantCatalog = require(ReplicatedStorage.Features.Admin.GrantCatalog)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local AdminLog = require(script.Parent.AdminLog)
local Grants = require(script.Parent.Grants)

type SaveData = PlayerDataTypes.SaveData

export type Person = { userId: number, name: string, displayName: string }
export type Place = "Here" | "Elsewhere" | "Away"

export type Deps = {
	-- Whether this user id may give things.
	may: (userId: number) -> boolean,
	-- The person with this username or user id: whether Roblox answered, and them (nil if there's nobody).
	person: (who: string | number) -> (boolean, Person?),
	-- Their save to look at, as PlayerDataService.peek.
	peek: (userId: number) -> (boolean, SaveData?, Place),
	-- Puts a message in their save, as PlayerDataService.message.
	send: (userId: number, message: { [string]: any }) -> boolean,
	-- The clocks and what their region allows (nil when it isn't known on this server).
	context: (userId: number) -> Grants.Context,
	log: AdminLog.Log,
	-- The own save the player here plays with now, nil once it's let go.
	current: (userId: number) -> SaveData?,
	-- Tells the player's screens about their save, once `grant` was given.
	given: (userId: number, data: SaveData, grant: GrantCatalog.Grant) -> (),
}

type Waiting = { data: SaveData, message: any, processed: () -> (), told: string? }

local GrantDesk = {}

-- How long a player in this server has to get it before the admin is told to look at the log.
GrantDesk.ARRIVE_WAIT = 8
-- How long sending may take before the same.
GrantDesk.SEND_WAIT = 12

function GrantDesk.new(deps: Deps)
	local desk = {}
	-- Admins with a request running: one at a time each.
	local busy: { [number]: boolean } = {}
	-- What became of the grants that arrived on this server, for the admin who waits to hear.
	local outcomes: { [string]: { state: AdminLog.State, why: string } } = {}
	-- Grants that can't go in yet, by user id: they stay in the save, unprocessed, until they can.
	local waiting: { [number]: { Waiting } } = {}

	local function whole(value: unknown): boolean
		return typeof(value) == "number" and value % 1 == 0 and value >= 1 and value <= 2 ^ 53
	end

	-- Runs `work` for the admin unless they have one running. Never leaves them busy.
	local function alone(adminId: number, work: () -> (any, string)): (any, string)
		if busy[adminId] then
			return nil, "WAIT A MOMENT"
		end
		busy[adminId] = true
		local ok, result, line = pcall(work)
		busy[adminId] = nil
		if not ok then
			warn(`[Admin] A request by {adminId} failed: {result}`)
			return nil, "SOMETHING WENT WRONG: CHECK THE LOG"
		end
		return result, line
	end

	-- Someone to give to: `who` (from the client) is a username, or the user id of a player on the panel's list.
	-- Returns what the panel shows of them, or nil and why.
	function desk.find(adminId: number, who: unknown): ({ [string]: any }?, string)
		if not deps.may(adminId) then
			return nil, "ONLY ADMINS CAN DO THIS"
		end
		local asked: (string | number)? = nil
		if typeof(who) == "string" and #who <= 40 then
			local name = string.gsub(string.gsub(who, "%s", ""), "^@", "")
			-- What Roblox allows in a username.
			asked = if #name >= 3 and #name <= 20 and string.match(name, "^[%w_]+$") then name else nil
		elseif whole(who) then
			asked = who :: number
		end
		if asked == nil then
			return nil, "TYPE A ROBLOX USERNAME"
		end
		local wanted: string | number = asked
		return alone(adminId, function(): (any, string)
			local answered, person = deps.person(wanted)
			if not answered then
				return nil, "ROBLOX DIDN'T ANSWER. TRY AGAIN"
			elseif person == nil then
				return nil, "NO PLAYER HAS THAT USERNAME"
			end
			local read, data, place = deps.peek(person.userId)
			if not read then
				return nil, "THEIR SAVE COULDN'T BE READ. TRY AGAIN"
			elseif data == nil then
				return nil, `{string.upper(person.name)} HASN'T PLAYED THIS GAME`
			end
			return {
				userId = person.userId,
				name = person.name,
				displayName = person.displayName,
				level = data.level,
				place = place,
			},
				""
		end)
	end

	-- Gives `rawGrant` to the player with user id `to`, both straight from the client. Returns whether it's given or on
	-- its way, and a line to show.
	function desk.give(adminId: number, adminName: string, to: unknown, rawGrant: unknown): (boolean, string)
		if not deps.may(adminId) then
			return false, "ONLY ADMINS CAN DO THIS"
		end
		local checked, problem = GrantCatalog.check(rawGrant)
		if checked == nil then
			return false, problem
		elseif not whole(to) then
			return false, "PICK A PLAYER"
		end
		local grant: GrantCatalog.Grant, userId = checked, to :: number
		local ok, line = alone(adminId, function(): (any, string)
			local answered, person = deps.person(userId)
			if not answered then
				return false, "ROBLOX DIDN'T ANSWER. TRY AGAIN"
			elseif person == nil then
				return false, "NO SUCH PLAYER"
			end
			local name = string.upper(person.name)
			local read, data, place = deps.peek(userId)
			if not read then
				return false, "THEIR SAVE COULDN'T BE READ. TRY AGAIN"
			elseif data == nil then
				return false, `{name} HASN'T PLAYED THIS GAME`
			end
			local why = Grants.refusal(data, grant, deps.context(userId))
			if why then
				return false, why
			end
			local id = HttpService:GenerateGUID(false)
			local at = os.time()
			local logged = deps.log.add({
				id = id,
				at = at,
				by = adminId,
				byName = adminName,
				to = userId,
				toName = person.name,
				kind = grant.kind,
				item = grant.id,
				count = grant.count,
				grade = grant.grade,
				state = "Sent",
				changed = at,
			})
			if not logged then
				return false, "THE LOG COULDN'T BE WRITTEN, SO NOTHING WAS GIVEN"
			end
			local words = GrantCatalog.words(grant.kind, grant.id, grant.count, grant.grade)
			print(`[Admin] {adminName} ({adminId}) gives {words} to {person.name} ({userId}), {id}`)

			-- Who gave it stays out of the message: it's kept in the player's save.
			local sent: boolean? = nil
			task.spawn(function()
				local stored = deps.send(userId, { kind = "AdminGift", id = id, at = at, grant = grant })
				sent = stored
				if not stored then
					deps.log.mark(id, at, "Failed", "IT COULDN'T BE SENT")
				end
			end)
			local deadline = os.clock() + GrantDesk.SEND_WAIT
			while sent == nil and outcomes[id] == nil and os.clock() < deadline do
				task.wait()
			end
			if sent == false then
				return false, "IT COULDN'T BE SENT. TRY AGAIN"
			elseif sent == nil and outcomes[id] == nil then
				return true, "SENDING TAKES LONG. CHECK THE LOG BEFORE YOU TRY AGAIN"
			end
			if place ~= "Here" then
				return true,
					if place == "Elsewhere"
						then `SENT TO {name}. THEY GET IT SHORTLY`
						else `SENT TO {name}. THEY GET IT WHEN THEY JOIN`
			end
			deadline = os.clock() + GrantDesk.ARRIVE_WAIT
			while outcomes[id] == nil and os.clock() < deadline do
				task.wait()
			end
			local outcome = outcomes[id]
			outcomes[id] = nil
			if outcome == nil then
				return true, `SENT TO {name}. CHECK THE LOG`
			elseif outcome.state == "Given" then
				return true, `{name} GOT {words}`
			elseif outcome.state == "Waiting" then
				return true, `{outcome.why}: IT WAITS UNTIL THERE'S ROOM`
			end
			return false, outcome.why
		end)
		return ok == true, line
	end

	-- A month of the log, newest first (`back`: how many months ago, from the client), or nil and why.
	function desk.log(
		adminId: number,
		back: unknown
	): ({ month: string, back: number, entries: { AdminLog.Entry } }?, string)
		if not deps.may(adminId) then
			return nil, "ONLY ADMINS CAN DO THIS"
		end
		local ago = if typeof(back) == "number" and back % 1 == 0 then math.clamp(back, 0, 120) else 0
		return alone(adminId, function(): (any, string)
			local month = AdminLog.month(os.time(), ago)
			local entries = deps.log.list(month)
			if entries == nil then
				return nil, "THE LOG COULDN'T BE READ. TRY AGAIN"
			end
			local newest = {}
			for index = #entries, math.max(1, #entries - 199), -1 do
				table.insert(newest, entries[index])
			end
			return { month = month, back = ago, entries = newest }, ""
		end)
	end

	-- Tries one that reached the save. Returns whether it's done with (given or not), so it needn't wait.
	local function try(userId: number, held: Waiting): boolean
		local message = held.message
		local id, at = message.id, message.at
		local grant, problem = GrantCatalog.check(message.grant)
		local outcome: Grants.Outcome, why = "Failed", problem
		if grant then
			local ok, result, reason = pcall(Grants.arrive, held.data, id, grant, deps.context(userId))
			if ok then
				outcome, why = result, reason
			else
				-- Never again: some of it may be in the save already.
				warn(`[Admin] Grant {id} to {userId} failed: {result}`)
				outcome, why = "Failed", "SOMETHING WENT WRONG"
			end
		end
		if outcome == "Unknown" then
			return false
		end
		local state: AdminLog.State = if outcome == "Waiting"
			then "Waiting"
			elseif outcome == "Failed" then "Failed"
			else "Given"
		if outcome ~= "Waiting" then
			held.processed()
		end
		if grant and outcome == "Given" then
			deps.given(userId, held.data, grant)
		end
		if outcome ~= "Repeat" and held.told ~= state then
			held.told = state
			outcomes[id] = { state = state, why = why }
			-- Nobody waits for it any more by then.
			task.delay(60, function()
				outcomes[id] = nil
			end)
			task.spawn(deps.log.mark, id, at, state, if why ~= "" then why else nil)
		end
		return outcome ~= "Waiting"
	end

	-- A message in the save `data` of the player with `userId`, who is here (PlayerDataService.setAdminHandler).
	function desk.arrive(userId: number, data: SaveData, message: any, processed: () -> ())
		if typeof(message) ~= "table" or typeof(message.id) ~= "string" or typeof(message.at) ~= "number" then
			processed()
			return
		end
		local held: Waiting = { data = data, message = message, processed = processed, told = nil }
		if not try(userId, held) then
			waiting[userId] = waiting[userId] or {}
			table.insert(waiting[userId], held)
		end
	end

	-- Tries the waiting ones again; GrantService calls it every few seconds.
	function desk.retry()
		for userId, list in waiting do
			local left = {}
			for _, held in list do
				-- (A save that was let go still holds the message.)
				if deps.current(userId) == held.data and not try(userId, held) then
					table.insert(left, held)
				end
			end
			waiting[userId] = if #left > 0 then left else nil :: any
		end
	end

	-- They left: what waits stays in their save, and arrives again next time.
	function desk.forget(userId: number)
		waiting[userId] = nil
	end

	return desk
end

return GrantDesk
