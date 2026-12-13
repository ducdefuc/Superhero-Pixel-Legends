--!strict
-- MORE > SETTINGS: what the player can set, kept in the save (SaveData.settings) and applied on
-- their screen (Client/More/ClientSettings). The battle's speed and AUTO are set on the battle
-- screen and saved here too (PlayerDataService.saveSettings).
--
-- Which settings exist is Claude's proposal (2026-12-13), picked from what the game can switch for
-- real today. There's no music in the game yet, so there's no music volume yet.

local BattleConfig = require(script.Parent.Parent.Battle.BattleConfig)

export type Settings = {
	-- The battle speed button and AUTO.
	speed: number,
	auto: boolean,
	-- GAME: what the battle shows.
	damageNumbers: boolean,
	screenShake: boolean,
	flashes: boolean,
	comicWords: boolean,
	-- AUDIO: volumes from 0 (off) to VOLUME_STEPS (full).
	master: number,
	battle: number,
	menu: number,
}

export type Toggle = {
	id: string,
	name: string,
	text: string,
}

export type Volume = {
	id: string,
	name: string,
	text: string,
}

local SettingsConfig = {}

-- A volume's steps: 0 is off, VOLUME_STEPS is full.
SettingsConfig.VOLUME_STEPS = 10

-- The GAME tab's switches, in order.
SettingsConfig.TOGGLES = {
	{ id = "damageNumbers", name = "DAMAGE NUMBERS", text = "NUMBERS POP OUT OF EVERY HIT" },
	{ id = "screenShake", name = "SCREEN SHAKE", text = "THE SCREEN SHAKES WHEN AN ULTIMATE LANDS" },
	{
		id = "flashes",
		name = "FLASHING LIGHTS",
		text = "OFF: NO WHITE OR COLORED FLASH OVER THE SCREEN WHEN AN ULTIMATE LANDS",
	},
	{ id = "comicWords", name = "COMIC WORDS", text = "POW! BAM! WHAM! OVER THE BIGGEST HITS" },
} :: { Toggle }

-- The AUDIO tab's volumes, in order.
SettingsConfig.VOLUMES = {
	{ id = "master", name = "MASTER VOLUME", text = "EVERY SOUND IN THE GAME" },
	{ id = "battle", name = "BATTLE SOUNDS", text = "HITS, ULTIMATES, STATUS EFFECTS AND PET SKILLS" },
	{ id = "menu", name = "MENU SOUNDS", text = "BUTTONS, SUMMONS, HATCHING, REWARDS AND LEVEL UPS" },
} :: { Volume }

function SettingsConfig.defaults(): Settings
	return {
		speed = 1,
		auto = false,
		damageNumbers = true,
		screenShake = true,
		flashes = true,
		comicWords = true,
		master = SettingsConfig.VOLUME_STEPS,
		battle = SettingsConfig.VOLUME_STEPS,
		menu = SettingsConfig.VOLUME_STEPS,
	}
end

local function isToggle(key: string): boolean
	for _, toggle in SettingsConfig.TOGGLES do
		if toggle.id == key then
			return true
		end
	end
	return false
end

local function isVolume(key: string): boolean
	for _, volume in SettingsConfig.VOLUMES do
		if volume.id == key then
			return true
		end
	end
	return false
end

-- A save's settings with every field there and in range (saves from before a setting existed get
-- its default).
function SettingsConfig.normalize(saved: any): Settings
	local settings = SettingsConfig.defaults()
	if typeof(saved) ~= "table" then
		return settings
	end
	local loose = settings :: any
	if typeof(saved.speed) == "number" and table.find(BattleConfig.SPEEDS, saved.speed) then
		settings.speed = saved.speed
	end
	settings.auto = saved.auto == true
	for _, toggle in SettingsConfig.TOGGLES do
		if typeof(saved[toggle.id]) == "boolean" then
			loose[toggle.id] = saved[toggle.id]
		end
	end
	for _, volume in SettingsConfig.VOLUMES do
		local value = saved[volume.id]
		if typeof(value) == "number" and value == value then
			loose[volume.id] = math.clamp(math.floor(value), 0, SettingsConfig.VOLUME_STEPS)
		end
	end
	return settings
end

-- Sets one GAME switch or AUDIO volume on `settings` if `value` is one it can take. Returns whether
-- it did.
function SettingsConfig.set(settings: Settings, key: unknown, value: unknown): boolean
	if typeof(key) ~= "string" then
		return false
	end
	local loose = settings :: any
	if isToggle(key) and typeof(value) == "boolean" then
		loose[key] = value
		return true
	elseif isVolume(key) and typeof(value) == "number" and value == value then
		loose[key] = math.clamp(math.floor(value), 0, SettingsConfig.VOLUME_STEPS)
		return true
	end
	return false
end

return SettingsConfig
