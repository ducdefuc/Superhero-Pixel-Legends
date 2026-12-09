"""Turns the hero sheets in heroes.json into game-ready images, and writes the Luau module the game
reads them from.

    python tools/sprites/build.py cut               cut frames into build/sprites/ (+ preview.png)
    python tools/sprites/build.py record <map.json> save uploaded asset ids ({"<url or file>": "rbxassetid://..."})
    python tools/sprites/build.py luau              write src/ReplicatedStorage/Features/Sprites/SpriteSheets.luau

Each hero sheet becomes one image: its idle frames, then the attack, ultimate, hit and death poses
(ultimate and hit only if the sheet has them), in equal cells on a grid. Every frame is placed so
the hero's feet sit at the bottom middle of its cell, so switching frames never makes the hero jump
sideways. The basic attack's effect and each named ultimate effect piece become separate images. A
sheet without a head icon or card picture gets them from its first idle frame. Enemies with art
("enemies" in heroes.json) are cut the same way; "flip" mirrors the frames of a sheet drawn facing
right, since enemies face left. A fighter or background whose source file is gone keeps its last
cut, so its uploaded images stay in the game.

The sheets and the background were drawn at different resolutions, so shown at the same size their
pixels came out different sizes. Every battle image is redrawn onto one shared pixel grid
("pixelGrid" in heroes.json): the screen is canvasHeight pixels tall and a hero (displayScale 1) is
heroHeight pixels tall. The game shows every image at that same scale, so a pixel is the same size
on screen everywhere. Head icons and card pictures are for menus and keep their own resolution.
"""

from __future__ import annotations

import hashlib
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageOps

from sheetlib import cut, label_parts, load_rgba

ROOT = Path(__file__).resolve().parents[2]
CONFIG = Path(__file__).with_name("heroes.json")
ASSET_IDS = Path(__file__).with_name("asset-ids.json")
OUT = ROOT / "build" / "sprites"
MANIFEST = OUT / "manifest.json"
LUAU_OUT = ROOT / "src" / "ReplicatedStorage" / "Features" / "Sprites" / "SpriteSheets.luau"

# Roblox shrinks uploaded images bigger than this on either side.
MAX_IMAGE = 1024
# How many colors each redrawn image keeps. Fewer colors look more like hand-made pixel art but band
# smooth shading.
HERO_COLORS = 64
EFFECT_COLORS = 32
BACKGROUND_COLORS = 96
# Pixels with less alpha than this become fully transparent, the rest fully solid.
SOLID_ALPHA = 128
# Color distance weights (red, green, blue): the eye is most sensitive to green.
COLOR_WEIGHTS = np.array([3, 4, 2])
# Poses after the idle frames on a fighter's sheet, in this order. attack and death are required.
POSES = ("attack", "ultimate", "hit", "death")


def ids_of(value: int | list[int]) -> list[int]:
    return value if isinstance(value, list) else [value]


# --- Redrawing pixel art onto the shared grid ---------------------------------------------------


def palette_of(pixels: np.ndarray, colors: int) -> np.ndarray:
    """The main colors of some RGB pixels (an N x 3 array), as a K x 3 array."""
    strip = Image.fromarray(pixels.reshape(1, -1, 3).astype(np.uint8), "RGB")
    quantized = strip.quantize(colors=colors, method=Image.Quantize.MEDIANCUT)
    used = np.unique(np.asarray(quantized))
    return np.array(quantized.getpalette()).reshape(-1, 3)[used]


def solid_pixels(pieces: list[np.ndarray]) -> np.ndarray:
    return np.concatenate([piece[piece[:, :, 3] >= SOLID_ALPHA][:, :3] for piece in pieces])


def snap(pixels: np.ndarray, palette: np.ndarray) -> np.ndarray:
    """Replaces each RGB pixel (N x 3) with the nearest palette color."""
    pixels = pixels.astype(np.int32)
    out = np.empty_like(pixels)
    for start in range(0, len(pixels), 32768):
        chunk = pixels[start : start + 32768]
        distance = (((chunk[:, None, :] - palette[None, :, :]) ** 2) * COLOR_WEIGHTS).sum(axis=2)
        out[start : start + 32768] = palette[distance.argmin(axis=1)]
    return out.astype(np.uint8)


def clean(art: np.ndarray, palette: np.ndarray) -> np.ndarray:
    """Hard edges (every pixel fully solid or fully clear) and only the palette's colors."""
    out = np.zeros_like(art)
    solid = art[:, :, 3] >= SOLID_ALPHA
    out[solid, :3] = snap(art[solid][:, :3], palette)
    out[solid, 3] = 255
    return out


def scale2x(art: np.ndarray) -> np.ndarray:
    """Doubles pixel art with the Scale2x rule: diagonal edges get rounded off instead of turning into
    staircases of big blocks. Works on exact colors, so clean the art first."""
    padded = np.pad(art, ((1, 1), (1, 1), (0, 0)), mode="edge")
    e = padded[1:-1, 1:-1]
    b, h = padded[:-2, 1:-1], padded[2:, 1:-1]  # above, below
    d, f = padded[1:-1, :-2], padded[1:-1, 2:]  # left, right

    def same(x: np.ndarray, y: np.ndarray) -> np.ndarray:
        return np.all(x == y, axis=2)

    corner = ~same(b, h) & ~same(d, f)
    out = np.empty((art.shape[0] * 2, art.shape[1] * 2, art.shape[2]), dtype=art.dtype)
    out[0::2, 0::2] = np.where((corner & same(d, b))[..., None], d, e)
    out[0::2, 1::2] = np.where((corner & same(b, f))[..., None], f, e)
    out[1::2, 0::2] = np.where((corner & same(d, h))[..., None], d, e)
    out[1::2, 1::2] = np.where((corner & same(h, f))[..., None], f, e)
    return out


def trim(art: np.ndarray) -> np.ndarray:
    ys, xs = np.nonzero(art[:, :, 3])
    if len(xs) == 0:
        raise ValueError("the picture is empty after redrawing it; is it too small for the grid?")
    return art[ys.min() : ys.max() + 1, xs.min() : xs.max() + 1]


def repixelate(piece: np.ndarray, factor: float, palette: np.ndarray, height_scale: float = 1.0) -> np.ndarray:
    """Redraws a piece of pixel art at `factor` times its size. Art that has to grow is doubled with
    Scale2x until it's big enough; then it's shrunk by averaging, and cleaned back to hard edges and
    the palette's colors so it stays crisp instead of blurry. `height_scale` also stretches it that
    many times taller (at the source's resolution, before the redraw, so the grid pixels stay
    square)."""
    art = clean(piece, palette)
    if abs(height_scale - 1) > 0.0001:
        height, width = art.shape[:2]
        size = (width, max(1, round(height * height_scale)))
        art = np.asarray(Image.fromarray(art, "RGBA").resize(size, Image.NEAREST))
    while factor > 1.0001:
        art = scale2x(art)
        factor /= 2
    if factor < 0.9999:
        height, width = art.shape[:2]
        size = (max(1, round(width * factor)), max(1, round(height * factor)))
        # Averaged with premultiplied alpha ("RGBa"), so clear pixels don't darken the edges.
        shrunk = Image.fromarray(art, "RGBA").convert("RGBa").resize(size, Image.BOX).convert("RGBA")
        art = clean(np.asarray(shrunk), palette)
    return trim(art)


def feet_x(frame: np.ndarray) -> int:
    """Where the feet are across the frame: the middle of the solid pixels in the bottom rows."""
    height = frame.shape[0]
    rows = max(3, round(height * 0.08))
    _, xs = np.nonzero(frame[height - rows :, :, 3] > 128)
    if len(xs) == 0:
        return frame.shape[1] // 2
    return int(np.median(xs))


def save(array: np.ndarray, out: Path, name: str) -> dict:
    Image.fromarray(array).save(out / name)
    return {"file": name, "width": int(array.shape[1]), "height": int(array.shape[0])}


def pack_sheet(frames: list[np.ndarray]) -> tuple[list[np.ndarray], dict]:
    """Packs the frames into equal cells, left to right, then the next row. Frames that don't fit in
    one MAX_IMAGE square go on to a second image (and a third...), laid out the same way."""
    anchors = [feet_x(frame) for frame in frames]
    half = max(max(anchor, frame.shape[1] - anchor) for anchor, frame in zip(anchors, frames))
    cell_w = 2 * half + 2
    cell_h = max(frame.shape[0] for frame in frames) + 1
    if cell_w > MAX_IMAGE or cell_h > MAX_IMAGE:
        raise ValueError(f"a frame doesn't fit in {MAX_IMAGE}x{MAX_IMAGE} (cell {cell_w}x{cell_h})")
    columns = max(1, min(len(frames), MAX_IMAGE // cell_w))
    per_sheet = columns * (MAX_IMAGE // cell_h)

    placed = list(zip(frames, anchors))
    sheets = []
    for start in range(0, len(placed), per_sheet):
        page = placed[start : start + per_sheet]
        rows = math.ceil(len(page) / columns)
        sheet = np.zeros((rows * cell_h, min(len(page), columns) * cell_w, 4), dtype=np.uint8)
        for index, (frame, anchor) in enumerate(page):
            cell_x = (index % columns) * cell_w
            cell_y = (index // columns) * cell_h
            x = cell_x + cell_w // 2 - anchor
            y = cell_y + cell_h - 1 - frame.shape[0]
            region = sheet[y : y + frame.shape[0], x : x + frame.shape[1]]
            solid = frame[:, :, 3] > 0
            region[solid] = frame[solid]
        sheets.append(sheet)
    return sheets, {"cellWidth": cell_w, "cellHeight": cell_h, "columns": columns, "perSheet": per_sheet}


def save_sheets(sheets: list[np.ndarray], out: Path, fighter_id: str) -> dict:
    """Saves a fighter's frame images: <id>.png, then <id>2.png and on when the frames need more."""
    saved = [save(sheet, out, f"{fighter_id}{'' if index == 0 else index + 1}.png") for index, sheet in enumerate(sheets)]
    return {"sheet": saved[0], "sheets": saved}


def load_sheets(entry: dict, out: Path) -> list[np.ndarray]:
    return [np.asarray(Image.open(out / sheet["file"]).convert("RGBA")) for sheet in entry.get("sheets", [entry["sheet"]])]


def sheet_frames(sheets: list[np.ndarray], entry: dict) -> list[np.ndarray]:
    """The cells of a fighter's frame images, in frame order."""
    count = entry.get("frameCount", len(entry["idle"]) + 2)
    per_sheet = entry.get("perSheet", count)
    cells = []
    for frame in range(count):
        sheet, index = sheets[frame // per_sheet], frame % per_sheet
        column, row = index % entry["columns"], index // entry["columns"]
        x, y = column * entry["cellWidth"], row * entry["cellHeight"]
        cells.append(sheet[y : y + entry["cellHeight"], x : x + entry["cellWidth"]])
    return cells


def grow(array: np.ndarray, ratio: int) -> np.ndarray:
    return np.ascontiguousarray(array.repeat(ratio, axis=0).repeat(ratio, axis=1))


def regrid_kept(fighter_id: str, entry: dict, ratio: int, out: Path) -> dict:
    """A kept cut (its source sheet is gone) made `ratio` times bigger, every pixel copied as a
    block, so it stays the same size on screen after pixelGrid grows."""
    frames = [trim(cell) for cell in sheet_frames(load_sheets(entry, out), entry)]
    sheets, layout = pack_sheet([grow(frame, ratio) for frame in frames])
    grown = {**entry, **save_sheets(sheets, out, fighter_id), **layout, "frameCount": len(frames)}
    grown["bodyHeight"] = entry["bodyHeight"] * ratio
    grown["bodyWidth"] = entry["bodyWidth"] * ratio

    def regrow(image: dict) -> dict:
        return save(grow(np.asarray(Image.open(out / image["file"]).convert("RGBA")), ratio), out, image["file"])

    grown["effect"] = regrow(entry["effect"])
    if "hitEffect" in entry:
        grown["hitEffect"] = regrow(entry["hitEffect"])
    if entry.get("ultimateEffects"):
        grown["ultimateEffects"] = {name: regrow(image) for name, image in entry["ultimateEffects"].items()}
    print(f"{fighter_id}: kept cut redrawn {ratio}x bigger for the new pixel grid")
    return grown


def head_icon(picture: np.ndarray) -> np.ndarray:
    """A square head-and-shoulders crop from the top of a full-body picture, for sheets that have no
    head icon of their own."""
    height, width = picture.shape[:2]
    side = min(width, round(height * 0.62))
    top = picture[: max(1, round(height * 0.25))]
    _, xs = np.nonzero(top[:, :, 3] > 128)
    middle = int(np.median(xs)) if len(xs) else width // 2
    left = min(max(0, middle - side // 2), width - side)
    return np.ascontiguousarray(picture[:side, left : left + side])


def effect_scale(hero: dict, key: str, piece: np.ndarray, factor: float, body: int, height_scale: float) -> float:
    """How much bigger than the hero's own scale to draw an effect piece (`key` is "effect" or
    "hitEffect"). `<key>Height` or `<key>Width` in heroes.json ask for its height or width as a
    multiple of the hero's height in the battle (`body` grid pixels), the same for every sheet however
    big the sheet draws it; otherwise `<key>Scale` (1 if left out) scales it against the hero."""
    if f"{key}Height" in hero:
        return hero[f"{key}Height"] * body / (piece.shape[0] * height_scale * factor)
    if f"{key}Width" in hero:
        return hero[f"{key}Width"] * body / (piece.shape[1] * factor)
    return hero.get(f"{key}Scale", 1.0)


def cut_fighter(hero_id: str, hero: dict, grid: dict, out: Path) -> tuple[dict, list[np.ndarray], list[np.ndarray]]:
    """Cuts one hero's or enemy's sheet. Enemies use the same fields as heroes."""
    rgba = load_rgba(str(ROOT / hero["source"]))
    labels, parts = label_parts(rgba, hero["alpha"], hero["dilate"])
    known = {part.id for part in parts}
    to_check = [("idle", value) for value in hero["idle"]]
    to_check += [(key, hero[key]) for key in ("attack", "ultimate", "hit", "death", "effect", "hitEffect", "icon", "card") if key in hero]
    to_check += [(f"ultimateEffects.{name}", value) for name, value in hero.get("ultimateEffects", {}).items()]
    for key, value in to_check:
        missing = [i for i in ids_of(value) if i not in known]
        if missing:
            raise ValueError(f"{hero_id}: {key} uses part ids {missing}, which aren't on the sheet")
    for key in ("ultimateEffectHeights", "ultimateEffectWidths"):
        unknown = sorted(set(hero.get(key, {})) - set(hero.get("ultimateEffects", {})))
        if unknown:
            raise ValueError(f"{hero_id}: {key} sizes {unknown}, which aren't in ultimateEffects")

    # Frames on the sheet: the idle frames, then these poses in this order (ultimate and hit only if
    # the sheet has them).
    poses = [key for key in POSES if key in hero]
    pieces = [cut(rgba, labels, ids_of(value)) for value in hero["idle"]]
    pieces += [cut(rgba, labels, ids_of(hero[key])) for key in poses]
    if hero.get("flip", False):
        # Art drawn facing right, for a fighter that faces left. The effects aren't mirrored: the
        # game turns them toward the target, and it expects effects to point right.
        pieces = [np.ascontiguousarray(piece[:, ::-1]) for piece in pieces]
    effect = cut(rgba, labels, ids_of(hero["effect"]))

    # Scale that makes the first idle frame heroHeight pixels tall (times the hero's displayScale).
    display_scale = hero.get("displayScale", 1.0)
    factor = grid["heroHeight"] * display_scale / pieces[0].shape[0]
    palette = palette_of(solid_pixels(pieces), HERO_COLORS)
    frames = [repixelate(piece, factor, palette) for piece in pieces]
    body = int(frames[0].shape[0])
    effect_palette = palette_of(solid_pixels([effect]), EFFECT_COLORS)
    height_scale = hero.get("effectHeightScale", 1.0)
    scale = effect_scale(hero, "effect", effect, factor, body, height_scale)
    effect = repixelate(effect, factor * scale, effect_palette, height_scale)

    # Menu pictures keep their full resolution. Without a card picture on the sheet, the first idle
    # frame (as drawn, not mirrored) is the card, and its top is the icon.
    first_idle = cut(rgba, labels, ids_of(hero["idle"][0]))
    card = cut(rgba, labels, ids_of(hero["card"])) if "card" in hero else first_idle
    icon = cut(rgba, labels, ids_of(hero["icon"])) if "icon" in hero else head_icon(card)

    sheets, layout = pack_sheet(frames)
    idle_count = len(hero["idle"])
    entry = {
        **save_sheets(sheets, out, hero_id),
        **layout,
        "frameCount": len(frames),
        "idle": list(range(1, idle_count + 1)),
        **{key: idle_count + 1 + index for index, key in enumerate(poses)},
        # Size of the first idle frame, in grid pixels.
        "bodyHeight": int(frames[0].shape[0]),
        "bodyWidth": int(frames[0].shape[1]),
        "effect": save(effect, out, f"{hero_id}Effect.png"),
        "ultimateEffects": {},
        "icon": save(icon, out, f"{hero_id}Icon.png"),
        "card": save(card, out, f"{hero_id}Card.png"),
    }
    if "hitEffect" in hero:
        # A ranged hero's burst on the target when the shot lands.
        hit = cut(rgba, labels, ids_of(hero["hitEffect"]))
        hit_palette = palette_of(solid_pixels([hit]), EFFECT_COLORS)
        hit = repixelate(hit, factor * effect_scale(hero, "hitEffect", hit, factor, body, 1.0), hit_palette)
        entry["hitEffect"] = save(hit, out, f"{hero_id}HitEffect.png")
    heights = hero.get("ultimateEffectHeights", {})
    widths = hero.get("ultimateEffectWidths", {})
    for name, value in hero.get("ultimateEffects", {}).items():
        piece = cut(rgba, labels, ids_of(value))
        piece_palette = palette_of(solid_pixels([piece]), EFFECT_COLORS)
        # A piece listed in ultimateEffectHeights (or ultimateEffectWidths) is drawn that many times
        # the hero's height tall (or wide) in the battle, however big the sheet draws it; the rest
        # are scaled by ultimateEffectScale against the hero.
        if name in heights:
            scale = heights[name] * body / (piece.shape[0] * factor)
        elif name in widths:
            scale = widths[name] * body / (piece.shape[1] * factor)
        else:
            scale = hero.get("ultimateEffectScale", 1.0)
        image = repixelate(piece, factor * scale, piece_palette)
        entry["ultimateEffects"][name] = save(image, out, f"{hero_id}Ult{name[0].upper()}{name[1:]}.png")
    print(
        f"{hero_id}: {len(frames)} frames, scaled x{factor:.2f}, body {entry['bodyWidth']}x{entry['bodyHeight']}, "
        f"sheets {', '.join(f'{sheet.shape[1]}x{sheet.shape[0]}' for sheet in sheets)}"
    )
    return entry, sheets, frames


def cut_background(source: str, grid: dict) -> np.ndarray:
    """The background at the grid's size (canvasHeight tall and 16:9, cropped to fit), or at a whole
    fraction of it when that would be wider than MAX_IMAGE, so each of its pixels covers a whole
    number of grid pixels."""
    height = next(grid["canvasHeight"] // n for n in range(1, 100) if round(grid["canvasHeight"] // n * 16 / 9) <= MAX_IMAGE)
    size = (round(height * 16 / 9), height)
    image = ImageOps.fit(Image.open(ROOT / source).convert("RGB"), size, method=Image.BOX)
    pixels = np.asarray(image).reshape(-1, 3)
    snapped = snap(pixels, palette_of(pixels, BACKGROUND_COLORS))
    return snapped.reshape(size[1], size[0], 3)


def cut_all(config: dict, out: Path) -> None:
    grid = config["pixelGrid"]
    out.mkdir(parents=True, exist_ok=True)
    manifest: dict = {"canvasPixels": grid["canvasHeight"], "heroes": {}, "enemies": {}, "backgrounds": {}}
    # A fighter or background whose source file is gone keeps its last cut (and its upload).
    previous = json.loads(MANIFEST.read_text()) if MANIFEST.exists() else {}
    previews: list[tuple[str, list[np.ndarray], dict]] = []
    # A kept cut was made on the previous grid: when the grid grows, it's redrawn to match.
    ratio = grid["canvasHeight"] / previous.get("canvasPixels", grid["canvasHeight"])
    if ratio != 1 and (ratio < 1 or ratio != int(ratio)):
        raise ValueError(f"pixelGrid can only grow by a whole number of times while cuts are kept (x{ratio:g})")
    first_frames: list[np.ndarray] = []

    def last_cut(group: str, item_id: str, source: str) -> dict:
        kept = previous.get(group, {}).get(item_id)
        if kept is None:
            raise FileNotFoundError(f"{item_id}: {source} doesn't exist and there's no earlier cut to keep")
        print(f"WARNING: {item_id}: {source} is gone, so its last cut (and upload) is kept")
        return kept

    for group in ("heroes", "enemies"):
        for fighter_id, fighter in config.get(group, {}).items():
            if (ROOT / fighter["source"]).exists():
                entry, sheets, frames = cut_fighter(fighter_id, fighter, grid, out)
                first = frames[0]
            else:
                entry = last_cut(group, fighter_id, fighter["source"])
                if ratio != 1:
                    entry = regrid_kept(fighter_id, entry, int(ratio), out)
                sheets = load_sheets(entry, out)
                first = trim(sheet_frames(sheets, entry)[0])
            manifest[group][fighter_id] = entry
            previews.append((fighter_id, sheets, entry))
            first_frames.append(first)

    backgrounds: list[np.ndarray] = []
    for background_id, background in config["backgrounds"].items():
        if (ROOT / background["source"]).exists():
            image = cut_background(background["source"], grid)
            manifest["backgrounds"][background_id] = {"image": save(image, out, f"{background_id}.png")}
        else:
            entry = last_cut("backgrounds", background_id, background["source"])
            image = np.asarray(Image.open(out / entry["image"]["file"]).convert("RGB"))
            manifest["backgrounds"][background_id] = entry
        backgrounds.append(image)
        print(f"{background_id}: {image.shape[1]}x{image.shape[0]}")

    (out / "manifest.json").write_text(json.dumps(manifest, indent=2))
    write_preview(previews, out)
    if backgrounds:
        write_scene(backgrounds[0], first_frames, grid, out)


def write_scene(background: np.ndarray, heroes: list[np.ndarray], grid: dict, out: Path) -> None:
    """Every hero and enemy standing on the background, all on the shared grid, at the size a 1080p
    screen shows them: how the battle looks."""
    scene = Image.fromarray(background).convert("RGBA")
    if scene.height != grid["canvasHeight"]:
        scene = scene.resize((round(grid["canvasHeight"] * 16 / 9), grid["canvasHeight"]), Image.NEAREST)
    spacing = scene.width / (len(heroes) + 1)
    for index, hero in enumerate(heroes):
        x = round(spacing * (index + 1) - hero.shape[1] / 2)
        y = round(scene.height * 0.95) - hero.shape[0]
        scene.alpha_composite(Image.fromarray(hero), (x, y))
    blow_up = max(1, 1080 // grid["canvasHeight"])
    scene = scene.resize((scene.width * blow_up, scene.height * blow_up), Image.NEAREST)
    scene.save(out / "scene.png")
    print(f"scene: {out / 'scene.png'}")


def write_preview(previews: list[tuple[str, list[np.ndarray], dict]], out: Path) -> None:
    """All heroes' frames in one picture, each cell outlined, with a line under the feet."""
    scale = 1
    blocks = []
    for hero_id, sheets, entry in previews:
        cells = sheet_frames(sheets, entry)
        count = len(cells)
        strip = np.concatenate(cells, axis=1)
        image = Image.new("RGBA", (strip.shape[1], strip.shape[0] + 14), (70, 70, 80, 255))
        image.alpha_composite(Image.fromarray(strip), (0, 14))
        draw = ImageDraw.Draw(image)
        draw.text((2, 1), hero_id, fill=(255, 255, 0, 255))
        for index in range(count):
            x0 = index * entry["cellWidth"]
            draw.rectangle((x0, 14, x0 + entry["cellWidth"] - 1, image.height - 1), outline=(255, 80, 80, 255))
            middle = x0 + entry["cellWidth"] // 2
            draw.line((middle, image.height - 4, middle, image.height - 1), fill=(80, 255, 80, 255))
        blocks.append(image)
    width = max(block.width for block in blocks)
    preview = Image.new("RGBA", (width, sum(block.height for block in blocks)), (40, 40, 48, 255))
    y = 0
    for block in blocks:
        preview.alpha_composite(block, (0, y))
        y += block.height
    preview = preview.resize((preview.width * scale, preview.height * scale), Image.NEAREST)
    preview.save(out / "preview.png")
    print(f"preview: {out / 'preview.png'}")


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def record(map_path: str) -> None:
    """Saves asset ids returned by an upload, keyed by file name, with the hash of what was uploaded."""
    uploaded: dict[str, str] = json.loads(Path(map_path).read_text())
    known = json.loads(ASSET_IDS.read_text()) if ASSET_IDS.exists() else {}
    for source, asset_id in uploaded.items():
        name = source.replace("\\", "/").rsplit("/", 1)[-1]
        known[name] = {"assetId": asset_id, "sha256": sha256(OUT / name)}
        print(f"{name}: {asset_id}")
    ASSET_IDS.write_text(json.dumps(dict(sorted(known.items())), indent=2) + "\n", newline="\n")


def asset_id(ids: dict, image: dict, problems: list[str]) -> str:
    name = image["file"]
    entry = ids.get(name)
    if entry is None:
        problems.append(f"{name} hasn't been uploaded")
        return ""
    if entry["sha256"] != sha256(OUT / name):
        problems.append(f"{name} changed since it was uploaded")
    return entry["assetId"]


def write_luau() -> None:
    manifest = json.loads(MANIFEST.read_text())
    ids = json.loads(ASSET_IDS.read_text()) if ASSET_IDS.exists() else {}
    problems: list[str] = []
    lines = [
        "--!strict",
        "-- Generated by tools/sprites/build.py from tools/sprites/heroes.json. Don't edit by hand:",
        "-- change heroes.json, then run the cut, upload and luau steps again (see tools/sprites/README.md).",
        "",
        "export type Image = { image: string, size: Vector2 }",
        "",
        "export type FighterSprite = {",
        "\t-- The frames in equal cells, left to right, then the next row. They fill `images` in order,",
        "\t-- `perImage` frames to an image (one image unless the frames are too big for it).",
        "\timages: { string },",
        "\tperImage: number,",
        "\tcellSize: Vector2,",
        "\tcolumns: number,",
        "\t-- Frame numbers, counting from 1.",
        "\tidle: { number },",
        "\tattack: number,",
        "\t-- Only on sheets that have these poses.",
        "\tultimate: number?,",
        "\thit: number?,",
        "\tdeath: number,",
        "\t-- Size of the first idle frame in pixels.",
        "\tbodySize: Vector2,",
        "\t-- The basic attack's effect, pointing right.",
        "\teffect: Image,",
        "\t-- Ranged heroes: the burst their shot makes on the target. Without one the shot just lands.",
        "\thitEffect: Image?,",
        "\t-- The ultimate's effect pieces by name; the game knows what each ultimate does with them.",
        "\tultimateEffects: { [string]: Image },",
        "\t-- Menu pictures: these keep their own resolution, unlike the battle images.",
        "\ticon: Image,",
        "\tcard: Image,",
        "}",
        "",
        "export type SpriteSheets = {",
        "\t-- Every battle image is drawn on one pixel grid, and the screen is this many of its pixels",
        "\t-- tall: show an image `size.Y / canvasPixels` of the screen tall and its pixels match the",
        "\t-- others'.",
        "\tcanvasPixels: number,",
        "\theroes: { [string]: FighterSprite },",
        "\t-- Enemies with art, by enemy id; they face left.",
        "\tenemies: { [string]: FighterSprite },",
        "\tbackgrounds: { [string]: Image },",
        "}",
        "",
        "local SpriteSheets: SpriteSheets = {",
        f"\tcanvasPixels = {manifest['canvasPixels']},",
    ]

    def image_line(key: str, image: dict, indent: str) -> str:
        return (
            f'{indent}{key} = {{ image = "{asset_id(ids, image, problems)}", '
            f'size = Vector2.new({image["width"]}, {image["height"]}) }},'
        )

    for group in ("heroes", "enemies"):
        lines.append(f"\t{group} = {{")
        for hero_id, hero in manifest.get(group, {}).items():
            lines += [
                f"\t\t{hero_id} = {{",
                "\t\t\timages = { "
                + ", ".join(f'"{asset_id(ids, sheet, problems)}"' for sheet in hero.get("sheets", [hero["sheet"]]))
                + " },",
                f"\t\t\tperImage = {hero.get('perSheet', 99)},",
                f"\t\t\tcellSize = Vector2.new({hero['cellWidth']}, {hero['cellHeight']}),",
                f"\t\t\tcolumns = {hero['columns']},",
                f"\t\t\tidle = {{ {', '.join(str(i) for i in hero['idle'])} }},",
                f"\t\t\tattack = {hero['attack']},",
                *[f"\t\t\t{key} = {hero[key]}," for key in ("ultimate", "hit") if key in hero],
                f"\t\t\tdeath = {hero['death']},",
                f"\t\t\tbodySize = Vector2.new({hero['bodyWidth']}, {hero['bodyHeight']}),",
                image_line("effect", hero["effect"], "\t\t\t"),
                *([image_line("hitEffect", hero["hitEffect"], "\t\t\t")] if "hitEffect" in hero else []),
            ]
            pieces = hero.get("ultimateEffects", {})
            if pieces:
                lines.append("\t\t\tultimateEffects = {")
                lines += [image_line(name, image, "\t\t\t\t") for name, image in pieces.items()]
                lines.append("\t\t\t},")
            else:
                lines.append("\t\t\tultimateEffects = {},")
            lines += [
                image_line("icon", hero["icon"], "\t\t\t"),
                image_line("card", hero["card"], "\t\t\t"),
                "\t\t},",
            ]
        lines.append("\t},")
    lines += ["\tbackgrounds = {"]
    for background_id, background in manifest["backgrounds"].items():
        lines.append(image_line(background_id, background["image"], "\t\t"))
    lines += ["\t},", "}", "", "return SpriteSheets", ""]

    LUAU_OUT.parent.mkdir(parents=True, exist_ok=True)
    LUAU_OUT.write_text("\n".join(lines), newline="\n")
    print(f"wrote {LUAU_OUT.relative_to(ROOT)}")
    for problem in problems:
        print(f"WARNING: {problem}")


def main() -> None:
    command = sys.argv[1] if len(sys.argv) > 1 else ""
    if command == "cut":
        cut_all(json.loads(CONFIG.read_text()), OUT)
    elif command == "record" and len(sys.argv) == 3:
        record(sys.argv[2])
    elif command == "luau":
        write_luau()
    else:
        print(__doc__)
        sys.exit(1)


if __name__ == "__main__":
    main()
