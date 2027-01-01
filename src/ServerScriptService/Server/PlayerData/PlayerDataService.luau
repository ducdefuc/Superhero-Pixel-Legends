--!strict
-- Loads each player's save when they join, keeps it while they play and saves it when they leave.
-- Saving is ProfileStore's (src/ServerScriptService/Vendor): it saves every few minutes, when the
-- player leaves and when the server shuts down, and locks a save to one server at a time, so
-- progress can't be copied by playing on two servers at once. The client is only told the numbers
-- it shows (PlayerData remote); every change is made here. Admin mode (AdminService) can swap in a
-- throwaway save for a while (useAdminSave): the game then plays with it and the real save waits.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local PlayerDataConfig = require(ReplicatedStorage.Features.PlayerData.PlayerDataConfig)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local ProfileStore = require(ServerScriptService.Vendor.ProfileStore)
local StoryConfig = require(ReplicatedStorage.Features.Story.StoryConfig)
local Armory = require(script.Parent.Parent.Gear.Armory)
local GearUpgrade = require(ReplicatedStorage.Features.Gear.GearUpgrade)
local GearTypes = require(ReplicatedStorage.Features.Gear.GearTypes)
local TradeJournal = require(script.Parent.Parent.Trade.TradeJournal)
local Progress = require(script.Parent.Progress)
local StoryProgress = require(script.Parent.Parent.Story.StoryProgress)
local BossRushProgress = require(script.Parent.Parent.BossRush.BossRushProgress)
local RewardsProgress = require(script.Parent.Parent.Rewards.RewardsProgress)
local RoutinesProgress = require(script.Parent.Parent.Routines.RoutinesProgress)
local GemFlow = require(script.Parent.Parent.Analytics.GemFlow)
local SettingsConfig = require(ReplicatedStorage.Features.Settings.SettingsConfig)
local Waves = require(ReplicatedStorage.Features.Battle.Waves)

type SaveData = PlayerDataTypes.SaveData
type WaveRewards = PlayerDataTypes.WaveRewards
type StoryResult = PlayerDataTypes.StoryResult
type StoryDrop = PlayerDataTypes.StoryDrop
type BossRushResult = PlayerDataTypes.BossRushResult
type Profile = ProfileStore.Profile<SaveData>

local store = ProfileStore.New(PlayerDataConfig.STORE_NAME, Progress.template())
-- Studio playtests get a throwaway save that owns every hero (PlayerDataConfig.STUDIO_TEST_SAVE):
-- ProfileStore's mock store, which lives in the server's memory and never reaches the DataStore.
local testSave = RunService:IsStudio() and PlayerDataConfig.STUDIO_TEST_SAVE
local profiles: { [Player]: Profile } = {}
-- Players whose save is being loaded, so it's only loaded once.
local loading: { [Player]: boolean } = {}
-- Admin mode's throwaway save, for players who have it on (AdminService): while they do, it's the
-- save the game plays with (get, waitFor and everything here) and their own save waits untouched.
-- It's only kept in the server's memory.
local adminSaves: { [Player]: SaveData } = {}
-- The os.clock() up to which each player's time here is counted in their own save's playtime.
local counted: { [Player]: number } = {}
-- How often the time played goes into the save (it's also counted when they leave).
local PLAYTIME_EVERY = 60
local remote: RemoteEvent
-- The Robux shop's hooks (ShopService): called with each player once their own save is loaded, and
-- for each message another server or player sent to their save (ProfileStore:MessageAsync: gifts).
local loadedHandlers: { (Player, SaveData) -> () } = {}
-- Called with each player who leaves and their own save, just before it's let go (onLeaving).
local leavingHandlers: { (Player, SaveData) -> () } = {}
local auctionHandler: ((Player, SaveData, any, () -> ()) -> ())? = nil
local guildHandler: ((Player, SaveData, any, () -> ()) -> ())? = nil
local adminHandler: ((Player, SaveData, any, () -> ()) -> ())? = nil
local messageHandler: ((Player, SaveData, any, () -> ()) -> ())? = nil
-- Rolls story drops (StoryProgress).
local storyRandom = Random.new()
-- Rolls Boss Rush drops (BossRushProgress).
local rushRandom = Random.new()

local PlayerDataService = {}

local function keyFor(player: Player): string
	return `Player_{player.UserId}`
end

-- The save the player plays with: admin mode's if they have it on, else their own (nil until it's
-- loaded).
local function dataOf(player: Player): SaveData?
	local profile = profiles[player]
	if profile == nil then
		return nil
	end
	return adminSaves[player] or profile.Data
end

-- Adds the whole seconds the player has been here since the last count to their own save's
-- playtime (admin mode's throwaway save doesn't get it) and to the playtime bar's day (admin mode's
-- save gets that too, so its bar moves). Returns whether that filled the bar.
local function countPlaytime(player: Player): boolean
	local profile = profiles[player]
	local since = counted[player]
	if profile == nil or since == nil then
		return false
	end
	local seconds = math.floor(os.clock() - since)
	if seconds <= 0 then
		return false
	end
	counted[player] = since + seconds
	profile.Data.playtime += seconds
	local now = os.time()
	local filled = RewardsProgress.played(profile.Data, seconds, now)
	local adminSave = adminSaves[player]
	if adminSave then
		filled = RewardsProgress.played(adminSave, seconds, now)
	end
	return filled
end

local function push(player: Player, rewards: WaveRewards?)
	-- The screen counts the playtime bar on from here, so it's told the time up to now.
	countPlaytime(player)
	local data = dataOf(player)
	if data then
		remote:FireClient(player, "Data", Progress.view(data), rewards)
	end
end

-- Runs the onLeaving handlers with the player's own save.
local function runLeaving(player: Player, profile: Profile)
	for _, handler in leavingHandlers do
		local ok, err = pcall(handler, player, profile.Data)
		if not ok then
			warn(`[PlayerData] A leaving handler failed for {player.UserId}: {err}`)
		end
	end
end

-- Hands the profile's messages (gifts) to the shop's handler, once one is set.
local function listenForMessages(player: Player, profile: Profile)
	local handler = messageHandler
	if handler == nil then
		return
	end
	profile:MessageHandler(function(message: any, processed: () -> ())
		if profiles[player] == profile and profile:IsActive() then
			if type(message) == "table" and message.kind == "Auction" then
				if auctionHandler then
					auctionHandler(player, profile.Data, message, processed)
				end
			elseif type(message) == "table" and message.kind == "Guild" then
				if guildHandler then
					guildHandler(player, profile.Data, message, processed)
				end
			elseif type(message) == "table" and message.kind == "AdminGift" then
				if adminHandler then
					adminHandler(player, profile.Data, message, processed)
				end
			else
				handler(player, profile.Data, message, processed)
			end
		end
	end)
end

local function onPlayerAdded(player: Player)
	if loading[player] or profiles[player] then
		return
	end
	loading[player] = true
	local profile = if testSave
		then store.Mock:StartSessionAsync(keyFor(player))
		else store:StartSessionAsync(keyFor(player), {
			-- Stop trying if they leave while it loads.
			Cancel = function()
				return player.Parent ~= Players
			end,
		})
	loading[player] = nil
	if profile == nil then
		-- They left, or the save couldn't be loaded (Roblox's data service is down, or the save is
		-- still open on a server that won't let go of it).
		if player.Parent == Players then
			player:Kick("Your progress couldn't be loaded. Please rejoin in a moment.")
		end
		return
	end
	profile:AddUserId(player.UserId)
	-- Saves made before a field existed get it now.
	profile:Reconcile()
	-- Resolve any interrupted exchange before another system can use this inventory.
	if profile.Data.pendingTrade and not TradeJournal.recover(profile.Data) then
		profile:EndSession()
		if player.Parent == Players then
			player:Kick("Your trade is still being verified. Please rejoin in a moment.")
		end
		return
	end
	Progress.normalize(profile.Data)
	if testSave and PlayerDataConfig.STUDIO_NEW_PLAYER then
		warn(`[dev] {player.Name} starts as a brand-new player (PlayerDataConfig.STUDIO_NEW_PLAYER)`)
	elseif testSave then
		Progress.giveAllHeroes(profile.Data)
		warn(
			`[dev] {player.Name} is on Studio's test save: every hero owned, nothing is kept after the playtest (PlayerDataConfig.STUDIO_TEST_SAVE)`
		)
	end
	profile.OnSessionEnd:Connect(function()
		-- A closing server ends every session itself, maybe before PlayerRemoving gets here. (When
		-- PlayerRemoving came first the profile is already gone from the list.)
		if ProfileStore.IsClosing and profiles[player] == profile then
			runLeaving(player, profile)
		end
		profiles[player] = nil
		-- Ends while they're still here only if their save was opened on another server.
		if player.Parent == Players then
			player:Kick("Your progress was opened somewhere else. Please rejoin.")
		end
	end)
	-- Keep the profile private until the shop has resolved the passes that affect
	-- offline rewards, saved speed and the first battle.
	local data = profile.Data
	for _, handler in loadedHandlers do
		local ok, err = pcall(handler, player, data)
		if not ok then
			warn(`[PlayerData] A loaded handler failed for {player.UserId}: {err}`)
		end
	end
	if not profile:IsActive() then
		return
	end
	if player.Parent ~= Players then
		profile:EndSession()
		return
	end
	profiles[player] = profile
	counted[player] = os.clock()
	-- Offline rewards for the time since they were last here (PlayerDataConfig.offlineGems).
	local now = os.time()
	local away = if data.lastSeen > 0 then now - data.lastSeen else 0
	local offline = Passes.gems(data, PlayerDataConfig.offlineGems(data.bestWave, away))
	data.lastSeen = now
	if offline > 0 then
		data.gems += offline
		GemFlow.note(data, "Gems", offline, "Offline Reward")
	end
	listenForMessages(player, profile)
	push(player)
	if offline > 0 then
		remote:FireClient(player, "Offline", offline, math.min(away, PlayerDataConfig.OFFLINE_MAX_HOURS * 3600))
	end
end

-- The Robux shop (ShopService): `handler` runs with each player's own save once it's loaded (before
-- the screen is first told), for players who join from now on.
function PlayerDataService.onLoaded(handler: (Player, SaveData) -> ())
	table.insert(loadedHandlers, handler)
	for player, profile in profiles do
		task.spawn(handler, player, profile.Data)
	end
end

-- The leaderboards (LeaderboardService): `handler` runs with the own save of each player who leaves,
-- complete with their last fight and time played, just before it's let go. It mustn't yield: the save
-- waits for it.
function PlayerDataService.onLeaving(handler: (Player, SaveData) -> ())
	table.insert(leavingHandlers, handler)
end

-- The Robux shop (ShopService): `handler` gets every message sent to a player's save
-- (PlayerDataService.message), with their own save; it calls `processed` once it has dealt with it,
-- or the message comes again.
function PlayerDataService.setAuctionHandler(handler: (Player, SaveData, any, () -> ()) -> ())
	auctionHandler = handler
end
-- The guilds' own (GuildService), as the auction's.
function PlayerDataService.setGuildHandler(handler: (Player, SaveData, any, () -> ()) -> ())
	guildHandler = handler
end
-- What an admin gave (GrantService), as the auction's.
function PlayerDataService.setAdminHandler(handler: (Player, SaveData, any, () -> ()) -> ())
	adminHandler = handler
end
function PlayerDataService.setMessageHandler(handler: (Player, SaveData, any, () -> ()) -> ())
	messageHandler = handler
	for player, profile in profiles do
		listenForMessages(player, profile)
	end
end

-- Sends `message` to the save of the player with `userId`, in this server or not, even offline
-- (ProfileStore:MessageAsync); a player here gets it within moments. Returns whether it was stored.
-- Yields.
function PlayerDataService.message(userId: number, message: { [string]: any }): boolean
	local key = `Player_{userId}`
	local ok, stored = pcall(function()
		return if testSave then store.Mock:MessageAsync(key, message) else store:MessageAsync(key, message)
	end)
	if not ok then
		warn(`[PlayerData] A message to {userId} failed: {stored}`)
		return false
	end
	local receiver = Players:GetPlayerByUserId(userId)
	local profile = if receiver then profiles[receiver] else nil
	if profile and profile:IsActive() then
		-- A save reads its messages when it saves: save now so it arrives at once.
		profile:Save()
	end
	return stored == true
end

-- How long `peek` waits for the data service.
local PEEK_WAIT = 10

-- The save of the player with `userId`, only to look at (the admin panel): their own while they play here, else a copy of
-- what was last saved, brought up to date as if it had loaded, that never goes back. Returns whether it could be read,
-- the save (nil for someone who never played) and where they are. Yields.
function PlayerDataService.peek(userId: number): (boolean, SaveData?, "Here" | "Elsewhere" | "Away")
	local player = Players:GetPlayerByUserId(userId)
	local own = if player then profiles[player] else nil
	if player then
		local loaded = own ~= nil and own:IsActive()
		return loaded, if loaded and own then own.Data else nil, "Here"
	end
	local key = `Player_{userId}`
	local read, profile = false, nil :: Profile?
	-- It asks again for as long as the data service fails, so it's left to finish by itself.
	task.spawn(function()
		local ok, result = pcall(function(): Profile?
			return if testSave then store.Mock:GetAsync(key) else store:GetAsync(key)
		end)
		read, profile = ok, if ok then result else nil
	end)
	local deadline = os.clock() + PEEK_WAIT
	while not read and os.clock() < deadline do
		task.wait()
	end
	-- A key can hold messages without a save: then no session was ever started on it.
	if not read or profile == nil or profile.SessionLoadCount == 0 then
		return read, nil, "Away"
	end
	local copy = profile
	local ok, err = pcall(function()
		copy:Reconcile()
		Progress.normalize(copy.Data)
	end)
	if not ok then
		warn(`[PlayerData] The save of {userId} couldn't be looked at: {err}`)
		return false, nil, "Away"
	end
	return true, copy.Data, if copy.Session then "Elsewhere" else "Away"
end

-- The player's own profile, waiting for it to load (nil if they leave first or it can't load), for
-- the shop's receipts: Robux purchases always go into the player's own save, even while admin mode
-- is on. Yields.
function PlayerDataService.profileOf(player: Player): Profile?
	while profiles[player] == nil and player.Parent == Players do
		task.wait()
	end
	return profiles[player]
end

-- Non-yielding snapshot for a trade. Never mix a temporary admin inventory with a real save.
function PlayerDataService.tradeProfile(player: Player): Profile?
	local profile = profiles[player]
	if profile and profile:IsActive() and not adminSaves[player] and player.Parent == Players then
		return profile
	end
	return nil
end

-- The player's save, waiting for it to load. Nil if they leave first or it can't be loaded. Don't
-- keep it across a yield: it stops being saved once they leave.
function PlayerDataService.waitFor(player: Player): SaveData?
	while profiles[player] == nil and player.Parent == Players do
		task.wait()
	end
	return dataOf(player)
end

-- The player's save if it's loaded, without waiting. Don't keep it across a yield (see waitFor).
function PlayerDataService.get(player: Player): SaveData?
	return dataOf(player)
end

-- The player's own save, even while admin mode is on (nil until it's loaded). Only admin mode
-- reads it, to start its save from where the player is.
function PlayerDataService.ownSave(player: Player): SaveData?
	local profile = profiles[player]
	return if profile then profile.Data else nil
end

-- Seconds the player has played in all, counting this visit (the player card). 0 until their save
-- is loaded.
function PlayerDataService.playtime(player: Player): number
	countPlaytime(player)
	local profile = profiles[player]
	return if profile then profile.Data.playtime else 0
end

-- Admin mode (AdminService): the game plays with `data` from now on, or with the player's own save
-- again if nil. Tells their screen.
function PlayerDataService.useAdminSave(player: Player, data: SaveData?)
	if profiles[player] == nil then
		return
	end
	adminSaves[player] = data
	push(player)
end

-- Makes `team` the player's saved team if they can field it (Progress.setTeam), and tells their
-- screen. Returns whether it did.
function PlayerDataService.setTeam(player: Player, team: { string }): boolean
	local data = dataOf(player)
	if data == nil or not Progress.setTeam(data, team) then
		return false
	end
	push(player)
	return true
end

-- Saves the Heroes menu's teams and which one fights (Progress.setTeams), and tells their screen.
-- Returns whether it did.
function PlayerDataService.setTeams(player: Player, teams: { { string } }, active: number): boolean
	local data = dataOf(player)
	if data == nil or not Progress.setTeams(data, teams, active) then
		return false
	end
	push(player)
	return true
end

-- Tells the player's screen their numbers after a change made outside this module (a summon, a
-- hatch).
function PlayerDataService.changed(player: Player)
	push(player)
end

-- Gives the player what clearing `wave` is worth and tells their screen.
-- The player's Infinite run was lost on `wave` (BattleService): the save's run starts over.
function PlayerDataService.runLost(player: Player, wave: number)
	local data = dataOf(player)
	if data then
		Progress.runLost(data, wave)
	end
end

function PlayerDataService.waveCleared(player: Player, wave: number)
	local data = dataOf(player)
	if data == nil then
		return
	end
	local rewards = Progress.clearWave(data, wave)
	-- MORE > REWARDS' quests and achievements (RewardsProgress.track).
	RewardsProgress.track(data, "waves", 1)
	RewardsProgress.track(data, "enemies", Waves.enemyCount(wave))
	if Waves.isBossWave(wave) then
		RewardsProgress.track(data, "bossWaves", 1)
	end
	push(player, rewards)
end

-- An enemy (`enemyId`) fell in the story stage `key` the player is fighting on `difficulty`
-- (BattleService): it may drop a piece of the chapter's gear (StoryProgress.rollDrop), which goes
-- straight into the bag, and the player's screen is told. It's sold on the spot (Armory.sellDrop)
-- if AUTO SELL has its rarity and grade ticked (GearUpgrade.autoSells), or if the bag is full.
-- Returns the piece that dropped (nil if none did), the gems it was sold for (0 if it went in the
-- bag), and whether AUTO SELL sold it.
function PlayerDataService.storyDrop(
	player: Player,
	key: string,
	difficulty: StoryConfig.Difficulty,
	enemyId: string
): (StoryDrop?, number, boolean)
	local data = dataOf(player)
	if data == nil then
		return nil, 0, false
	end
	RewardsProgress.track(data, "enemies", 1)
	local gearId = StoryProgress.rollDrop(storyRandom, key, enemyId, difficulty, Passes.dropTimes(data))
	if gearId == nil then
		return nil, 0, false
	end
	local quality = Armory.rollQuality(storyRandom)
	if GearUpgrade.autoSells(data, gearId, quality) then
		local gems = Armory.sellDrop(data, gearId, quality)
		push(player)
		return { gearId = gearId, quality = quality }, gems, true
	end
	local piece = Armory.give(data, gearId, quality)
	if piece == nil then
		local gems = Armory.sellDrop(data, gearId, quality)
		push(player)
		return { gearId = gearId, quality = quality }, gems, false
	end
	push(player)
	return { gearId = piece.gearId, quality = piece.quality }, 0, false
end

-- A story stage ended (BattleService): gives what it's worth (StoryProgress), keeps its best stars
-- and tells the player's screen. `drops` is the gear its enemies dropped into the bag on the way
-- (storyDrop), `sold` and `soldGems` the pieces a full bag sold and their gems, and `autoSold` and
-- `autoSoldGems` the pieces AUTO SELL sold. `stars` overrides what the falls and time earn (SKIP and
-- BEAT FLOOR), and `skipped` (SKIP) pays no player XP. Returns what it gave, or nil if the save isn't
-- loaded or there's no such stage.
function PlayerDataService.stageOver(
	player: Player,
	key: string,
	difficulty: StoryConfig.Difficulty,
	won: boolean,
	falls: number,
	seconds: number,
	drops: { StoryDrop },
	sold: number,
	soldGems: number,
	autoSold: number,
	autoSoldGems: number,
	stars: number?,
	skipped: boolean?
): StoryResult?
	local data = dataOf(player)
	if data == nil then
		return nil
	end
	local result = StoryProgress.finish(
		data,
		key,
		difficulty,
		won,
		falls,
		seconds,
		storyRandom,
		drops,
		sold,
		soldGems,
		stars,
		skipped
	)
	if result then
		result.gearAutoSold = autoSold
		result.gearAutoSoldGems = autoSoldGems
	end
	-- ROUTINES counts the stages fought, won or lost; one that was skipped or beaten at once has its stars given.
	if result and stars == nil then
		RewardsProgress.track(data, "storyPlays", 1)
		if not won then
			push(player)
		end
	end
	if result and won then
		RewardsProgress.track(data, "storyWins", 1)
		if difficulty ~= "Normal" then
			RewardsProgress.track(data, "hardWins", 1)
		end
		push(player)
	end
	return result
end

-- The kill counts immediately. Its pending gear belongs to this attempt only.
function PlayerDataService.bossRushDrop(player: Player, number: number): StoryDrop?
	local data = dataOf(player)
	if data == nil then
		return nil
	end
	RewardsProgress.track(data, "enemies", 1)
	RewardsProgress.track(data, "rushBosses", 1)
	return BossRushProgress.drop(number, rushRandom, Passes.dropTimes(data))
end

-- A Boss Rush run ended (BattleService): pays it into the save (BossRushProgress.finish) and returns
-- what it gave, nil if the save isn't loaded.
function PlayerDataService.bossRushOver(
	player: Player,
	ending: BossRushProgress.Ending,
	beaten: number,
	drops: { StoryDrop },
	seconds: number,
	falls: number
): BossRushResult?
	local data = dataOf(player)
	if data == nil then
		return nil
	end
	local seedsBefore = data.bossRush.seeds
	local result = BossRushProgress.finish(data, ending, beaten, drops, seconds, falls)
	-- MORE > REWARDS counts the CELESTIAL SEEDS earned (the save's own count goes down as they're spent).
	RewardsProgress.track(data, "seeds", data.bossRush.seeds - seedsBefore)
	RewardsProgress.track(data, "rushPlays", 1)
	push(player)
	return result
end

-- BOSS RUSH > CRAFT: spends CELESTIAL SEEDS on boss `number`'s Divine piece (BossRushProgress.craft).
-- Returns the piece, or nil and why.
function PlayerDataService.bossRushCraft(player: Player, number: number): (GearTypes.GearSave?, string)
	local data = dataOf(player)
	if data == nil then
		return nil, "YOUR SAVE ISN'T LOADED YET"
	end
	local piece, reason = BossRushProgress.craft(data, math.floor(number), rushRandom)
	if piece then
		RewardsProgress.track(data, "divineCrafts", 1)
		push(player)
	end
	return piece, reason
end

-- Counts `amount` of a MORE > REWARDS stat (RewardsProgress.track) for something the battle did (an
-- ultimate fired). The screen hears of it with the next change.
function PlayerDataService.track(player: Player, stat: string, amount: number)
	local data = dataOf(player)
	if data then
		RewardsProgress.track(data, stat, amount)
	end
end

-- The player fought in Infinite for `seconds` more, for ROUTINES. Their screen hears of it every minute.
function PlayerDataService.infinitePlayed(player: Player, seconds: number)
	local data = dataOf(player)
	if data and RoutinesProgress.track(data, "infiniteSeconds", seconds) then
		push(player)
	end
end

-- SETTINGS' INFINITE: RESTART AT WAVE: whether clearing `wave` sends the player's Infinite
-- run back to wave 1. If it does, the save's checkpoint goes back to wave 1 too (the best wave
-- stays).
function PlayerDataService.restartsAfter(player: Player, wave: number): boolean
	local data = dataOf(player)
	if data == nil or not data.settings.restartOn or wave < data.settings.restartWave then
		return false
	end
	data.checkpoint = 1
	return true
end

-- Remembers the battle speed and AUTO for next time.
function PlayerDataService.saveSettings(player: Player, speed: number, auto: boolean)
	local data = dataOf(player)
	if data and table.find(BattleConfig.SPEEDS, speed) then
		data.settings.speed = speed
		data.settings.auto = auto
	end
end

-- SETTINGS: keeps one GAME switch or AUDIO volume (SettingsConfig.set) for next time.
-- Returns whether it did.
function PlayerDataService.saveSetting(player: Player, key: unknown, value: unknown): boolean
	local data = dataOf(player)
	return data ~= nil and SettingsConfig.set(data.settings, key, value)
end

-- Run the battle's final damage send before dropping the profile. A separate
-- PlayerRemoving connection cannot guarantee this order across a store yield.
function PlayerDataService.start(beforeRelease: (Player) -> ())
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remote = remotes:WaitForChild("PlayerData") :: RemoteEvent

	remote.OnServerEvent:Connect(
		function(player: Player, action: unknown, value: unknown, extra: unknown, amount: unknown)
			if action == "Get" then
				-- The screen asks once it's ready to show the numbers.
				if PlayerDataService.waitFor(player) then
					push(player)
				end
			elseif action == "LevelUp" then
				-- Legacy single-level shortcut. The battle gets the new level when the menu closes
				-- (BattleService's SetTeam).
				local data = dataOf(player)
				if data and typeof(value) == "string" and Progress.levelUpHero(data, value) then
					push(player)
				end
			elseif action == "UseScroll" then
				-- Uses 1 or more (`amount`, default 1) `extra` scrolls on hero `value` (from the Level
				-- Up popup or the BAG), stopping at MAX_LEVEL so no scrolls are wasted.
				local data = dataOf(player)
				local count = if typeof(amount) == "number" then amount else 1
				if
					data
					and typeof(value) == "string"
					and typeof(extra) == "string"
					and Progress.useScroll(data, value, extra, count)
				then
					push(player)
				end
			elseif action == "Ascend" then
				-- ASCEND in the hero details (docs/ASCENSION.md). The battle takes the ascended hero
				-- when the menu closes (BattleService's SetTeam), as it does a new level.
				local data = dataOf(player)
				if data and typeof(value) == "string" and Progress.ascendHero(data, value) then
					push(player)
				end
			elseif action == "WearSkin" then
				-- SKINS in the hero details: skin `extra` goes on hero `value`, or comes off with "". The
				-- battle takes it when the menu closes, like an ascended hero.
				local data = dataOf(player)
				if data and Progress.wearSkin(data, value, extra) then
					push(player)
				end
			elseif action == "SetBondHero" then
				local data = dataOf(player)
				if data and typeof(value) == "string" and Progress.setBondingHero(data, value) then
					push(player)
				end
			elseif action == "FinishTutorial" then
				-- START PLAYING at the end of the first-time tutorial: its gems, once per save.
				local data = dataOf(player)
				if data and Progress.finishTutorial(data) then
					push(player)
				end
			end
		end
	)

	Players.PlayerAdded:Connect(onPlayerAdded)
	-- Players who joined before this ran (in Studio the player can be first).
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	-- The time played goes into each save every so often, so an autosave has it.
	task.spawn(function()
		while true do
			task.wait(PLAYTIME_EVERY)
			for player in profiles do
				if countPlaytime(player) then
					push(player)
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		local ok, err = pcall(beforeRelease, player)
		if not ok then
			warn(`[PlayerData] Battle cleanup failed for {player.UserId}: {err}`)
		end
		countPlaytime(player)
		local profile = profiles[player]
		if profile then
			runLeaving(player, profile)
		end
		counted[player] = nil
		profiles[player] = nil
		adminSaves[player] = nil
		if profile then
			profile.Data.lastSeen = os.time()
			profile:EndSession()
		end
	end)
end

return PlayerDataService
