--!strict
-- Client 8-bit SFX engine using Roblox's modern Audio API:
--   AudioPlayer (pooled per Audio Atlas) -> Wire -> AudioFader (master SFX gain) -> Wire -> AudioDeviceOutput
--
-- Gracefully no-ops for any atlas whose Asset ID is still empty (before upload),
-- and plays immediately with zero allocation once SoundCatalog.ATLASES is populated.
--
-- The soundtrack (MusicCatalog) has two looping AudioPlayers of its own that crossfade from one
-- track to the next: AudioPlayer -> Wire -> AudioFader (MUSIC volume) -> Wire -> the master fader.
-- It plays the player's pick (setMusicPick), or the boss track while a boss is on the field
-- (setBossFight, from BattleView) unless the player picked a track during that fight.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local HeroAudioMap = require(ReplicatedStorage.Features.Audio.HeroAudioMap)
local MusicCatalog = require(ReplicatedStorage.Features.Audio.MusicCatalog)
local SoundCatalog = require(ReplicatedStorage.Features.Audio.SoundCatalog)

export type PlayOptions = {
	volume: number?,
	pitch: number?,
	force: boolean?,
	reveal: Instance?,
}

type VoicePool = {
	players: { AudioPlayer },
	cursor: number,
}

local DEFAULT_MASTER_VOLUME = 0.85
local POOL_SIZES: { [string]: number } = {
	SfxUi = 4,
	SfxProgress = 4,
	SfxReveal = 5,
	SfxCombat = 8,
	SfxUltimates = 6,
}

-- SETTINGS > AUDIO's groups (SettingsConfig.VOLUMES): which atlas is a battle sound and
-- which a menu sound. Each group's volume (0 to 1) scales its cues on top of the master volume. The
-- "music" group is the soundtrack's (MusicCatalog), which has a player of its own.
local ATLAS_GROUPS: { [string]: string } = {
	SfxCombat = "battle",
	SfxUltimates = "battle",
	SfxUi = "menu",
	SfxProgress = "menu",
	SfxReveal = "menu",
}
local groupVolumes: { [string]: number } = { battle = 1, menu = 1, music = 1 }
-- The soundtrack's loudness at full MUSIC volume, under the SFX cues.
local MUSIC_BASE_VOLUME = 0.5
-- Seconds one track fades out while the next fades in.
local MUSIC_FADE = 1.2
-- Seconds the boss track keeps on after the last boss leaves the field, so a boss right after
-- another (Boss Rush's next Celestial, after its break) doesn't flip the music back and forth.
local BOSS_MUSIC_LINGER = 3
-- Seconds a track may take to load before it's given up on.
local MUSIC_LOAD_WAIT = 20

-- Pentatonic/major pitch ladder for star cascades (1..7)
local STAR_PITCHES = { 1.00, 1.07, 1.15, 1.23, 1.32, 1.42, 1.52 }

local rng = Random.new()
local initialized = false
local muted = false
local masterVolume = DEFAULT_MASTER_VOLUME

local rootFolder: Folder? = nil
local masterFader: AudioFader? = nil
local pools: { [string]: VoicePool } = {}
local directPlayers: { [string]: AudioPlayer } = {}
local lastPlayedAt: { [string]: number } = {}

-- The soundtrack: its fader (the MUSIC volume), its two players and which of them is the one
-- playing now (the other is silent or fading out).
local musicFader: AudioFader? = nil
local activeReveal: Instance? = nil
local revealScore: AudioPlayer? = nil
local musicPlayers: { AudioPlayer } = {}
local musicCurrent = 1
-- The player's pick (a MusicCatalog id), the track playing (or loading) now, and whether a boss is
-- on the field (and whether the player picked a track during that fight, which then plays instead).
local musicPick = MusicCatalog.DEFAULT
local musicPlaying = ""
local bossFight = false
local pickedInFight = false
local bossOffPending = false
-- Counts track changes, so a track still loading after another was asked for doesn't start.
local musicGeneration = 0
local musicListeners: { () -> () } = {}

local function wireTo(source: Instance, target: Instance?)
	if not target then
		return
	end
	local wire = Instance.new("Wire")
	wire.SourceInstance = source
	wire.TargetInstance = target
	wire.Parent = source
end

local function createPlayer(name: string, asset: string): AudioPlayer
	local player = Instance.new("AudioPlayer")
	player.Name = name
	player.Asset = asset
	player.AutoLoad = true
	player.Looping = false
	player.Volume = 1
	player.Parent = rootFolder
	wireTo(player, masterFader)
	return player
end

local function applyMusicVolume()
	local score = revealScore
	if score and score.Parent then
		score.Volume = groupVolumes.music or 1
	end
	local fader = musicFader
	if fader then
		fader.Volume = if activeReveal then 0 else MUSIC_BASE_VOLUME * (groupVolumes.music or 1)
	end
end

-- Fades `player` to `volume` over MUSIC_FADE, then calls `onDone` (unless another fade took over).
local function fadeMusic(player: AudioPlayer, volume: number, onDone: (() -> ())?)
	local tween = TweenService:Create(player, TweenInfo.new(MUSIC_FADE, Enum.EasingStyle.Sine), { Volume = volume })
	if onDone then
		tween.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed then
				onDone()
			end
		end)
	end
	tween:Play()
end

-- Crossfades to the track `id` (a MusicCatalog id), looping from its start, unless it's the one
-- playing already. A track not uploaded yet (asset "") fades the music out.
local function playTrack(id: string)
	if id ~= musicPlaying then
		musicPlaying = id
		for _, listener in musicListeners do
			task.spawn(listener)
		end
	end
	if musicFader == nil then
		return
	end
	local track = MusicCatalog.get(id)
	local asset = if track then track.asset else ""
	local outgoing = musicPlayers[musicCurrent]
	if asset ~= "" and outgoing.Asset == asset then
		-- Playing already, or still loading to play.
		if outgoing.IsPlaying then
			fadeMusic(outgoing, 1)
		end
		return
	end
	musicGeneration += 1
	local generation = musicGeneration
	local nextIndex = 3 - musicCurrent
	local incoming = musicPlayers[nextIndex]
	musicCurrent = nextIndex
	fadeMusic(outgoing, 0, function()
		if musicPlayers[musicCurrent] ~= outgoing then
			outgoing:Stop()
		end
	end)
	if asset == "" then
		incoming:Stop()
		incoming.Asset = ""
		return
	end
	if incoming.Asset == asset and incoming.IsPlaying then
		-- Back to the track still fading out: it fades in again where it is.
		fadeMusic(incoming, 1)
		return
	end
	incoming:Stop()
	incoming.Volume = 0
	incoming.Asset = asset
	task.spawn(function()
		local waited = 0
		while not incoming.IsReady and waited < MUSIC_LOAD_WAIT and generation == musicGeneration do
			waited += task.wait(0.1)
		end
		if generation ~= musicGeneration or not incoming.IsReady then
			return
		end
		incoming.TimePosition = 0
		incoming:Play()
		fadeMusic(incoming, 1)
	end)
end

-- The track that should play: the boss track while a boss is on the field (unless the player
-- picked one during the fight), else the player's pick.
local function refreshMusic()
	playTrack(if bossFight and not pickedInFight then MusicCatalog.BOSS else musicPick)
end

local function ensureInit()
	if initialized then
		return
	end
	initialized = true

	local folder = Instance.new("Folder")
	folder.Name = "SfxAudio"
	folder.Parent = SoundService
	rootFolder = folder

	local output = Instance.new("AudioDeviceOutput")
	output.Name = "SfxOutput"
	output.Parent = folder

	local fader = Instance.new("AudioFader")
	fader.Name = "SfxMaster"
	fader.Volume = if muted then 0 else masterVolume
	fader.Parent = folder
	masterFader = fader

	local outWire = Instance.new("Wire")
	outWire.SourceInstance = fader
	outWire.TargetInstance = output
	outWire.Parent = fader

	local preloadList: { Instance } = {}

	for atlasName, assetId in SoundCatalog.ATLASES do
		if assetId ~= "" then
			local count = POOL_SIZES[atlasName] or 4
			local players: { AudioPlayer } = table.create(count)
			for i = 1, count do
				local player = createPlayer(`{atlasName}_{i}`, assetId)
				table.insert(players, player)
				if i == 1 then
					table.insert(preloadList, player)
				end
			end
			pools[atlasName] = { players = players, cursor = 0 }
		end
	end

	if #preloadList > 0 then
		task.spawn(function()
			pcall(function()
				ContentProvider:PreloadAsync(preloadList)
			end)
		end)
	end

	local music = Instance.new("AudioFader")
	music.Name = "MusicFader"
	music.Parent = folder
	wireTo(music, fader)
	musicFader = music
	applyMusicVolume()
	for i = 1, 2 do
		local player = Instance.new("AudioPlayer")
		player.Name = `Music{i}`
		player.AutoLoad = true
		player.Looping = true
		player.Volume = 0
		player.Parent = folder
		wireTo(player, music)
		musicPlayers[i] = player
	end
	refreshMusic()
end

local function pickVoice(pool: VoicePool): AudioPlayer
	local players = pool.players
	local count = #players
	-- Prefer an idle voice first so simultaneous hits never cut each other off.
	for i = 1, count do
		local idx = ((pool.cursor + i - 1) % count) + 1
		local candidate = players[idx]
		if not candidate.IsPlaying then
			pool.cursor = idx
			return candidate
		end
	end
	-- All voices busy: steal the oldest voice in round-robin order.
	pool.cursor = (pool.cursor % count) + 1
	return players[pool.cursor]
end

local SoundPlayer = {}

function SoundPlayer.preload()
	ensureInit()
end

-- Load alongside the art. The screen owns both the one-shot and its wire, so
-- skipping during preloading, errors and normal exits all tear them down.
function SoundPlayer.prepareScore(owner: Instance, asset: string): AudioPlayer
	ensureInit()
	local score = createPlayer("RevealScore", asset)
	score.Volume = 0
	score.Parent = owner
	return score
end

-- Only cues from this reveal may play until it closes. Keep the
-- soundtrack running silently so track changes and player settings still apply.
function SoundPlayer.focusReveal(owner: Instance, score: AudioPlayer?): () -> ()
	ensureInit()
	local previous = revealScore
	if previous and previous.Parent then
		previous.Volume = 0
		previous:Stop()
	end
	revealScore = score
	activeReveal = owner
	applyMusicVolume()
	-- Stop overlapping one-shots, including earlier results in the same pull.
	for _, pool in pools do
		for _, player in pool.players do
			player:Stop()
		end
	end
	for _, player in directPlayers do
		player:Stop()
	end

	local function release()
		if activeReveal == owner then
			activeReveal = nil
			revealScore = nil
			if score and score.Parent then
				score:Stop()
			end
			applyMusicVolume()
		end
	end
	owner.Destroying:Once(release)
	return release
end

function SoundPlayer.setVolume(volume: number)
	masterVolume = math.clamp(volume, 0, 2)
	if masterFader and not muted then
		masterFader.Volume = masterVolume
	end
end

-- SETTINGS > MASTER VOLUME: `share` (0 to 1) of the usual master volume.
function SoundPlayer.setMasterShare(share: number)
	SoundPlayer.setVolume(DEFAULT_MASTER_VOLUME * math.clamp(share, 0, 1))
end

-- SETTINGS > MUSIC, BATTLE SOUNDS or MENU SOUNDS ("music", "battle" or "menu"): that
-- group's volume, 0 to 1.
function SoundPlayer.setGroupVolume(group: string, volume: number)
	groupVolumes[group] = math.clamp(volume, 0, 1)
	if group == "music" then
		applyMusicVolume()
	end
end

-- SETTINGS > AUDIO > NOW PLAYING: the player's pick (a MusicCatalog id), which plays when no
-- boss is on the field. `byPlayer` (they pressed < or >): it plays at once, in a boss fight too.
function SoundPlayer.setMusicPick(id: string, byPlayer: boolean?)
	if MusicCatalog.get(id) == nil then
		return
	end
	musicPick = id
	if byPlayer and bossFight then
		pickedInFight = true
	end
	ensureInit()
	refreshMusic()
end

-- Whether a boss is on the field (BattleView): the boss track plays while one is. When the last
-- boss leaves, the pick comes back BOSS_MUSIC_LINGER seconds later unless another boss came.
function SoundPlayer.setBossFight(on: boolean)
	if on then
		bossOffPending = false
		if not bossFight then
			bossFight = true
			pickedInFight = false
			refreshMusic()
		end
	elseif bossFight and not bossOffPending then
		bossOffPending = true
		task.delay(BOSS_MUSIC_LINGER, function()
			if bossOffPending then
				bossOffPending = false
				bossFight = false
				pickedInFight = false
				refreshMusic()
			end
		end)
	end
end

-- The track playing now (a MusicCatalog id), and whether it plays because a boss is on the field.
function SoundPlayer.nowPlaying(): (string, boolean)
	local id = if musicPlaying ~= "" then musicPlaying else musicPick
	return id, bossFight and not pickedInFight and id == MusicCatalog.BOSS
end

-- Calls `listener` whenever the track playing changes.
function SoundPlayer.onMusicChanged(listener: () -> ())
	table.insert(musicListeners, listener)
end

function SoundPlayer.getVolume(): number
	return masterVolume
end

function SoundPlayer.setMuted(isMuted: boolean)
	muted = isMuted
	if masterFader then
		masterFader.Volume = if muted then 0 else masterVolume
	end
end

function SoundPlayer.isMuted(): boolean
	return muted
end

function SoundPlayer.play(cueId: string, options: PlayOptions?)
	if muted or activeReveal ~= (if options then options.reveal else nil) then
		return
	end
	local cue = SoundCatalog.CUES[cueId]
	if not cue then
		return
	end

	ensureInit()

	local now = os.clock()
	local force = if options and options.force then true else false
	if not force and cue.cooldown > 0 then
		local prev = lastPlayedAt[cueId]
		if prev and (now - prev) < cue.cooldown then
			return
		end
	end
	lastPlayedAt[cueId] = now

	local group = ATLAS_GROUPS[cue.atlas]
	local groupVolume = if group then groupVolumes[group] or 1 else 1
	if groupVolume <= 0 or masterVolume <= 0 then
		return
	end
	local volMult = (if options and options.volume then options.volume else 1) * groupVolume
	local basePitch = if options and options.pitch then options.pitch else 1
	local jitter = if cue.jitter > 0 then rng:NextNumber(-cue.jitter, cue.jitter) else 0
	local finalPitch = math.clamp(basePitch * (1 + jitter), 0.5, 2.2)
	local finalVol = math.clamp(cue.volume * volMult, 0, 2)

	-- Optional per-cue direct asset override
	if cue.asset and cue.asset ~= "" then
		local player = directPlayers[cueId]
		if not player then
			player = createPlayer(`Direct_{cueId}`, cue.asset)
			directPlayers[cueId] = player
		end
		player:Stop()
		player.PlaybackRegion = NumberRange.new(0, 0)
		player.TimePosition = 0
		player.Volume = finalVol
		player.PlaybackSpeed = finalPitch
		player:Play()
		return
	end

	local pool = pools[cue.atlas]
	if not pool then
		return
	end

	local player = pickVoice(pool)
	if player.IsPlaying then
		player:Stop()
	end
	player.PlaybackRegion = NumberRange.new(cue.start, cue.stop)
	player.TimePosition = cue.start
	player.Volume = finalVol
	player.PlaybackSpeed = finalPitch
	player:Play()
end

-- Helper for hero basic attacks (speed >= 2 softly lowers volume & nudges pitch for clean 3x combat).
function SoundPlayer.playBasicAttack(defId: string, ranged: boolean, speed: number?)
	local cueId = HeroAudioMap.BASIC_ATTACK[defId] or (if ranged then "atk_blaster_pew" else "atk_heavy_punch")
	local spd = speed or 1
	local vol = if spd >= 3 then 0.72 elseif spd >= 2 then 0.85 else 1.0
	local pitch = if spd >= 3 then 1.07 elseif spd >= 2 then 1.03 else 1.0
	SoundPlayer.play(cueId, { volume = vol, pitch = pitch })
end

function SoundPlayer.playEnemyAttack(defId: string, ranged: boolean, speed: number?)
	local cueId = HeroAudioMap.ENEMY_ATTACK[defId] or (if ranged then "atk_gun_shot" else "atk_heavy_punch")
	local spd = speed or 1
	local vol = if spd >= 3 then 0.55 elseif spd >= 2 then 0.68 else 0.8
	SoundPlayer.play(cueId, { volume = vol, pitch = 0.9 })
end

function SoundPlayer.playUltimateCast(kind: string)
	local entry = HeroAudioMap.ULTIMATE[kind]
	if entry and entry.cast then
		SoundPlayer.play(entry.cast)
	end
end

function SoundPlayer.playUltimateHit(kind: string, hitIndex: number?)
	local entry = HeroAudioMap.ULTIMATE[kind]
	local cueId = if entry and entry.hit then entry.hit else "hit_normal"
	local step = math.min((hitIndex or 1) - 1, 8)
	SoundPlayer.play(cueId, { pitch = 1 + step * 0.025, volume = 0.92 })
end

function SoundPlayer.playUltimateImpact(kind: string)
	local entry = HeroAudioMap.ULTIMATE[kind]
	local cueId = if entry then entry.impact else "ult_explosion_big"
	SoundPlayer.play(cueId, { force = true })
end

function SoundPlayer.playUltimateHeal(kind: string)
	local entry = HeroAudioMap.ULTIMATE[kind]
	local cueId = if entry and entry.heal then entry.heal else "combat_heal"
	SoundPlayer.play(cueId, { force = true })
end

function SoundPlayer.playEnemySpecial(defId: string)
	local cueId = HeroAudioMap.ENEMY_SPECIAL[defId] or "enemy_special_cast"
	SoundPlayer.play(cueId, { force = true })
end

function SoundPlayer.playPetSkill(petId: string)
	local cueId = HeroAudioMap.PET_SKILL[petId] or "pet_skill_generic"
	SoundPlayer.play(cueId, { force = true })
end

function SoundPlayer.playStatus(effect: string)
	local cueId = HeroAudioMap.STATUS_APPLY[effect] or "status_debuff"
	SoundPlayer.play(cueId)
end

function SoundPlayer.playStar(index: number, isStory: boolean?, reveal: Instance?)
	local clamped = math.clamp(index, 1, #STAR_PITCHES)
	local cueId = if isStory then "battle_story_star" else "reveal_star_pop"
	SoundPlayer.play(cueId, { pitch = STAR_PITCHES[clamped], force = true, reveal = reveal })
end

function SoundPlayer.playEggHop(step: number)
	local pitch = 0.88 + math.clamp(step - 1, 0, 5) * 0.085
	SoundPlayer.play("hatch_egg_hop", { pitch = pitch, force = true })
end

function SoundPlayer.playSpeed(speed: number)
	local pitch = if speed >= 3 then 1.24 elseif speed >= 2 then 1.08 else 0.92
	SoundPlayer.play("ui_speed", { pitch = pitch, force = true })
end

function SoundPlayer.playReforgeLand(grade: string)
	local pitch = if grade == "S"
		then 1.26
		elseif grade == "A" then 1.14
		elseif grade == "B" then 1.04
		elseif grade == "C" then 0.96
		else 0.88
	SoundPlayer.play("prog_reforge_land", { pitch = pitch, force = true })
end

function SoundPlayer.playSummonBurst(rarity: string, reveal: Instance?)
	if rarity == "Divine" then
		SoundPlayer.play("summon_burst_divine", { force = true, reveal = reveal })
	elseif rarity == "Secret" or rarity == "Limited" then
		SoundPlayer.play("summon_burst_secret", { force = true, reveal = reveal })
	elseif rarity == "Mythic" then
		SoundPlayer.play("summon_burst_mythic", { force = true })
	elseif rarity == "Legendary" then
		SoundPlayer.play("summon_burst_legendary", { force = true })
	else
		SoundPlayer.play("summon_burst_normal", { force = true })
	end
end

function SoundPlayer.playHatchPop(rarity: string)
	if rarity == "Divine" then
		SoundPlayer.play("hatch_pop_divine", { force = true })
	elseif rarity == "Secret" or rarity == "Mythic" or rarity == "Legendary" then
		SoundPlayer.play("hatch_pop_big", { force = true })
	else
		SoundPlayer.play("hatch_pop_normal", { force = true })
	end
end

function SoundPlayer.playEmblemHit(rarity: string)
	if rarity == "Mythic" then
		SoundPlayer.play("emblem_hit_mythic", { force = true })
	elseif rarity == "Legendary" then
		SoundPlayer.play("emblem_hit_legendary", { force = true })
	elseif rarity == "Secret" then
		-- Secret uses dedicated two-phase implode -> detonate hooks in EmblemEffects.
		SoundPlayer.play("emblem_secret_implode", { force = true })
	else
		local pitch = if rarity == "Epic" then 1.12 else 0.98
		SoundPlayer.play("emblem_hit_common", { pitch = pitch, force = true })
	end
end

return SoundPlayer
