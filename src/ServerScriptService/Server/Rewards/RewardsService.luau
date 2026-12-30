--!strict
-- MORE menu's server side, on the "Rewards" remote: claims (the login calendar, daily quests,
-- achievements and loyalty), codes and settings. The server checks and pays claims
-- through RewardsProgress and Summoning. PlayerDataService sends updated numbers.
--
-- From the client: ("ClaimDaily"), ("ClaimQuest", id or nil for all), ("ClaimAchievement", id or nil
-- for all), ("ClaimPlaytime") for the playtime bar, ("ClaimHeroPass", tier or nil for all), ("ClaimRoutine") for the
-- gems of ROUTINES, ("Redeem", code), ("Setting", key, value), ("Refresh") at a new day or a full playtime bar,
-- ("CommunityShown") once the community window has opened.
-- To the client: ("Claimed", reward, what) after a claim or a code, ("DailyHero", result) after the calendar
-- gave a hero, ("HeroPassClaimed", HeroPassProgress.Given), ("RoutineClaimed", reward), ("Refused", reason, what).
-- CheckLoyaltyGroup and VerifyLoyaltyLike advance the two steps. Only ClaimLoyalty grants a hero.

local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroPassProgress = require(script.Parent.Parent.HeroPass.HeroPassProgress)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local RewardsConfig = require(ReplicatedStorage.Features.Rewards.RewardsConfig)
local RewardsProgress = require(script.Parent.RewardsProgress)
local RoutinesProgress = require(script.Parent.Parent.Routines.RoutinesProgress)
local SummonTypes = require(ReplicatedStorage.Features.Summon.SummonTypes)
local Summoning = require(script.Parent.Parent.Summon.Summoning)
local VipPrivacy = require(script.Parent.Parent.Players.VipPrivacy)

local RewardsService = {}

-- Codes: at most one try every REDEEM_GAP seconds, so codes can't be guessed by flooding the remote.
local REDEEM_GAP = 2
local lastRedeem: { [Player]: number } = {}
local loyaltyBusy: { [Player]: boolean } = {}
local loyaltyNext: { [Player]: number } = {}
-- Temporary progress belongs to the current save. Only the awarded hero persists.
local loyalty: { [Player]: { save: PlayerDataTypes.SaveData, readyAt: number? } } = {}
local rng = Random.new()

-- PromptJoinAsync refreshes the client's membership cache only. Check the
-- actual group list on the server, including when someone has just joined.
local function inCommunity(userId: number): boolean
	for _, group in GroupService:GetGroupsAsync(userId) do
		if group.Id == RewardsConfig.LOYALTY_GROUP_ID then
			return true
		end
	end
	return false
end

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
		if action == "CheckLoyaltyGroup" or action == "VerifyLoyaltyLike" or action == "ClaimLoyalty" then
			if loyaltyBusy[player] then
				return
			end
			if data.rewards.loyaltyHero then
				remote:FireClient(player, "LoyaltyResult", nil, "REWARD ALREADY CLAIMED")
				return
			end
			local state = loyalty[player]
			if action ~= "CheckLoyaltyGroup" then
				if not state or state.save ~= data then
					remote:FireClient(player, "LoyaltyResult", nil, "CheckGroup")
					return
				end
				-- Experiences can't read a player's vote. Verify records their
				-- confirmation and starts the timer, without spending the claim.
				if action == "VerifyLoyaltyLike" and value == true then
					state.readyAt = state.readyAt
						or os.clock()
							+ RewardsConfig.LOYALTY_FILL
							+ RewardsConfig.LOYALTY_SLOW
							+ RewardsConfig.LOYALTY_FINISH
					remote:FireClient(player, "LoyaltyStep", "Like")
					return
				end
				if action ~= "ClaimLoyalty" or not state.readyAt then
					remote:FireClient(player, "LoyaltyResult", nil, "CONFIRM STEP 2 FIRST")
					return
				end
				if os.clock() < state.readyAt then
					remote:FireClient(player, "LoyaltyResult", nil, "PLEASE WAIT FOR THE TIMER")
					return
				end
			end
			if os.clock() < (loyaltyNext[player] or 0) then
				remote:FireClient(player, "LoyaltyResult", nil, "PLEASE WAIT A MOMENT AND RETRY")
				return
			end
			loyaltyNext[player] = os.clock() + 3
			loyaltyBusy[player] = true
			local ok, member = pcall(inCommunity, player.UserId)
			loyaltyBusy[player] = nil
			if PlayerDataService.get(player) ~= data or player.Parent ~= Players then
				return
			end
			if not ok then
				remote:FireClient(player, "LoyaltyResult", nil, "CHECK FAILED. PLEASE RETRY.")
			elseif not member then
				loyalty[player] = nil
				remote:FireClient(player, "LoyaltyResult", nil, "NotMember")
			elseif action == "CheckLoyaltyGroup" then
				loyalty[player] = { save = data, readyAt = nil }
				remote:FireClient(player, "LoyaltyStep", "Group")
			else
				local result, problem = Summoning.claimLoyalty(data, rng, os.time())
				if result then
					loyalty[player] = nil
					PlayerDataService.changed(player)
				end
				remote:FireClient(player, "LoyaltyResult", result, problem)
			end
			return
		elseif action == "ClaimDaily" then
			local given: { SummonTypes.SummonResult } = {}
			reward, reason = RewardsProgress.claimDaily(data, now, function(rarity: string): boolean
				local result = Summoning.freeHero(data, rng, rarity, now)
				if result then
					table.insert(given, result)
				end
				return result ~= nil
			end)
			if given[1] then
				PlayerDataService.changed(player)
				remote:FireClient(player, "DailyHero", given[1])
				return
			end
		elseif action == "ClaimPlaytime" then
			reward, reason = RewardsProgress.claimPlaytime(data)
		elseif action == "ClaimHeroPass" then
			local given = HeroPassProgress.claim(data, value)
			if given then
				PlayerDataService.changed(player)
				remote:FireClient(player, "HeroPassClaimed", given)
			end
			return
		elseif action == "ClaimRoutine" then
			local given = RoutinesProgress.claim(data)
			if given then
				RewardsProgress.grant(data, given)
				PlayerDataService.changed(player)
				remote:FireClient(player, "RoutineClaimed", given)
			end
			return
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
			if value == "hideVip" then
				VipPrivacy.set(player, extra)
			end
			-- Kept in the save; the screen already applied it.
			PlayerDataService.saveSetting(player, value, extra)
			return
		elseif action == "Refresh" then
			PlayerDataService.changed(player)
			return
		elseif action == "CommunityShown" then
			-- Their own save, whatever admin mode has them on.
			local own = PlayerDataService.ownSave(player)
			if own then
				RewardsProgress.communityShown(own)
			end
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
		loyaltyBusy[player] = nil
		loyaltyNext[player] = nil
		loyalty[player] = nil
	end)
end

return RewardsService
