--!strict
-- Takes summon requests from the Summon menu (Summon remote): "Summon" with 1, 10 or 50 and a
-- banner (SummonConfig.BANNERS), paid in gems,
-- and "Free", a new player's free recruits. The server rolls (Summoning), saves the heroes, tells
-- the screen the new numbers (PlayerDataService), then sends the results for the reveal. A request
-- that can't be done gets "Refused", so the menu can be used again.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local Summoning = require(script.Parent.Summoning)
local RewardsProgress = require(script.Parent.Parent.Rewards.RewardsProgress)

local SummonService = {}

function SummonService.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:WaitForChild("Summon") :: RemoteEvent
	local rng = Random.new()

	remote.OnServerEvent:Connect(
		function(player: Player, action: unknown, value: unknown, banner: unknown, pool: unknown)
			local data = PlayerDataService.get(player)
			if data == nil then
				return
			end
			local results = nil
			if
				action == "Summon"
				and typeof(value) == "number"
				and (banner == nil or typeof(banner) == "string")
				and (pool == nil or typeof(pool) == "string")
			then
				results = Summoning.summon(data, value, rng, banner :: string?, pool :: string?)
				if results then
					RewardsProgress.track(data, "summons", #results)
				end
			elseif action == "Free" then
				results = Summoning.freeRecruits(data, rng)
			end
			if results == nil then
				remote:FireClient(player, "Refused")
				return
			end
			PlayerDataService.changed(player)
			remote:FireClient(player, "Results", results)
		end
	)
end

return SummonService
