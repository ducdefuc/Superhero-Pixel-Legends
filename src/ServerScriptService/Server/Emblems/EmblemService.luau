--!strict
-- Takes emblem requests from Heroes > UPGRADE > EMBLEMS (Emblems remote): "Roll" with a hero id,
-- and "Skip" with the list of rarities ticked under AUTO SKIP. The server rolls (EmblemRolls), tells
-- the screen the new numbers (PlayerDataService), then answers "Rolled" with the hero id, the
-- emblem rolled and whether the hero kept it, or "Refused" if it couldn't, so the button can be
-- used again. Like gear, a new emblem joins the battle when the Heroes menu closes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EmblemConfig = require(ReplicatedStorage.Features.Emblems.EmblemConfig)
local EmblemDefinitions = require(ReplicatedStorage.Features.Emblems.EmblemDefinitions)
local EmblemRolls = require(script.Parent.EmblemRolls)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local RewardsProgress = require(script.Parent.Parent.Rewards.RewardsProgress)

local EmblemService = {}

-- The rarities a client sent for AUTO SKIP, if that's what they are: a short list of strings.
local function readRarities(value: unknown): { string }?
	if typeof(value) ~= "table" then
		return nil
	end
	local list = value :: { [unknown]: unknown }
	local rarities: { string } = {}
	for index = 1, #EmblemConfig.RARITIES + 1 do
		local rarity = list[index]
		if rarity == nil then
			break
		elseif typeof(rarity) ~= "string" or index > #EmblemConfig.RARITIES then
			return nil
		end
		table.insert(rarities, rarity :: string)
	end
	return rarities
end

function EmblemService.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:WaitForChild("Emblems") :: RemoteEvent
	local random = Random.new()

	remote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown, extra: unknown)
		local data = PlayerDataService.get(player)
		if data == nil then
			return
		end
		if action == "Roll" and typeof(value) == "string" then
			local minRarity = if typeof(extra) == "string" and table.find(EmblemConfig.RARITIES, extra) ~= nil
				then extra
				else nil
			local emblemId, kept = EmblemRolls.roll(data, value, random, minRarity)
			if emblemId then
				RewardsProgress.track(data, "emblemRolls", 1)
				local emblem = EmblemDefinitions[emblemId]
				if emblem and emblem.rarity == "Secret" then
					RewardsProgress.track(data, "secretEmblems", 1)
				end
				PlayerDataService.changed(player)
				remote:FireClient(player, "Rolled", value, emblemId, kept)
				return
			end
		elseif action == "Skip" then
			local rarities = readRarities(value)
			if rarities then
				EmblemRolls.setSkip(data, rarities)
				PlayerDataService.changed(player)
				return
			end
		end
		remote:FireClient(player, "Refused")
	end)
end

return EmblemService
