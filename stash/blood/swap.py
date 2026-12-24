"""Keeps the art that could read as blood out of the game, and can put it back.

  python stash/blood/swap.py make             stash the originals and draw the replacements
  python stash/blood/swap.py apply <ids.json> put the uploaded replacements in the game
                                              ({"<url or file name>": "rbxassetid://..."})
  python stash/blood/swap.py restore          put the original pictures back

`originals/` holds the pictures as they were, `replacements/` the recolored ones to upload, and
`ids.json` both asset ids of each. See README.md for the texts, which text.patch puts back.
"""

from __future__ import annotations

import json
import re
import shutil
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
CUTS = ROOT / "build" / "sprites"
ORIGINALS = HERE / "originals"
REPLACEMENTS = HERE / "replacements"
IDS = HERE / "ids.json"
SPRITE_IDS = ROOT / "tools" / "sprites" / "asset-ids.json"
# The status icon: blood drops, now a wilted flower (tools/ui/make_icons.py).
ICONS = ROOT / "src" / "assets" / "UI"
BLEED_ICON = "icon_status_bleed.png"
BLEED_ICON_ID = "rbxassetid://74347559052010"
WITHER_ICON = "icon_status_wither.png"
# Menu pictures with Mister Wicked in them, drawn from his source sheet (tools/ui/): his red wisps.
BANNER = "banner_origin_boss.png"
BUST = "origin_hub_boss_tl.png"
MENU_IDS = {BANNER: "rbxassetid://111911722773283", BUST: "rbxassetid://86998266080166"}

# Whole fighters, whose blades have red on them: their poses, menu pictures and effects.
FIGHTERS = ["Saber", "InvisibleWarrior_A", "SymbioteFather"]
# Fighters with red marks on their skin, whose effects have no red: only their poses and menu pictures.
BODIES = ["InvisibleWarrior"]
# Fighters whose suit may stay red, with loose red flecks and wisps drawn around them: only those.
FLECKS = [
    "ColdSoldier_A",
    "CowseyeHero_A",
    "Deathpool_A",
    "InsectMan_A",
    "JuggTitan_A",
    "LaserEye_A",
    "MadRobot_A",
    "MisterWicked",
    "RedWitch",
]
# Effect pieces that show the fighter itself: only the flecks around it too.
FLECK_PIECES = ["InsectMan_AUltGrowing", "InsectMan_AUltTiny"]
# Red slashes, sprays and splashes: only these pieces. "*" is every effect piece of the fighter.
PIECES = {
    "Deathpool": ["Effect", "UltSlash", "UltSlash2", "UltX", "UltPoof", "UltStreak"],
    "Deathpool_A": ["Effect", "UltSlash", "UltSpin"],
    "DareDemon": ["Effect", "UltSlash", "UltStar"],
    "DareDemon_A": ["Effect", "UltStrike", "UltTrail", "UltCross", "UltChain", "UltSweep"],
    "InsectMan": ["UltSlam", "UltWave"],
    "InsectMan_A": ["Effect", "UltStomp", "UltZip", "UltUppercut"],
    "CowseyeHero_A": ["Effect", "HitEffect", "UltHit", "UltBurst", "UltShot", "UltTrail"],
    "ColdSoldier_A": ["*"],
    "InfinityMadRobot": ["Effect", "UltThrust"],
    "MisterWicked": ["*"],
    "MadRobot": ["UltCracks"],
    "MadRobot_A": ["HitEffect", "UltBurst", "UltEdge", "UltPortal"],
    "RaidMadRobot": ["HitEffect", "UltBurst", "UltBurstBig", "UltBurstSmall", "UltSlam", "UltShards", "UltVent"],
    "WarMech": ["Effect"],
    "Arish": ["Effect"],
    "JuggTitan": ["UltLines"],
    "JuggTitan_A": ["Effect", "UltCrag", "UltCrescent", "UltRush", "UltShock", "UltTrail"],
    # Story act 2.
    "PymSoldier": ["HitEffect"],
    "EnlargedTrooper": ["Effect", "HitEffect"],
    "ArmoredSoldier": ["HitEffect"],
    "HeavyAssaultArmor": ["Effect", "HitEffect"],
}
# Pieces with a thing in them that keeps its color (batons, a glove): it has an ink outline.
KEEP_INKED = {
    "DareDemon_AUltTrail",
    "DareDemon_AUltCross",
    "DareDemon_AUltChain",
    "DareDemon_AUltSweep",
    "InsectMan_AUltUppercut",
    "EnlargedTrooperEffect",
}
# Pieces with brown rocks in the burst: only the strong reds, not the browns.
ROCKS = {"JuggTitan_AUltCrag", "JuggTitan_AUltTrail"}
# Cards drawn at the right end of their trail: only the pixels left of this share are recolored.
LEFT_OF = {"CowseyeHero_AEffect": 0.5, "CowseyeHero_AUltShot": 0.56, "CowseyeHero_AUltTrail": 0.66}
# Black drops become the white shards of the same hero's burst.
DROPS = "SymbioteVigilanteUltSplatter"
# Mister Wicked's cathedral, with its tanks of red liquid and red shine on the floor: moonlit.
MAP = "OriginMisterWickedMap.png"
MAP_SOURCE = ROOT / "src" / "assets" / "Origin_Mode" / "origin_misterwicked_map.png"
# The edge of the black effects: its color, and how many pixels wide.
SLATE = (104, 112, 142)
RIM = 2


def red_mask(hue: np.ndarray, sat: np.ndarray, body: bool) -> np.ndarray:
    if body:  # skin and leather are orange-browns: only real reds
        return ((hue >= 338) | (hue <= 12)) & (sat > 0.5)
    return ((hue >= 325) | (hue <= 24)) & (sat > 0.05)


def inked(mask: np.ndarray, value: np.ndarray, alpha: np.ndarray) -> np.ndarray:
    """The red areas closed in by dark ink (a baton), not the loose streaks."""
    out = np.zeros_like(mask)
    seen = np.zeros_like(mask)
    height, width = mask.shape
    dark = (alpha > 100) & (value < 0.2)
    for y, x in zip(*np.nonzero(mask & ~dark)):
        if seen[y, x]:
            continue
        stack, area, edge, ink = [(y, x)], [], 0, 0
        seen[y, x] = True
        while stack:
            cy, cx = stack.pop()
            area.append((cy, cx))
            for ny, nx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                if not (0 <= ny < height and 0 <= nx < width):
                    edge += 1
                elif mask[ny, nx] and not dark[ny, nx]:
                    if not seen[ny, nx]:
                        seen[ny, nx] = True
                        stack.append((ny, nx))
                else:
                    edge += 1
                    ink += bool(dark[ny, nx])
        if edge and ink / edge > 0.5:
            for cy, cx in area:
                out[cy, cx] = True
    return out


def areas(mask: np.ndarray) -> list[np.ndarray]:
    """The connected areas of a mask, each as its flat pixel numbers."""
    height, width = mask.shape
    left = np.pad(mask, 1).ravel().copy()
    stride = width + 2
    steps = [dy * stride + dx for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx]
    out = []
    for start in np.nonzero(left)[0].tolist():
        if not left[start]:
            continue
        left[start] = False
        stack, area = [start], []
        while stack:
            at = stack.pop()
            area.append(at)
            for step in steps:
                if left[at + step]:
                    left[at + step] = False
                    stack.append(at + step)
        flat = np.array(area)
        out.append((flat // stride - 1) * width + flat % stride - 1)
    return out


def flecks(mask: np.ndarray, value: np.ndarray, alpha: np.ndarray) -> np.ndarray:
    """The red pieces floating around a fighter: apart from its body, or with mostly air around them."""
    height, width = mask.shape
    out = np.zeros(mask.size, bool)
    parts = areas(alpha > 40)
    body = max(len(part) for part in parts)
    for part in parts:
        if len(part) < body * 0.12:
            out[part] = True
    air = np.pad(alpha <= 40, 1, constant_values=True)
    for area in areas(mask & (alpha > 40) & (value >= 0.2)):
        inside = np.zeros((height + 2, width + 2), bool)
        ys, xs = area // width + 1, area % width + 1
        inside[ys, xs] = True
        edge = free = 0
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            out_of_it = ~inside[ys + dy, xs + dx]
            edge += int(out_of_it.sum())
            free += int((out_of_it & air[ys + dy, xs + dx]).sum())
        if edge and free / edge > 0.5:
            out[area] = True
    loose = out.reshape(mask.shape)
    # Their soft edges too.
    faint = alpha <= 40
    for _ in range(2):
        grown = np.pad(loose, 1)
        near = grown[:-2, 1:-1] | grown[2:, 1:-1] | grown[1:-1, :-2] | grown[1:-1, 2:]
        loose = loose | (near & faint)
    return mask & loose


def recolor(path: Path, body: bool, only_flecks: bool = False) -> Image.Image:
    return repaint(Image.open(path), path.stem, body, only_flecks)


def repaint(image: Image.Image, stem: str, body: bool, only_flecks: bool) -> Image.Image:
    rgba = np.asarray(image.convert("RGBA")).copy()
    rgb = rgba[..., :3].astype(np.float32) / 255
    top, low = rgb.max(-1), rgb.min(-1)
    span = top - low
    sat = np.where(top > 0, span / np.maximum(top, 1e-6), 0)
    red, green, blue = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    safe = np.maximum(span, 1e-6)
    hue = np.where(
        top == red,
        ((green - blue) / safe) % 6,
        np.where(top == green, (blue - red) / safe + 2, (red - green) / safe + 4),
    ) * 60
    mask = red_mask(hue, sat, body) & (rgba[..., 3] > 0) & (span > 0.02)
    if only_flecks:
        mask = flecks(red_mask(hue, sat, False) & (rgba[..., 3] > 0) & (span > 0.02), top, rgba[..., 3])
    if stem in ROCKS:
        mask &= sat > 0.62
    if stem in KEEP_INKED:
        mask &= ~inked(mask, top, rgba[..., 3])
    if stem in LEFT_OF:
        mask[:, int(mask.shape[1] * LEFT_OF[stem]) :] = False
    # Red turns black (owner, 2026-12-24); what was pale or white in it stays bright.
    bright = low * 0.95 + top * 0.1
    for channel, tint in enumerate((0.94, 0.97, 1.12)):
        cold = np.clip(bright * tint + (0.02 if channel < 2 else 0.035), 0, 1)
        rgba[..., channel] = np.where(mask, np.round(cold * 255), rgba[..., channel])
    if not body:
        # A slate edge on the dark parts, so black shows on the dark maps.
        solid = np.pad(rgba[..., 3] > 100, RIM)
        inside = solid.copy()
        for dy in range(-RIM, RIM + 1):
            for dx in range(-RIM, RIM + 1):
                inside &= np.roll(solid, (dy, dx), (0, 1))
        edge = (solid & ~inside)[RIM:-RIM, RIM:-RIM]
        dark = rgba[..., :3].max(-1) < 110
        rgba[edge & dark, :3] = SLATE
    return Image.fromarray(rgba)


def jobs() -> dict[str, str]:
    """How each picture is redrawn: "body", "flecks" or "piece"."""
    # Uploaded pictures, and new cuts that aren't uploaded yet.
    known = {*json.loads(SPRITE_IDS.read_text()), *(path.name for path in CUTS.glob("*.png"))}
    out: dict[str, str] = {}
    for how, fighters in (("body", BODIES), ("flecks", FLECKS)):
        for fighter in fighters:
            for name in known:
                if re.fullmatch(fighter + r"(\d*|Icon|Card)\.png", name):
                    out[name] = how
    for fighter in FIGHTERS:
        for name in known:
            if re.fullmatch(fighter + r"(\d*|Icon|Card)\.png", name):
                out[name] = "body"
            elif re.fullmatch(fighter + r"(Effect|HitEffect|Ult[A-Z]\w*)\.png", name):
                out[name] = "piece"
    for fighter, pieces in PIECES.items():
        for name in known:
            found = re.fullmatch(fighter + r"(Effect|HitEffect|Ult[A-Z]\w*)\.png", name)
            if found and (pieces == ["*"] or found[1] in pieces):
                out[name] = "piece"
    for piece in FLECK_PIECES:
        out[f"{piece}.png"] = "flecks"
    return out


def redraw(job: tuple[str, str]) -> None:
    name, how = job
    recolor(ORIGINALS / name, how != "piece", how == "flecks").save(REPLACEMENTS / name)


def shards() -> Image.Image:
    """Bright chips, in the place and size of the black drops."""
    drops = Image.open(ORIGINALS / f"{DROPS}.png").convert("RGBA")
    grid = 3
    art = Image.new("RGBA", (drops.width // grid, drops.height // grid), (0, 0, 0, 0))
    ink, white, blue = (14, 16, 30, 255), (240, 246, 255, 255), (142, 160, 214, 255)
    chip = ["....k..", "...kwk.", "..kwwbk", ".kwwbk.", "kwwbk..", ".kbk...", "..k...."]
    spots = [(1, 3), (12, 1), (23, 11), (3, 26), (17, 22)]
    for left, top in spots:
        for dy, row in enumerate(chip):
            for dx, letter in enumerate(row):
                if letter != "." and left + dx < art.width and top + dy < art.height:
                    art.putpixel((left + dx, top + dy), {"k": ink, "w": white, "b": blue}[letter])
    out = Image.new("RGBA", drops.size, (0, 0, 0, 0))
    out.paste(art.resize((art.width * grid, art.height * grid), Image.Resampling.NEAREST))
    return out


def menus(calm: bool) -> dict[str, Image.Image]:
    """The menu pictures with Mister Wicked, by their own scripts, with or without his red wisps."""
    sys.path.insert(0, str(ROOT / "tools" / "ui"))
    import make_origin_boss_art as art
    import make_origin_boss_hub as hub

    for script in (art, hub):
        drawn = script.first_idle

        def first_idle(enemy: dict, drawn=drawn) -> Image.Image:
            pose = drawn(enemy)
            wicked = calm and "wicked" in enemy["source"].lower()
            return repaint(pose, "MisterWicked", True, True) if wicked else pose

        script.first_idle = first_idle
    try:
        return {BANNER: art.make_banner(), BUST: hub.make_boss_busts()["tl"][0]}
    finally:
        for script in (art, hub):
            script.first_idle = script.first_idle.__defaults__[0]


def cut_map(path: Path) -> Image.Image:
    """A map at the game's size, by the sprite pipeline's own cut."""
    sys.path.insert(0, str(ROOT / "tools" / "sprites"))
    import build

    grid = json.loads((ROOT / "tools" / "sprites" / "heroes.json").read_text(encoding="utf8"))["pixelGrid"]
    return Image.fromarray(build.cut_background(str(path), grid))


def moonlit(path: Path) -> Image.Image:
    """The map with every red and pink light turned pale blue-gray."""
    image = Image.open(path).convert("RGB")
    rgb = np.asarray(image).astype(np.float32) / 255
    hsv = np.asarray(image.convert("HSV")).astype(np.float32)
    hue, sat = hsv[..., 0] * 360 / 255, hsv[..., 1] / 255
    share = (((hue >= 300) | (hue <= 20)) * np.clip((sat - 0.12) / 0.18, 0, 1))[..., None]
    light = rgb.min(-1) * 0.55 + rgb.max(-1) * 0.45
    cold = np.clip(np.stack([light * 0.86, light * 0.95, light * 1.22], -1), 0, 1)
    return Image.fromarray(np.round((rgb * (1 - share) + cold * share) * 255).astype(np.uint8))


def make() -> None:
    ORIGINALS.mkdir(exist_ok=True)
    REPLACEMENTS.mkdir(exist_ok=True)
    known = json.loads(SPRITE_IDS.read_text())
    ids = json.loads(IDS.read_text()) if IDS.exists() else {}
    work = jobs()
    for name in [*work, f"{DROPS}.png"]:
        if not (ORIGINALS / name).exists():
            shutil.copy2(CUTS / name, ORIGINALS / name)
        if name in known:
            ids.setdefault(name, {"original": known[name]["assetId"], "sha256": known[name]["sha256"]})
        else:
            # Never uploaded in red: `restore` can't put it back until someone uploads the original.
            ids.setdefault(name, {})
    with ProcessPoolExecutor(4) as pool:
        list(pool.map(redraw, work.items(), chunksize=4))
    shards().save(REPLACEMENTS / f"{DROPS}.png")
    if not (ORIGINALS / MAP).exists():
        cut_map(MAP_SOURCE).save(ORIGINALS / MAP)
    ids.setdefault(MAP, {"original": known[MAP]["assetId"], "sha256": known[MAP]["sha256"]})
    moonlit(ORIGINALS / MAP).save(REPLACEMENTS / MAP)
    for name, picture in menus(calm=True).items():
        if not (ORIGINALS / name).exists():
            shutil.copy2(ICONS / name, ORIGINALS / name)
        ids.setdefault(name, {"original": MENU_IDS[name]})
        picture.save(REPLACEMENTS / name)
    if (ICONS / BLEED_ICON).exists():
        shutil.move(ICONS / BLEED_ICON, ORIGINALS / BLEED_ICON)
    shutil.copy2(ICONS / WITHER_ICON, REPLACEMENTS / WITHER_ICON)
    ids.setdefault(WITHER_ICON, {"original": BLEED_ICON_ID})
    IDS.write_text(json.dumps(ids, indent=2) + "\n", newline="\n")
    print(f"{len(ids)} pictures stashed and redrawn")


def swap_ids(pairs: dict[str, str]) -> None:
    """Changes every use of the first id to the second, wherever the game names it."""
    left = set(pairs)
    for path in (ROOT / "src").rglob("*.luau"):
        text = path.read_bytes().decode("utf8")
        new = re.sub(r"rbxassetid://\d+", lambda found: pairs.get(found[0], found[0]), text)
        if new != text:
            left -= set(re.findall(r"rbxassetid://\d+", text))
            path.write_bytes(new.encode("utf8"))
            print(f"changed {path.relative_to(ROOT)}")
    for old in sorted(left):
        print(f"not used in src: {old}")


def apply(uploaded_path: str) -> None:
    import hashlib

    uploaded = {
        key.replace("\\", "/").rsplit("/", 1)[-1]: value
        for key, value in json.loads(Path(uploaded_path).read_text()).items()
    }
    ids = json.loads(IDS.read_text())
    known = json.loads(SPRITE_IDS.read_text())
    missing = sorted(name for name, entry in ids.items() if name not in uploaded and "replacement" not in entry)
    if missing:
        raise SystemExit(f"not uploaded yet, nothing changed: {missing}")
    fresh = {name: entry for name, entry in ids.items() if name in uploaded}
    pairs = {
        entry.get("replacement", entry.get("original")): uploaded[name]
        for name, entry in fresh.items()
        if "replacement" in entry or "original" in entry
    }
    for name, entry in fresh.items():
        entry["replacement"] = uploaded[name]
        if name in known or "original" not in entry:
            shutil.copy2(REPLACEMENTS / name, CUTS / name)
            digest = hashlib.sha256((REPLACEMENTS / name).read_bytes()).hexdigest()
            known[name] = {"assetId": uploaded[name], "sha256": digest}
        elif name in MENU_IDS:
            shutil.copy2(REPLACEMENTS / name, ICONS / name)
    swap_ids(pairs)
    IDS.write_text(json.dumps(ids, indent=2) + "\n", newline="\n")
    SPRITE_IDS.write_text(json.dumps(dict(sorted(known.items())), indent=2) + "\n", newline="\n")


def restore() -> None:
    ids = json.loads(IDS.read_text())
    known = json.loads(SPRITE_IDS.read_text())
    for name in sorted(name for name, entry in ids.items() if "original" not in entry):
        print(f"left as it is, its original was never uploaded: {name} (upload it and put its id in ids.json)")
    ids = {name: entry for name, entry in ids.items() if "original" in entry}
    swap_ids({entry["replacement"]: entry["original"] for entry in ids.values() if "replacement" in entry})
    for name, entry in ids.items():
        if name in known:
            CUTS.mkdir(parents=True, exist_ok=True)
            shutil.copy2(ORIGINALS / name, CUTS / name)
            known[name] = {"assetId": entry["original"], "sha256": entry["sha256"]}
    SPRITE_IDS.write_text(json.dumps(dict(sorted(known.items())), indent=2) + "\n", newline="\n")
    for name in (BLEED_ICON, *MENU_IDS):
        shutil.copy2(ORIGINALS / name, ICONS / name)


if __name__ == "__main__":
    command = sys.argv[1] if len(sys.argv) > 1 else ""
    if command == "make":
        make()
    elif command == "apply" and len(sys.argv) == 3:
        apply(sys.argv[2])
    elif command == "restore":
        restore()
    else:
        raise SystemExit(__doc__)
