--!strict
-- Takes the requests of Heroes > UPGRADE > GEAR (Forge remote) and answers them once the save has
-- changed and the screen has the new numbers (PlayerDataService.changed):
-- - "PowerUp", a piece's id: "PoweredUp" with the id and its new level.
-- - "Reforge", a piece's id: "Reforged" with the id and the new roll's quality, which waits for
--   "Choose" with "New" or "Old": "Chosen" with the id and whether the new roll was taken.
-- - "AutoReforge", a piece's id: one roll of AUTO REFORGE, kept only if better: "AutoReforged"
--   with the id, the roll's quality and whether it was kept. The screen sends the next roll.
-- - "Craft", a gear id: "Crafted" with the new piece's id and quality.
-- - "AutoSell", the ticked boxes: "AutoSellSet" (refused without the Auto Sell pass).
-- Anything it can't do is answered "Refused" with the action, so the screen can be used again. Like a
-- level-up, a stronger piece joins the battle when the Heroes menu closes (SetTeam).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local Forge = require(script.Parent.Forge)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local RewardsProgress = require(script.Parent.Parent.Rewards.RewardsProgress)

local ForgeService = {}

-- Rolls reforges and crafted pieces.
local random = Random.new()

local function isId(value: unknown): boolean
	return typeof(value) == "number" and value == value and value >= 1 and value % 1 == 0
end

-- The AUTO SELL boxes a client sent, if that's what they are: a short list of strings. Whether each
-- is a box is up to Forge.setAutoSell.
local function readKeys(value: unknown): { string }?
	if typeof(value) ~= "table" then
		return nil
	end
	local list = value :: { [unknown]: unknown }
	local most = #GearConfig.AUTO_SELL_RARITIES * #GearConfig.AUTO_SELL_GRADES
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

function ForgeService.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:WaitForChild("Forge") :: RemoteEvent

	remote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown)
		local data = PlayerDataService.get(player)
		if data == nil then
			return
		end
		if action == "PowerUp" and isId(value) then
			local level = Forge.powerUp(data, value :: number)
			if level then
				RewardsProgress.track(data, "powerUps", 1)
				PlayerDataService.changed(player)
				remote:FireClient(player, "PoweredUp", value, level)
				return
			end
		elseif action == "Reforge" and isId(value) then
			local quality = Forge.reforge(data, value :: number, random)
			if quality then
				RewardsProgress.track(data, "reforges", 1)
				PlayerDataService.changed(player)
				remote:FireClient(player, "Reforged", value, quality)
				return
			end
		elseif action == "AutoReforge" and isId(value) then
			local quality, kept = Forge.autoReforge(data, value :: number, random)
			if quality then
				RewardsProgress.track(data, "reforges", 1)
				PlayerDataService.changed(player)
				remote:FireClient(player, "AutoReforged", value, quality, kept)
				return
			end
		elseif action == "Choose" and (value == "New" or value == "Old") then
			local piece = Forge.choose(data, value == "New")
			if piece then
				PlayerDataService.changed(player)
				remote:FireClient(player, "Chosen", piece.id, value == "New")
				return
			end
		elseif action == "Craft" and typeof(value) == "string" and #value <= 64 then
			local piece = Forge.craft(data, value, random)
			if piece then
				RewardsProgress.track(data, "crafts", 1)
				PlayerDataService.changed(player)
				remote:FireClient(player, "Crafted", piece.id, piece.quality)
				return
			end
		elseif action == "AutoSell" then
			local keys = readKeys(value)
			if keys and Forge.setAutoSell(data, keys) then
				PlayerDataService.changed(player)
				remote:FireClient(player, "AutoSellSet")
				return
			end
		end
		remote:FireClient(player, "Refused", if typeof(action) == "string" then action else "")
	end)
end

return ForgeService
