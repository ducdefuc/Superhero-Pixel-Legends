--!strict
-- The leaderboards on this server (docs/LEADERBOARD.md): sends the players' scores when their save
-- loads, every POST_EVERY, when they open the page and when they leave, and answers the page. Scores
-- always come from a player's own save, never admin mode's throwaway one.
--
-- Leaderboard remote, client to server:
--   "Board" (boardId, from): a board's rows from place `from` on (LeaderboardConfig.PAGE of them).
--   "Card" (userId, heroId): the card of a player on a board, for when their row is tapped, with the
--     hero of that row on the HERO board (nil on the others).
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
-- Requests in the current second.
local asked: { [Player]: { since: number, count: number } } = {}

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
	local isHeroes = board.id == "Hero"
	local rows = if isHeroes then LeaderboardStore.heroRows(store) else (LeaderboardStore.rows(store, board.id))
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
	local cards, missing = LeaderboardStore.known(store, userIds)
	-- Their own picture, for their row at the bottom.
	local own = LeaderboardStore.known(store, { player.UserId })[player.UserId]
	cards[player.UserId] = cards[player.UserId] or own
	local view = Rules.view(board.id, rows, from, cards, player.UserId, score)
	-- The HERO board has read what it could already.
	view.waiting = #missing > 0 and not isHeroes
	remote:FireClient(player, "Board", view)
	if view.waiting then
		LeaderboardStore.readCards(store, missing)
		if player.Parent == Players then
			cards = LeaderboardStore.known(store, userIds)
			cards[player.UserId] = cards[player.UserId] or own
			remote:FireClient(player, "Board", Rules.view(board.id, rows, from, cards, player.UserId, score))
		end
	end
end

local function answerCard(remote: RemoteEvent, player: Player, userId: unknown, heroId: unknown)
	-- Only players on the boards, and their own: nobody can have the server read any card they like.
	if typeof(userId) ~= "number" or (userId ~= player.UserId and not LeaderboardStore.listed(store, userId)) then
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
			player = card.player,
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
