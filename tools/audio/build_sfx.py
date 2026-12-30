"""Build pipeline for Superhero Pixel Legends 8-bit retro SFX.

Commands:
    python tools/audio/build_sfx.py generate
        Synthesize all individual WAV files, pack the 5 padded OGG Audio Atlases,
        create audition reels + build/audio/audition.html, and write SoundCatalog.luau.

    python tools/audio/build_sfx.py record <uploaded.json>
        Record uploaded Roblox rbxassetid:// IDs into tools/audio/asset-ids.json
        and regenerate SoundCatalog.luau.

    python tools/audio/build_sfx.py luau
        Regenerate src/ReplicatedStorage/Features/Audio/SoundCatalog.luau from the
        manifest and tools/audio/asset-ids.json.
"""

from __future__ import annotations

import argparse
import hashlib
import html
import json
import subprocess
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
AUDIO_TOOLS = Path(__file__).resolve().parent
BUILD_DIR = ROOT / "build" / "audio"
SFX_DIR = BUILD_DIR / "sfx"
ATLAS_DIR = BUILD_DIR / "atlases"
REEL_DIR = BUILD_DIR / "reels"
MANIFEST_PATH = AUDIO_TOOLS / "sfx-manifest.json"
ASSET_IDS_PATH = AUDIO_TOOLS / "asset-ids.json"
LUAU_OUT = ROOT / "src" / "ReplicatedStorage" / "Features" / "Audio" / "SoundCatalog.luau"

# Padding between clips in each packed atlas (generous silence prevents any Vorbis bleed)
LEAD_SILENCE_S = 0.08
GAP_SILENCE_S = 0.18
TAIL_SILENCE_S = 0.15
REGION_LEAD_MARGIN_S = 0.004
REGION_TAIL_MARGIN_S = 0.025

sys.path.insert(0, str(AUDIO_TOOLS))
from sfx_definitions import ALL_SFX, ATLAS_ORDER, SfxDef  # noqa: E402
from synth import SR, write_wav  # noqa: E402


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def load_asset_ids() -> dict[str, dict[str, str]]:
    if not ASSET_IDS_PATH.exists():
        return {}
    return json.loads(ASSET_IDS_PATH.read_text(encoding="utf-8"))


def save_asset_ids(data: dict[str, dict[str, str]]) -> None:
    ASSET_IDS_PATH.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n", encoding="utf-8")


def encode_ogg(wav_path: Path, ogg_path: Path) -> None:
    ogg_path.parent.mkdir(parents=True, exist_ok=True)
    cmd = [
        "ffmpeg",
        "-y",
        "-loglevel",
        "error",
        "-i",
        str(wav_path),
        "-ac",
        "1",
        "-ar",
        str(SR),
        "-c:a",
        "libvorbis",
        "-q:a",
        "6",
        str(ogg_path),
    ]
    subprocess.run(cmd, check=True)


def encode_mp3(wav_path: Path, mp3_path: Path) -> None:
    mp3_path.parent.mkdir(parents=True, exist_ok=True)
    cmd = [
        "ffmpeg",
        "-y",
        "-loglevel",
        "error",
        "-i",
        str(wav_path),
        "-ac",
        "1",
        "-ar",
        str(SR),
        "-c:a",
        "libmp3lame",
        "-q:a",
        "3",
        str(mp3_path),
    ]
    subprocess.run(cmd, check=True)


def write_audition_html(manifest: dict) -> None:
    sections: list[str] = []
    for atlas_name in ATLAS_ORDER:
        cues = [c for c in manifest["cues"] if c["atlas"] == atlas_name]
        cards = []
        for c in cues:
            rel_wav = f"sfx/{atlas_name}/{c['id']}.wav"
            cards.append(
                f"""<button class="card" data-id="{html.escape(c['id'])}" data-search="{html.escape((c['id'] + ' ' + c['description']).lower())}" onclick="playWav('{rel_wav}', this)">
                    <div class="id">{html.escape(c['id'])}</div>
                    <div class="desc">{html.escape(c['description'])}</div>
                    <div class="meta">{c['duration']:.2f}s · vol {c['volume']:.2f}</div>
                </button>"""
            )
        atlas_info = manifest["atlases"][atlas_name]
        sections.append(
            f"""<section class="atlas">
                <h2>{html.escape(atlas_name)} <span class="badge">{len(cues)} cues · {atlas_info['duration']:.1f}s</span></h2>
                <div class="grid">{''.join(cards)}</div>
            </section>"""
        )

    page = f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8" />
<title>Superhero Pixel Legends — 8-Bit SFX Audition Board</title>
<style>
  body {{ font-family: system-ui, -apple-system, Segoe UI, sans-serif; background: #101324; color: #eef2ff; margin: 0; padding: 24px; }}
  h1 {{ margin: 0 0 8px; color: #ffd644; letter-spacing: 0.5px; }}
  .sub {{ color: #9aa7d1; margin: 0 0 18px; }}
  #search {{ width: 100%; max-width: 440px; padding: 10px 14px; border-radius: 8px; border: 2px solid #2c3563; background: #171c36; color: #fff; font-size: 15px; margin-bottom: 20px; }}
  .atlas {{ margin-bottom: 28px; }}
  .atlas h2 {{ color: #70e1ff; margin: 0 0 12px; font-size: 18px; display: flex; align-items: center; gap: 10px; }}
  .badge {{ font-size: 12px; background: #232b52; color: #c7d2fe; padding: 3px 8px; border-radius: 999px; }}
  .grid {{ display: grid; grid-template-columns: repeat(auto-fill, minmax(230px, 1fr)); gap: 10px; }}
  .card {{ text-align: left; background: #191f3d; border: 2px solid #2b3461; border-radius: 10px; padding: 10px 12px; color: inherit; cursor: pointer; transition: transform 0.08s, border-color 0.1s; }}
  .card:hover {{ border-color: #ffd644; transform: translateY(-1px); }}
  .card.playing {{ border-color: #4ade80; background: #1d2f44; }}
  .id {{ font-family: ui-monospace, Consolas, monospace; font-weight: 700; font-size: 13px; color: #ffd644; }}
  .desc {{ font-size: 12px; color: #d6ddff; margin: 4px 0; }}
  .meta {{ font-size: 11px; color: #8c98c6; }}
</style>
</head>
<body>
  <h1>Superhero Pixel Legends — 8-Bit SFX Board</h1>
  <p class="sub">{len(manifest['cues'])} handcrafted retro chiptune SFX packed into {len(ATLAS_ORDER)} Roblox Audio Atlases. Click any tile to audition.</p>
  <input id="search" type="search" placeholder="Filter by cue id or description (e.g. snap, boss, egg, laser)..." oninput="filterCards(this.value)" />
  {''.join(sections)}
<script>
  let active = null;
  function playWav(src, el) {{
    const audio = new Audio(src);
    el.classList.add('playing');
    audio.onended = () => el.classList.remove('playing');
    audio.play();
  }}
  function filterCards(q) {{
    const needle = q.trim().toLowerCase();
    document.querySelectorAll('.card').forEach(el => {{
      el.style.display = !needle || el.dataset.search.includes(needle) ? '' : 'none';
    }});
  }}
</script>
</body>
</html>
"""
    (BUILD_DIR / "audition.html").write_text(page, encoding="utf-8")


def generate_luau(manifest: dict | None = None) -> None:
    if manifest is None:
        manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    asset_ids = load_asset_ids()

    lines: list[str] = [
        "--!strict",
        "-- Generated by tools/audio/build_sfx.py. Do not edit by hand.",
        "-- Maps every 8-bit retro SFX cue to its packed Audio Atlas region (or direct override).",
        "",
        "export type Cue = {",
        "\tatlas: string,",
        "\tstart: number,",
        "\tstop: number,",
        "\tvolume: number,",
        "\tcooldown: number,",
        "\tjitter: number,",
        "\tasset: string?,",
        "}",
        "",
        "local SoundCatalog = {",
        "\tATLASES = {",
    ]

    missing_atlases: list[str] = []
    stale_atlases: list[str] = []
    for atlas_name in ATLAS_ORDER:
        info = manifest["atlases"][atlas_name]
        filename = info["file"]
        rec = asset_ids.get(filename)
        asset_id = rec["assetId"] if rec else ""
        if not asset_id:
            missing_atlases.append(filename)
        elif rec and rec.get("sha256") != info["sha256"]:
            stale_atlases.append(filename)
        lines.append(f'\t\t{atlas_name} = "{asset_id}",')

    lines.append("\t} :: { [string]: string },")
    lines.append("\tCUES = {")

    for cue in manifest["cues"]:
        cid = cue["id"]
        indiv = asset_ids.get(f"{cid}.wav") or asset_ids.get(f"{cid}.ogg")
        asset_field = f', asset = "{indiv["assetId"]}"' if (indiv and indiv.get("assetId")) else ""
        lines.append(
            f'\t\t{cid} = {{ atlas = "{cue["atlas"]}", start = {cue["start"]:.4f}, stop = {cue["stop"]:.4f}, '
            f'volume = {cue["volume"]:.2f}, cooldown = {cue["cooldown"]:.3f}, jitter = {cue["jitter"]:.3f}{asset_field} }},'
        )

    lines.extend(
        [
            "\t} :: { [string]: Cue },",
            "}",
            "",
            "return SoundCatalog",
            "",
        ]
    )

    LUAU_OUT.parent.mkdir(parents=True, exist_ok=True)
    LUAU_OUT.write_text("\n".join(lines), encoding="utf-8")
    print(f"Wrote {LUAU_OUT.relative_to(ROOT)} ({len(manifest['cues'])} cues across {len(ATLAS_ORDER)} atlases)")
    if missing_atlases:
        print(f"Note: {len(missing_atlases)} atlas(es) not yet uploaded: {', '.join(missing_atlases)}")
    if stale_atlases:
        print(f"Warning: {len(stale_atlases)} atlas(es) changed since last upload: {', '.join(stale_atlases)}")


def cmd_generate() -> None:
    seen: set[str] = set()
    by_atlas: dict[str, list[SfxDef]] = {name: [] for name in ATLAS_ORDER}
    for sfx in ALL_SFX:
        if sfx.id in seen:
            raise ValueError(f"Duplicate SFX id: {sfx.id}")
        seen.add(sfx.id)
        by_atlas[sfx.atlas].append(sfx)

    manifest_atlases: dict[str, dict] = {}
    manifest_cues: list[dict] = []

    lead_zeros = np.zeros(int(round(LEAD_SILENCE_S * SR)), dtype=np.float32)
    gap_zeros = np.zeros(int(round(GAP_SILENCE_S * SR)), dtype=np.float32)
    tail_zeros = np.zeros(int(round(TAIL_SILENCE_S * SR)), dtype=np.float32)

    for atlas_name in ATLAS_ORDER:
        cues = by_atlas[atlas_name]
        chunks: list[np.ndarray] = [lead_zeros]
        cursor_samples = len(lead_zeros)

        for idx, sfx in enumerate(cues):
            sig = sfx.build()
            wav_path = SFX_DIR / atlas_name / f"{sfx.id}.wav"
            dur = write_wav(wav_path, sig)

            start_s = max(0.0, (cursor_samples / SR) - REGION_LEAD_MARGIN_S)
            stop_s = ((cursor_samples + len(sig)) / SR) + REGION_TAIL_MARGIN_S

            manifest_cues.append(
                {
                    "id": sfx.id,
                    "atlas": atlas_name,
                    "start": round(start_s, 4),
                    "stop": round(stop_s, 4),
                    "duration": round(dur, 4),
                    "volume": sfx.volume,
                    "cooldown": sfx.cooldown,
                    "jitter": sfx.jitter,
                    "description": sfx.description,
                }
            )

            chunks.append(sig)
            cursor_samples += len(sig)
            if idx < len(cues) - 1:
                chunks.append(gap_zeros)
                cursor_samples += len(gap_zeros)

        chunks.append(tail_zeros)
        atlas_sig = np.concatenate(chunks)

        atlas_wav = ATLAS_DIR / f"{atlas_name}.wav"
        atlas_ogg = ATLAS_DIR / f"{atlas_name}.ogg"
        atlas_dur = write_wav(atlas_wav, atlas_sig)
        encode_ogg(atlas_wav, atlas_ogg)

        reel_mp3 = REEL_DIR / f"{atlas_name}_reel.mp3"
        encode_mp3(atlas_wav, reel_mp3)

        manifest_atlases[atlas_name] = {
            "file": atlas_ogg.name,
            "wav": atlas_wav.name,
            "cues": len(cues),
            "duration": round(atlas_dur, 3),
            "bytes": atlas_ogg.stat().st_size,
            "sha256": sha256_file(atlas_ogg),
        }
        print(
            f"Built {atlas_ogg.name:18s} | {len(cues):2d} cues | {atlas_dur:5.2f}s | {atlas_ogg.stat().st_size / 1024:6.1f} KB"
        )

    manifest = {
        "sampleRate": SR,
        "atlases": manifest_atlases,
        "cues": manifest_cues,
    }
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    write_audition_html(manifest)
    generate_luau(manifest)
    print(f"Done! Open {(BUILD_DIR / 'audition.html').relative_to(ROOT)} to preview every SFX.")


def cmd_record(uploaded_json: Path) -> None:
    incoming: dict[str, str] = json.loads(uploaded_json.read_text(encoding="utf-8-sig"))
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    asset_ids = load_asset_ids()

    atlas_hashes = {info["file"]: info["sha256"] for info in manifest["atlases"].values()}

    recorded = 0
    for key, asset_id in incoming.items():
        name = Path(key).name
        if not str(asset_id).startswith("rbxassetid://"):
            asset_id = f"rbxassetid://{asset_id}"
        sha = atlas_hashes.get(name, "")
        if not sha:
            # Check individual wav
            for atlas_name in ATLAS_ORDER:
                candidate = SFX_DIR / atlas_name / name
                if candidate.exists():
                    sha = sha256_file(candidate)
                    break
        asset_ids[name] = {"assetId": asset_id, "sha256": sha}
        recorded += 1

    save_asset_ids(asset_ids)
    print(f"Recorded {recorded} audio asset ID(s) into {ASSET_IDS_PATH.relative_to(ROOT)}")
    generate_luau(manifest)


def main() -> None:
    parser = argparse.ArgumentParser(description="Superhero Pixel Legends 8-bit SFX pipeline")
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("generate", help="Synthesize all SFX, pack OGG atlases, write SoundCatalog.luau")
    rec = sub.add_parser("record", help="Record uploaded Roblox asset IDs from a JSON map")
    rec.add_argument("uploaded_json", type=Path)
    sub.add_parser("luau", help="Regenerate SoundCatalog.luau from manifest + asset-ids.json")

    args = parser.parse_args()
    if args.command == "generate":
        cmd_generate()
    elif args.command == "record":
        cmd_record(args.uploaded_json)
    elif args.command == "luau":
        generate_luau()


if __name__ == "__main__":
    main()
