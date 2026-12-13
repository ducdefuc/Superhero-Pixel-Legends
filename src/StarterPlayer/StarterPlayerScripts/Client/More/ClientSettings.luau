--!strict
-- MORE > SETTINGS on this screen: the settings in use (SettingsConfig), applied the moment they
-- change. The battle's effects ask `ClientSettings.on` before drawing a damage number, a screen
-- shake, a flash or a comic word; the volumes go to SoundPlayer. A change is sent to the server to
-- keep in the save (the "Rewards" remote's "Setting"); the save's settings come back with the
-- player's data on joining (ClientSettings.load).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SettingsConfig = require(ReplicatedStorage.Features.Settings.SettingsConfig)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

local ClientSettings = {}

local current: SettingsConfig.Settings = SettingsConfig.defaults()
-- Whether the save's settings came in yet (they're taken once; after that this screen's are newer).
local loaded = false
local listeners: { () -> () } = {}

local function applySound()
	local steps = SettingsConfig.VOLUME_STEPS
	SoundPlayer.setMasterShare(current.master / steps)
	SoundPlayer.setGroupVolume("battle", current.battle / steps)
	SoundPlayer.setGroupVolume("menu", current.menu / steps)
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
	applySound()
	for _, listener in listeners do
		listener()
	end
end

-- Changes one setting here, applies it and sends it to the save. Returns whether it changed.
function ClientSettings.set(key: string, value: boolean | number): boolean
	if not SettingsConfig.set(current, key, value) then
		return false
	end
	applySound()
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local remote = remotes and remotes:FindFirstChild("Rewards")
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer("Setting", key, (current :: any)[key])
	end
	for _, listener in listeners do
		listener()
	end
	return true
end

-- Calls `listener` whenever the settings change.
function ClientSettings.onChanged(listener: () -> ())
	table.insert(listeners, listener)
end

return ClientSettings
