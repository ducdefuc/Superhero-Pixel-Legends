"""Turns the hero sheets in heroes.json into game-ready images, and writes the Luau module the game
reads them from.

    python tools/sprites/build.py cut               cut frames into build/sprites/ (+ preview.png)
    python tools/sprites/build.py cut Klav gear     cut only these fighters, pets and backgrounds (and "gear",
                                                    "eggs" or "emblems"); the rest keep their last cut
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

Pets ("pets" in heroes.json) are cut the same way, with their own poses: two idle poses, the action
pose their skill uses and any extra poses it needs, by name (no attack or death pose). They're
sized against the hero's height ("petSize"), and their menu pictures are a square portrait from the
head end of the first idle pose and the second idle pose as drawn. The eggs ("eggs") are menu
pictures: each rarity's egg and its hatch pieces as drawn, and the plain egg for the bag and drops
(its own file). Gear ("gear") is menu pictures too: each act's item sheet is a 3x3 grid of its
pieces, cut into one atlas per act with every piece in its own cell. The emblems ("emblems") are
cut the same way, into one atlas.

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
from collections.abc import Callable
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
# Where a background's "floor" line is moved up to, as a share of its height from the top, unless it
# says its own "floorTop". The fighters' upper row stands at 0.693 (BattleLayout.ROW_FEET_Y): on a map
# whose floor begins lower than about 0.67 they stand on the wall and look like they're floating. Act
# 1's maps, drawn for those rows, begin theirs at 0.61 to 0.67.
FLOOR_TOP = 0.625
# Pixels with less alpha than this become fully transparent, the rest fully solid.
SOLID_ALPHA = 128
# Whether the fighters', pets' and effects' battle images go through the pixel filter (hard edges,
# each image's own palette, Scale2x when growing). Set from "filter" in pixelGrid (on if left out);
# the owner turned it off on 2026-12-12 ("no filter at all"), so images are only resized, smoothly.
# Backgrounds and menu pictures don't change with it.
PIXEL_FILTER = True
# Color distance weights (red, green, blue): the eye is most sensitive to green.
COLOR_WEIGHTS = np.array([3, 4, 2])
# Poses after the idle frames on a fighter's sheet, in this order. attack and death are required.
POSES = ("attack", "ultimate", "hit", "death")
# Battle images of pets and their files start with this, so a pet can't share a hero's file names.
PET_PREFIX = "Pet"


def ids_of(value: int | list[int] | dict) -> list[int]:
    if isinstance(value, dict):
        return ids_of(value["parts"]) + value.get("also", [])
    return value if isinstance(value, list) else [value]


# Loose effects (owner, 2026-12-15: "Make sure that the background effects are always included"): a
# small part drawn round a pose's body (a spark, flame, leaf or wisp) is taken for one of its effects.
# It's under LOOSE_MAX_SHARE of the body's pixels, within LOOSE_REACH of the body's height from it,
# level with it (its middle no higher than LOOSE_REACH above the body's top and no lower than its
# feet), and nearer that body than any other frame. The effect rows under the poses are too low to
# count.
LOOSE_MIN_PIXELS = 20
LOOSE_MAX_SHARE = 0.15
LOOSE_FRAME_SHARE = 0.3
LOOSE_REACH = 0.15


def loose_effects(hero: dict, parts: list, same_sheet_effects: bool) -> dict[str, list[int]]:
    """The parts that look like a pose's effects but aren't listed with it, by pose. Parts the hero
    uses elsewhere (its effect and ultimate pieces, icon, card) or lists in `looseParts` (parts by a
    pose that aren't its effects) don't count. A part that hangs below the pose's feet comes negative:
    listed with the pose, it would set the frame's bottom and lift the hero."""
    poses = [(f"idle {index}", value) for index, value in enumerate(hero["idle"], 1)]
    poses += [(key, hero[key]) for key in POSES if key in hero]
    used = set(hero.get("looseParts", []))
    for _, value in poses:
        used |= set(ids_of(value))
    for key in ("icon", "card"):
        if key in hero:
            used |= set(ids_of(hero[key]))
    if same_sheet_effects:
        for key in ("effect", "hitEffect"):
            if key in hero:
                used |= set(ids_of(hero[key]))
        for value in hero.get("ultimateEffects", {}).values():
            used |= set(ids_of(value))
    by_id = {part.id: part for part in parts}
    # Each pose's body: its biggest part.
    bodies = {}
    for name, value in poses:
        members = [by_id[i] for i in ids_of(value) if i in by_id]
        if members:
            bodies[name] = max(members, key=lambda part: part.pixels)
    if not bodies:
        return {}
    body_pixels = float(np.median([part.pixels for part in bodies.values()]))
    pose_of = {part.id: name for name, part in bodies.items()}
    poses_by_name = {name: ids_of(value) for name, value in poses}
    # Every frame on the sheet, a pose or not, so a spark nearer another frame isn't counted.
    frames = [part for part in parts if part.pixels >= body_pixels * LOOSE_FRAME_SHARE or part.id in pose_of]

    def gap(a, b) -> float:
        dx = max(b.x0 - a.x1, a.x0 - b.x1, 0)
        dy = max(b.y0 - a.y1, a.y0 - b.y1, 0)
        return math.hypot(dx, dy)

    found: dict[str, list[int]] = {}
    for part in parts:
        if part.id in used or not (LOOSE_MIN_PIXELS <= part.pixels < body_pixels * LOOSE_MAX_SHARE):
            continue
        nearest = min(frames, key=lambda frame: gap(part, frame))
        if nearest.id not in pose_of:
            continue
        reach = (nearest.y1 - nearest.y0) * LOOSE_REACH
        middle = (part.y0 + part.y1) / 2
        if gap(part, nearest) <= reach and nearest.y0 - reach <= middle <= nearest.y1:
            pose = pose_of[nearest.id]
            feet = max(by_id[i].y1 for i in poses_by_name[pose] if i in by_id)
            found.setdefault(pose, []).append(-part.id if part.y1 > feet else part.id)
    return found


# A red shot, slash or burst is drawn as an orange explosion (owner, 2026-12-28). A sheet keeps its art as
# drawn: `orange` lists the boxes on it, [x0, y0, x1, y1], whose reds and pinks turn into these colors, dark to
# light, before anything is cut. Oranges, blacks, greys and whites stay.
FIRE = [
    (0.0, (44, 16, 4)), (0.17, (98, 36, 4)), (0.32, (182, 72, 6)), (0.46, (238, 106, 10)), (0.62, (250, 160, 28)),
    (0.78, (254, 208, 84)), (0.92, (255, 240, 196)), (1.0, (255, 255, 255)),
]


def turn_orange(rgba: np.ndarray, boxes: list[list[int]], least: float = 0.04) -> np.ndarray:
    out = rgba.copy()
    stops = [stop for stop, _ in FIRE]
    for x0, y0, x1, y1 in boxes:
        pixels = out[y0:y1, x0:x1]
        rgb = pixels[..., :3].astype(np.float32) / 255
        top, low = rgb.max(-1), rgb.min(-1)
        hsv = np.asarray(Image.fromarray(np.ascontiguousarray(pixels[..., :3])).convert("HSV")).astype(np.float32)
        hue, sat = hsv[..., 0] * 360 / 255, hsv[..., 1] / 255
        red = ((hue >= 300) | (hue <= 16)) & (sat > least) & (top > 0.1)
        light = (top + low) / 2
        fire = np.stack([np.interp(light, stops, [color[i] for _, color in FIRE]) for i in range(3)], -1)
        pixels[..., :3] = np.where(red[..., None], np.round(fire), pixels[..., :3]).astype(np.uint8)
    return out


def cut_value(rgba: np.ndarray, labels: np.ndarray, value: int | list[int] | dict) -> np.ndarray:
    """Cuts an effect or an ultimate piece: part numbers, or `{"parts": [...], "box": [x0, y0, x1, y1]}` for a piece
    the sheet's haze joins to its neighbours (only those parts' pixels inside the box on the sheet). With `"round": true` only what's inside the box's oval.
    `"also"`: parts that are kept whole, wherever they are (the sparks round one of two poses that touch: Rama Tit's).
    `"without"`: a box on the sheet that's left out (the tip of the next pose's star: Happy Homan's)."""
    if not isinstance(value, dict):
        return cut(rgba, labels, ids_of(value))
    x0, y0, x1, y1 = value["box"]
    boxed = np.zeros_like(labels)
    boxed[y0:y1, x0:x1] = labels[y0:y1, x0:x1]
    if value.get("round"):
        ys, xs = np.ogrid[y0:y1, x0:x1]
        across, down = (2 * xs + 1 - x0 - x1) / (x1 - x0), (2 * ys + 1 - y0 - y1) / (y1 - y0)
        boxed[y0:y1, x0:x1][across**2 + down**2 > 1] = 0
    if "without" in value:
        left, top, right, bottom = value["without"]
        boxed[top:bottom, left:right] = 0
    whole = np.isin(labels, value.get("also", []))
    boxed[whole] = labels[whole]
    return cut(rgba, boxed, ids_of(value))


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


def resize_smooth(piece: np.ndarray, factor: float, height_scale: float = 1.0) -> np.ndarray:
    """The piece at `factor` times its size (and `height_scale` times taller), smoothly resized: soft
    edges and every color kept, no pixel filter."""
    height, width = piece.shape[:2]
    size = (max(1, round(width * factor)), max(1, round(height * height_scale * factor)))
    if size == (width, height):
        return trim(piece)
    # Premultiplied alpha ("RGBa"), so clear pixels don't darken the edges.
    resized = Image.fromarray(piece, "RGBA").convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")
    return trim(np.asarray(resized))


def repixelate(piece: np.ndarray, factor: float, palette: np.ndarray, height_scale: float = 1.0) -> np.ndarray:
    """Redraws a piece of pixel art at `factor` times its size. Art that has to grow is doubled with
    Scale2x until it's big enough; then it's shrunk by averaging, and cleaned back to hard edges and
    the palette's colors so it stays crisp instead of blurry. `height_scale` also stretches it that
    many times taller (at the source's resolution, before the redraw, so the grid pixels stay
    square). With the pixel filter off ("filter": false in pixelGrid), it's only resized smoothly."""
    if not PIXEL_FILTER:
        return resize_smooth(piece, factor, height_scale)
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


def between_feet(frame: np.ndarray) -> int:
    """The same, but halfway between the outer edges of the two feet. For a sheet whose feet are wide apart and about
    as big: there the median lands on one foot in one pose and on the other in the next, and the hero jumps sideways."""
    height = frame.shape[0]
    _, xs = np.nonzero(frame[height - max(3, round(height * 0.12)) :, :, 3] > 200)
    return int(xs.min() + xs.max()) // 2 if len(xs) else frame.shape[1] // 2


def save(array: np.ndarray, out: Path, name: str) -> dict:
    Image.fromarray(array).save(out / name)
    return {"file": name, "width": int(array.shape[1]), "height": int(array.shape[0])}


def pack_sheet(frames: list[np.ndarray], middle: Callable[[np.ndarray], int] = feet_x) -> tuple[list[np.ndarray], dict]:
    """Packs the frames into equal cells, left to right, then the next row. Frames that don't fit in
    one MAX_IMAGE square go on to a second image (and a third...), laid out the same way. `middle` finds the column of
    a frame that goes in the middle of its cell."""
    anchors = [middle(frame) for frame in frames]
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
    """Cuts one hero's or enemy's sheet. Enemies use the same fields as heroes.

    A redrawn hero whose abilities aren't redone yet keeps its effects from its old sheet
    (`effectsSheet`: that sheet's source, alpha and dilate, and `body`, the part id of its first idle
    frame there). The attack effect, hit effect and ultimate pieces are cut from it at the old sheet's
    scale, so they come out the size they were and their part numbers still hold.

    A hero whose own effects moved to its redrawn sheet can keep a few old pieces that other scenes
    borrow (`oldEffects`: the old sheet like `effectsSheet`, plus its own `ultimateEffects` and their
    sizes). They join the hero's ultimate pieces, cut and sized as they were.

    A hero can also take ultimate pieces from a picture drawn for its ultimate (`extraEffects`: that
    picture's source, alpha and dilate, plus its own `ultimateEffects`, each sized in
    `ultimateEffectHeights` or `ultimateEffectWidths`, since the picture has no body to scale by)."""
    rgba = load_rgba(str(ROOT / hero["source"]))
    if "orange" in hero:
        rgba = turn_orange(rgba, hero["orange"], hero.get("orangeFrom", 0.04))
    labels, parts = label_parts(rgba, hero["alpha"], hero["dilate"])
    known = {part.id for part in parts}
    effects_sheet = hero.get("effectsSheet")
    if effects_sheet:
        fx_rgba = load_rgba(str(ROOT / effects_sheet["source"]))
        fx_labels, fx_parts = label_parts(fx_rgba, effects_sheet["alpha"], effects_sheet["dilate"])
        fx_known = {part.id for part in fx_parts}
    else:
        fx_rgba, fx_labels, fx_known = rgba, labels, known
    to_check = [("idle", value, known) for value in hero["idle"]]
    to_check += [(key, hero[key], known) for key in ("attack", "ultimate", "hit", "death", "icon", "card") if key in hero]
    to_check += [(key, hero[key], fx_known) for key in ("effect", "hitEffect") if key in hero]
    to_check += [(f"ultimateEffects.{name}", value, fx_known) for name, value in hero.get("ultimateEffects", {}).items()]
    if effects_sheet:
        to_check.append(("effectsSheet.body", effects_sheet["body"], fx_known))
    to_check.append(("looseParts", hero.get("looseParts", []), known))
    for key, value, ids in to_check:
        missing = [i for i in ids_of(value) if i not in ids]
        if missing:
            raise ValueError(f"{hero_id}: {key} uses part ids {missing}, which aren't on its sheet")
    for pose, ids in loose_effects(hero, parts, not effects_sheet).items():
        low = [-i for i in ids if i < 0]
        print(
            f"WARNING: {hero_id}: its {pose} pose leaves out parts {sorted(abs(i) for i in ids)} next to it:"
            " list them with it if they're its effects (sparks, flames, leaves), or in looseParts if they"
            " aren't" + (f"; {low} hang below its feet and would lift it" if low else "")
        )
    for key in ("ultimateEffectHeights", "ultimateEffectWidths"):
        unknown = sorted(set(hero.get(key, {})) - set(hero.get("ultimateEffects", {})))
        if unknown:
            raise ValueError(f"{hero_id}: {key} sizes {unknown}, which aren't in ultimateEffects")

    # Frames on the sheet: the idle frames, then these poses in this order (ultimate and hit only if
    # the sheet has them).
    poses = [key for key in POSES if key in hero]
    pieces = [cut_value(rgba, labels, value) for value in hero["idle"]]
    pieces += [cut_value(rgba, labels, hero[key]) for key in poses]
    if hero.get("flip", False):
        # Art drawn facing right, for a fighter that faces left. The effects aren't mirrored: the
        # game turns them toward the target, and it expects effects to point right.
        pieces = [np.ascontiguousarray(piece[:, ::-1]) for piece in pieces]
    effect = cut_value(fx_rgba, fx_labels, hero["effect"])
    # Shots are turned toward their target in the game; a melee strike, a burst and a special's fan
    # or slam are shown as they are. `mirror` names the ones of those that point somewhere, for a
    # fighter facing left ("effect", "hitEffect" or an ultimate piece).
    mirror = hero.get("mirror", [])
    # The game turns an enemy's shot half round to fly left, so one with a top and a bottom (a fist, a
    # runner) would come upside down: `upright` names those, and they're cut upside down to land right.
    upright = hero.get("upright", [])
    for key, names in (("mirror", mirror), ("upright", upright)):
        unknown = sorted(set(names) - {"effect", "hitEffect", *hero.get("ultimateEffects", {})})
        if unknown:
            raise ValueError(f"{hero_id}: {key} names {unknown}, which it doesn't have")

    def turned(name: str, piece: np.ndarray) -> np.ndarray:
        if name in mirror:
            return np.ascontiguousarray(piece[:, ::-1])
        return np.ascontiguousarray(piece[::-1]) if name in upright else piece

    effect = turned("effect", effect)

    # Scale that makes the first idle frame heroHeight pixels tall (times the hero's displayScale).
    display_scale = hero.get("displayScale", 1.0)
    factor = grid["heroHeight"] * display_scale / pieces[0].shape[0]
    # The effects' scale: the same, or the old sheet's when they come from it.
    fx_factor = factor
    if effects_sheet:
        old_body = cut(fx_rgba, fx_labels, ids_of(effects_sheet["body"]))
        fx_factor = grid["heroHeight"] * display_scale / old_body.shape[0]
    palette = palette_of(solid_pixels(pieces), HERO_COLORS)
    frames = [repixelate(piece, factor, palette) for piece in pieces]
    body = int(frames[0].shape[0])
    effect_palette = palette_of(solid_pixels([effect]), EFFECT_COLORS)
    height_scale = hero.get("effectHeightScale", 1.0)
    scale = effect_scale(hero, "effect", effect, fx_factor, body, height_scale)
    effect = repixelate(effect, fx_factor * scale, effect_palette, height_scale)

    # Menu pictures keep their full resolution. Without a card picture on the sheet, the first idle
    # frame (as drawn, not mirrored) is the card, and its top is the icon.
    first_idle = cut_value(rgba, labels, hero["idle"][0])
    card = cut(rgba, labels, ids_of(hero["card"])) if "card" in hero else first_idle
    icon = cut(rgba, labels, ids_of(hero["icon"])) if "icon" in hero else head_icon(card)

    # `"feet": "between"` stands every pose on the middle between its feet (between_feet).
    sheets, layout = pack_sheet(frames, between_feet if hero.get("feet") == "between" else feet_x)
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
        hit = turned("hitEffect", cut_value(fx_rgba, fx_labels, hero["hitEffect"]))
        hit_palette = palette_of(solid_pixels([hit]), EFFECT_COLORS)
        hit = repixelate(hit, fx_factor * effect_scale(hero, "hitEffect", hit, fx_factor, body, 1.0), hit_palette)
        entry["hitEffect"] = save(hit, out, f"{hero_id}HitEffect.png")
    def cut_pieces(spec: dict, sheet_rgba: np.ndarray, sheet_labels: np.ndarray, sheet_factor: float) -> None:
        heights = spec.get("ultimateEffectHeights", {})
        widths = spec.get("ultimateEffectWidths", {})
        for name, value in spec.get("ultimateEffects", {}).items():
            piece = turned(name, cut_value(sheet_rgba, sheet_labels, value))
            piece_palette = palette_of(solid_pixels([piece]), EFFECT_COLORS)
            # A piece listed in ultimateEffectHeights (or ultimateEffectWidths) is drawn that many
            # times the hero's height tall (or wide) in the battle, however big the sheet draws it;
            # the rest are scaled by ultimateEffectScale against the hero.
            if name in heights:
                scale = heights[name] * body / (piece.shape[0] * sheet_factor)
            elif name in widths:
                scale = widths[name] * body / (piece.shape[1] * sheet_factor)
            else:
                scale = spec.get("ultimateEffectScale", 1.0)
            image = repixelate(piece, sheet_factor * scale, piece_palette)
            entry["ultimateEffects"][name] = save(image, out, f"{hero_id}Ult{name[0].upper()}{name[1:]}.png")

    cut_pieces(hero, fx_rgba, fx_labels, fx_factor)
    old_effects = hero.get("oldEffects")
    if old_effects:
        clash = sorted(set(old_effects.get("ultimateEffects", {})) & set(hero.get("ultimateEffects", {})))
        if clash:
            raise ValueError(f"{hero_id}: oldEffects pieces {clash} have the same names as its ultimateEffects")
        old_rgba = load_rgba(str(ROOT / old_effects["source"]))
        old_labels, old_parts = label_parts(old_rgba, old_effects["alpha"], old_effects["dilate"])
        old_known = {part.id for part in old_parts}
        for name, value in [("body", old_effects["body"]), *old_effects.get("ultimateEffects", {}).items()]:
            missing = [i for i in ids_of(value) if i not in old_known]
            if missing:
                raise ValueError(f"{hero_id}: oldEffects {name} uses part ids {missing}, which aren't on its sheet")
        old_body = cut(old_rgba, old_labels, ids_of(old_effects["body"]))
        cut_pieces(old_effects, old_rgba, old_labels, grid["heroHeight"] * display_scale / old_body.shape[0])
    extra_effects = hero.get("extraEffects")
    if extra_effects:
        taken = set(hero.get("ultimateEffects", {})) | set((old_effects or {}).get("ultimateEffects", {}))
        clash = sorted(set(extra_effects.get("ultimateEffects", {})) & taken)
        if clash:
            raise ValueError(f"{hero_id}: extraEffects pieces {clash} have the same names as its other ultimate pieces")
        sized = set(extra_effects.get("ultimateEffectHeights", {})) | set(extra_effects.get("ultimateEffectWidths", {}))
        unsized = sorted(set(extra_effects.get("ultimateEffects", {})) - sized)
        if unsized:
            raise ValueError(f"{hero_id}: extraEffects pieces {unsized} need a size in ultimateEffectHeights or Widths")
        extra_rgba = load_rgba(str(ROOT / extra_effects["source"]))
        extra_labels, extra_parts = label_parts(extra_rgba, extra_effects["alpha"], extra_effects["dilate"])
        extra_known = {part.id for part in extra_parts}
        for name, value in extra_effects.get("ultimateEffects", {}).items():
            missing = [i for i in ids_of(value) if i not in extra_known]
            if missing:
                raise ValueError(f"{hero_id}: extraEffects {name} uses part ids {missing}, which aren't on its picture")
        # Every piece is sized by its height or width, so the picture's own scale drops out.
        cut_pieces(extra_effects, extra_rgba, extra_labels, 1.0)
    print(
        f"{hero_id}: {len(frames)} frames, scaled x{factor:.2f}, body {entry['bodyWidth']}x{entry['bodyHeight']}, "
        f"sheets {', '.join(f'{sheet.shape[1]}x{sheet.shape[0]}' for sheet in sheets)}"
    )
    return entry, sheets, frames


def pet_factor(pet: dict, pieces: list[np.ndarray], grid: dict, size: dict) -> float:
    """How much to scale a pet's sheet: its first idle pose becomes `height` hero heights tall (petSize's
    `height` unless the pet has its own), shrunk further if an idle pose would come out wider than
    petSize's `maxWidth` hero heights."""
    hero = grid["heroHeight"]
    factor = pet.get("height", size["height"]) * hero / pieces[0].shape[0]
    widest = max(piece.shape[1] for piece in pieces[: len(pet["idle"])])
    return min(factor, size["maxWidth"] * hero / widest)


def pet_portrait(picture: np.ndarray) -> np.ndarray:
    """A square from the top of a pet's picture at its right end, where the head is: pets face right."""
    height, width = picture.shape[:2]
    side = min(width, height)
    return np.ascontiguousarray(picture[:side, width - side :])


def cut_pet(pet_id: str, pet: dict, grid: dict, size: dict, out: Path) -> tuple[dict, list[np.ndarray], list[np.ndarray]]:
    """Cuts one pet's sheet: its poses onto the shared grid, its skill's effect pieces, and its menu
    pictures. Its images are named Pet<id>..."""
    rgba = load_rgba(str(ROOT / pet["source"]))
    labels, parts = label_parts(rgba, pet["alpha"], pet["dilate"])
    known = {part.id for part in parts}
    # A pet whose body was redrawn can keep its skill's pieces from its earlier sheet
    # (`effectsSheet`: that sheet's source, alpha and dilate), so the pieces and their part numbers
    # stay as they were (owner, 2026-12-11).
    effects_sheet = pet.get("effectsSheet")
    if effects_sheet:
        effect_rgba = load_rgba(str(ROOT / effects_sheet["source"]))
        effect_labels, effect_parts = label_parts(effect_rgba, effects_sheet["alpha"], effects_sheet["dilate"])
        effect_known = {part.id for part in effect_parts}
    else:
        effect_rgba, effect_labels, effect_known = rgba, labels, known
    extra = pet.get("poses", {})
    to_check = [("idle", value) for value in pet["idle"]] + [("action", pet["action"])]
    to_check += [(f"poses.{name}", value) for name, value in extra.items()]
    to_check += [("picture", pet["picture"])] if "picture" in pet else []
    for key, value in to_check:
        missing = [i for i in ids_of(value) if i not in known]
        if missing:
            raise ValueError(f"{pet_id}: {key} uses part ids {missing}, which aren't on the sheet")
    for name, value in pet.get("skillEffects", {}).items():
        missing = [i for i in ids_of(value) if i not in effect_known]
        if missing:
            raise ValueError(f"{pet_id}: skillEffects.{name} uses part ids {missing}, which aren't on its sheet")
    for key in ("skillEffectHeights", "skillEffectWidths"):
        unknown = sorted(set(pet.get(key, {})) - set(pet.get("skillEffects", {})))
        if unknown:
            raise ValueError(f"{pet_id}: {key} sizes {unknown}, which aren't in skillEffects")
    if effects_sheet:
        # A piece without its own size would follow the new body's scale, not the sheet it's cut from.
        unsized = sorted(
            set(pet.get("skillEffects", {})) - set(pet.get("skillEffectHeights", {})) - set(pet.get("skillEffectWidths", {}))
        )
        if unsized:
            raise ValueError(f"{pet_id}: skillEffects {unsized} come from effectsSheet and need a height or width")

    # Frames: the idle poses, the action pose, then the extra poses in the order heroes.json has them.
    pieces = [cut(rgba, labels, ids_of(value)) for value in pet["idle"]]
    pieces += [cut(rgba, labels, ids_of(value)) for value in [pet["action"], *extra.values()]]
    factor = pet_factor(pet, pieces, grid, size)
    palette = palette_of(solid_pixels(pieces), HERO_COLORS)
    frames = [repixelate(piece, factor, palette) for piece in pieces]
    sheets, layout = pack_sheet(frames)
    file_id = f"{PET_PREFIX}{pet_id}"
    idle_count = len(pet["idle"])
    # Menu pictures keep the sheet's resolution: the second idle pose (the hatch reveal and the
    # Pets menu) unless the pet names another, and a square portrait from the first.
    picture_ids = ids_of(pet.get("picture", pet["idle"][1] if idle_count > 1 else pet["idle"][0]))
    entry = {
        **save_sheets(sheets, out, file_id),
        **layout,
        "frameCount": len(frames),
        "idle": list(range(1, idle_count + 1)),
        "action": idle_count + 1,
        "poses": {name: idle_count + 2 + index for index, name in enumerate(extra)},
        "bodyHeight": int(frames[0].shape[0]),
        "bodyWidth": int(frames[0].shape[1]),
        "flies": bool(pet.get("flies", False)),
        "skillEffects": {},
        "portrait": save(pet_portrait(pieces[0]), out, f"{file_id}Portrait.png"),
        "picture": save(cut(rgba, labels, picture_ids), out, f"{file_id}Picture.png"),
    }
    # Skill pieces are sized in hero heights (skillEffectHeights, or skillEffectWidths for long
    # pieces), the way Codex gives them; a piece without a size keeps the pet's own scale times
    # skillEffectScale.
    hero = grid["heroHeight"]
    heights = pet.get("skillEffectHeights", {})
    widths = pet.get("skillEffectWidths", {})
    for name, value in pet.get("skillEffects", {}).items():
        piece = cut(effect_rgba, effect_labels, ids_of(value))
        piece_palette = palette_of(solid_pixels([piece]), EFFECT_COLORS)
        if name in heights:
            scale = heights[name] * hero / (piece.shape[0] * factor)
        elif name in widths:
            scale = widths[name] * hero / (piece.shape[1] * factor)
        else:
            scale = pet.get("skillEffectScale", 1.0)
        image = repixelate(piece, factor * scale, piece_palette)
        entry["skillEffects"][name] = save(image, out, f"{file_id}Skill{name[0].upper()}{name[1:]}.png")
    print(
        f"{pet_id}: {len(frames)} frames, scaled x{factor:.2f}, body {entry['bodyWidth']}x{entry['bodyHeight']}"
        f"{' (flies)' if entry['flies'] else ''}, sheets {', '.join(f'{sheet.shape[1]}x{sheet.shape[0]}' for sheet in sheets)}"
    )
    return entry, sheets, frames


def cut_eggs(eggs: dict, out: Path) -> dict:
    """Cuts the eggs sheet (each rarity's egg and its hatch pieces) and the plain egg, all as drawn:
    they're menu pictures. Files: Egg<Rarity>.png, Egg<Rarity><Piece>.png and EggPlain.png."""
    rgba = load_rgba(str(ROOT / eggs["source"]))
    labels, parts = label_parts(rgba, eggs["alpha"], eggs["dilate"])
    known = {part.id for part in parts}
    entry: dict = {"rarities": {}}
    for rarity, spec in eggs["rarities"].items():
        for key, value in [("egg", spec["egg"]), *((f"pieces.{name}", value) for name, value in spec.get("pieces", {}).items())]:
            missing = [i for i in ids_of(value) if i not in known]
            if missing:
                raise ValueError(f"eggs.{rarity}: {key} uses part ids {missing}, which aren't on the sheet")
        unknown = sorted(set(spec.get("pieceHeights", {})) - set(spec.get("pieces", {})))
        if unknown:
            raise ValueError(f"eggs.{rarity}: pieceHeights sizes {unknown}, which aren't in pieces")
        item = {
            "egg": save(cut(rgba, labels, ids_of(spec["egg"])), out, f"Egg{rarity}.png"),
            "pieces": {},
            "pieceHeights": spec.get("pieceHeights", {}),
        }
        for name, value in spec.get("pieces", {}).items():
            item["pieces"][name] = save(cut(rgba, labels, ids_of(value)), out, f"Egg{rarity}{name[0].upper()}{name[1:]}.png")
        entry["rarities"][rarity] = item
    # The plain egg is its own picture (tools/sprites/plain_egg.py draws a stand-in), cropped to its
    # pixels.
    plain = np.asarray(Image.open(ROOT / eggs["plain"]).convert("RGBA"))
    entry["plain"] = save(np.ascontiguousarray(trim(plain)), out, "EggPlain.png")
    pieces = sum(len(item["pieces"]) for item in entry["rarities"].values())
    print(f"eggs: {len(entry['rarities'])} eggs, {pieces} hatch pieces and the plain egg")
    return entry


def cut_gear(gear: dict, out: Path) -> dict:
    """Cuts each act's item sheet (a 3x3 grid of pieces, in the order of the act's `items`) into one
    atlas per act, Gear<act>.png: each piece in its own `cell`-pixel square, centered, as drawn. A
    piece is every part whose middle is in its third of the sheet across and down, so a piece drawn
    in bits stays whole; specks under `minPixels` are dropped. Pieces too big for their cell are
    shrunk; small ones are grown by whole pixels, so they stay crisp. Each piece's entry says where
    it is on its act's atlas."""
    cell = gear["cell"]
    inner = cell - 2 * gear["padding"]
    entry: dict = {"atlases": {}, "items": {}}

    def fit(piece: np.ndarray) -> np.ndarray:
        """The piece sized for its cell: shrunk if too big, grown by whole pixels if small."""
        piece_height, piece_width = piece.shape[:2]
        longest = max(piece_width, piece_height)
        image = Image.fromarray(piece, "RGBA")
        if longest > inner:
            size = (max(1, round(piece_width * inner / longest)), max(1, round(piece_height * inner / longest)))
            image = image.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")
        elif longest * 2 <= inner:
            grow_by = inner // longest
            image = image.resize((piece_width * grow_by, piece_height * grow_by), Image.NEAREST)
        return np.asarray(image)

    for act in gear["acts"]:
        number = act["act"]
        if len(act["items"]) != 9:
            raise ValueError(f"gear act {number}: needs 9 items, has {len(act['items'])}")
        rgba = load_rgba(str(ROOT / act["source"]))
        labels, parts = label_parts(rgba, gear["alpha"], gear["dilate"])
        height, width = rgba.shape[:2]
        cells: list[list[int]] = [[] for _ in range(9)]
        for part in parts:
            if part.pixels < gear["minPixels"]:
                continue
            column = min(int((part.x0 + part.x1) / 2 / (width / 3)), 2)
            row = min(int((part.y0 + part.y1) / 2 / (height / 3)), 2)
            cells[row * 3 + column].append(part.id)
        atlas = np.zeros((cell * 3, cell * 3, 4), dtype=np.uint8)
        for index, item_id in enumerate(act["items"]):
            if not cells[index]:
                raise ValueError(f"gear act {number}: nothing drawn in cell {index + 1} ({item_id})")
            art = fit(cut(rgba, labels, cells[index]))
            art_height, art_width = art.shape[:2]
            x = (index % 3) * cell + (cell - art_width) // 2
            y = (index // 3) * cell + (cell - art_height) // 2
            atlas[y : y + art_height, x : x + art_width] = art
            entry["items"][item_id] = {
                "act": number,
                "atlas": str(number),
                "x": x,
                "y": y,
                "width": art_width,
                "height": art_height,
            }
        entry["atlases"][str(number)] = save(atlas, out, f"Gear{number}.png")
        # Pieces added after the sheet (the owner's single drawings): each on its own picture, cut
        # whole into its own `cell` square, Gear_<id>.png.
        for extra in act.get("extras", []):
            item_id = extra["item"]
            extra_rgba = load_rgba(str(ROOT / extra["source"]))
            extra_labels, extra_parts = label_parts(extra_rgba, gear["alpha"], gear["dilate"])
            ids = [part.id for part in extra_parts if part.pixels >= gear["minPixels"]]
            if not ids:
                raise ValueError(f"gear act {number}: nothing drawn in {extra['source']} ({item_id})")
            art = fit(cut(extra_rgba, extra_labels, ids))
            art_height, art_width = art.shape[:2]
            single = np.zeros((cell, cell, 4), dtype=np.uint8)
            x, y = (cell - art_width) // 2, (cell - art_height) // 2
            single[y : y + art_height, x : x + art_width] = art
            entry["atlases"][item_id] = save(single, out, f"Gear_{item_id}.png")
            entry["items"][item_id] = {
                "act": number,
                "atlas": item_id,
                "x": x,
                "y": y,
                "width": art_width,
                "height": art_height,
            }
    # Additional non-act item sheets (e.g. Boss Rush 5x2 7-item sheets): cut into 3x3 atlases
    # (960x960 at 320px cells) under Gear_<atlas>.png.
    for sheet in gear.get("sheets", []):
        atlas_name = sheet["atlas"]
        columns, rows = sheet["columns"], sheet["rows"]
        items = sheet["items"]
        if len(items) > columns * rows:
            raise ValueError(f"gear sheet {atlas_name}: {len(items)} items don't fit {columns}x{rows}")
        rgba = load_rgba(str(ROOT / sheet["source"]))
        labels, parts = label_parts(rgba, gear["alpha"], gear["dilate"])
        height, width = rgba.shape[:2]
        cells = [[] for _ in range(columns * rows)]
        for part in parts:
            if part.pixels < gear["minPixels"]:
                continue
            column = min(int((part.x0 + part.x1) / 2 / (width / columns)), columns - 1)
            row = min(int((part.y0 + part.y1) / 2 / (height / rows)), rows - 1)
            cells[row * columns + column].append(part.id)
        # A null item is a cell that isn't a gear piece (a World Boss sheet's loot bag, which
        # tools/ui/make_world_boss_art.py cuts for the BAG): it's skipped and takes no square.
        # An item named in two cells is one piece drawn in two halves (a pair of gauntlets).
        placed: dict[str, list[int]] = {}
        for index, item_id in enumerate(items):
            if item_id is not None:
                placed.setdefault(item_id, []).append(index)
        atlas_cols = math.ceil(math.sqrt(len(placed)))
        atlas_rows = math.ceil(len(placed) / atlas_cols)
        atlas = np.zeros((cell * atlas_rows, cell * atlas_cols, 4), dtype=np.uint8)
        for square, (item_id, drawn) in enumerate(placed.items()):
            for index in drawn:
                if not cells[index]:
                    raise ValueError(f"gear sheet {atlas_name}: nothing drawn in cell {index + 1} ({item_id})")
            art = fit(cut(rgba, labels, [part for index in drawn for part in cells[index]]))
            art_height, art_width = art.shape[:2]
            x = (square % atlas_cols) * cell + (cell - art_width) // 2
            y = (square // atlas_cols) * cell + (cell - art_height) // 2
            atlas[y : y + art_height, x : x + art_width] = art
            entry["items"][item_id] = {
                "act": 0,
                "atlas": atlas_name,
                "x": x,
                "y": y,
                "width": art_width,
                "height": art_height,
            }
        entry["atlases"][atlas_name] = save(atlas, out, f"Gear_{atlas_name}.png")
    print(f"gear: {len(entry['items'])} pieces on {len(entry['atlases'])} atlases")
    return entry


def cut_emblems(emblems: dict, out: Path) -> dict:
    """Cuts the emblem sheet (a grid of `columns` x `rows` emblems, row by row, in the order of
    `items`) into one atlas, Emblems.png: each emblem in its own `cell`-pixel square, centered, as
    drawn (shrunk only if it's bigger than its cell less `padding`). An emblem is every part whose
    middle is in its square of the sheet; specks under `minPixels` are dropped."""
    columns, rows = emblems["columns"], emblems["rows"]
    cell = emblems["cell"]
    inner = cell - 2 * emblems["padding"]
    items = emblems["items"]
    if len(items) > columns * rows:
        raise ValueError(f"emblems: {len(items)} items don't fit a {columns}x{rows} sheet")
    rgba = load_rgba(str(ROOT / emblems["source"]))
    labels, parts = label_parts(rgba, emblems["alpha"], emblems["dilate"])
    height, width = rgba.shape[:2]
    cells: list[list[int]] = [[] for _ in range(columns * rows)]
    for part in parts:
        if part.pixels < emblems["minPixels"]:
            continue
        column = min(int((part.x0 + part.x1) / 2 / (width / columns)), columns - 1)
        row = min(int((part.y0 + part.y1) / 2 / (height / rows)), rows - 1)
        cells[row * columns + column].append(part.id)
    atlas_columns = math.ceil(math.sqrt(len(items)))
    atlas_rows = math.ceil(len(items) / atlas_columns)
    if atlas_columns * cell > MAX_IMAGE or atlas_rows * cell > MAX_IMAGE:
        raise ValueError(f"emblems: a {atlas_columns}x{atlas_rows} atlas of {cell}-pixel cells is over {MAX_IMAGE}")
    atlas = np.zeros((cell * atlas_rows, cell * atlas_columns, 4), dtype=np.uint8)
    entry: dict = {"items": {}}
    for index, item_id in enumerate(items):
        if not cells[index]:
            raise ValueError(f"emblems: nothing drawn in cell {index + 1} ({item_id})")
        piece = cut(rgba, labels, cells[index])
        piece_height, piece_width = piece.shape[:2]
        longest = max(piece_width, piece_height)
        image = Image.fromarray(piece, "RGBA")
        if longest > inner:
            size = (max(1, round(piece_width * inner / longest)), max(1, round(piece_height * inner / longest)))
            image = image.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")
        art = np.asarray(image)
        art_height, art_width = art.shape[:2]
        x = (index % atlas_columns) * cell + (cell - art_width) // 2
        y = (index // atlas_columns) * cell + (cell - art_height) // 2
        atlas[y : y + art_height, x : x + art_width] = art
        entry["items"][item_id] = {"x": x, "y": y, "width": art_width, "height": art_height}
    entry["atlas"] = save(atlas, out, "Emblems.png")
    print(f"emblems: {len(items)} emblems on one {atlas.shape[1]}x{atlas.shape[0]} atlas")
    return entry


def raise_floor(image: Image.Image, floor: float, top: float, size: tuple[int, int]) -> Image.Image:
    """The picture at `size` with its floor, which begins `floor` of the way down, beginning `top` of the
    way down instead: what stands on it moves up unscaled (its top edge is cut off), and the floor is
    stretched down to the bottom edge."""
    width, height = image.size
    line = floor * height
    cut = round(top * size[1])
    above = line - cut * height / size[1]
    if above < 0:
        raise ValueError(f"the floor begins at {floor}, already higher than {top}")
    raised = Image.new("RGB", size)
    raised.paste(image.resize((size[0], cut), Image.BOX, box=(0, above, width, line)), (0, 0))
    raised.paste(image.resize((size[0], size[1] - cut), Image.BOX, box=(0, line, width, height)), (0, cut))
    return raised


def cut_background(background: dict, grid: dict) -> np.ndarray:
    """The background at the grid's size (canvasHeight tall and 16:9, cropped to fit), or at a whole
    fraction of it when that would be wider than MAX_IMAGE, so each of its pixels covers a whole
    number of grid pixels. One with a "floor" (how far down its picture the floor begins) has that
    floor raised to FLOOR_TOP, or to its own "floorTop", so the fighters stand on it. With "filter": false
    it keeps every color: BACKGROUND_COLORS loses small spots of an own color (blue ice in a green ship)."""
    height = next(grid["canvasHeight"] // n for n in range(1, 100) if round(grid["canvasHeight"] // n * 16 / 9) <= MAX_IMAGE)
    size = (round(height * 16 / 9), height)
    image = Image.open(ROOT / background["source"]).convert("RGB")
    if "orange" in background:
        image = Image.fromarray(turn_orange(np.asarray(image), background["orange"]))
    if "floor" in background:
        image = raise_floor(image, background["floor"], background.get("floorTop", FLOOR_TOP), size)
    else:
        image = ImageOps.fit(image, size, method=Image.BOX)
    if not background.get("filter", True):
        return np.asarray(image)
    pixels = np.asarray(image).reshape(-1, 3)
    snapped = snap(pixels, palette_of(pixels, BACKGROUND_COLORS))
    return snapped.reshape(size[1], size[0], 3)


def cut_all(config: dict, out: Path, only: set[str] | None = None) -> None:
    """Cuts everything in heroes.json. With `only`, cuts just the fighters, pets and backgrounds it
    names (and "gear", "eggs" or "emblems" if it names them): the others keep their last cut and their
    files aren't touched, so pictures swapped by hand after a cut (../Superhero-Pixel-Legends-old-art) stay as they are."""
    global PIXEL_FILTER
    grid = config["pixelGrid"]
    PIXEL_FILTER = grid.get("filter", True)
    out.mkdir(parents=True, exist_ok=True)
    manifest: dict = {
        "canvasPixels": grid["canvasHeight"],
        "pixelFilter": PIXEL_FILTER,
        "heroes": {},
        "enemies": {},
        "pets": {},
        "backgrounds": {},
    }
    # A fighter or background whose source file is gone keeps its last cut (and its upload).
    previous = json.loads(MANIFEST.read_text()) if MANIFEST.exists() else {}
    previews: list[tuple[str, list[np.ndarray], dict]] = []
    # A kept cut was made on the previous grid: when the grid grows, it's redrawn to match.
    ratio = grid["canvasHeight"] / previous.get("canvasPixels", grid["canvasHeight"])
    if ratio != 1 and (ratio < 1 or ratio != int(ratio)):
        raise ValueError(f"pixelGrid can only grow by a whole number of times while cuts are kept (x{ratio:g})")
    if only is not None:
        known = {"gear", "eggs", "emblems"}
        for group in ("heroes", "enemies", "pets", "backgrounds"):
            known |= set(config.get(group, {}))
        if only - known:
            raise ValueError(f"nothing in heroes.json is called {sorted(only - known)}")
        if ratio != 1:
            raise ValueError("pixelGrid changed: cut everything, not only some")
    first_frames: list[np.ndarray] = []

    def keeps(group: str, item_id: str | None = None) -> bool:
        """Whether this one keeps its last cut because `only` doesn't name it (then it's copied)."""
        if only is None or (item_id or group) in only:
            return False
        kept = previous.get(group, {})
        if item_id is not None and item_id not in kept or not kept:
            raise ValueError(f"{item_id or group} was never cut: name it too")
        if item_id is None:
            manifest[group] = kept
        else:
            manifest[group][item_id] = kept[item_id]
        return True

    def last_cut(group: str, item_id: str, source: str) -> dict:
        kept = previous.get(group, {}).get(item_id)
        if kept is None:
            raise FileNotFoundError(f"{item_id}: {source} doesn't exist and there's no earlier cut to keep")
        print(f"WARNING: {item_id}: {source} is gone, so its last cut (and upload) is kept")
        return kept

    for group in ("heroes", "enemies"):
        for fighter_id, fighter in config.get(group, {}).items():
            if keeps(group, fighter_id):
                continue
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

    pet_previews: list[tuple[str, list[np.ndarray], dict]] = []
    pet_frames: list[tuple[str, np.ndarray, bool]] = []
    for pet_id, pet in config.get("pets", {}).items():
        if keeps("pets", pet_id):
            continue
        if (ROOT / pet["source"]).exists():
            entry, sheets, frames = cut_pet(pet_id, pet, grid, config["petSize"], out)
            first = frames[0]
        else:
            if ratio != 1:
                raise ValueError(f"{pet_id}: {pet['source']} is gone, and a kept pet cut can't follow a new pixelGrid")
            entry = last_cut("pets", pet_id, pet["source"])
            sheets = load_sheets(entry, out)
            first = trim(sheet_frames(sheets, entry)[0])
        manifest["pets"][pet_id] = entry
        pet_previews.append((pet_id, sheets, entry))
        pet_frames.append((pet_id, first, entry["flies"]))

    if "eggs" in config and not keeps("eggs"):
        eggs = config["eggs"]
        if (ROOT / eggs["source"]).exists() and (ROOT / eggs["plain"]).exists():
            manifest["eggs"] = cut_eggs(eggs, out)
        else:
            missing = eggs["source"] if not (ROOT / eggs["source"]).exists() else eggs["plain"]
            if "eggs" not in previous:
                raise FileNotFoundError(f"eggs: {missing} doesn't exist and there's no earlier cut to keep")
            print(f"WARNING: eggs: {missing} is gone, so the eggs' last cut (and upload) is kept")
            manifest["eggs"] = previous["eggs"]

    if "gear" in config and not keeps("gear"):
        gear = config["gear"]
        missing = [act["source"] for act in gear["acts"] if not (ROOT / act["source"]).exists()]
        if not missing:
            manifest["gear"] = cut_gear(gear, out)
        else:
            if "gear" not in previous:
                raise FileNotFoundError(f"gear: {missing[0]} doesn't exist and there's no earlier cut to keep")
            print(f"WARNING: gear: {missing[0]} is gone, so the gear's last cut (and upload) is kept")
            manifest["gear"] = previous["gear"]

    if "emblems" in config and not keeps("emblems"):
        emblems = config["emblems"]
        if (ROOT / emblems["source"]).exists():
            manifest["emblems"] = cut_emblems(emblems, out)
        else:
            if "emblems" not in previous:
                raise FileNotFoundError(f"emblems: {emblems['source']} doesn't exist and there's no earlier cut to keep")
            print(f"WARNING: emblems: {emblems['source']} is gone, so the emblems' last cut (and upload) is kept")
            manifest["emblems"] = previous["emblems"]

    backgrounds: list[np.ndarray] = []
    for background_id, background in config["backgrounds"].items():
        if keeps("backgrounds", background_id):
            continue
        if (ROOT / background["source"]).exists():
            image = cut_background(background, grid)
            manifest["backgrounds"][background_id] = {"image": save(image, out, f"{background_id}.png")}
        else:
            entry = last_cut("backgrounds", background_id, background["source"])
            image = np.asarray(Image.open(out / entry["image"]["file"]).convert("RGB"))
            manifest["backgrounds"][background_id] = entry
        backgrounds.append(image)
        print(f"{background_id}: {image.shape[1]}x{image.shape[0]}")

    (out / "manifest.json").write_text(json.dumps(manifest, indent=2))
    if previews:
        write_preview(previews, out)
    if only is not None:
        return
    if pet_previews:
        write_preview(pet_previews, out, "pets-preview.png")
    if backgrounds:
        write_scene(backgrounds[0], first_frames, grid, out)
        if pet_frames:
            write_pet_lineup(backgrounds[0], first_frames[0], pet_frames, grid, out)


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


# Where the pet and the front hero stand along the battle line (0 to 100 across the screen), and the
# rows' feet as a share of the canvas's height, with the background drawn a sixth higher (see
# BattleConfig and BattleLayout). The pet stands in front of the heroes, on the lower row, ahead of
# the front hero on the upper one (PetView does the same). Fliers hover this many hero heights over
# their shadow.
PET_X, FRONT_HERO_X = 43.5, 37
FRONT_ROW_FEET, BACK_ROW_FEET = 0.97, 0.86
FLIER_HOVER = 0.12


def write_pet_lineup(background: np.ndarray, hero: np.ndarray, pets: list[tuple[str, np.ndarray, bool]], grid: dict, out: Path) -> None:
    """Each pet at its place in the battle, in front of the formation with the front hero behind
    it, at the size a 1080p screen shows them: for checking the pets' sizes. pets-lineup.png, five
    to a row."""
    canvas = grid["canvasHeight"]
    scene = Image.fromarray(background).convert("RGBA").resize((round(canvas * 16 / 9), canvas), Image.NEAREST)
    # On the background, which is drawn a sixth higher.
    front = round((FRONT_ROW_FEET - 1 / 6) * canvas + canvas / 6)
    back = round((BACK_ROW_FEET - 1 / 6) * canvas + canvas / 6)
    hero_x = round(FRONT_HERO_X / 100 * scene.width)
    pet_x = round(PET_X / 100 * scene.width)
    above = round(grid["heroHeight"] * 1.6)
    # Each cell runs from just left of the hero to just right of the widest pet.
    widest = max(frame.shape[1] for _, frame, _ in pets)
    left = hero_x - hero.shape[1] // 2 - 30
    cell_w, cell_h = pet_x + widest // 2 + 30 - left, above + (front - back) + 12
    columns = 5
    rows = math.ceil(len(pets) / columns)
    lineup = Image.new("RGBA", (cell_w * columns, cell_h * rows), (40, 40, 48, 255))
    hover = round(FLIER_HOVER * grid["heroHeight"])
    for index, (pet_id, frame, flies) in enumerate(pets):
        cell = scene.crop((left, back - above, left + cell_w, back - above + cell_h))
        hero_ground, ground = above, above + (front - back)
        # The front hero first: the pet's row is drawn over his.
        cell.alpha_composite(Image.fromarray(hero), (hero_x - left - feet_x(hero), hero_ground - hero.shape[0]))
        draw = ImageDraw.Draw(cell)
        at = pet_x - left
        lift = 0
        if flies:
            half = frame.shape[1] * 0.3
            draw.ellipse((at - half, ground - 5, at + half, ground + 3), fill=(0, 0, 0, 110))
            lift = hover
        # Every frame stands on its feet (pack_sheet), as in the game.
        cell.alpha_composite(Image.fromarray(frame), (at - feet_x(frame), ground - lift - frame.shape[0]))
        draw = ImageDraw.Draw(cell)
        draw.text((4, 3), f"{pet_id} {frame.shape[1]}x{frame.shape[0]}", fill=(255, 255, 0, 255), stroke_width=2, stroke_fill=(0, 0, 0, 255))
        lineup.alpha_composite(cell, ((index % columns) * cell_w, (index // columns) * cell_h))
    lineup.save(out / "pets-lineup.png")
    print(f"pets lineup: {out / 'pets-lineup.png'}")


def write_preview(previews: list[tuple[str, list[np.ndarray], dict]], out: Path, name: str = "preview.png") -> None:
    """All heroes' (or pets') frames in one picture, each cell outlined, with a line under the feet."""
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
    preview.save(out / name)
    print(f"preview: {out / name}")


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
        "export type PetSprite = {",
        "\t-- The frames in equal cells, like a fighter's.",
        "\timages: { string },",
        "\tperImage: number,",
        "\tcellSize: Vector2,",
        "\tcolumns: number,",
        "\t-- Frame numbers, counting from 1: the two idle poses, the pose its skill uses, and any extra",
        "\t-- poses its skill needs, by name (Jeffy's belly-slide).",
        "\tidle: { number },",
        "\taction: number,",
        "\tposes: { [string]: number },",
        "\t-- Size of the first idle frame in pixels.",
        "\tbodySize: Vector2,",
        "\t-- Fliers hover over a small shadow instead of standing on the ground.",
        "\tflies: boolean,",
        "\t-- The skill's effect pieces by name; the game knows what each skill does with them.",
        "\tskillEffects: { [string]: Image },",
        "\t-- Menu pictures, at the sheet's resolution: a square portrait from the head end of its first",
        "\t-- idle pose (the HUD's pet tile, the Pets menu) and its second idle pose (the hatch reveal).",
        "\tportrait: Image,",
        "\tpicture: Image,",
        "}",
        "",
        "export type EggArt = {",
        "\tegg: Image,",
        "\t-- The hatch reveal's pieces by name (glow, shards, ...), and how tall to show each one, as a",
        "\t-- share of the egg's height.",
        "\tpieces: { [string]: Image },",
        "\tpieceHeights: { [string]: number },",
        "}",
        "",
        "-- Eggs are menu pictures, at their sheet's resolution.",
        "export type Eggs = {",
        "\t-- The egg in the bag and the drop, before it's hatched.",
        "\tplain: Image,",
        "\t-- Each rarity's egg and its hatch pieces, by rarity (Rare to Divine).",
        "\trarities: { [string]: EggArt },",
        "}",
        "",
        "-- A piece of gear's picture: a square of its act's atlas, at the sheet's resolution. Show it",
        "-- with ImageRectOffset = offset and ImageRectSize = size.",
        "export type GearIcon = { image: string, offset: Vector2, size: Vector2 }",
        "",
        "export type SpriteSheets = {",
        "\t-- Every battle image is drawn on one pixel grid, and the screen is this many of its pixels",
        "\t-- tall: show an image `size.Y / canvasPixels` of the screen tall and its pixels match the",
        "\t-- others'.",
        "\tcanvasPixels: number,",
        "\t-- Whether the battle images went through the pixel filter (pixelGrid's \"filter\"). Filtered",
        "\t-- images are drawn blocky on a big enough screen; unfiltered ones always smoothly.",
        "\tpixelFilter: boolean,",
        "\theroes: { [string]: FighterSprite },",
        "\t-- Enemies with art, by enemy id; they face left.",
        "\tenemies: { [string]: FighterSprite },",
        "\t-- Pets by pet id (PetDefinitions); they face right, like the heroes.",
        "\tpets: { [string]: PetSprite },",
        "\teggs: Eggs,",
        "\t-- Gear by gear id (GearDefinitions).",
        "\tgear: { [string]: GearIcon },",
        "\t-- Emblems by emblem id (EmblemDefinitions): squares of one atlas, like gear.",
        "\temblems: { [string]: GearIcon },",
        "\tbackgrounds: { [string]: Image },",
        "}",
        "",
        "local SpriteSheets: SpriteSheets = {",
        f"\tcanvasPixels = {manifest['canvasPixels']},",
        f"\tpixelFilter = {'true' if manifest.get('pixelFilter', True) else 'false'},",
    ]

    def image_line(key: str, image: dict, indent: str) -> str:
        return (
            f'{indent}{key} = {{ image = "{asset_id(ids, image, problems)}", '
            f'size = Vector2.new({image["width"]}, {image["height"]}) }},'
        )

    config = json.loads(CONFIG.read_text(encoding="utf-8"))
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
            # `ultimateEffectsOf`: a hero whose ultimate plays another sheet's pieces (Panther Hero and Shukri, ascended).
            pieces_of = config[group].get(hero_id, {}).get("ultimateEffectsOf", hero_id)
            pieces = manifest[group][pieces_of].get("ultimateEffects", {})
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
    lines.append("\tpets = {")
    for pet_id, pet in manifest.get("pets", {}).items():
        poses = ", ".join(f"{name} = {frame}" for name, frame in pet["poses"].items())
        lines += [
            f"\t\t{pet_id} = {{",
            "\t\t\timages = { " + ", ".join(f'"{asset_id(ids, sheet, problems)}"' for sheet in pet["sheets"]) + " },",
            f"\t\t\tperImage = {pet['perSheet']},",
            f"\t\t\tcellSize = Vector2.new({pet['cellWidth']}, {pet['cellHeight']}),",
            f"\t\t\tcolumns = {pet['columns']},",
            f"\t\t\tidle = {{ {', '.join(str(i) for i in pet['idle'])} }},",
            f"\t\t\taction = {pet['action']},",
            f"\t\t\tposes = {{ {poses} }}," if poses else "\t\t\tposes = {},",
            f"\t\t\tbodySize = Vector2.new({pet['bodyWidth']}, {pet['bodyHeight']}),",
            f"\t\t\tflies = {'true' if pet['flies'] else 'false'},",
        ]
        if pet["skillEffects"]:
            lines.append("\t\t\tskillEffects = {")
            lines += [image_line(name, image, "\t\t\t\t") for name, image in pet["skillEffects"].items()]
            lines.append("\t\t\t},")
        else:
            lines.append("\t\t\tskillEffects = {},")
        lines += [image_line("portrait", pet["portrait"], "\t\t\t"), image_line("picture", pet["picture"], "\t\t\t"), "\t\t},"]
    lines.append("\t},")
    eggs = manifest.get("eggs")
    if eggs:
        lines += ["\teggs = {", image_line("plain", eggs["plain"], "\t\t"), "\t\trarities = {"]
        for rarity, item in eggs["rarities"].items():
            heights = ", ".join(f"{name} = {height:g}" for name, height in item["pieceHeights"].items())
            lines += [f"\t\t\t{rarity} = {{", image_line("egg", item["egg"], "\t\t\t\t"), "\t\t\t\tpieces = {"]
            lines += [image_line(name, image, "\t\t\t\t\t") for name, image in item["pieces"].items()]
            lines += ["\t\t\t\t},", f"\t\t\t\tpieceHeights = {{ {heights} }}," if heights else "\t\t\t\tpieceHeights = {},", "\t\t\t},"]
        lines += ["\t\t},", "\t},"]
    else:
        lines.append('\teggs = { plain = { image = "", size = Vector2.zero }, rarities = {} },')
    gear = manifest.get("gear")
    if gear:
        atlas_ids = {act: asset_id(ids, atlas, problems) for act, atlas in gear["atlases"].items()}
        lines.append("\tgear = {")
        # Pieces taken out of the game stay on their sheets and atlases, so their squares don't move and
        # nothing has to be uploaded again; the game's list leaves them out.
        deleted = set(json.loads(CONFIG.read_text(encoding="utf-8"))["gear"].get("deleted", []))
        unknown = sorted(deleted - set(gear["items"]))
        if unknown:
            raise ValueError(f"gear: deleted pieces that are on no sheet: {unknown}")
        for item_id, item in gear["items"].items():
            if item_id in deleted:
                continue
            lines.append(
                f'\t\t{item_id} = {{ image = "{atlas_ids[item.get("atlas", str(item["act"]))]}", '
                f'offset = Vector2.new({item["x"]}, {item["y"]}), size = Vector2.new({item["width"]}, {item["height"]}) }},'
            )
        lines.append("\t},")
    else:
        lines.append("\tgear = {},")
    emblems = manifest.get("emblems")
    if emblems:
        atlas_id = asset_id(ids, emblems["atlas"], problems)
        lines.append("\temblems = {")
        for item_id, item in emblems["items"].items():
            lines.append(
                f'\t\t{item_id} = {{ image = "{atlas_id}", '
                f'offset = Vector2.new({item["x"]}, {item["y"]}), size = Vector2.new({item["width"]}, {item["height"]}) }},'
            )
        lines.append("\t},")
    else:
        lines.append("\temblems = {},")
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
        cut_all(json.loads(CONFIG.read_text()), OUT, set(sys.argv[2:]) or None)
    elif command == "record" and len(sys.argv) == 3:
        record(sys.argv[2])
    elif command == "luau":
        write_luau()
    else:
        print(__doc__)
        sys.exit(1)


if __name__ == "__main__":
    main()
