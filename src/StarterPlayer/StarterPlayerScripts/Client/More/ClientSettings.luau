--!strict
-- MORE > SETTINGS on this screen: the settings in use (SettingsConfig), applied the moment they
-- change. The battle's effects ask `ClientSettings.on` before drawing a damage number, a screen
-- shake, a flash, a comic word or a cut-in banner; the volumes and AUDIO's NOW PLAYING track go to
-- SoundPlayer. The battle speed
-- and AUTO belong to the battle: BattleView passes on what the battle says (setBattle), and the
-- GAME tab's rows ask the battle to change them as its own buttons do (requestSpeed, requestAuto). A change is sent to the server to
-- keep in the save (the "Rewards" remote's "Setting"); the save's settings come back with the
-- player's data on joining (ClientSettings.load).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BattleConfig = require(ReplicatedStorage.Features.Battle.BattleConfig)
local MusicCatalog = require(ReplicatedStorage.Features.Audio.MusicCatalog)
local SettingsConfig = require(ReplicatedStorage.Features.Settings.SettingsConfig)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

local ClientSettings = {}

local current: SettingsConfig.Settings = SettingsConfig.defaults()
-- Whether the save's settings came in yet (they're taken once; after that this screen's are newer).
local loaded = false
local listeners: { () -> () } = {}
-- The battle's speed and AUTO, as the battle last said.
local battleSpeed = 1
local battleAuto = false

local function notify()
	for _, listener in listeners do
		listener()
	end
end

local function applySound()
	local steps = SettingsConfig.VOLUME_STEPS
	SoundPlayer.setGroupVolume("music", current.music / steps)
	SoundPlayer.setMasterShare(current.master / steps)
	SoundPlayer.setGroupVolume("battle", current.battle / steps)
	SoundPlayer.setGroupVolume("menu", current.menu / steps)
	SoundPlayer.setMusicPick(current.track)
end

-- Whether a GAME switch (SettingsConfig.TOGGLES id) is on.
function ClientSettings.on(key: string): boolean
	return (current :: any)[key] ~= false
end

-- An AUDIO volume (SettingsConfig.VOLUMES id), 0 to VOLUME_STEPS.
function ClientSettings.volume(key: string): number
	local value = (current :: any)[key]
	return if typeof(value) == "number" then value else SettingsConfig.VOLUME_STEPS
end

-- Takes the save's settings, the first time they come in.
function ClientSettings.load(saved: SettingsConfig.Settings?)
	if loaded or saved == nil then
		return
	end
	loaded = true
	current = SettingsConfig.normalize(saved)
	battleSpeed = current.speed
	battleAuto = current.auto
	applySound()
	notify()
end

-- AUDIO: NOW PLAYING: picks the track `step` places after the one playing now (-1: the one before;
-- MusicCatalog's order, wrapping round). It plays at once and is saved.
function ClientSettings.stepTrack(step: number)
	local playing = SoundPlayer.nowPlaying()
	ClientSettings.set("track", MusicCatalog.step(playing, step).id)
end

-- INFINITE: RESTART AT WAVE: whether it's on, and its wave.
function ClientSettings.restart(): (boolean, number)
	return current.restartOn, current.restartWave
end

-- Changes one setting here, applies it and sends it to the save. Returns whether it changed.
function ClientSettings.set(key: string, value: boolean | number): boolean
	if not SettingsConfig.set(current, key, value) then
		return false
	end
	if key == "track" then
		-- Picked with < or >: it plays at once, in a boss fight too.
		SoundPlayer.setMusicPick(current.track, true)
	end
	applySound()
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local remote = remotes and remotes:FindFirstChild("Rewards")
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer("Setting", key, (current :: any)[key])
	end
	notify()
	return true
end

-- The battle's speed (1, 2 or 3) and whether AUTO is on, as the battle last said.
function ClientSettings.battleSpeed(): number
	return battleSpeed
end

function ClientSettings.battleAuto(): boolean
	return battleAuto
end

-- The battle said its speed or AUTO changed (BattleView, on its "Speed" and "Auto" events).
function ClientSettings.setBattle(speed: number?, auto: boolean?)
	battleSpeed = speed or battleSpeed
	if auto ~= nil then
		battleAuto = auto
	end
	notify()
end

local function battleRequest(action: string, value: number | boolean)
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local remote = remotes and remotes:FindFirstChild("BattleRequest")
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(action, value)
	end
end

-- Asks the battle for the next speed (1x, 2x, 3x, then 1x again), like the battle's speed button.
function ClientSettings.requestNextSpeed()
	local index = table.find(BattleConfig.SPEEDS, battleSpeed) or 0
	battleRequest("SetSpeed", BattleConfig.SPEEDS[index % #BattleConfig.SPEEDS + 1])
end

-- Asks the battle to turn AUTO on or off, like the battle's AUTO button.
function ClientSettings.requestAuto(on: boolean)
	battleRequest("SetAuto", on)
end

-- Calls `listener` whenever the settings change.
function ClientSettings.onChanged(listener: () -> ())
	table.insert(listeners, listener)
end

return ClientSettings
