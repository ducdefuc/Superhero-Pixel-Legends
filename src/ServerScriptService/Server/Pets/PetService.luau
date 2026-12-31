--!strict
-- Takes pet requests from the Pets menu (Pets remote): "Hatch" with 1 or PetConfig.HATCH_MANY,
-- "Equip" with a pet's id, and "Sell" with a list of pets' ids. The server does it (Hatching),
-- tells the screen the new numbers (PlayerDataService), then answers: "Hatched" with the results
-- for the reveal, "Equipped" with the id, or "Sold" with the gems. A request that can't be done
-- gets "Refused", so the menu can be used again. A newly equipped pet (by Equip, or the first pet
-- hatched) joins the battle: the wave being fought starts over with it (BattleService.refresh).
-- "Lock" with a pet's id and true or false locks or unlocks it, answered "Locked" with the id and which,
-- or "LockRefused": its own word, as a sale, a fuse or an EQUIP may be waiting for "Refused".
-- "AutoSell" with every ticked box sets AUTO SELL, answered "AutoSellSet", or "AutoSellRefused" without
-- the Auto Sell Pets pass.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PetConfig = require(ReplicatedStorage.Features.Pets.PetConfig)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local BattleService = require(script.Parent.Parent.Battle.BattleService)
local Hatching = require(script.Parent.Hatching)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local RewardsProgress = require(script.Parent.Parent.Rewards.RewardsProgress)

local PetService = {}

local function isId(value: unknown): boolean
	return typeof(value) == "number" and value == value and value >= 1 and value % 1 == 0
end

-- The pet ids a client sent to sell, if that's what they are: a list of whole numbers, no longer
-- than storage. Whether the player can sell them is up to Hatching.sell.
local function readIds(value: unknown): { number }?
	if typeof(value) ~= "table" then
		return nil
	end
	local list = value :: { [unknown]: unknown }
	local ids: { number } = {}
	for index = 1, Passes.LARGEST_PET_STORAGE + 1 do
		local id = list[index]
		if id == nil then
			break
		elseif not isId(id) then
			return nil
		end
		table.insert(ids, id :: number)
	end
	return if #ids > 0 and #ids <= Passes.LARGEST_PET_STORAGE then ids else nil
end

-- The AUTO SELL boxes a client sent, if that's what they are: a short list of strings. Whether each is a
-- box is up to Hatching.setAutoSell.
local function readKeys(value: unknown): { string }?
	if typeof(value) ~= "table" then
		return nil
	end
	local list = value :: { [unknown]: unknown }
	local most = #PetConfig.AUTO_SELL_RARITIES * #PetConfig.AUTO_SELL_GRADES
	local keys: { string } = {}
	for index = 1, most + 1 do
		local key = list[index]
		if key == nil then
			break
		elseif typeof(key) ~= "string" or #key > 32 then
			return nil
		end
		table.insert(keys, key)
	end
	return if #keys <= most then keys else nil
end

function PetService.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:WaitForChild("Pets") :: RemoteEvent
	local rng = Random.new()

	remote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown, extra: unknown)
		local data = PlayerDataService.get(player)
		if data == nil then
			return
		end
		if action == "Hatch" and (value == 1 or value == PetConfig.HATCH_MANY) then
			local results = Hatching.hatch(data, value :: number, rng)
			if results then
				RewardsProgress.track(data, "hatches", #results)
				PlayerDataService.changed(player)
				remote:FireClient(player, "Hatched", results)
				if results[1].equipped then
					BattleService.refresh(player)
				end
				return
			end
		elseif action == "Equip" and isId(value) then
			if Hatching.equip(data, value :: number) then
				PlayerDataService.changed(player)
				remote:FireClient(player, "Equipped", value)
				BattleService.refresh(player)
				return
			end
		elseif action == "Lock" then
			if isId(value) and typeof(extra) == "boolean" and Hatching.setLocked(data, value :: number, extra) then
				PlayerDataService.changed(player)
				remote:FireClient(player, "Locked", value, extra)
			else
				remote:FireClient(player, "LockRefused")
			end
			return
		elseif action == "AutoSell" then
			local keys = readKeys(value)
			if keys and Hatching.setAutoSell(data, keys) then
				PlayerDataService.changed(player)
				remote:FireClient(player, "AutoSellSet")
			else
				remote:FireClient(player, "AutoSellRefused")
			end
			return
		elseif action == "Fuse" and isId(value) and isId(extra) then
			local fused = Hatching.fuse(data, value :: number, extra :: number)
			if fused then
				RewardsProgress.track(data, "fuses", 1)
				PlayerDataService.changed(player)
				remote:FireClient(player, "Fused", fused.id, fused.stars, fused.quality)
				if fused.id == data.equippedPet then
					BattleService.refresh(player)
				end
				return
			end
		elseif action == "Sell" then
			local ids = readIds(value)
			local gems = if ids then Hatching.sell(data, ids) else nil
			if gems then
				PlayerDataService.changed(player)
				remote:FireClient(player, "Sold", gems)
				return
			end
		end
		remote:FireClient(player, "Refused")
	end)
end

return PetService
