--!strict
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Data = require(script.Parent.Parent.PlayerData.PlayerDataService)
local Shop = require(script.Parent.Parent.Shop.ShopService)
local Journal = require(script.Parent.TradeJournal)
local Session = require(script.Parent.TradeSession)
local TradeService = {}
TradeService.busy = function(_player: Player): boolean
	return false
end
function TradeService.start(challenged: (Player) -> boolean)
	local remote = ReplicatedStorage.Remotes:WaitForChild("Trade") :: RemoteEvent
	local sessions = Session.new({
		now = function()
			return workspace:GetServerTimeNow()
		end,
		guid = function()
			return HttpService:GenerateGUID(false)
		end,
		find = function(id)
			return Players:GetPlayerByUserId(id)
		end,
		profile = Data.tradeProfile,
		challenged = challenged,
		paid = Shop.canTradePaid,
		changed = Data.changed,
		settle = Journal.settle,
		send = function(player, action, value)
			if player.Parent == Players then
				remote:FireClient(player, action, value)
			end
		end,
	})
	TradeService.busy = sessions.busy
	remote.OnServerEvent:Connect(sessions.handle)
	Players.PlayerRemoving:Connect(sessions.remove)
	task.spawn(function()
		while true do
			task.wait(1)
			sessions.tick()
		end
	end)
end
return TradeService
