--!strict
-- The event screen's QUESTS, TOKEN SHOP and CRYSTALS tabs, on the "Doom" remote (docs/EMPEROR_GOD.md, "Doom
-- Tokens"). The server checks and rolls everything (DoomProgress); PlayerDataService sends the new numbers. The
-- token packs for Robux are ShopService's.
--
-- From the client: ("Claim", quest id or nil for all), ("Buy", item id), ("Open", 1 or 10), ("IntroSeen").
-- To the client: ("Claimed", tokens), ("Got", item id), ("Opened", DoomProgress.Pull list), ("Refused", why).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DoomTokens = require(ReplicatedStorage.Features.Events.DoomTokens)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local Progress = require(script.Parent.Parent.PlayerData.Progress)
local ShopService = require(script.Parent.Parent.Shop.ShopService)
local DoomProgress = require(script.Parent.DoomProgress)

local DoomService = {}

local rng = Random.new()

function DoomService.start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Doom") :: RemoteEvent

	remote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown)
		local data = PlayerDataService.get(player)
		if data == nil then
			return
		end
		local now = workspace:GetServerTimeNow()
		if action == "IntroSeen" and value == nil then
			DoomProgress.seeIntro(data, now)
			return
		end
		local why: string
		if action == "Claim" and (value == nil or typeof(value) == "string") then
			local tokens
			tokens, why = DoomProgress.claim(data, value :: string?, now)
			if tokens then
				remote:FireClient(player, "Claimed", tokens)
			end
		elseif action == "Buy" then
			-- A Lucky Recruit is a random hero and a Pet Egg a random pet, for tokens that are sold for Robux
			-- (Roblox's rules).
			if DoomTokens.paidRandom(value) and ShopService.restricted(player) then
				remote:FireClient(player, "Refused", "NOT AVAILABLE IN YOUR REGION")
				return
			end
			local item
			item, why = DoomProgress.buy(data, value, now, Progress.giveSkinItem)
			if item then
				remote:FireClient(player, "Got", item.id)
			end
		elseif action == "Open" then
			-- Doom Tokens are sold for Robux, so a crystal is a paid random item (Roblox's rules).
			if ShopService.restricted(player) then
				remote:FireClient(player, "Refused", "NOT AVAILABLE IN YOUR REGION")
				return
			end
			local pulls
			pulls, why = DoomProgress.open(data, value, rng, now, Progress.giveSkinItem)
			if pulls then
				remote:FireClient(player, "Opened", pulls)
			end
		else
			return
		end
		if why ~= "" then
			remote:FireClient(player, "Refused", why)
			return
		end
		PlayerDataService.changed(player)
	end)
end

return DoomService
