--!strict
-- The leaderboards on this server (docs/LEADERBOARD.md): sends the players' scores when their save
-- loads, every POST_EVERY, when they open the page and when they leave, and answers the page. Scores
-- always come from a player's own save, never admin mode's throwaway one.
--
-- Leaderboard remote, client to server:
--   "Board" (boardId, from): a board's rows from place `from` on (LeaderboardConfig.PAGE of them).
--   "Card" (userId, heroId): the card of a player on a board, for when their row is tapped, with the
--     hero of that row on the HERO board (nil on the others). Also a member of the player's guild (letSee).
-- Server to client:
--   "Board" (view): LeaderboardRules.BoardView. If some rows' cards still have to be read it comes
--     twice: at once with `waiting` on, and again when they're in.
--   "Card" (card): LeaderboardRules.CardView.
--   "Failed" (action, value): that request couldn't be answered.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Features.Leaderboard.LeaderboardConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local Rules = require(ReplicatedStorage.Features.Leaderboard.LeaderboardRules)
local LeaderboardProgress = require(script.Parent.LeaderboardProgress)
local LeaderboardStore = require(script.Parent.LeaderboardStore)
local PlayerDataService = require(script.Parent.Parent.PlayerData.PlayerDataService)
local PlayersService = require(script.Parent.Parent.Players.PlayersService)
local VipPrivacy = require(script.Parent.Parent.Players.VipPrivacy)

type SaveData = PlayerDataTypes.SaveData

local LeaderboardService = {}

local isStudio = RunService:IsStudio()
local store = LeaderboardStore.new(if isStudio then LeaderboardStore.standIn() else LeaderboardStore.roblox())
-- The os.clock() a player's numbers were last worked out, and last sent.
local notedAt: { [Player]: number } = {}
local sentAt: { [Player]: number } = {}
-- Players whose save is loaded and whose last numbers haven't been taken yet: a closing server waits
-- for them.
local open: { [Player]: boolean } = {}
-- When a player's numbers were last sent because they switched HIDE MY VIP, and who waits for the next time.
local resentAt: { [Player]: number } = {}
local resending: { [Player]: boolean } = {}
-- Requests in the current second.
local asked: { [Player]: { since: number, count: number } } = {}

-- Who may see a player's card besides those who have them on a board.
local seers: { (viewer: Player, userId: number) -> boolean } = {}

-- Lets `check` say who else may see whose card.
function LeaderboardService.letSee(check: (viewer: Player, userId: number) -> boolean)
	table.insert(seers, check)
end

function LeaderboardService.store(): LeaderboardStore.Store
	return store
end

-- Works out the player's numbers from their own save.
local function note(player: Player, data: SaveData)
	-- Counts the time played up to now into the save.
	PlayerDataService.playtime(player)
	local numbers, powers = LeaderboardProgress.numbers(data)
	local heroes: { Rules.RankedHero } = {}
	for index = 1, math.min(#powers, Config.SIZE) do
		local hero = PlayersService.heroCard(data, powers[index].heroId)
		if hero then
			table.insert(heroes, { hero = hero, power = powers[index].power })
		end
	end
	LeaderboardStore.note(store, player.UserId, Rules.scores(numbers), {
		player = PlayersService.cardOf(player, data),
		heroes = heroes,
		seen = os.time(),
	})
	notedAt[player] = os.clock()
end

-- Sends the player's scores on now and then while they're here.
local function follow(player: Player)
	if PlayerDataService.waitFor(player) == nil then
		return
	end
	open[player] = true
	while player.Parent == Players do
		local data = PlayerDataService.ownSave(player)
		if data then
			note(player, data)
			sentAt[player] = os.clock()
			LeaderboardStore.send(store, player.UserId)
		end
		task.wait(Config.POST_EVERY)
	end
end

-- Sends the player's card and scores after they switched HIDE MY VIP, without waiting for POST_EVERY. Yields.
local function resend(player: Player)
	if resending[player] then
		return
	end
	resending[player] = true
	task.wait(math.max(0, (resentAt[player] or -math.huge) + Config.RESEND_GAP - os.clock()))
	resending[player] = nil
	local data = PlayerDataService.ownSave(player)
	if data == nil or not open[player] or player.Parent ~= Players then
		return
	end
	resentAt[player] = os.clock()
	sentAt[player] = os.clock()
	note(player, data)
	LeaderboardStore.send(store, player.UserId)
end

-- A card as this player may see it (VipPrivacy).
local function cardFor(card: Rules.Card, viewer: Player): Rules.Card
	local sees = card.player.userId == viewer.UserId or VipPrivacy.sees(viewer)
	return { player = VipPrivacy.cardFor(card.player, sees), heroes = card.heroes, seen = card.seen }
end

local function mayAsk(player: Player): boolean
	local now = os.clock()
	local window = asked[player]
	if window == nil or now - window.since >= 1 then
		asked[player] = { since = now, count = 1 }
		return true
	end
	window.count += 1
	return window.count <= Config.REQUESTS_PER_SECOND
end

local function answerBoard(remote: RemoteEvent, player: Player, value: unknown, start: unknown)
	local board = Rules.board(value)
	local from = if start == nil then 1 else start
	if board == nil or typeof(from) ~= "number" or from % 1 ~= 0 or from < 1 or from > Config.SIZE then
		remote:FireClient(player, "Failed", "Board", value)
		return
	end
	-- Their own numbers first, so they see what they just did.
	local data = PlayerDataService.ownSave(player)
	if data and os.clock() - (notedAt[player] or -math.huge) >= Config.NOTE_GAP then
		note(player, data)
		if os.clock() - (sentAt[player] or -math.huge) >= Config.ASK_POST_GAP then
			sentAt[player] = os.clock()
			task.spawn(LeaderboardStore.send, store, player.UserId)
		end
	end
	local isHeroes, isVip = board.id == "Hero", board.id == "Vip"
	local rows = if isHeroes
		then LeaderboardStore.heroRows(store)
		elseif isVip and VipPrivacy.sees(player) then LeaderboardStore.vipRows(store)
		else (LeaderboardStore.rows(store, board.id))
	if player.Parent ~= Players then
		return
	elseif rows == nil then
		remote:FireClient(player, "Failed", "Board", value)
		return
	end
	local userIds: { number } = {}
	for index = from, math.min(from + Config.PAGE - 1, #rows) do
		table.insert(userIds, rows[index].userId)
	end
	local score = LeaderboardStore.scoreOf(store, player.UserId, board.id)
	if isVip and score == 0 then
		-- Their own level, also while they hide it from others.
		score = LeaderboardStore.scoreOf(store, player.UserId, Config.HIDDEN_VIP)
	end
	local cards, missing = LeaderboardStore.known(store, userIds)
	-- Their own picture, for their row at the bottom.
	local own = LeaderboardStore.known(store, { player.UserId })[player.UserId]
	local function viewOf(some: { [number]: Rules.Card }): Rules.BoardView
		some[player.UserId] = some[player.UserId] or own
		local seen: { [number]: Rules.Card } = {}
		for userId, card in some do
			seen[userId] = cardFor(card, player)
		end
		return Rules.view(board.id, rows, from, seen, player.UserId, score)
	end
	local view = viewOf(cards)
	-- The HERO board has read what it could already.
	view.waiting = #missing > 0 and not isHeroes
	remote:FireClient(player, "Board", view)
	if view.waiting then
		LeaderboardStore.readCards(store, missing)
		if player.Parent == Players then
			remote:FireClient(player, "Board", viewOf((LeaderboardStore.known(store, userIds))))
		end
	end
end

local function maySee(player: Player, userId: number): boolean
	if userId == player.UserId or LeaderboardStore.listed(store, userId, VipPrivacy.sees(player)) then
		return true
	end
	for _, check in seers do
		if check(player, userId) then
			return true
		end
	end
	return false
end

local function answerCard(remote: RemoteEvent, player: Player, userId: unknown, heroId: unknown)
	-- Only players on the boards, their guild's and their own: nobody can have the server read any card they like.
	if typeof(userId) ~= "number" or not maySee(player, userId) then
		remote:FireClient(player, "Failed", "Card", userId)
		return
	end
	local cards, missing = LeaderboardStore.known(store, { userId })
	if cards[userId] == nil and #missing > 0 then
		LeaderboardStore.readCards(store, missing)
		cards = LeaderboardStore.known(store, { userId })
	end
	if player.Parent ~= Players then
		return
	end
	local card = cards[userId]
	if card then
		local view: Rules.CardView = {
			player = cardFor(card, player).player,
			hero = if typeof(heroId) == "string" then Rules.heroOn(card, heroId) else nil,
			seen = card.seen,
		}
		remote:FireClient(player, "Card", view)
	else
		remote:FireClient(player, "Failed", "Card", userId)
	end
end

function LeaderboardService.start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Leaderboard") :: RemoteEvent
	remote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown, extra: unknown)
		if action ~= "Board" and action ~= "Card" then
			return
		elseif not mayAsk(player) then
			remote:FireClient(player, "Failed", action, value)
		elseif action == "Board" then
			answerBoard(remote, player, value, extra)
		else
			answerCard(remote, player, value, extra)
		end
	end)

	VipPrivacy.onChanged(resend)
	Players.PlayerAdded:Connect(follow)
	for _, player in Players:GetPlayers() do
		task.spawn(follow, player)
	end
	-- Their last numbers, read before the save is let go and sent without holding it up.
	PlayerDataService.onLeaving(function(player: Player, data: SaveData)
		note(player, data)
		LeaderboardStore.left(store, player.UserId)
		task.spawn(LeaderboardStore.send, store, player.UserId)
		open[player] = nil
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		asked[player] = nil
		sentAt[player] = nil
		resentAt[player] = nil
		-- After the leaving handler above, which may come later.
		task.delay(Config.BOARD_KEEP, function()
			notedAt[player] = nil
			-- Still open only if their save was taken over by another server.
			open[player] = nil
		end)
	end)
	if not isStudio then
		game:BindToClose(function()
			local deadline = os.clock() + Config.CLOSE_WAIT
			while (next(open) ~= nil or LeaderboardStore.isSending(store)) and os.clock() < deadline do
				task.wait()
			end
		end)
	end
end

return LeaderboardService
