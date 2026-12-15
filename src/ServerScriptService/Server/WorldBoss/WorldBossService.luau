--!strict
-- The World Boss on this server (docs/WORLD_BOSS.md): the clock, the shared state sent to the
-- players watching, damage credited to saves, paying the bags (on join and every PAY_EVERY), and
-- opening them. The fight (BattleService, W5) calls `fightState` and `addDamage`; admin mode calls
-- the testing tools.
--
-- WorldBoss remote, client to server:
--   "Watch" (on, resultWindow?): send "State" now and every READ_EVERY while on (the World Boss screen, W7).
--   "Open" (bagId, all): open one of a loot bag, or all of them (up to OPEN_ALL_MAX).
-- Server to client:
--   "State" (state): WorldBossStore.State plus `you` ({ damage, rank? }: rank only if in the list)
--     and `now`, the server's clock.
--   "Paid" (payout): a window paid (WorldBossProgress.Payout), for the banner.
--   "Opened" (opened) or "OpenRefused" (reason).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Features.WorldBoss.WorldBossConfig)
local Definitions = require(ReplicatedStorage.Features.WorldBoss.WorldBossDefinitions)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Rules = require(ReplicatedStorage.Features.WorldBoss.WorldBossRules)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local WorldBossProgress = require(script.Parent.WorldBossProgress)
local WorldBossStore = require(script.Parent.WorldBossStore)

type SaveData = PlayerDataTypes.SaveData

local WorldBossService = {}

-- Studio only: seconds added to the clock by admin mode's NEXT BOSS, so a playtest can move on to
-- the next window. The live game's clock is never moved: every server must agree on it.
local offset = 0
local function now(): number
	return os.time() + offset
end

local isStudio = RunService:IsStudio()
local store = WorldBossStore.new(if isStudio then WorldBossStore.standIn() else WorldBossStore.roblox(), now, isStudio)
local rng = Random.new()
local remote: RemoteEvent? = nil
-- The lobby follows the clock. A fight result stays on its own leaderboard at rollover.
local watching: { [Player]: { window: number? } } = {}
-- Players being paid right now, so a join's payment and the loop's don't both read the stores.
local paying: { [Player]: boolean } = {}
-- Payment removes an owed entry. Keep the receipt on its save for the rest
-- of the session, including for participants outside the visible top 50.
local receipts: { [SaveData]: WorldBossProgress.Payout } = setmetatable({}, { __mode = "k" }) :: any

-- The window now.
function WorldBossService.window(): number
	return Rules.windowOf(now())
end

function WorldBossService.now(): number
	return now()
end

function WorldBossService.store(): WorldBossStore.Store
	return store
end

-- The saves to pay: the one the game plays with and, while admin mode is on, the player's own.
local function savesOf(player: Player): { SaveData }
	local list = {}
	local active = PlayerDataService.get(player)
	local own = PlayerDataService.ownSave(player)
	if active then
		table.insert(list, active)
	end
	if own and own ~= active then
		table.insert(list, own)
	end
	return list
end

local function send(player: Player, ...: any)
	if remote then
		remote:FireClient(player, ...)
	end
end

-- The state as the player sees it: the shared state and their own row.
local function stateFor(player: Player, state: WorldBossStore.State): { [string]: any }
	local data = PlayerDataService.get(player)
	local entry = if data then Rules.owedFor(data.worldBoss, state.window) else nil
	local receipt = if data then receipts[data] else nil
	local paid = if receipt and receipt.window == state.window then receipt else nil
	local damage = if entry then entry.damage elseif paid then paid.damage else 0
	local rank: number? = nil
	for index, row in state.top do
		if row.userId == player.UserId then
			rank = index
			break
		end
	end
	local view = table.clone(state) :: { [string]: any }
	view.you = { damage = damage, rank = rank, paid = if paid then paid.bags else nil }
	view.now = now()
	view.open = state.open and view.now < state.escapesAt
	return view
end

local lastBanner: { window: number, open: boolean, fell: boolean }? = nil

local function bannerPayload(state: WorldBossStore.State, announce: ("died" | "escaped")?): { [string]: any }
	local t = now()
	return {
		window = state.window,
		boss = state.boss,
		open = state.open and not state.fell and t < state.escapesAt,
		fell = state.fell,
		escapesAt = state.escapesAt,
		endsAt = state.endsAt,
		now = t,
		announce = announce,
	}
end

local function pushBanner(state: WorldBossStore.State, target: Player?, explicitAnnounce: ("died" | "escaped")?)
	if not remote then
		return
	end
	local payload = bannerPayload(state, explicitAnnounce)
	if target then
		send(target, "Banner", payload)
		return
	end
	local prev = lastBanner
	local announce = explicitAnnounce
	if announce == nil and prev and prev.window == payload.window and prev.open and not payload.open then
		announce = if payload.fell then "died" else "escaped"
		payload.announce = announce
	end
	local changed = prev == nil
		or prev.window ~= payload.window
		or prev.open ~= payload.open
		or prev.fell ~= payload.fell
		or announce ~= nil
	lastBanner = { window = payload.window, open = payload.open, fell = payload.fell }
	if changed then
		remote:FireAllClients("Banner", payload)
	end
end

-- Reads the shared state and sends it to everyone watching (and updates worldwide banner).
local function broadcast(explicitAnnounce: ("died" | "escaped")?)
	local current = WorldBossService.window()
	local states: { [number]: WorldBossStore.State } = {}
	local currentState = WorldBossStore.state(store, current)
	if currentState then
		states[current] = currentState
		pushBanner(currentState, nil, explicitAnnounce)
	end
	if next(watching) == nil then
		return
	end
	for player, request in watching do
		local window = request.window or current
		if window < current - 1 then
			watching[player] = nil
			continue
		end
		local state = states[window] or WorldBossStore.state(store, window)
		if state then
			states[window] = state
			if player.Parent == Players and watching[player] == request then
				send(player, "State", stateFor(player, state))
			end
		end
	end
end

-- Pays the player every closed window they're owed for (yields on the stores; the saves are read
-- again after, and each window is paid once because the payment itself doesn't yield).
function WorldBossService.pay(player: Player)
	if paying[player] then
		return
	end
	paying[player] = true
	local results: { [number]: WorldBossStore.Result } = {}
	local any = false
	for _, data in savesOf(player) do
		for _, window in WorldBossProgress.owedWindows(data, store.standIn) do
			if results[window] == nil then
				local result = WorldBossStore.result(store, window)
				if result then
					results[window] = result
					any = true
				end
			end
		end
	end
	paying[player] = nil
	if not any or player.Parent ~= Players then
		return
	end
	local paidAny = false
	for _, data in savesOf(player) do
		for _, payout in WorldBossProgress.pay(data, player.UserId, results, store.standIn) do
			paidAny = true
			receipts[data] = payout
			if data == PlayerDataService.get(player) then
				send(player, "Paid", payout)
			end
		end
	end
	if paidAny then
		PlayerDataService.changed(player)
	end
end

-- The fight (W5): adds the player's damage on this window's boss to the shared HP, the leaderboard
-- and their save (yields). Returns the damage accepted (0 once he fell or the window ended), the
-- shared HP left after it if the stores said (nil if not), and whether damage on this window has
-- stopped counting (he fell, escaped or the window closed): the fight then ends.
function WorldBossService.addDamage(
	player: Player,
	amount: number,
	window: number?,
	fightSave: SaveData?
): (number, number?, boolean)
	local at = window or WorldBossService.window()
	local accepted, total = WorldBossStore.addDamage(store, at, player.UserId, player.Name, amount)
	if accepted > 0 then
		-- An admin save can be swapped during a yield. Never credit the wrong profile.
		local data = fightSave or PlayerDataService.get(player)
		if data and (data == PlayerDataService.get(player) or data == PlayerDataService.ownSave(player)) then
			WorldBossProgress.credit(data, at, accepted, store.standIn)
		end
	end
	local time = now()
	local result = store.results[at]
	local left: number? = if total then math.max(0, total.hp - total.damage) else nil
	if result and result.fell then
		left = 0
	end
	local stopped = result ~= nil
		or time >= Rules.escapeAt(at) + Config.LATE_SECONDS
		or (total ~= nil and time >= WorldBossStore.stopsAt(at, total))
	return accepted, left, stopped
end

-- The window's HP and what's left of it, for a fight starting now (yields). Nil, and why, if the
-- stores can't be read or damage on it has stopped counting.
function WorldBossService.fightState(window: number): (number?, number?, string)
	local state = WorldBossStore.state(store, window, 1)
	if state == nil then
		return nil, nil, "THE WORLD BOSS CAN'T BE REACHED: TRY AGAIN"
	end
	local name = string.upper(Rules.bossOf(window).name)
	if state.fell or state.hp - state.damage <= 0 then
		return nil, nil, `{name} HAS FALLEN: THE NEXT BOSS COMES SOON`
	end
	if not state.open then
		return nil, nil, `{name} ESCAPED: THE NEXT BOSS COMES SOON`
	end
	return state.hp, state.hp - state.damage, ""
end

-- Opens up to `count` of a bag from the player's save.
function WorldBossService.open(player: Player, bagId: unknown, all: boolean): (WorldBossProgress.Opened?, string)
	local data = PlayerDataService.get(player)
	if data == nil or typeof(bagId) ~= "string" then
		return nil, "NOT A LOOT BAG"
	end
	local opened, reason = WorldBossProgress.open(data, bagId, if all then Config.OPEN_ALL_MAX else 1, rng)
	if opened then
		PlayerDataService.changed(player)
	end
	return opened, reason
end

-- Admin mode: ends this window now (he falls or escapes). Returns a line for the admin panel.
function WorldBossService.adminEnd(fell: boolean): (boolean, string)
	local window = WorldBossService.window()
	local boss = Rules.bossOf(window)
	if not WorldBossStore.endNow(store, window, fell) then
		return false, "THIS BOSS IS ALREADY DOWN"
	end
	broadcast(if fell then "died" else "escaped")
	return true,
		if fell
			then `{string.upper(boss.name)} FALLS: BAGS PAID IN {Config.CLOSE_AFTER} S`
			else `{string.upper(boss.name)} ESCAPES: BAGS PAID IN {Config.CLOSE_AFTER} S`
end

-- Admin mode, Studio only: ends this window (he escapes, if he's still up) and moves the clock to
-- the next window's start, so the next boss comes now.
function WorldBossService.adminNext(): (boolean, string)
	if not isStudio then
		return false, "NEXT BOSS ONLY WORKS IN STUDIO"
	end
	local window = WorldBossService.window()
	WorldBossStore.endNow(store, window, false)
	offset += Rules.windowEnd(window) - now()
	local boss = Rules.bossOf(window + 1)
	broadcast()
	return true, `NEXT BOSS: {string.upper(boss.name)}`
end

-- Admin mode: gives `count` of each loot bag to the save the game plays with.
function WorldBossService.adminBags(player: Player, count: number): (boolean, string)
	local data = PlayerDataService.get(player)
	if data == nil then
		return false, "YOUR SAVE ISN'T LOADED YET"
	end
	for _, boss in Definitions.BOSSES do
		data.worldBoss.bags[boss.bag] = (data.worldBoss.bags[boss.bag] or 0) + count
	end
	PlayerDataService.changed(player)
	return true, `+{count} OF EACH LOOT BAG`
end

function WorldBossService.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local worldBossRemote = remotes:WaitForChild("WorldBoss") :: RemoteEvent
	remote = worldBossRemote

	worldBossRemote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown, extra: unknown)
		if action == "Watch" then
			if value == true then
				local current = WorldBossService.window()
				local window = if extra == current or extra == current - 1 then extra :: number else nil
				local request = { window = window }
				watching[player] = request
				local state = WorldBossStore.state(store, window or current)
				if state and player.Parent == Players and watching[player] == request then
					send(player, "State", stateFor(player, state))
				end
			else
				watching[player] = nil
			end
		elseif action == "Banner" then
			local state = WorldBossStore.state(store, WorldBossService.window())
			if state and player.Parent == Players then
				pushBanner(state, player)
			end
		elseif action == "Open" then
			local opened, reason = WorldBossService.open(player, value, extra == true)
			if opened then
				send(player, "Opened", opened)
			else
				send(player, "OpenRefused", reason)
			end
		end
	end)

	local function onJoin(player: Player)
		local state = WorldBossStore.state(store, WorldBossService.window())
		if state and player.Parent == Players then
			pushBanner(state, player)
		end
		if PlayerDataService.waitFor(player) then
			WorldBossService.pay(player)
		end
	end
	Players.PlayerAdded:Connect(onJoin)
	for _, player in Players:GetPlayers() do
		task.spawn(onJoin, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		watching[player] = nil
		paying[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(Config.READ_EVERY)
			broadcast()
			-- Close the current window once its boss falls or escapes (after 1h), plus the prior window.
			local currentWindow = WorldBossService.window()
			WorldBossStore.result(store, currentWindow)
			WorldBossStore.result(store, currentWindow - 1)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Config.PAY_EVERY)
			for _, player in Players:GetPlayers() do
				task.spawn(WorldBossService.pay, player)
			end
		end
	end)
end

return WorldBossService
