--!strict
-- The friends bonus: every Roblox friend in the same server adds ShopConfig.FRIEND_GEMS (+5%) to
-- the gems a fight pays, up to ShopConfig.FRIEND_MAX friends (+25%). Who is friends with whom is
-- asked once, when someone joins (Player:IsFriendsWith, a web call). Each player's count goes on the
-- Player as the "FriendsHere" attribute (the FRIENDS button beside the battle shows it) and into
-- their PlayerView (friendsHere), and Passes.gemTimes counts it through Passes.friendsOf.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)

local FriendBonus = {}

-- Each player's friends in the server (both ways round).
local friends: { [Player]: { [Player]: true } } = {}

-- How many of `player`'s friends are here now.
local function countOf(player: Player): number
	local mine = friends[player]
	if mine == nil then
		return 0
	end
	local count = 0
	for other in mine do
		if other.Parent == Players then
			count += 1
		end
	end
	return count
end

-- Puts `player`'s count on the Player and sends a fresh PlayerView if it changed.
local function refresh(player: Player)
	if player.Parent ~= Players then
		return
	end
	local count = countOf(player)
	if player:GetAttribute("FriendsHere") ~= count then
		player:SetAttribute("FriendsHere", count)
		PlayerDataService.changed(player)
	end
end

local function areFriends(a: Player, b: Player): boolean
	local ok, result = pcall(function()
		return a:IsFriendsWith(b.UserId)
	end)
	return ok and result == true
end

local function onPlayerAdded(player: Player)
	friends[player] = friends[player] or {}
	player:SetAttribute("FriendsHere", 0)
	for _, other in Players:GetPlayers() do
		if other ~= player then
			task.spawn(function()
				if areFriends(player, other) and player.Parent == Players and other.Parent == Players then
					friends[player] = friends[player] or {}
					friends[other] = friends[other] or {}
					friends[player][other] = true
					friends[other][player] = true
					refresh(player)
					refresh(other)
				end
			end)
		end
	end
end

local function onPlayerRemoving(player: Player)
	local mine = friends[player]
	friends[player] = nil
	if mine then
		for other in mine do
			local theirs = friends[other]
			if theirs then
				theirs[player] = nil
			end
			-- Counted once they're gone.
			task.defer(refresh, other)
		end
	end
end

-- The save's owner's count: whichever player in the server plays with that save (their own or
-- admin mode's).
local function friendsOf(owner: Passes.Owner): number
	local save: any = owner
	for _, player in Players:GetPlayers() do
		if PlayerDataService.get(player) == save or PlayerDataService.ownSave(player) == save then
			return countOf(player)
		end
	end
	return 0
end

function FriendBonus.start()
	Passes.friendsOf = friendsOf
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return FriendBonus
