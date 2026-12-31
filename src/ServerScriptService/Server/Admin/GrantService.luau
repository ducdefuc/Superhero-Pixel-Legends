--!strict
-- The admin panel's giving on the server (docs/ADMIN_PANEL.md): GrantDesk with the game's own services, and the AdminGive
-- remote. It works with admin mode on or off, and always on players' own saves.
--
-- AdminGive remote, client to server:
--   From admins only, checked on every request: "Find" (a username, or the user id of someone here), "Give" (user id,
--   { kind, id, count, grade }) and "Log" (how many months back).
--   From any player: "Hello" (the screen is ready for the gift window) and "Seen" (the ids of the gifts it showed).
-- Server to client: "Found" ({ userId, name, displayName, level, place }, or nil and why), "Gave" (whether it's given or
-- on its way, a line to show), "Log" ({ month, back, entries }, or nil and why), and to the player who got something
-- "Gifts" (what they haven't seen yet: Grants.unseen; never who gave it).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")

local PlayerDataConfig = require(ReplicatedStorage.Features.PlayerData.PlayerDataConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local ArenaClock = require(script.Parent.Parent.Arena.ArenaClock)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local ShopService = require(script.Parent.Parent.Shop.ShopService)
local AdminConfig = require(script.Parent.AdminConfig)
local AdminLog = require(script.Parent.AdminLog)
local GrantDesk = require(script.Parent.GrantDesk)
local Grants = require(script.Parent.Grants)

type SaveData = PlayerDataTypes.SaveData
type Person = GrantDesk.Person

local GrantService = {}

-- How often a grant that waits for room is tried again.
local RETRY_EVERY = 5

-- Studio's test save: every save there is a throwaway one, and so is the log.
local testing = RunService:IsStudio() and PlayerDataConfig.STUDIO_TEST_SAVE

-- Who may give: the admins, by user id. In Studio everyone, but only while saves there are throwaway ones (AdminConfig
-- lets everyone in Studio use admin mode, which never touches a real save; this does).
function GrantService.may(userId: number, test: boolean): boolean
	return test or AdminConfig.USER_IDS[userId] == true
end

local function personHere(player: Player): Person
	return { userId = player.UserId, name = player.Name, displayName = player.DisplayName }
end

local function person(who: string | number): (boolean, Person?)
	for _, player in Players:GetPlayers() do
		if player.UserId == who or (typeof(who) == "string" and string.lower(player.Name) == string.lower(who)) then
			return true, personHere(player)
		end
	end
	local userId: number
	if typeof(who) == "string" then
		local ok, found = pcall(Players.GetUserIdFromNameAsync, Players, who)
		if not ok then
			-- It fails the same way for a name nobody has and for a service that's down; only its words differ.
			return string.find(string.lower(tostring(found)), "unknown user", 1, true) ~= nil, nil
		end
		userId = found
	else
		userId = who
	end
	local ok, infos = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, { userId })
	if not ok then
		return false, nil
	end
	local info = (infos :: { any })[1]
	return true, if info then { userId = userId, name = info.Username, displayName = info.DisplayName } else nil
end

function GrantService.start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("AdminGive") :: RemoteEvent
	local random = Random.new()

	-- The gifts the player hasn't seen, once their save is loaded and if there are any.
	local function showGifts(player: Player, data: SaveData?)
		local gifts = if data then Grants.unseen(data) else {}
		if #gifts > 0 then
			remote:FireClient(player, "Gifts", gifts)
		end
	end

	local desk = GrantDesk.new({
		may = function(userId)
			return GrantService.may(userId, testing)
		end,
		person = person,
		peek = PlayerDataService.peek,
		send = PlayerDataService.message,
		context = function(userId)
			local player = Players:GetPlayerByUserId(userId)
			return {
				now = workspace:GetServerTimeNow(),
				seasonNow = ArenaClock.now(),
				restricted = if player and ShopService.policyKnown(player) then ShopService.restricted(player) else nil,
				random = random,
			}
		end,
		log = AdminLog.open(testing),
		current = function(userId)
			local player = Players:GetPlayerByUserId(userId)
			return if player then PlayerDataService.ownSave(player) else nil
		end,
		given = function(userId, data, grant)
			local player = Players:GetPlayerByUserId(userId)
			if player then
				if grant.kind == "Product" and grant.id == "AuctionSlot" then
					-- As its receipt does (ShopService): any change to it says "AUCTION SLOT ADDED" (AuctionPage).
					player:SetAttribute("AuctionSlotsBought", data.auction.slots)
				end
				PlayerDataService.changed(player)
				showGifts(player, data)
			end
		end,
	})

	PlayerDataService.setAdminHandler(function(player, data, message, processed)
		desk.arrive(player.UserId, data, message, processed)
	end)
	Players.PlayerRemoving:Connect(function(player)
		desk.forget(player.UserId)
	end)
	task.spawn(function()
		while true do
			task.wait(RETRY_EVERY)
			desk.retry()
		end
	end)

	remote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown, extra: unknown)
		if action == "Hello" then
			if PlayerDataService.waitFor(player) then
				showGifts(player, PlayerDataService.ownSave(player))
			end
			return
		elseif action == "Seen" then
			local own = PlayerDataService.ownSave(player)
			if own then
				Grants.markSeen(own, value)
			end
			return
		end
		-- Everything else is only for admins, whatever a client sends. The desk checks it again.
		if not GrantService.may(player.UserId, testing) then
			return
		end
		if action == "Find" then
			remote:FireClient(player, "Found", desk.find(player.UserId, value))
		elseif action == "Give" then
			remote:FireClient(player, "Gave", desk.give(player.UserId, player.Name, value, extra))
		elseif action == "Log" then
			remote:FireClient(player, "Log", desk.log(player.UserId, value))
		end
	end)
end

return GrantService
