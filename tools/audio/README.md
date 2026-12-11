# 8-Bit Retro SFX Pipeline

Generates every sound effect in **Superhero Pixel Legends** using authentic 8-bit NES / Game Boy / SFXR chiptune synthesis (`tools/audio/synth.py` + `tools/audio/sfx_definitions.py`).

## Why Audio Atlases?

Roblox accounts have a monthly free audio upload quota. Packing all ~145 SFX into **5 padded `.ogg` Audio Atlases** (with 180 ms silence gaps between clips) means:

- Uploading **all 145 SFX takes only 5 audio uploads** (`SfxUi.ogg`, `SfxProgress.ogg`, `SfxReveal.ogg`, `SfxCombat.ogg`, `SfxUltimates.ogg`).
- Preloading is near-instant (only 5 assets instead of 145).
- Playback uses Roblox's modern **`AudioPlayer.PlaybackRegion`** (`AudioPlayer -> AudioFader -> AudioDeviceOutput`), with individual-asset overrides supported per cue if you ever want to swap a single sound.

## Commands

```powershell
# 1. Generate all individual WAVs, 5 OGG atlases, audition.html, and SoundCatalog.luau
python tools/audio/build_sfx.py generate

# 2. Preview every sound in your browser
start build/audio/audition.html

# 3. After uploading the 5 OGG files in build/audio/atlases/ to Roblox, record their IDs:
#    uploaded.json: {"SfxUi.ogg": "rbxassetid://...", ...}
python tools/audio/build_sfx.py record uploaded.json

# 4. Regenerate SoundCatalog.luau without rebuilding audio
python tools/audio/build_sfx.py luau
```
