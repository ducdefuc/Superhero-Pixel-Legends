--!strict
-- The New Year event's fireworks, on the "NewYear" remote (docs/NEW_YEAR_EVENT.md). The server checks, rolls and gives
-- (NewYearProgress). The packs and the skins for Robux are ShopService's.
--
-- From the client: ("Enter"), ("Pick", reward id), ("Shoot", 1, 10 or 50, the shot's number).
-- To the client: ("Shot", NewYearProgress.Shot, the shot's number, NewYearView), ("Refused", why, the shot's number).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local Progress = require(script.Parent.Parent.PlayerData.Progress)
local Summoning = require(script.Parent.Parent.Summon.Summoning)
local NewYearProgress = require(script.Parent.NewYearProgress)

-- Shots a second a player can keep up, and how many at once after a pause. More are left out: the client is slower.
local RATE, BURST = 12, 16
-- The whole save goes to the screen after a change. While a player taps on, that's this often at most (seconds); every
-- answer has the fireworks left.
local PUSH_EVERY = 0.8

local NewYearService = {}

local rng = Random.new()
local budget: { [Player]: { left: number, at: number } } = {}
local pushing: { [Player]: boolean } = {}
local give: NewYearProgress.Give = {
	skin = Progress.giveSkinItem,
	mythic = Summoning.luckyMythic,
	hero = Summoning.giveSealed,
}

local function allowed(player: Player): boolean
	local now = os.clock()
	local own = budget[player] or { left = BURST, at = now }
	own.left = math.min(BURST, own.left + (now - own.at) * RATE)
	own.at = now
	budget[player] = own
	if own.left < 1 then
		return false
	end
	own.left -= 1
	return true
end

local function pushSoon(player: Player)
	if pushing[player] then
		return
	end
	pushing[player] = true
	task.delay(PUSH_EVERY, function()
		pushing[player] = nil
		if player.Parent == Players then
			PlayerDataService.changed(player)
		end
	end)
end

function NewYearService.start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("NewYear") :: RemoteEvent
	Players.PlayerRemoving:Connect(function(player)
		budget[player] = nil
		pushing[player] = nil
	end)
	-- Free fireworks come only while the player is in the game: the last ones are counted as they leave, and the clock
	-- starts again when they join.
	PlayerDataService.onLeaving(function(_, data)
		NewYearProgress.refresh(data, workspace:GetServerTimeNow())
	end)
	PlayerDataService.onLoaded(function(_, data)
		NewYearProgress.join(data, workspace:GetServerTimeNow())
	end)

	remote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown, id: unknown)
		local data = PlayerDataService.get(player)
		if data == nil then
			return
		end
		local now = workspace:GetServerTimeNow()
		if action == "Enter" then
			if NewYearProgress.enter(data, now) then
				PlayerDataService.changed(player)
			end
		elseif action == "Pick" then
			if NewYearProgress.pick(data, value) then
				pushSoon(player)
			end
		elseif action == "Shoot" and allowed(player) then
			-- The screen's own number for this shot goes back as it came.
			local number = if typeof(id) == "number" then id else 0
			local shot, why = NewYearProgress.shoot(data, value, rng, now, give)
			if shot == nil then
				remote:FireClient(player, "Refused", why, number)
				return
			end
			remote:FireClient(player, "Shot", shot, number, NewYearProgress.view(data, now))
			pushSoon(player)
		end
	end)
end

return NewYearService
