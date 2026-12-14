"""Build pipeline for Superhero Pixel Legends background music (BGM).

Commands:
    python tools/audio/build_bgm.py generate
        Synthesize both seamless-looping stereo BGM tracks (.wav, .ogg for Roblox,
        .mp3 for quick listening), write tools/audio/bgm-manifest.json, and create
        build/audio/bgm_audition.html with sample-exact loop & crossfade preview.
"""

from __future__ import annotations

import argparse
import hashlib
import html
import json
import math
import subprocess
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
AUDIO_TOOLS = Path(__file__).resolve().parent
BUILD_DIR = ROOT / "build" / "audio"
BGM_DIR = BUILD_DIR / "bgm"
MANIFEST_PATH = AUDIO_TOOLS / "bgm-manifest.json"

sys.path.insert(0, str(AUDIO_TOOLS))
from bgm_synth import TempoMap, write_stereo_wav  # noqa: E402
from bgm_tracks import ALL_BGM, BgmTrackDef  # noqa: E402
from synth import SR  # noqa: E402


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def encode_stereo_ogg(wav_path: Path, ogg_path: Path) -> None:
    ogg_path.parent.mkdir(parents=True, exist_ok=True)
    cmd = [
        "ffmpeg",
        "-y",
        "-loglevel",
        "error",
        "-i",
        str(wav_path),
        "-ac",
        "2",
        "-ar",
        str(SR),
        "-c:a",
        "libvorbis",
        "-q:a",
        "7",
        str(ogg_path),
    ]
    subprocess.run(cmd, check=True)


def encode_stereo_mp3(wav_path: Path, mp3_path: Path) -> None:
    mp3_path.parent.mkdir(parents=True, exist_ok=True)
    cmd = [
        "ffmpeg",
        "-y",
        "-loglevel",
        "error",
        "-i",
        str(wav_path),
        "-ac",
        "2",
        "-ar",
        str(SR),
        "-c:a",
        "libmp3lame",
        "-q:a",
        "2",
        str(mp3_path),
    ]
    subprocess.run(cmd, check=True)


def analyze_stereo(stereo: np.ndarray, loop_start_sample: int = 0) -> dict[str, float]:
    peak = float(np.max(np.abs(stereo)))
    rms = float(np.sqrt(np.mean(stereo.astype(np.float64) ** 2)))
    peak_db = 20.0 * math.log10(max(1e-9, peak))
    rms_db = 20.0 * math.log10(max(1e-9, rms))
    # Check loop seam discontinuity: jump from last sample to loop_start_sample
    seam_idx = max(0, min(stereo.shape[1] - 1, loop_start_sample))
    seam_jump = float(np.max(np.abs(stereo[:, -1] - stereo[:, seam_idx])))
    # Check stereo correlation (-1 = out of phase, +1 = mono, ~0.4-0.85 = lush stereo)
    l = stereo[0].astype(np.float64)
    r = stereo[1].astype(np.float64)
    denom = math.sqrt(float(np.sum(l * l) * np.sum(r * r))) + 1e-12
    corr = float(np.sum(l * r) / denom)
    return {
        "peak": round(peak, 4),
        "peakDb": round(peak_db, 2),
        "rmsDb": round(rms_db, 2),
        "seamJump": round(seam_jump, 5),
        "stereoCorr": round(corr, 3),
    }


def write_audition_html(manifest: dict) -> None:
    tracks_json = json.dumps(manifest["tracks"], indent=2)
    palette = ["#38a0ff", "#ff8ce0", "#ff4468", "#b45aff", "#c06eff", "#3ce2ff", "#ff47b8", "#fac634", "#2ef2a5", "#ff9e3d"]
    cards_html: list[str] = []
    for idx, t in enumerate(manifest["tracks"]):
        accent = palette[idx % len(palette)]
        sec_btns = []
        for s in t["sections"]:
            sec_btns.append(
                f"""<button class="sec-btn" onclick="jumpTo('{t['id']}', {s['startSec']:.3f})">
                    <span class="sec-name">{html.escape(s['name'])}</span>
                    <span class="sec-mood">{html.escape(s['mood'])} · {s['startSec']:.1f}s</span>
                </button>"""
            )
        loop_start = float(t.get("loopStartSec", 0.0))
        loop_pill = (
            f"Loop {loop_start:.2f}s → {t['duration']:.2f}s"
            if loop_start > 0.0
            else f"{t['bars']} bars · {t['duration']:.2f}s loop"
        )
        loop_only_btn = ""
        if t.get("loopOnlyOgg"):
            loop_only_btn = f'<a class="btn link" href="bgm/{html.escape(t["loopOnlyOgg"])}" download>Loop-Only .OGG</a>'
        cards_html.append(
            f"""<section class="track" id="card-{t['id']}" style="--accent: {accent}">
                <div class="track-head">
                    <div>
                        <div class="eyebrow">{html.escape(t['subtitle'])}</div>
                        <h2>{html.escape(t['title'])}</h2>
                        <div class="where">Plays in: <strong>{html.escape(t['whereUsed'])}</strong></div>
                    </div>
                    <div class="pills">
                        <span class="pill">{t['bpm']:.0f} BPM</span>
                        <span class="pill">{html.escape(t['key'])}</span>
                        <span class="pill">{loop_pill}</span>
                    </div>
                </div>
                <p class="desc">{html.escape(t['description'])}</p>
                <div class="controls">
                    <button class="btn primary" id="btn-play-{t['id']}" onclick="toggleTrack('{t['id']}')">Play Seamless Loop</button>
                    <button class="btn gold" onclick="crossfadeTo('{t['id']}')">Crossfade Here (1.2s)</button>
                    <button class="btn" onclick="testLoopSeam('{t['id']}')">Test Loop Seam (-3s)</button>
                    <a class="btn link" href="bgm/{html.escape(t['ogg'])}" download>Download .OGG</a>
                    <a class="btn link" href="bgm/{html.escape(t['wav'])}" download>Download .WAV</a>
                    {loop_only_btn}
                </div>
                <div class="progress-wrap" onclick="seekClick(event, '{t['id']}')">
                    <div class="progress-fill" id="prog-{t['id']}"></div>
                </div>
                <div class="time-row">
                    <span id="time-{t['id']}">0:00 / {int(t['duration'] // 60)}:{int(t['duration'] % 60):02d}</span>
                    <span>RMS {t['stats']['rmsDb']:.1f} dB · Peak {t['stats']['peakDb']:.1f} dB · Stereo {t['stats']['stereoCorr']:.2f}</span>
                </div>
                <div class="sections">{''.join(sec_btns)}</div>
                <audio class="fallback-audio" controls loop src="bgm/{html.escape(t['wav'])}"></audio>
            </section>"""
        )

    page = f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8" />
<title>Superhero Pixel Legends — Background Music Audition</title>
<style>
  * {{ box-sizing: border-box; }}
  body {{
    font-family: system-ui, -apple-system, Segoe UI, sans-serif;
    background: radial-gradient(circle at top, #1b2748 0%, #0d1326 65%);
    color: #eef4ff;
    margin: 0;
    padding: 28px 20px 60px;
    min-height: 100vh;
  }}
  .wrap {{ max-width: 980px; margin: 0 auto; }}
  header {{ display: flex; flex-wrap: wrap; justify-content: space-between; align-items: flex-end; gap: 16px; margin-bottom: 22px; }}
  h1 {{ margin: 0; color: #fac634; font-size: 28px; letter-spacing: 0.4px; }}
  .sub {{ margin: 6px 0 0; color: #9ab0db; font-size: 14px; }}
  .toolbar {{ display: flex; flex-wrap: wrap; align-items: center; gap: 12px; background: #151e3a; border: 2px solid #2a3b6a; border-radius: 12px; padding: 12px 16px; margin-bottom: 22px; }}
  .toolbar label {{ font-size: 13px; color: #b8c9ee; display: flex; align-items: center; gap: 8px; }}
  .track {{
    background: linear-gradient(180deg, #1d2a4e 0%, #121b34 100%);
    border: 2px solid #2d3f72;
    border-left: 6px solid var(--accent);
    border-radius: 14px;
    padding: 18px 20px;
    margin-bottom: 20px;
    box-shadow: 0 10px 28px rgba(0, 0, 0, 0.35);
  }}
  .track.active {{ border-color: var(--accent); }}
  .track-head {{ display: flex; flex-wrap: wrap; justify-content: space-between; gap: 12px; align-items: flex-start; }}
  .eyebrow {{ font-size: 11px; text-transform: uppercase; letter-spacing: 1.2px; color: var(--accent); font-weight: 700; }}
  h2 {{ margin: 2px 0 4px; font-size: 22px; color: #fff; }}
  .where {{ font-size: 13px; color: #b5c5e8; }}
  .pills {{ display: flex; flex-wrap: wrap; gap: 6px; }}
  .pill {{ font-size: 12px; background: #0e162c; border: 1px solid #304273; color: #d6e4ff; padding: 4px 10px; border-radius: 999px; font-weight: 600; }}
  .desc {{ color: #c9d6f2; font-size: 14px; line-height: 1.5; margin: 12px 0 14px; }}
  .controls {{ display: flex; flex-wrap: wrap; gap: 8px; margin-bottom: 12px; }}
  .btn {{
    background: #24345e; color: #eef4ff; border: 2px solid #3c528c; border-radius: 8px;
    padding: 8px 14px; font-size: 13px; font-weight: 700; cursor: pointer; text-decoration: none;
    transition: transform 0.08s, border-color 0.12s, background 0.12s;
  }}
  .btn:hover {{ border-color: #fac634; transform: translateY(-1px); }}
  .btn.primary {{ background: var(--accent); border-color: #fff3; color: #0a0f1c; }}
  .btn.gold {{ background: #fac634; border-color: #ffe88a; color: #0a0f1c; }}
  .progress-wrap {{ height: 12px; background: #0a0f1f; border: 1px solid #2b3c6b; border-radius: 999px; overflow: hidden; cursor: pointer; }}
  .progress-fill {{ height: 100%; width: 0%; background: var(--accent); transition: width 0.08s linear; }}
  .time-row {{ display: flex; justify-content: space-between; font-size: 12px; color: #93a7d1; margin: 6px 0 14px; font-family: ui-monospace, Consolas, monospace; }}
  .sections {{ display: grid; grid-template-columns: repeat(auto-fill, minmax(175px, 1fr)); gap: 8px; }}
  .sec-btn {{
    text-align: left; background: #131c36; border: 1px solid #2b3c6c; border-radius: 8px;
    padding: 7px 10px; color: #e2ecff; cursor: pointer;
  }}
  .sec-btn:hover {{ border-color: var(--accent); background: #1a2648; }}
  .sec-name {{ display: block; font-size: 12px; font-weight: 700; color: #ffea94; }}
  .sec-mood {{ display: block; font-size: 11px; color: #9db0d8; margin-top: 2px; }}
  .fallback-audio {{ width: 100%; margin-top: 12px; height: 32px; opacity: 0.85; }}
  .note {{ font-size: 12px; color: #8da2cc; margin-top: 6px; }}
</style>
</head>
<body>
<div class="wrap">
  <header>
    <div>
      <h1>Superhero Pixel Legends — Soundtrack Audition</h1>
      <p class="sub">{len(manifest['tracks'])} original seamless-looping stereo 8-bit/16-bit superhero chiptune tracks crafted for Roblox AudioPlayer.</p>
    </div>
  </header>

  <div class="toolbar">
    <button class="btn gold" onclick="crossfadeNext()">Crossfade to Next Track (1.2s)</button>
    <button class="btn" onclick="stopAll()">Stop All</button>
    <label>Volume <input id="vol" type="range" min="0" max="1" step="0.02" value="0.80" oninput="setVol(this.value)" /></label>
    <span class="note" id="status">Click Play Seamless Loop on any track (or use the inline audio bars if opened via file://).</span>
  </div>

  {''.join(cards_html)}
</div>

<script>
const TRACKS = {tracks_json};
let ctx = null;
let masterGain = null;
const buffers = {{}};
const active = {{}};

function ensureCtx() {{
  if (!ctx) {{
    ctx = new (window.AudioContext || window.webkitAudioContext)();
    masterGain = ctx.createGain();
    masterGain.gain.value = parseFloat(document.getElementById('vol').value);
    masterGain.connect(ctx.destination);
  }}
  if (ctx.state === 'suspended') ctx.resume();
}}

function setVol(v) {{
  if (masterGain && ctx) masterGain.gain.setTargetAtTime(parseFloat(v), ctx.currentTime, 0.03);
}}

async function loadBuffer(id) {{
  if (buffers[id]) return buffers[id];
  const t = TRACKS.find(x => x.id === id);
  document.getElementById('status').textContent = `Loading ${{t.title}}...`;
  const resp = await fetch('bgm/' + t.wav);
  const arr = await resp.arrayBuffer();
  const buf = await ctx.decodeAudioData(arr);
  buffers[id] = buf;
  return buf;
}}

function stopTrack(id, fadeSec = 0.08) {{
  const cur = active[id];
  if (!cur) return;
  const now = ctx.currentTime;
  cur.gain.gain.cancelScheduledValues(now);
  cur.gain.gain.setValueAtTime(cur.gain.gain.value, now);
  cur.gain.gain.linearRampToValueAtTime(0.0001, now + fadeSec);
  const src = cur.src;
  setTimeout(() => {{ try {{ src.stop(); }} catch(e) {{}} }}, fadeSec * 1000 + 40);
  delete active[id];
  document.getElementById('btn-play-' + id).textContent = 'Play Seamless Loop';
  document.getElementById('card-' + id).classList.remove('active');
}}

function stopAll() {{
  TRACKS.forEach(t => stopTrack(t.id, 0.1));
  document.getElementById('status').textContent = 'Stopped.';
}}

async function startTrack(id, offsetSec = 0, fadeSec = 0.08) {{
  ensureCtx();
  try {{
    const buf = await loadBuffer(id);
    stopTrack(id, 0.03);
    const t = TRACKS.find(x => x.id === id);
    const loopStart = t.loopStartSec || 0;
    const src = ctx.createBufferSource();
    src.buffer = buf;
    src.loop = true;
    src.loopStart = loopStart;
    src.loopEnd = buf.duration;
    const g = ctx.createGain();
    g.gain.setValueAtTime(0.0001, ctx.currentTime);
    g.gain.linearRampToValueAtTime(1.0, ctx.currentTime + fadeSec);
    src.connect(g);
    g.connect(masterGain);
    const off = ((offsetSec % buf.duration) + buf.duration) % buf.duration;
    src.start(0, off);
    active[id] = {{ src, gain: g, startedAt: ctx.currentTime, startOffset: off, loopStart, duration: buf.duration }};
    document.getElementById('btn-play-' + id).textContent = 'Stop';
    document.getElementById('card-' + id).classList.add('active');
    const loopInfo = loopStart > 0 ? `intro + loop ${{fmt(loopStart)}}–${{fmt(buf.duration)}}` : 'sample-exact loop';
    document.getElementById('status').textContent = `Playing: ${{t.title}} (${{loopInfo}})`;
  }} catch (err) {{
    document.getElementById('status').textContent = 'Web Audio blocked on file:// — use the inline audio player bar below each track, or serve via python -m http.server.';
  }}
}}

async function toggleTrack(id) {{
  if (active[id]) {{
    stopTrack(id);
  }} else {{
    TRACKS.forEach(t => {{ if (t.id !== id) stopTrack(t.id, 0.15); }});
    await startTrack(id, 0, 0.06);
  }}
}}

async function jumpTo(id, sec) {{
  TRACKS.forEach(t => {{ if (t.id !== id) stopTrack(t.id, 0.12); }});
  await startTrack(id, sec, 0.05);
}}

async function testLoopSeam(id) {{
  const t = TRACKS.find(x => x.id === id);
  await jumpTo(id, Math.max(0, t.duration - 3.0));
  document.getElementById('status').textContent = `Testing loop seam on ${{t.title}} (3s before wrap-around)...`;
}}

async function crossfadeTo(targetId) {{
  TRACKS.forEach(t => {{ if (t.id !== targetId) stopTrack(t.id, 1.2); }});
  await startTrack(targetId, 0, 1.2);
}}

async function crossfadeNext() {{
  const curIdx = TRACKS.findIndex(t => !!active[t.id]);
  const nextIdx = curIdx >= 0 ? (curIdx + 1) % TRACKS.length : 0;
  await crossfadeTo(TRACKS[nextIdx].id);
}}

function seekClick(ev, id) {{
  const t = TRACKS.find(x => x.id === id);
  const rect = ev.currentTarget.getBoundingClientRect();
  const ratio = Math.max(0, Math.min(1, (ev.clientX - rect.left) / rect.width));
  jumpTo(id, ratio * t.duration);
}}

function fmt(s) {{
  const m = Math.floor(s / 60);
  const r = Math.floor(s % 60).toString().padStart(2, '0');
  return `${{m}}:${{r}}`;
}}

function tick() {{
  if (ctx) {{
    TRACKS.forEach(t => {{
      const cur = active[t.id];
      const fill = document.getElementById('prog-' + t.id);
      const lbl = document.getElementById('time-' + t.id);
      if (cur) {{
        const elapsed = Math.max(0, ctx.currentTime - cur.startedAt);
        const raw = cur.startOffset + elapsed;
        let pos = raw;
        if (raw >= cur.duration) {{
          const loopLen = Math.max(0.01, cur.duration - cur.loopStart);
          pos = cur.loopStart + ((raw - cur.duration) % loopLen);
        }}
        fill.style.width = ((pos / cur.duration) * 100).toFixed(2) + '%';
        lbl.textContent = `${{fmt(pos)}} / ${{fmt(cur.duration)}}`;
      }} else {{
        fill.style.width = '0%';
      }}
    }});
  }}
  requestAnimationFrame(tick);
}}
tick();
</script>
</body>
</html>
"""
    (BUILD_DIR / "bgm_audition.html").write_text(page, encoding="utf-8")


def cmd_generate(only_ids: list[str] | None = None) -> None:
    BGM_DIR.mkdir(parents=True, exist_ok=True)
    existing_by_id: dict[str, dict] = {}
    if MANIFEST_PATH.exists():
        try:
            old = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
            for item in old.get("tracks", []):
                existing_by_id[item["id"]] = item
        except Exception:
            pass

    selected = set(only_ids) if only_ids else None
    manifest_tracks: list[dict] = []

    for track in ALL_BGM:
        if selected is not None and track.id not in selected and track.file_stem not in selected:
            if track.id in existing_by_id:
                manifest_tracks.append(existing_by_id[track.id])
                continue
        print(f"Synthesizing {track.file_stem} ({track.title}) — {track.bpm:.0f} BPM, {track.bars} bars...")
        stereo = track.build()
        wav_path = BGM_DIR / f"{track.file_stem}.wav"
        ogg_path = BGM_DIR / f"{track.file_stem}.ogg"
        mp3_path = BGM_DIR / f"{track.file_stem}.mp3"

        dur = write_stereo_wav(wav_path, stereo)
        encode_stereo_ogg(wav_path, ogg_path)
        encode_stereo_mp3(wav_path, mp3_path)

        tmap = TempoMap(track.tempo_points) if track.tempo_points else None
        beat_s = 60.0 / track.bpm
        def _bar_to_s(bar_idx: int) -> float:
            return tmap.beat_to_s(bar_idx * 4.0) if tmap is not None else bar_idx * 4.0 * beat_s

        loop_start_sec = round(_bar_to_s(track.loop_start_bar), 4)
        loop_start_sample = int(round(loop_start_sec * SR))
        stats = analyze_stereo(stereo, loop_start_sample=loop_start_sample)

        loop_only_ogg_name = ""
        loop_only_wav_name = ""
        loop_only_mp3_name = ""
        if track.loop_start_bar > 0 and 0 < loop_start_sample < stereo.shape[1]:
            loop_slice = stereo[:, loop_start_sample:]
            lo_wav = BGM_DIR / f"{track.file_stem}_LoopOnly.wav"
            lo_ogg = BGM_DIR / f"{track.file_stem}_LoopOnly.ogg"
            lo_mp3 = BGM_DIR / f"{track.file_stem}_LoopOnly.mp3"
            lo_dur = write_stereo_wav(lo_wav, loop_slice)
            encode_stereo_ogg(lo_wav, lo_ogg)
            encode_stereo_mp3(lo_wav, lo_mp3)
            loop_only_ogg_name = lo_ogg.name
            loop_only_wav_name = lo_wav.name
            loop_only_mp3_name = lo_mp3.name
            print(f"  Built {lo_ogg.name:24s} | {lo_dur:5.2f}s standalone loop (bars {track.loop_start_bar}-{track.bars})")

        sections_data = [
            {
                "name": s.name,
                "mood": s.mood,
                "startBar": s.start_bar,
                "endBar": s.end_bar,
                "startSec": round(_bar_to_s(s.start_bar), 3),
                "endSec": round(_bar_to_s(s.end_bar), 3),
            }
            for s in track.sections
        ]

        entry = {
            "id": track.id,
            "fileStem": track.file_stem,
            "title": track.title,
            "subtitle": track.subtitle,
            "bpm": track.bpm,
            "bars": track.bars,
            "loopStartBar": track.loop_start_bar,
            "loopStartSec": loop_start_sec,
            "key": track.key,
            "whereUsed": track.where_used,
            "description": track.description,
            "duration": round(dur, 4),
            "wav": wav_path.name,
            "ogg": ogg_path.name,
            "mp3": mp3_path.name,
            "oggBytes": ogg_path.stat().st_size,
            "oggSha256": sha256_file(ogg_path),
            "stats": stats,
            "sections": sections_data,
        }
        if loop_only_ogg_name:
            entry["loopOnlyOgg"] = loop_only_ogg_name
            entry["loopOnlyWav"] = loop_only_wav_name
            entry["loopOnlyMp3"] = loop_only_mp3_name
        manifest_tracks.append(entry)
        print(
            f"  Built {ogg_path.name:18s} | {dur:5.2f}s | {ogg_path.stat().st_size / 1024:6.1f} KB "
            f"| RMS {stats['rmsDb']:5.1f} dB | Peak {stats['peakDb']:5.1f} dB | Seam {stats['seamJump']:.5f}"
        )

    manifest = {
        "sampleRate": SR,
        "channels": 2,
        "tracks": manifest_tracks,
    }
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    write_audition_html(manifest)
    print(f"Done! Open {(BUILD_DIR / 'bgm_audition.html').relative_to(ROOT)} to audition all {len(manifest_tracks)} tracks.")


def main() -> None:
    parser = argparse.ArgumentParser(description="Superhero Pixel Legends BGM pipeline")
    sub = parser.add_subparsers(dest="command", required=True)
    gen = sub.add_parser("generate", help="Synthesize BGM tracks (.wav, .ogg, .mp3) and audition HTML")
    gen.add_argument("--only", nargs="+", default=None, help="Optional track ids or file stems to rebuild")
    args = parser.parse_args()
    if args.command == "generate":
        cmd_generate(args.only)


if __name__ == "__main__":
    main()
