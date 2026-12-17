--!strict
-- Takes summon requests from the Summon menu (Summon remote): "Summon" with 1, 10 or 50 and a
-- banner (SummonConfig.BANNERS), paid in gems (the INFINITY tier's x10 in Infinity Gems, refused
-- where paid random items are restricted: ShopService.restricted),
-- and "Free", a new player's free recruits. The server rolls (Summoning), saves the heroes, tells
-- the screen the new numbers (PlayerDataService), then sends the results for the reveal. A request
-- that can't be done gets "Refused", so the menu can be used again.
-- "Craft" with a hero id is the BAG's mythic token craft (Summoning.craft): it gets "Crafted" with
-- the result, or "CraftRefused", so the Summon menu never mistakes it for a summon.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local ShopService = require(script.Parent.Parent.Shop.ShopService)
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
			if action == "UseHeroItem" then
				-- The third argument is the confirmed grade (-1 for an unlock).
				local result = Summoning.useHeroItem(data, value, banner)
				if result then
					PlayerDataService.changed(player)
					remote:FireClient(player, "HeroItemUsed", result)
				else
					remote:FireClient(player, "HeroItemRefused")
				end
				return
			end
			if action == "Craft" then
				local result = Summoning.craft(data, value)
				if result == nil then
					remote:FireClient(player, "CraftRefused")
					return
				end
				RewardsProgress.track(data, "mythicCrafts", 1)
				PlayerDataService.changed(player)
				remote:FireClient(player, "Crafted", result)
				return
			end
			local results = nil
			if
				action == "Summon"
				and typeof(value) == "number"
				and (banner == nil or typeof(banner) == "string")
				and (pool == nil or typeof(pool) == "string")
				and not (banner == SummonConfig.INFINITY_BANNER and ShopService.restricted(player))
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
