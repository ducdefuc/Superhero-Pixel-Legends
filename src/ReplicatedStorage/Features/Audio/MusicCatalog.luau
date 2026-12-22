--!strict
-- The soundtrack (tools/audio/build_bgm.py makes the tracks; tools/audio/bgm-manifest.json has their
-- titles). SoundPlayer loops one at a time at MORE > SETTINGS > MUSIC's volume, under MASTER VOLUME.
--
-- What plays (owner, 2026-12-18): the player's pick, Triad of Legends (DEFAULT) unless they picked
-- another with MORE > SETTINGS > AUDIO > NOW PLAYING's < and >; a fight with a boss on the field
-- (an Infinite boss wave, a Story boss, Celestial Boss Rush, an Origin Boss) plays Cosmic Showdown
-- (BOSS) instead, its loop-only file (BgmBoss_LoopOnly.ogg: the full track's intro left out so it
-- loops clean). The pick is saved (SettingsConfig's `track`).
--
-- Uploaded 2026-12-14 & 2026-12-18 to the game's group (build/audio/bgm/*.ogg; the boss track is
-- BgmBoss_LoopOnly.ogg). A track whose asset is "" plays nothing.

export type Track = {
	id: string,
	title: string,
	subtitle: string,
	asset: string,
}

local MusicCatalog = {}

MusicCatalog.DEFAULT = "bgm_triad"
MusicCatalog.BOSS = "bgm_boss"

-- In the order NOW PLAYING's < and > step through them.
MusicCatalog.TRACKS = {
	{
		id = "bgm_triad",
		title = "TRIAD OF LEGENDS",
		subtitle = "RETRO RPG INSTRUMENTAL MEDLEY",
		asset = "rbxassetid://88543596072479",
	},
	{
		id = "bgm_paradox",
		title = "PRISM PARADOX",
		subtitle = "RETRO RPG BOSS FUNK",
		asset = "rbxassetid://113949333103668",
	},
	{
		id = "bgm_battle",
		title = "HEROES ON PATROL",
		subtitle = "MAIN BATTLE & CITY PATROL THEME",
		asset = "rbxassetid://78249062357079",
	},
	{
		id = "bgm_dash",
		title = "PIXEL DASH!",
		subtitle = "HIGH-SPEED ARCADE SPRINT",
		asset = "rbxassetid://78928410543912",
	},
	{
		id = "bgm_web",
		title = "WEB-SLINGER WALTZ",
		subtitle = "TRICKSTER THEME",
		asset = "rbxassetid://110193400927781",
	},
	{
		id = "bgm_justice",
		title = "SPEAR OF VALOR",
		subtitle = "HEROIC MARCHING ANTHEM",
		asset = "rbxassetid://111970036490732",
	},
	{
		id = "bgm_glamour",
		title = "STARLIGHT SHOWTIME",
		subtitle = "DISCO-FUNK SHOWSTOPPER",
		asset = "rbxassetid://82195288567533",
	},
	{
		id = "bgm_medley",
		title = "JUSTICE BY GLAMOUR",
		subtitle = "SUPERHERO FUSION MEDLEY",
		asset = "rbxassetid://84157843204748",
	},
	{
		id = "bgm_overdrive",
		title = "OMEGA OVERDRIVE",
		subtitle = "FINAL BOSS ARCADE-METAL",
		asset = "rbxassetid://117709789630439",
	},
	{
		id = "bgm_boss",
		title = "COSMIC SHOWDOWN",
		subtitle = "BOSS THEME",
		asset = "rbxassetid://104125022251987",
	},
} :: { Track }

-- The track with id `id`, or nil.
function MusicCatalog.get(id: string): Track?
	for _, track in MusicCatalog.TRACKS do
		if track.id == id then
			return track
		end
	end
	return nil
end

-- The track `step` places after `id` in TRACKS (-1 is the one before), wrapping round.
function MusicCatalog.step(id: string, step: number): Track
	local tracks = MusicCatalog.TRACKS
	local index = 1
	for i, track in tracks do
		if track.id == id then
			index = i
			break
		end
	end
	return tracks[(index - 1 + step) % #tracks + 1]
end

return MusicCatalog
