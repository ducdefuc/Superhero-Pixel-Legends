--!strict
-- MORE menu's server side, on the "Rewards" remote: claims (the login calendar, daily quests,
-- achievements), codes and settings. The client only asks; every claim is checked and paid here
-- (RewardsProgress), and the screen gets its new numbers from PlayerDataService.
--
-- From the client: ("ClaimDaily"), ("ClaimQuest", id or nil for all), ("ClaimAchievement", id or nil
-- for all), ("Redeem", code), ("Setting", key, value), ("Refresh") at a new day.
-- To the client: ("Claimed", reward, what) after a claim or a code, ("Refused", reason, what).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local RewardsProgress = require(script.Parent.RewardsProgress)

local RewardsService = {}

-- Codes: at most one try every REDEEM_GAP seconds, so codes can't be guessed by flooding the remote.
local REDEEM_GAP = 2
local lastRedeem: { [Player]: number } = {}

local function optionalId(value: unknown): (boolean, string?)
	if value == nil then
		return true, nil
	elseif typeof(value) == "string" and #value <= 64 then
		return true, value
	end
	return false, nil
end

function RewardsService.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local remote = remotes:WaitForChild("Rewards") :: RemoteEvent

	remote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown, extra: unknown)
		local data = PlayerDataService.get(player)
		if data == nil or typeof(action) ~= "string" then
			return
		end
		local now = os.time()
		local reward: RewardsConfig.Reward? = nil
		local reason = ""
		if action == "ClaimDaily" then
			reward, reason = RewardsProgress.claimDaily(data, now)
		elseif action == "ClaimQuest" then
			local ok, id = optionalId(value)
			if not ok then
				return
			end
			reward, reason = RewardsProgress.claimQuests(data, id, now)
		elseif action == "ClaimAchievement" then
			local ok, id = optionalId(value)
			if not ok then
				return
			end
			reward, reason = RewardsProgress.claimAchievements(data, id)
		elseif action == "Redeem" then
			if typeof(value) ~= "string" or #value > RewardsProgress.CODE_LENGTH * 2 then
				return
			end
			local clock = os.clock()
			if clock - (lastRedeem[player] or -math.huge) < REDEEM_GAP then
				remote:FireClient(player, "Refused", "SLOW DOWN - TRY AGAIN IN A MOMENT", action)
				return
			end
			lastRedeem[player] = clock
			reward, reason = RewardsProgress.redeem(data, value, now)
		elseif action == "Setting" then
			-- Kept in the save; the screen already applied it.
			PlayerDataService.saveSetting(player, value, extra)
			return
		elseif action == "Refresh" then
			PlayerDataService.changed(player)
			return
		else
			return
		end
		if reward then
			PlayerDataService.changed(player)
			remote:FireClient(player, "Claimed", reward, action)
		else
			remote:FireClient(player, "Refused", reason, action)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastRedeem[player] = nil
	end)
end

return RewardsService
