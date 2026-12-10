--!strict
-- Loads each player's save when they join, keeps it while they play and saves it when they leave.
-- Saving is ProfileStore's (src/ServerScriptService/Vendor): it saves every few minutes, when the
-- player leaves and when the server shuts down, and locks a save to one server at a time, so
-- progress can't be copied by playing on two servers at once. The client is only told the numbers
-- it shows (PlayerData remote); every change is made here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local PlayerDataConfig = require(ReplicatedStorage.Features.PlayerData.PlayerDataConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local ProfileStore = require(ServerScriptService.Vendor.ProfileStore)
local Progress = require(script.Parent.Progress)

type SaveData = PlayerDataTypes.SaveData
type WaveRewards = PlayerDataTypes.WaveRewards
type Profile = ProfileStore.Profile<SaveData>

local store = ProfileStore.New(PlayerDataConfig.STORE_NAME, Progress.template())
-- Studio playtests get a throwaway save that owns every hero (PlayerDataConfig.STUDIO_TEST_SAVE):
-- ProfileStore's mock store, which lives in the server's memory and never reaches the DataStore.
local testSave = RunService:IsStudio() and PlayerDataConfig.STUDIO_TEST_SAVE
local profiles: { [Player]: Profile } = {}
-- Players whose save is being loaded, so it's only loaded once.
local loading: { [Player]: boolean } = {}
local remote: RemoteEvent

local PlayerDataService = {}

local function keyFor(player: Player): string
	return `Player_{player.UserId}`
end

local function push(player: Player, rewards: WaveRewards?)
	local profile = profiles[player]
	if profile then
		remote:FireClient(player, "Data", Progress.view(profile.Data), rewards)
	end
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
	Progress.normalize(profile.Data)
	if testSave then
		Progress.giveAllHeroes(profile.Data)
		warn(
			`[dev] {player.Name} is on Studio's test save: every hero owned, nothing is kept after the playtest (PlayerDataConfig.STUDIO_TEST_SAVE)`
		)
	end
	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		-- Ends while they're still here only if their save was opened on another server.
		if player.Parent == Players then
			player:Kick("Your progress was opened somewhere else. Please rejoin.")
		end
	end)
	if player.Parent ~= Players then
		profile:EndSession()
		return
	end
	profiles[player] = profile
	push(player)
end

-- The player's save, waiting for it to load. Nil if they leave first or it can't be loaded. Don't
-- keep it across a yield: it stops being saved once they leave.
function PlayerDataService.waitFor(player: Player): SaveData?
	while profiles[player] == nil and player.Parent == Players do
		task.wait()
	end
	local profile = profiles[player]
	return if profile then profile.Data else nil
end

-- The player's save if it's loaded, without waiting. Don't keep it across a yield (see waitFor).
function PlayerDataService.get(player: Player): SaveData?
	local profile = profiles[player]
	return if profile then profile.Data else nil
end

-- Makes `team` the player's saved team if they can field it (Progress.setTeam), and tells their
-- screen. Returns whether it did.
function PlayerDataService.setTeam(player: Player, team: { string }): boolean
	local profile = profiles[player]
	if profile == nil or not Progress.setTeam(profile.Data, team) then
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
function PlayerDataService.waveCleared(player: Player, wave: number)
	local profile = profiles[player]
	if profile == nil then
		return
	end
	local rewards = Progress.clearWave(profile.Data, wave)
	push(player, rewards)
end

-- Remembers the battle speed and AUTO for next time.
function PlayerDataService.saveSettings(player: Player, speed: number, auto: boolean)
	local profile = profiles[player]
	if profile and table.find(BattleConfig.SPEEDS, speed) then
		profile.Data.settings.speed = speed
		profile.Data.settings.auto = auto
	end
end

function PlayerDataService.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	remote = remotes:WaitForChild("PlayerData") :: RemoteEvent

	remote.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown)
		if action == "Get" then
			-- The screen asks once it's ready to show the numbers.
			if PlayerDataService.waitFor(player) then
				push(player)
			end
		elseif action == "LevelUp" then
			-- The Heroes menu's LEVEL UP button. The battle gets the new level when the menu closes
			-- (BattleService's SetTeam).
			local profile = profiles[player]
			if profile and typeof(value) == "string" and Progress.levelUpHero(profile.Data, value) then
				push(player)
			end
		end
	end)

	Players.PlayerAdded:Connect(onPlayerAdded)
	-- Players who joined before this ran (in Studio the player can be first).
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		local profile = profiles[player]
		profiles[player] = nil
		if profile then
			profile:EndSession()
		end
	end)
end

return PlayerDataService
