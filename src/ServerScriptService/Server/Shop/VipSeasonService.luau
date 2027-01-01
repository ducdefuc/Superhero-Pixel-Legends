--!strict
-- The VIP seasons on this server (docs/VIP_SEASONS.md): counts what players spend, gives the rewards they claim, ends
-- a season for them, and answers TOP SPENDERS. The points and prizes are always the player's own save's, never admin
-- mode's throwaway one.
--
-- VipSeason remote, client to server: "Claim" (a reward's place in VipSeasonConfig.REWARDS), "Skin" (a skin's id, for
-- a pick), "Top". Server to client: "Claimed" (the reward's place), "SkinGot" (skin id), "Ended" (season, Infinity
-- Gems, gems: the rewards that came by themselves), "Won" (VipSeason.Won), "Top" (VipSeason.TopView; nil if the
-- ladder can't be read) and "Refused" (why).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Features.Shop.VipSeasonConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local VipSeason = require(ReplicatedStorage.Features.Shop.VipSeason)
local ArenaClock = require(script.Parent.Parent.Arena.ArenaClock)
local LeaderboardService = require(script.Parent.Parent.Leaderboard.LeaderboardService)
local LeaderboardStore = require(script.Parent.Parent.Leaderboard.LeaderboardStore)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local PlayersService = require(script.Parent.Parent.Players.PlayersService)
local Progress = require(script.Parent.Parent.PlayerData.Progress)
local ShopLog = require(script.Parent.ShopLog)
local GemFlow = require(script.Parent.Parent.Analytics.GemFlow)
local VipPrivacy = require(script.Parent.Parent.Players.VipPrivacy)
local VipSeasonSamples = require(script.Parent.VipSeasonSamples)
local VipSeasonStore = require(script.Parent.VipSeasonStore)

type SaveData = PlayerDataTypes.SaveData
type TopRow = VipSeason.TopRow

local VipSeasonService = {}

local isStudio = RunService:IsStudio()
local store = VipSeasonStore.new(if isStudio then VipSeasonStore.standIn() else VipSeasonStore.roblox(), ArenaClock.now)
local remote: RemoteEvent
-- Players whose places are being looked up, and when each last asked for something.
local settling: { [Player]: boolean } = {}
local askedAt: { [Player]: number } = {}
-- The least time between two requests of a player.
local MIN_GAP = 0.3

function VipSeasonService.store(): VipSeasonStore.Store
	return store
end

-- Ends the season that's over for the player's own save. Returns whether one did.
local function roll(player: Player, data: SaveData): boolean
	local ended = VipSeason.roll(data, ArenaClock.now())
	if ended == nil then
		return false
	end
	if ended.value then
		-- The ladder has it already, unless their last server didn't get to it.
		VipSeasonStore.note(store, ended.season, player.UserId, ended.value)
	end
	if #ended.rewards > 0 then
		GemFlow.note(data, "Gems", ended.gems, "VIP")
		GemFlow.note(data, "Infinity Gems", ended.infinityGems, "VIP")
		ShopLog.add(data, "VipSeasonEnd", `S{ended.season}`, ended.infinityGems, 0)
		remote:FireClient(player, "Ended", ended.season, ended.infinityGems, ended.gems)
	end
	return true
end

-- Counts `robux` the player just spent on a developer product, in their own save (ShopService).
function VipSeasonService.spent(player: Player, data: SaveData, robux: number)
	roll(player, data)
	VipSeason.addRobux(data, robux, ArenaClock.now())
end

-- Brings the season and the ladder up to date with the player's own save, after it's loaded or its passes or points
-- changed (ShopService). `bought` is the gamepass they just bought.
function VipSeasonService.sync(player: Player, data: SaveData, bought: string?)
	roll(player, data)
	local now = ArenaClock.now()
	VipSeason.syncPasses(data, now, bought)
	local clock = VipSeason.clock(now)
	if clock.open then
		VipSeasonStore.note(store, clock.season, player.UserId, VipSeason.ladder(data, now))
		task.spawn(VipSeasonStore.send, store)
	end
end

-- Gives the player what the finished seasons' places won, once the winners are known. Yields.
local function settle(player: Player, data: SaveData)
	if settling[player] or #data.vip.season.awaiting == 0 then
		return
	end
	settling[player] = true
	for _, season in table.clone(data.vip.season.awaiting) do
		local winners = VipSeasonStore.winners(store, season)
		local profile = PlayerDataService.profileOf(player)
		if profile == nil or profile.Data ~= data or not profile:IsActive() then
			break
		elseif winners == nil then
			continue
		end
		local won = VipSeason.settle(data, season, winners, player.UserId)
		if won then
			GemFlow.note(data, "Gems", won.gems, "VIP")
			ShopLog.add(data, "VipSeasonWon", `S{season} #{won.place}`, 0, 0)
			VipPrivacy.update(player, data)
			PlayerDataService.changed(player)
			remote:FireClient(player, "Won", won)
		end
		profile:Save()
	end
	settling[player] = nil
end

local function check(player: Player)
	local data = PlayerDataService.ownSave(player)
	if data == nil then
		return
	end
	if roll(player, data) then
		PlayerDataService.changed(player)
	end
	settle(player, data)
end

local function claim(player: Player, index: unknown)
	local data = PlayerDataService.get(player)
	if data == nil then
		return
	end
	if data == PlayerDataService.ownSave(player) and roll(player, data) then
		PlayerDataService.changed(player)
	end
	local now = ArenaClock.now()
	if not VipSeason.clock(now).open then
		remote:FireClient(player, "Refused", "THE SEASON HASN'T STARTED")
		return
	elseif data.passes.VIP == nil then
		remote:FireClient(player, "Refused", "SEASON REWARDS NEED THE VIP PASS")
		return
	end
	local reward = VipSeason.claim(data, index, now)
	if reward == nil then
		remote:FireClient(player, "Refused", "THAT REWARD ISN'T READY")
		return
	end
	GemFlow.note(data, "Gems", reward.gems or 0, "VIP")
	GemFlow.note(data, "Infinity Gems", reward.infinityGems, "VIP")
	ShopLog.add(data, "VipSeason", `S{data.vip.season.season} R$ {reward.robux}`, reward.infinityGems, 0)
	PlayerDataService.changed(player)
	remote:FireClient(player, "Claimed", index)
end

local function pickSkin(player: Player, skinId: unknown)
	local data = PlayerDataService.get(player)
	if data == nil then
		return
	end
	if not VipSeason.pickSkin(data, skinId, Progress.giveSkinItem) then
		remote:FireClient(player, "Refused", "YOU CAN'T PICK THAT SKIN")
		return
	end
	ShopLog.add(data, "VipSeasonSkin", skinId :: string, 0, 0)
	PlayerDataService.changed(player)
	remote:FireClient(player, "SkinGot", skinId)
end

-- A row as `viewer` may see it.
local function rowFor(place: number, userId: number, viewer: Player): TopRow
	local row: TopRow = { place = place, me = if userId == viewer.UserId then true else nil }
	local sample = VipSeasonSamples.rows[userId]
	if sample then
		row.name, row.look, row.hidden = sample.name, sample.look, sample.hidden
		return row
	end
	-- The leaderboards' card can be some minutes old, so someone here gets theirs as it is now.
	local here = Players:GetPlayerByUserId(userId)
	local own = if here then PlayerDataService.ownSave(here) else nil
	local cards = LeaderboardStore.known(LeaderboardService.store(), { userId })
	local card = if here and own
		then PlayersService.cardOf(here, own)
		elseif cards[userId] then cards[userId].player
		else nil
	local hides = card ~= nil and card.hiddenVip ~= nil
	local sees = row.me == true or VipPrivacy.sees(viewer)
	if hides and not sees then
		row.hidden = true
	elseif card then
		local shown = VipPrivacy.cardFor(card, sees)
		row.name = shown.displayName
		row.look = {
			icon = shown.icon,
			vipBorder = shown.vipBorder or shown.vip,
			vipCrown = shown.vipCrown or shown.vip,
		}
	end
	return row
end

local function answerTop(player: Player)
	local clock = VipSeason.clock(ArenaClock.now())
	if not clock.open then
		remote:FireClient(player, "Top", { season = clock.season, rows = {} })
		return
	end
	if isStudio then
		VipSeasonSamples.fill(store, clock.season)
	end
	local entries = VipSeasonStore.top(store, clock.season)
	if entries == nil then
		remote:FireClient(player, "Top", nil)
		return
	end
	local userIds: { number } = {}
	local place: number? = nil
	for index, entry in entries do
		if index <= Config.WINNERS and VipSeasonSamples.rows[entry.userId] == nil then
			table.insert(userIds, entry.userId)
		end
		if entry.userId == player.UserId then
			place = index
		end
	end
	local cards = LeaderboardService.store()
	local _, missing = LeaderboardStore.known(cards, userIds)
	if #missing > 0 then
		LeaderboardStore.readCards(cards, missing)
	end
	if player.Parent ~= Players then
		return
	end
	local rows: { TopRow } = {}
	for index = 1, math.min(#entries, Config.WINNERS) do
		table.insert(rows, rowFor(index, entries[index].userId, player))
	end
	local view: VipSeason.TopView = { season = clock.season, rows = rows, place = place }
	remote:FireClient(player, "Top", view)
end

function VipSeasonService.start()
	remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("VipSeason") :: RemoteEvent
	remote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown)
		local now = os.clock()
		if now - (askedAt[player] or -math.huge) < MIN_GAP then
			return
		end
		askedAt[player] = now
		if action == "Claim" then
			claim(player, value)
		elseif action == "Skin" then
			pickSkin(player, value)
		elseif action == "Top" then
			answerTop(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		askedAt[player] = nil
		settling[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(Config.CHECK_EVERY)
			for _, player in Players:GetPlayers() do
				task.spawn(check, player)
			end
			task.spawn(VipSeasonStore.send, store)
			VipSeasonStore.tidy(store, function(userId: number): boolean
				return Players:GetPlayerByUserId(userId) ~= nil
			end)
		end
	end)
	if not isStudio then
		game:BindToClose(function()
			local deadline = os.clock() + Config.CLOSE_WAIT
			while VipSeasonStore.isSending(store) and os.clock() < deadline do
				task.wait()
			end
		end)
	end
end

return VipSeasonService
