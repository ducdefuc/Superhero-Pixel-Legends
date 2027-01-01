--!strict
-- Keeps idle players in the game (docs/IDLE_REJOIN.md). Roblox disconnects a player after 20 minutes
-- without input, so a little before that the server teleports them into this same place again, which
-- starts a new 20 minutes, and what was running goes on: Infinite from its next wave (the save has
-- it), the AUTO of Story, a solo raid or World Boss (BattleService, on "Ready"), and AUTO RECRUIT (the
-- client, from this remote's "Resume").
-- The Idle remote: the client says how long there has been no input once it's READY_AFTER ("Idle",
-- the seconds, and what only it knows: IdleWatch.State), when the player is back ("Active"), and
-- when its screen is up ("Hello", answered with "Resume" after an idle rejoin).
-- The rejoin waits for a good moment (BattleService.idleState) and only cuts a fight short from
-- FORCE_AFTER. Boss Rush, Origin Boss and World Boss fights, raid parties, challenges and trades are
-- never cut short, and a paused battle is left alone: if one lasts to 20 minutes, Roblox's kick comes
-- as before.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local IdleConfig = require(ReplicatedStorage.Features.Idle.IdleConfig)
local BattleService = require(script.Parent.Parent.Battle.BattleService)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local ResumeData = require(script.Parent.ResumeData)
local TradeService = require(script.Parent.Parent.Trade.TradeService)

type Idler = {
	-- os.clock() of the player's last input, and of their client's last word on it.
	since: number,
	heard: number,
	-- The recruit AUTO RECRUIT repeats, and whether a recruit is being revealed.
	recruit: ResumeData.Recruit?,
	revealing: boolean,
	-- No teleport is asked for before this os.clock().
	nextTry: number,
}

local AutoRejoin = {}

local idlers: { [Player]: Idler } = {}
-- os.clock() when each player joined: nobody has been idle for longer than they've been here.
local joined: { [Player]: number } = {}
-- Players who were told what to go on with.
local answered: { [Player]: boolean } = {}

local function onIdle(player: Player, seconds: unknown, state: unknown)
	local here = joined[player]
	if here == nil or typeof(seconds) ~= "number" or seconds ~= seconds then
		return
	end
	local now = os.clock()
	-- (A Studio test can't wait 17 minutes.)
	local idle = if RunService:IsStudio() then seconds else math.min(seconds, now - here)
	if idle < IdleConfig.READY_AFTER then
		idlers[player] = nil
		return
	end
	local told = (if typeof(state) == "table" then state else {}) :: { [string]: unknown }
	local before = idlers[player]
	idlers[player] = {
		since = now - idle,
		heard = now,
		recruit = ResumeData.recruit(told.recruit),
		revealing = told.revealing == true,
		nextTry = if before then before.nextTry else 0,
	}
end

-- Teleports the player into this place again, with what to go on with.
local function rejoin(player: Player, idler: Idler)
	idler.nextTry = os.clock() + IdleConfig.STUCK_AFTER
	-- Admin mode's throwaway save ends with the visit, so nothing started on it goes on with the
	-- player's own (its recruits would spend their real gems).
	local own = PlayerDataService.get(player) == PlayerDataService.ownSave(player)
	local point = if own then BattleService.resumePoint(player) else nil
	local options = Instance.new("TeleportOptions")
	options:SetTeleportData(ResumeData.pack({
		at = os.time(),
		story = if point then point.story else nil,
		raid = if point then point.raid else nil,
		world = if point then point.world else nil,
		recruit = if own then idler.recruit else nil,
	}))
	-- A private server's player comes back to it.
	if game.PrivateServerId ~= "" and game.PrivateServerOwnerId ~= 0 then
		options.VipServerId = game.PrivateServerId
	end
	-- The analytics don't count it as leaving (Analytics/PlayerAnalytics).
	player:SetAttribute("IdleRejoin", true)
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, { player }, options)
	end)
	if not ok then
		player:SetAttribute("IdleRejoin", nil)
		warn(`[AutoRejoin] {player.UserId} couldn't rejoin: {err}`)
		local current = idlers[player]
		if current then
			current.nextTry = os.clock() + IdleConfig.RETRY_AFTER
		end
	end
end

-- Whether now is the moment for this player.
local function due(player: Player, idler: Idler, now: number): boolean
	if now < idler.nextTry then
		return false
	end
	local state = if TradeService.busy(player) then "Busy" else BattleService.idleState(player)
	if state == "Busy" then
		return false
	end
	return now - idler.since >= IdleConfig.FORCE_AFTER or (state == "Rest" and not idler.revealing)
end

local function step()
	local now = os.clock()
	for player, idler in idlers do
		if player.Parent ~= Players or now - idler.heard > IdleConfig.IDLED_GAP then
			idlers[player] = nil
		elseif due(player, idler, now) then
			task.spawn(rejoin, player, idler)
		end
	end
end

function AutoRejoin.start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Idle") :: RemoteEvent

	local function onJoin(player: Player)
		joined[player] = joined[player] or os.clock()
	end
	Players.PlayerAdded:Connect(onJoin)
	for _, player in Players:GetPlayers() do
		onJoin(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		idlers[player] = nil
		joined[player] = nil
		answered[player] = nil
	end)

	remote.OnServerEvent:Connect(function(player: Player, action: unknown, seconds: unknown, state: unknown)
		if action == "Idle" then
			onIdle(player, seconds, state)
		elseif action == "Active" then
			idlers[player] = nil
		elseif action == "Hello" and not answered[player] then
			answered[player] = true
			local resume = ResumeData.of(player)
			if resume then
				remote:FireClient(player, "Resume", resume.recruit)
			end
		end
	end)

	-- A teleport that was accepted can still fail later: the player is still here, so try again.
	TeleportService.TeleportInitFailed:Connect(function(player: Player, result: Enum.TeleportResult, message: string)
		player:SetAttribute("IdleRejoin", nil)
		local idler = idlers[player]
		if idler then
			warn(`[AutoRejoin] {player.UserId} couldn't rejoin: {result.Name} {message}`)
			idler.nextTry = os.clock() + IdleConfig.RETRY_AFTER
		end
	end)

	task.spawn(function()
		while true do
			task.wait(IdleConfig.CHECK_EVERY)
			step()
		end
	end)
end

return AutoRejoin
