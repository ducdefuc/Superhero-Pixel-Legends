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

## Background Music (BGM) Pipeline

Generates seamless-looping stereo 8-bit / 16-bit superhero chiptune tracks (`tools/audio/bgm_synth.py` + `tools/audio/bgm_tracks.py` + `tools/audio/build_bgm.py`):

- **`BgmBattle.ogg`** (*Heroes on Patrol* — 136 BPM, D Major, 40 bars / 70.6s loop): upbeat heroic main battle & patrol theme.
- **`BgmDash.ogg`** (*Pixel Dash!* — 176 BPM, G Minor / Bb Major, 48 bars / 65.5s loop): joyful, bouncy *Kirby Gourmet Race*–inspired high-speed arcade sprint theme.
- **`BgmBoss.ogg`** (*Cosmic Showdown* — 154 BPM, E Minor / C Minor, 48 bars / 74.8s loop): dramatic boss wave & Celestial Boss Rush theme.
- **`BgmOverdrive.ogg`** (*Omega Overdrive* — 172 BPM, D Minor / Eb Minor, 48 bars / 67.0s loop): ultra-intense arcade-metal final boss & apocalypse theme.
- **`BgmWeb.ogg`** (*Web-Slinger Waltz* — 120 BPM, F Minor / Ab Major, 36 bars / 72.0s loop): mischievous, skittering *Spider Dance*–inspired trickster theme.
- **`BgmJustice.ogg`** (*Spear of Valor* — 136 BPM, C Minor / Ab Major, 40 bars / 70.6s loop): heroic marching brass & baroque harpsichord *Spear of Justice*–inspired warrior anthem.
- **`BgmGlamour.ogg`** (*Starlight Showtime* — 148 BPM, B Minor / D Major, 48 bars / 77.8s loop): four-on-the-floor disco-funk & synth-sax *Death by Glamour*–inspired showstopper.
- **`BgmMedley.ogg`** (*Justice by Glamour* — 140 BPM, C Minor / Eb Major, 44 bars / 75.4s loop): 3-part superhero fusion medley blending *Spear of Justice* (0:00–0:27), *Death by Glamour* 1:00–1:50 chorus & sax solo (0:27–0:55 & 1:02–1:15), and a cheeky 7s *Spider Dance* 0:19–0:26 break (0:55–1:02).
- **`BgmParadox.ogg`** (*Prism Paradox* — 148 BPM, F# Minor / A Major, 48 bars / 77.8s loop): intensely melodic 8-bit × 16-bit hybrid retro RPG boss funk with a bright nasal metallic pulse lead, rapid thin square-wave arps & chromatic call-and-response, hyper-melodic buzzy triangle-funk bass, 16-bit brass & clav stabs, and dry crunchy drums with short noise-channel percussion.
- **`BgmTriad.ogg`** (*Triad of Legends* — 136 → 146 → 126 → 136 BPM, Cm/Dm/Em → C#m/E Maj → Cm, 60 bars / ~103.8s seamless loop): continuous 3-passage retro RPG medley preserving the distinct character and order of all three reference passages with an 8-bit-forward palette, seamless harmonic/rhythmic/tempo bridges, and a natural loop turnaround.

```powershell
# 1. Generate stereo WAV, Roblox-ready OGG, MP3, bgm-manifest.json, and bgm_audition.html
.venv\Scripts\python.exe tools/audio/build_bgm.py generate

# 2. Preview all tracks with sample-exact seamless looping and live crossfading
start build/audio/bgm_audition.html
```
