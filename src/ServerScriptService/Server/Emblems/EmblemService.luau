--!strict
-- Takes emblem requests from Heroes > UPGRADE > EMBLEMS (Emblems remote): "Roll" with a hero id (and
-- ROLL UNTIL's target, a rarity or an emblem id), "Instant" with a hero id and a count (INSTANT CREST
-- ROLL, the Instant Emblem Roll pass; and the one emblem to stop on, if any), and "Skip" with the list of rarities ticked under AUTO SKIP. The
-- server rolls (EmblemRolls), tells the screen the new numbers (PlayerDataService), then answers
-- "Rolled" with the hero id, the emblem rolled and whether the hero kept it ("InstantRolled" adds how
-- many rolls), or "Refused" if it couldn't, so the button can be used again. Like gear, a new emblem
-- joins the battle when the Heroes menu closes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EmblemConfig = require(ReplicatedStorage.Features.Emblems.EmblemConfig)
local EmblemDefinitions = require(ReplicatedStorage.Features.Emblems.EmblemDefinitions)
local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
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

	remote.OnServerEvent:Connect(
		function(player: Player, action: unknown, value: unknown, extra: unknown, wanted: unknown)
			local data = PlayerDataService.get(player)
			if data == nil then
				return
			end
			if action == "Roll" and typeof(value) == "string" then
				local target = if typeof(extra) == "string" and EmblemStats.isTarget(extra) then extra else nil
				local emblemId, kept = EmblemRolls.roll(data, value, random, target)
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
			elseif action == "Instant" and typeof(value) == "string" then
				if not Passes.has(data, "InstantEmblem") then
					remote:FireClient(player, "Refused", "INSTANT CREST ROLL NEEDS THE INSTANT EMBLEM ROLL PASS")
					return
				end
				local count = if typeof(extra) == "number" and extra == extra
					then math.clamp(math.floor(extra), 1, EmblemConfig.MAX_INSTANT)
					else 0
				local target = if typeof(wanted) == "string" and EmblemDefinitions[wanted] then wanted else nil
				local result = if count > 0 then EmblemRolls.instant(data, value, count, random, target) else nil
				if result then
					RewardsProgress.track(data, "emblemRolls", result.rolls)
					if result.secrets > 0 then
						RewardsProgress.track(data, "secretEmblems", result.secrets)
					end
					PlayerDataService.changed(player)
					remote:FireClient(player, "InstantRolled", value, result.best, result.kept, result.rolls)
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
		end
	)
end

return EmblemService
