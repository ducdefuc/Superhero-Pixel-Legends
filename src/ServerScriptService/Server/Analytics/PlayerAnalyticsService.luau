--!strict
-- Runs PlayerAnalytics in the live game: who joins and leaves, their saves and fights, the windows their client reports
-- (the Analytics remote) and Roblox's buy windows. docs/ANALYTICS.md.

local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BattleService = require(script.Parent.Parent.Battle.BattleService)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local ModeHabits = require(script.Parent.ModeHabits)
local PlayerAnalytics = require(script.Parent.PlayerAnalytics)

local PlayerAnalyticsService = {}

local DAY = 24 * 60 * 60
-- On a player while they're at the screen: they touched something in the last AnalyticsConfig.HANDS_OFF_AFTER seconds.
-- The client says so, and nothing but the analytics reads it.
local HANDS_ON = "HandsOn"

-- The products' names, as they are on the Creator Hub.
local names: { [number]: string } = {}
local function nameOf(productId: number): string
	local known = names[productId]
	if known then
		return known
	end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfoAsync(productId, Enum.InfoType.Product)
	end)
	if ok and typeof(info) == "table" and typeof(info.Name) == "string" then
		names[productId] = info.Name
		return info.Name
	end
	return `Product {productId}`
end

-- Started before the first save can load (init.server), so no visit begins unseen.
function PlayerAnalyticsService.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:WaitForChild("Analytics") :: RemoteEvent

	local function save(player: Player)
		local own = PlayerDataService.ownSave(player)
		return if own and own == PlayerDataService.get(player) then own else nil
	end
	local function rejoining(player: Player): boolean
		return player:GetAttribute("IdleRejoin") == true
	end
	local tracker = PlayerAnalytics.new({
		now = os.clock,
		guid = function()
			return HttpService:GenerateGUID(false)
		end,
		save = save,
		mode = BattleService.modeOf,
		opening = BattleService.openingOf,
		rejoining = rejoining,
		version = `V{game.PlaceVersion}`,
	})
	local habits = ModeHabits.new({
		now = os.clock,
		day = function()
			return os.time() // DAY
		end,
		save = save,
		mode = BattleService.modeOf,
		handsOn = function(player)
			return player:GetAttribute(HANDS_ON) == true
		end,
		rejoining = rejoining,
	}, PlayerAnalytics.ROBLOX)

	Players.PlayerAdded:Connect(tracker.joined)
	for _, player in Players:GetPlayers() do
		tracker.joined(player)
	end
	PlayerDataService.onLoaded(function(player, data)
		tracker.loaded(player, data)
		habits.loaded(player, data)
	end)
	PlayerDataService.onLeaving(function(player, data)
		tracker.left(player, data)
		habits.left(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		-- A loaded save leaves through onLeaving, before or after this.
		if PlayerDataService.ownSave(player) == nil then
			tracker.left(player, nil)
		end
	end)
	BattleService.onFight(habits.began)
	BattleService.onResult(function(player, won, mode)
		tracker.fought(player, won, mode)
		if mode then
			habits.ended(player, mode, won)
		end
	end)
	remote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown)
		if action == "Screen" then
			tracker.screen(player, value)
		elseif action == "Ready" then
			tracker.ready(player, value)
		elseif action == "Whole" then
			tracker.whole(player, value == true)
		elseif action == "Hands" and typeof(value) == "boolean" and player:GetAttribute(HANDS_ON) ~= value then
			player:SetAttribute(HANDS_ON, value)
		end
	end)
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, purchased)
		local player = Players:GetPlayerByUserId(userId)
		if player then
			tracker.bought(player, nameOf(productId), purchased)
		end
	end)
	RunService.Heartbeat:Connect(function(delta)
		tracker.step(delta)
		habits.step(delta)
	end)
end

return PlayerAnalyticsService
