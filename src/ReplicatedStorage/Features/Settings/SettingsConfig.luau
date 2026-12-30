--!strict
-- SETTINGS: what the player can set, kept in the save (SaveData.settings) and applied on
-- their screen (Client/More/ClientSettings). The battle's speed and AUTO are set on the battle
-- screen and saved here too (PlayerDataService.saveSettings).
--
-- Which settings exist is Claude's proposal (2026-12-13), picked from what the game can switch for
-- real today. From the owner's video of another game's menus (2026-12-14), the owner picked: the
-- battle speed and AUTO in GAME too, ULTIMATE BANNERS, INFINITE: RESTART AT WAVE, and a MUSIC
-- volume. AUDIO's NOW PLAYING picks the soundtrack's track (owner, 2026-12-14; MusicCatalog).

local MusicCatalog = require(script.Parent.Parent.Audio.MusicCatalog)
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
	banners: boolean,
	tradeRequests: boolean,
	-- GAME: nobody but the player and the game's admins sees their VIP level (Server/Players/VipPrivacy).
	hideVip: boolean,
	-- GAME: the secret boss (SecretBoss): his fight starts without the pop-up, or he never shows up.
	secretFight: boolean,
	secretIgnore: boolean,
	-- INFINITE: RESTART AT WAVE: on, clearing wave `restartWave` (or later) sends the Infinite run
	-- back to wave 1 (BattleService; the best wave stays).
	restartOn: boolean,
	restartWave: number,
	-- AUDIO: volumes from 0 (off) to VOLUME_STEPS (full).
	music: number,
	master: number,
	battle: number,
	menu: number,
	-- AUDIO: NOW PLAYING: the track the player picked (a MusicCatalog id). Boss fights play
	-- MusicCatalog.BOSS over it.
	track: string,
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

-- INFINITE: RESTART AT WAVE's wave: where it starts, and the lowest and highest it takes.
SettingsConfig.RESTART_WAVE = 50
SettingsConfig.RESTART_MIN = 2
SettingsConfig.RESTART_MAX = 100000

-- The GAME tab's switches, in order.
SettingsConfig.TOGGLES = {
	{ id = "secretFight", name = "AUTO FIGHT SECRET BOSS", text = "ON: HIS FIGHT STARTS WITHOUT ASKING YOU" },
	{ id = "secretIgnore", name = "IGNORE SECRET BOSS", text = "ON: HE NEVER SHOWS UP IN YOUR INFINITE RUN" },
	{ id = "damageNumbers", name = "DAMAGE NUMBERS", text = "NUMBERS POP OUT OF EVERY HIT" },
	{ id = "screenShake", name = "SCREEN SHAKE", text = "THE SCREEN SHAKES WHEN AN ULTIMATE LANDS" },
	{
		id = "flashes",
		name = "FLASHING LIGHTS",
		text = "OFF: NO WHITE OR COLORED FLASH OVER THE SCREEN WHEN AN ULTIMATE LANDS",
	},
	{ id = "comicWords", name = "COMIC WORDS", text = "POW! BAM! WHAM! OVER THE BIGGEST HITS" },
	{
		id = "banners",
		name = "ULTIMATE BANNERS",
		text = "OFF: NO BANNER ACROSS THE SCREEN WHEN AN ULTIMATE FIRES OR A BOSS ARRIVES",
	},
	{ id = "tradeRequests", name = "TRADE REQUESTS", text = "ALLOW TRADE INVITES FROM OTHER PLAYERS" },
	{
		id = "hideVip",
		name = "HIDE MY VIP",
		text = "ON: ONLY YOU AND ADMINS SEE YOUR VIP LEVEL",
	},
} :: { Toggle }

-- The AUDIO tab's volumes, in order.
SettingsConfig.VOLUMES = {
	{ id = "music", name = "MUSIC", text = "THE SOUNDTRACK" },
	{ id = "master", name = "MASTER VOLUME", text = "EVERY SOUND IN THE GAME" },
	{ id = "battle", name = "BATTLE SOUNDS", text = "HITS, ULTIMATES, EFFECTS, PET SKILLS" },
	{ id = "menu", name = "MENU SOUNDS", text = "BUTTONS, SUMMONS, HATCHES, REWARDS" },
} :: { Volume }

function SettingsConfig.defaults(): Settings
	return {
		speed = 1,
		auto = false,
		damageNumbers = true,
		screenShake = true,
		flashes = true,
		comicWords = true,
		banners = true,
		tradeRequests = true,
		hideVip = false,
		secretFight = false,
		secretIgnore = false,
		restartOn = false,
		restartWave = SettingsConfig.RESTART_WAVE,
		music = SettingsConfig.VOLUME_STEPS,
		master = SettingsConfig.VOLUME_STEPS,
		battle = SettingsConfig.VOLUME_STEPS,
		menu = SettingsConfig.VOLUME_STEPS,
		track = MusicCatalog.DEFAULT,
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
	if typeof(saved.track) == "string" and MusicCatalog.get(saved.track) then
		settings.track = saved.track
	end
	settings.restartOn = saved.restartOn == true
	if typeof(saved.restartWave) == "number" and saved.restartWave == saved.restartWave then
		settings.restartWave =
			math.clamp(math.floor(saved.restartWave), SettingsConfig.RESTART_MIN, SettingsConfig.RESTART_MAX)
	end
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

-- Sets one GAME switch, INFINITE: RESTART AT WAVE's on or wave, AUDIO volume or NOW PLAYING track
-- on `settings` if `value` is one it can take. Returns whether it did.
function SettingsConfig.set(settings: Settings, key: unknown, value: unknown): boolean
	if typeof(key) ~= "string" then
		return false
	end
	local loose = settings :: any
	if key == "restartOn" and typeof(value) == "boolean" then
		settings.restartOn = value
		return true
	elseif key == "restartWave" and typeof(value) == "number" and value == value then
		settings.restartWave = math.clamp(math.floor(value), SettingsConfig.RESTART_MIN, SettingsConfig.RESTART_MAX)
		return true
	elseif key == "track" and typeof(value) == "string" and MusicCatalog.get(value) then
		settings.track = value
		return true
	elseif isToggle(key) and typeof(value) == "boolean" then
		loose[key] = value
		-- Always fighting the secret boss and never seeing him don't go together.
		if value and key == "secretFight" then
			settings.secretIgnore = false
		elseif value and key == "secretIgnore" then
			settings.secretFight = false
		end
		return true
	elseif isVolume(key) and typeof(value) == "number" and value == value then
		loose[key] = math.clamp(math.floor(value), 0, SettingsConfig.VOLUME_STEPS)
		return true
	end
	return false
end

return SettingsConfig
