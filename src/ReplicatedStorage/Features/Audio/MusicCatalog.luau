--!strict
-- The soundtrack. SoundPlayer loops it at MORE > SETTINGS > MUSIC's volume (and under MASTER
-- VOLUME). There's no music in the game yet (2026-12-14): once a track is uploaded, put its asset
-- id here ("rbxassetid://...") and it plays. BATTLE starts when the game does; SoundPlayer.playMusic
-- can switch to another track (a boss or menu theme) when there are more.

local MusicCatalog = {
	BATTLE = "",
}

return MusicCatalog
