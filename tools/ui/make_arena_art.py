"""Makes the arena's own art (docs/ARENA.md, "The look"): the colosseum pieces its screens are built from.

Cut from the painted sheets in src/assets/UI/Arena (source_*.png):
  rank_1.png .. rank_6.png      the six ranks' crests, BRONZE to CHALLENGER, and rank_large_* twice the size
  gate_front.png, gate_back.png the gate a rival stands in: its wall (the opening clear) and the tunnel behind
  lion.png                      the gate's bronze lion head, without the wall
  statue.png, pedestal.png      the season skin while it's under its cloth, and the stone it stands on
  chest.png, chest_open.png     the Monday chest

Drawn here, pixel by pixel, then enlarged 3x:
  banner_cloth.png, banner_trim.png  the player's standard: grey cloth to tint in the rank's color, and its gold
  frame_stone.png, frame_gold.png, frame_pale.png  card trims, the size of the raid ones (SuperheroTheme.cardBevel)
  pillar.png                    a marble pillar with a dark panel, 9-slice
  title.png                     the title's plaque, 9-slice
  edge.png, corner.png          the window's sandstone border: a strip to tile, and its bronze corner
  btn_stone.png                 an unchosen tab, 9-slice like the other buttons
  torch.png                     four frames of a burning torch, side by side
  portcullis.png                the gate's iron bars
  laurel.png                    a pale wreath to tint
  laurel_large.png              two golden branches around the new crest of the rank up scene
  awning_red.png, awning_violet.png  a market stall's cloth, to tile
  shield_held.png, shield_broken.png the LOG's two endings

Run from the repo root: python tools/ui/make_arena_art.py
Everything goes to src/assets/UI/Arena, with build/arena_art_preview.png to look at. After uploading, the ids go in
UiIcons.Arena (src/ReplicatedStorage/Features/UI/UiIcons.luau).
"""

from __future__ import annotations

import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

from make_ui_sprites import make_arcade_button

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "src" / "assets" / "UI" / "Arena"
PREVIEW_PATH = ROOT / "build" / "arena_art_preview.png"
SCALE = 3

Color = tuple[int, int, int, int]

INK: Color = (10, 13, 22, 255)
CLEAR: Color = (0, 0, 0, 0)

# Light to dark.
SAND = [(255, 236, 190), (232, 200, 144), (202, 164, 108), (158, 120, 76), (108, 78, 52), (66, 46, 36)]
BRONZE = [(255, 240, 178), (244, 196, 92), (206, 146, 52), (150, 96, 34), (96, 58, 26)]
MARBLE = [(255, 252, 244), (232, 226, 216), (202, 194, 188), (160, 150, 150), (112, 102, 108)]
PALE = [(255, 255, 255), (232, 232, 236), (196, 196, 204), (150, 150, 160), (100, 100, 112)]


def solid(color: tuple[int, int, int], alpha: int = 255) -> Color:
    return (*color, alpha)


def grid(width: int, height: int) -> tuple[Image.Image, object]:
    image = Image.new("RGBA", (width, height), CLEAR)
    return image, image.load()


def enlarge(image: Image.Image) -> Image.Image:
    return image.resize((image.width * SCALE, image.height * SCALE), Image.Resampling.NEAREST)


# --- Cut from the painted sheets -----------------------------------------------------------------------------------


def shrink(image: Image.Image, size: tuple[int, int]) -> Image.Image:
    """Smaller without dark or light fringes: the colors are weighed by their alpha."""
    data = np.asarray(image.convert("RGBA")).astype(np.float32) / 255
    data[..., :3] *= data[..., 3:]
    channels = [
        Image.fromarray(data[..., c], mode="F").resize(size, Image.Resampling.LANCZOS)
        for c in range(4)
    ]
    out = np.stack([np.asarray(c) for c in channels], axis=-1)
    alpha = np.clip(out[..., 3:], 0, 1)
    out[..., :3] = np.where(alpha > 1e-3, out[..., :3] / np.maximum(alpha, 1e-3), 0)
    out[..., 3:] = alpha
    return Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


def solid_box(image: Image.Image, box: tuple[int, int, int, int]) -> Image.Image:
    """The drawing inside `box`, trimmed, with faint specks gone."""
    part = image.crop(box).convert("RGBA")
    data = np.asarray(part).copy()
    data[data[..., 3] < 40] = 0
    part = Image.fromarray(data, "RGBA")
    return part.crop(part.getbbox())


def cut_ranks() -> dict[str, Image.Image]:
    """The crests, all of them the same height in the middle of their square, so they line up beside each other. Once
    at 192 pixels, and once at 384 for the rank up scene."""
    sheet = Image.open(OUT_DIR / "source_ranks.png").convert("RGBA")
    made = {}
    # Where the sheet's columns and rows part: the last crest's wings reach past a third of it.
    columns, rows = (0, 505, 993, 1536), (0, 475, 1024)
    # How tall a crest is in its square, and how much wider than tall it can be: the diamond's crystals are pulled in
    # a little for that.
    tall, widest = 0.86, 1.16
    for index in range(6):
        column, row = index % 3, index // 3
        art = solid_box(sheet, (columns[column], rows[row], columns[column + 1], rows[row + 1]))
        for name, size in ((f"rank_{index + 1}", 192), (f"rank_large_{index + 1}", 384)):
            height = round(size * tall)
            width = round(height * min(art.width / art.height, widest))
            square = Image.new("RGBA", (size, size), CLEAR)
            square.alpha_composite(shrink(art, (width, height)), ((size - width) // 2, (size - height) // 2))
            made[name] = square
    return made


def gate_opening(gate: Image.Image) -> Image.Image:
    """White where the gate's arch is open: a half ellipse on straight sides, measured on source_gate.png. The tunnel
    behind is the same picture, so a pixel off doesn't show."""
    width, height = gate.size
    center, half, spring, rise = 519.5, 421, 404, 296
    mask = Image.new("L", gate.size, 0)
    draw = ImageDraw.Draw(mask)
    draw.ellipse((center - half, spring - rise, center + half, spring + rise), fill=255)
    draw.rectangle((center - half, spring, center + half, height), fill=255)
    return mask


def cut_gate() -> dict[str, Image.Image]:
    gate = Image.open(OUT_DIR / "source_gate.png").convert("RGBA")
    opening = np.asarray(gate_opening(gate))
    front = np.asarray(gate).copy()
    front[..., 3] = 255 - opening
    # The sand runs on in front of the wall, so it goes with the tunnel.
    front[752:, :, 3] = 0
    # To 1.4 wide for 1 tall, with the lion whole.
    box = (8, 0, 1032, 790)
    size = (640, round(640 * 790 / 1024))
    lion = gate.crop((458, 0, 582, 106))
    corners = Image.new("L", lion.size, 0)
    ImageDraw.Draw(corners).polygon([(4, 0), (119, 0), (110, 102), (14, 102)], fill=255)
    lion.putalpha(corners)
    return {
        "gate_front": shrink(Image.fromarray(front, "RGBA").crop(box), size),
        "gate_back": gate.crop(box).resize(size, Image.Resampling.LANCZOS).convert("RGB"),
        "lion": shrink(lion, (93, 80)),
    }


def cut_props() -> dict[str, Image.Image]:
    sheet = Image.open(OUT_DIR / "source_props.png").convert("RGBA")
    statue = solid_box(sheet, (0, 0, 512, 600))
    pedestal = solid_box(sheet, (512, 300, 1024, 600))
    chest = solid_box(sheet, (0, 600, 512, 1024))
    opened = solid_box(sheet, (512, 600, 1024, 1024))
    half = lambda art: shrink(art, (round(art.width * 0.62), round(art.height * 0.62)))
    # Both chests on the same ground: the open one is taller.
    wide, tall = max(chest.width, opened.width), max(chest.height, opened.height)

    def grounded(art: Image.Image) -> Image.Image:
        made = Image.new("RGBA", (wide, tall), CLEAR)
        made.alpha_composite(art, ((wide - art.width) // 2, tall - art.height))
        return half(made)

    return {
        "statue": half(statue),
        "pedestal": half(pedestal),
        "chest": grounded(chest),
        "chest_open": grounded(opened),
    }


# --- Drawn ---------------------------------------------------------------------------------------------------------


def make_banner() -> dict[str, Image.Image]:
    """The player's standard, 96x186: a rod, cloth in folds and a swallow-tailed end."""
    width, height = 96, 186
    cloth, cloth_px = grid(width, height)
    trim, trim_px = grid(width, height)
    rod_top, rod_bottom, left, right = 5, 9, 6, 89

    def end(x: int) -> int:
        # The tail: two points with a notch between them.
        middle = (left + right) / 2
        away = abs(x - middle) / (right - middle)
        return round(height - 26 + 22 * (1 - abs(away - 0.55) / 0.55)) if away <= 1 else 0

    for x in range(left, right + 1):
        last = end(x)
        for y in range(rod_bottom, last + 1):
            fold = math.sin(x * 0.36 + math.sin(y * 0.035) * 1.1) * 0.5 + math.sin(x * 0.13 + 1.2) * 0.35
            fold += 0.55 * math.exp(-(y - rod_bottom) / 9) * -1
            level = 0.62 + 0.17 * fold - 0.16 * (y / height)
            shade = int(np.clip(round(level * 9) / 9, 0.2, 1) * 255)
            cloth_px[x, y] = (shade, shade, shade, 255)
            edge = x in (left, right) or y == last or y > end(max(left, x - 1)) or y > end(min(right, x + 1))
            if edge:
                trim_px[x, y] = INK
                continue
            inner = min(x - left, right - x, last - y)
            near = min(last, end(max(left, x - 3)), end(min(right, x + 3))) - y
            band = min(inner, near)
            if band in (1, 2):
                trim_px[x, y] = solid(BRONZE[1] if (x + y) % 6 < 3 else BRONZE[2])
            elif band == 3:
                trim_px[x, y] = solid(BRONZE[3], 230)
            elif band == 6:
                trim_px[x, y] = solid(BRONZE[1], 150)
    # Tassels on the two points.
    middle = (left + right) / 2
    for side in (-1, 1):
        x0 = round(middle + side * 0.55 * (right - middle))
        for dy in range(6):
            for dx in range(-2, 3):
                if dy < 2 and abs(dx) > 1:
                    continue
                y = end(x0) - 1 + dy
                if 0 <= y < height:
                    trim_px[x0 + dx, y] = solid(BRONZE[1 if dx < 0 else 2 if dx < 2 else 3]) if dy < 5 else INK
    # The rod, with a ball at each end.
    for x in range(2, width - 2):
        for y in range(rod_top, rod_bottom + 1):
            step = y - rod_top
            trim_px[x, y] = INK if step == 4 else solid(BRONZE[(1, 0, 2, 3)[step]])
        trim_px[x, rod_top - 1] = INK
    for x0 in (4, width - 5):
        for dy in range(-5, 6):
            for dx in range(-5, 6):
                away = math.hypot(dx, dy)
                x, y = x0 + dx, rod_top + 2 + dy
                if away > 4.9 or not (0 <= x < width and 0 <= y < height):
                    continue
                lit = (dx + dy) / 6
                trim_px[x, y] = INK if away > 3.9 else solid(BRONZE[int(np.clip(round(1.4 + lit * 1.6), 0, 4))])
    return {"banner_cloth": enlarge(cloth), "banner_trim": enlarge(trim)}


def make_frame(stone: list[tuple], stud: list[tuple], line: tuple[int, int, int]) -> Image.Image:
    """A card's trim, 36x36 with a clear middle and 12 px of border like the raid frames: cut stone with a groove, and
    a metal boss on each corner."""
    size = 36
    image, px = grid(size, size)
    for y in range(size):
        for x in range(size):
            ring = min(x, y, size - 1 - x, size - 1 - y)
            corner = min(x, size - 1 - x) + min(y, size - 1 - y)
            if corner < 3:
                continue
            top = y == ring and ring < size - 1 - y
            left = x == ring and ring < size - 1 - x
            if ring == 0 or corner == 3:
                px[x, y] = INK
            elif ring == 1:
                px[x, y] = solid(stone[0] if top else stone[1] if left else stone[4])
            elif ring in (2, 3):
                px[x, y] = solid(stone[1] if top else stone[2] if left else stone[3])
            elif ring == 4:
                px[x, y] = solid(stone[4] if top or left else stone[2])
            elif ring == 5:
                px[x, y] = INK
            elif ring == 6:
                px[x, y] = solid(line, 190)
    boss = ((3, 3), (size - 4, 3), (3, size - 4), (size - 4, size - 4))
    for cx, cy in boss:
        for dy in range(-5, 6):
            for dx in range(-5, 6):
                x, y = cx + dx + (1 if cx < 18 else -1), cy + dy + (1 if cy < 18 else -1)
                away = math.hypot(dx, dy)
                if away > 4.4 or not (0 <= x < size and 0 <= y < size):
                    continue
                if away > 3.4:
                    px[x, y] = INK
                else:
                    lit = (dx + dy) / 5
                    px[x, y] = solid(stud[int(np.clip(round(1.5 + lit * 2), 0, len(stud) - 1))])
    return image


def make_pillar() -> Image.Image:
    """A pillar, 48x60, 9-slice: a capital (16 px), fluted sides (13 px) around a dark panel, and a base (12 px)."""
    width, height = 48, 60
    image, px = grid(width, height)

    def slab(x0: int, x1: int, y0: int, y1: int) -> None:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if x in (x0, x1) or y in (y0, y1):
                    px[x, y] = INK
                elif y == y0 + 1:
                    px[x, y] = solid(MARBLE[0])
                elif y == y1 - 1:
                    px[x, y] = solid(MARBLE[3])
                else:
                    px[x, y] = solid(MARBLE[1] if x < x0 + 4 else MARBLE[2] if x > x1 - 4 else MARBLE[1])

    for y in range(12, height - 8):
        for x in range(4, width - 4):
            side = min(x - 4, width - 5 - x)
            if side == 0:
                px[x, y] = INK
            elif side <= 7:
                right = x > width // 2
                flute = (side - 1) % 3
                tone = (0, 1, 3)[flute] if not right else (2, 2, 4)[flute]
                px[x, y] = solid(MARBLE[tone])
            elif side == 8:
                px[x, y] = INK
            else:
                px[x, y] = solid((36, 27, 34), 242) if y > 17 else solid((24, 17, 24), 242)
    # The capital: a bronze ring, then two slabs, the wider one on top.
    slab(2, width - 3, 6, 13)
    for x in range(5, width - 5):
        for y, tone in ((13, None), (14, 0), (15, 2), (16, None)):
            px[x, y] = INK if tone is None else solid(BRONZE[tone])
    slab(0, width - 1, 0, 6)
    slab(2, width - 3, height - 12, height - 6)
    slab(0, width - 1, height - 7, height - 1)
    return image


def make_title() -> Image.Image:
    """The title's plaque, 48x24, 9-slice (14 px at the sides, 8 above and below): crimson enamel in bronze."""
    width, height = 48, 24
    image, px = grid(width, height)
    for y in range(height):
        for x in range(width):
            # Notched ends.
            end = min(x, width - 1 - x)
            side = min(y, height - 1 - y)
            if end + side < 4:
                continue
            ring = min(end, side, end + side - 3)
            if ring == 0 or end + side == 4:
                px[x, y] = INK
            elif ring == 1:
                px[x, y] = solid(BRONZE[0] if y < height // 2 else BRONZE[2])
            elif ring == 2:
                px[x, y] = solid(BRONZE[1] if y < height // 2 else BRONZE[3])
            elif ring == 3:
                px[x, y] = INK
            else:
                px[x, y] = solid((176, 30, 44) if y < 8 else (146, 20, 38) if y < 15 else (112, 14, 32))
    for x0 in (7, width - 8):
        for dy in range(-2, 3):
            for dx in range(-2, 3):
                if abs(dx) + abs(dy) <= 2:
                    px[x0 + dx, height // 2 + dy] = solid(BRONZE[0 if dx + dy < -1 else 1 if dx + dy < 1 else 3])
    return image


def make_edge() -> Image.Image:
    """The window's border, 72x12, to tile along its length: a course of sandstone blocks of three lengths."""
    width, height = 72, 12
    image, px = grid(width, height)
    rng = np.random.default_rng(7)
    joints = (0, 22, 49)
    tones = (0, 1, 0)
    for x in range(width):
        block = sum(1 for j in joints if x >= j) - 1
        start = joints[block]
        last = (joints[block + 1] if block + 1 < len(joints) else width) - 1
        for y in range(height):
            if y in (0, height - 1) or x == start:
                px[x, y] = INK
            elif y == 1 or x == start + 1:
                px[x, y] = solid(SAND[0 if y == 1 and x < last - 2 else 1])
            elif y >= height - 3 or x == last:
                px[x, y] = solid(SAND[4 if y == height - 2 else 3])
            else:
                px[x, y] = solid(SAND[2] if tones[block] == 0 else (188, 150, 98))
    for _ in range(26):
        x, y = int(rng.integers(3, width - 2)), int(rng.integers(3, height - 3))
        if px[x, y][:3] != INK[:3] and px[x + 1, y][:3] != INK[:3]:
            px[x, y] = solid(SAND[3 if rng.random() < 0.6 else 1])
    return image


def make_corner() -> Image.Image:
    """The border's corner, 22x22: a bronze plate with a round boss."""
    size = 22
    image, px = grid(size, size)
    middle = (size - 1) / 2
    for y in range(size):
        for x in range(size):
            ring = min(x, y, size - 1 - x, size - 1 - y)
            corner = min(x, size - 1 - x) + min(y, size - 1 - y)
            if corner < 2:
                continue
            away = math.hypot(x - middle, y - middle)
            lit = ((x - middle) + (y - middle)) / 9
            if ring == 0 or corner == 2:
                px[x, y] = INK
            elif ring == 1:
                px[x, y] = solid(BRONZE[0] if y == 1 or x == 1 else BRONZE[3])
            elif away <= 5.2:
                px[x, y] = solid(BRONZE[int(np.clip(round(1.5 + lit * 2.6), 0, 4))])
            elif away <= 6.4:
                px[x, y] = INK
            else:
                px[x, y] = solid(BRONZE[2] if y < size // 2 else BRONZE[3])
    return image


def make_torch() -> Image.Image:
    """Four frames of a standing torch, each 20x40."""
    width, height, frames = 20, 40, 4
    image, px = grid(width * frames, height)
    fire = [(255, 250, 214), (255, 222, 96), (255, 158, 42), (232, 84, 28), (150, 34, 28)]
    for frame in range(frames):
        at = frame * width
        phase = frame / frames * math.tau
        for y in range(1, 23):
            up = (22 - y) / 21
            sway = math.sin(phase + up * 3.2) * 2.4 * up
            wide = 6.6 * (1 - up) ** 0.62 * (0.86 + 0.14 * math.sin(phase * 2 + up * 7)) + 0.4
            wide *= min(1, 0.72 + (1 - up) * 0.3) if y < 21 else 0.8
            for x in range(width):
                away = abs(x - 9.5 - sway) / max(wide, 0.1)
                if away > 1:
                    continue
                heat = away * 0.75 + up * 0.55
                px[at + x, y] = solid(fire[int(np.clip(heat * 4.4, 0, 4))])
        # A spark that rises.
        spark = 9 - frame * 2
        px[at + (4 if frame % 2 == 0 else 15), max(1, spark)] = solid(fire[1])
        # The bowl and the shaft.
        for y, half in ((21, 8), (22, 8), (23, 7), (24, 6), (25, 4)):
            for x in range(10 - half, 10 + half):
                edge = x in (10 - half, 9 + half) or y == 25
                px[at + x, y] = INK if edge else solid(BRONZE[0 if y == 21 else 1 if x < 9 else 2 if x < 13 else 3])
        for y in range(26, height):
            for x in range(6, 14):
                edge = x in (6, 13)
                ring = y in (29, 30, 37, 38)
                tone = BRONZE if ring else [SAND[2], SAND[3], SAND[4], SAND[5]]
                px[at + x, y] = INK if edge or y == height - 1 else solid(tone[0 if x < 8 else 1 if x < 11 else 2])
    return image


def make_portcullis() -> Image.Image:
    """The gate's bars, 108x80: flat iron with a rivet on each crossing, and points at the bottom."""
    width, height, step = 108, 80, 12
    image, px = grid(width, height)
    iron = [(150, 156, 176), (98, 104, 126), (64, 68, 88), (40, 42, 58)]

    def bar(x: int, y: int, tone: int) -> None:
        if 0 <= x < width and 0 <= y < height:
            px[x, y] = INK if tone < 0 else solid(iron[tone])

    for y0 in range(8, height - 12, step):
        for x in range(width):
            for d, tone in enumerate((-1, 1, 2, 3, -1)):
                bar(x, y0 + d, tone)
    for x0 in range(4, width, step):
        for y in range(height - 7):
            for d, tone in enumerate((-1, 0, 1, 2, 3, -1)):
                bar(x0 + d - 1, y, tone)
        for d in range(7):
            half = 3 - d // 2
            for x in range(-half, half):
                bar(x0 + 2 + x, height - 7 + d, -1 if x in (-half, half - 1) else 1 if x < 0 else 2)
        for y0 in range(8, height - 12, step):
            bar(x0 + 1, y0 + 1, 0)
            bar(x0 + 2, y0 + 1, 0)
            bar(x0 + 1, y0 + 2, 0)
            bar(x0 + 2, y0 + 2, 3)
    return image


def make_laurel() -> Image.Image:
    """A wreath open at the top, 44x44, pale so any color can tint it."""
    size = 44
    image, px = grid(size, size)
    middle = (size - 1) / 2
    filled = np.zeros((size, size), dtype=np.int32) - 1
    for side in (-1, 1):
        for step in range(9):
            angle = math.radians(84 - step * 17.5)
            for outward in (1, -1):
                radius = 16.2
                cx = middle + side * math.cos(angle) * radius
                cy = middle + math.sin(angle) * radius
                # Each leaf points along the stem, turned out or in.
                turn = angle - math.pi / 2 - outward * 0.62
                dx, dy = side * math.cos(turn), math.sin(turn)
                lx, ly = cx + dx * 3.4, cy + dy * 3.4
                for y in range(size):
                    for x in range(size):
                        along = (x - lx) * dx + (y - ly) * dy
                        across = -(x - lx) * dy + (y - ly) * dx
                        if (along / 4.3) ** 2 + (across / 1.75) ** 2 <= 1:
                            filled[y, x] = 1 if across * side < 0 else 2
                            if along > 2.6:
                                filled[y, x] = 0
    for y in range(size):
        for x in range(size):
            if filled[y, x] >= 0:
                px[x, y] = solid(PALE[(0, 1, 2)[filled[y, x]]])
    for y in range(size):
        for x in range(size):
            if filled[y, x] < 0:
                near = filled[max(0, y - 1) : y + 2, max(0, x - 1) : x + 2]
                if (near >= 0).any():
                    px[x, y] = INK
    return image


def make_large_laurel() -> Image.Image:
    """Two golden branches, 184x150, crossing at the bottom and open above, with room for a crest between them."""
    width, height = 184, 150
    image, px = grid(width, height)
    tone = np.zeros((height, width), dtype=np.int32) - 1
    ys, xs = np.mgrid[0:height, 0:width].astype(float)
    middle, center = (width - 1) / 2, 62.0

    def leaf(x: float, y: float, dx: float, dy: float, length: float, wide: float, dark: int) -> None:
        # Pointed at both ends, lit on the half that faces up, with a dark rib and a dark rim under it.
        along = ((xs - x) * dx + (ys - y) * dy) / length
        across = -(xs - x) * dy + (ys - y) * dx
        half = wide * np.sin(np.pi * np.clip(along, 0, 1) ** 0.8)
        inside = (along > 0) & (along < 1) & (np.abs(across) <= half)
        rim = (along > -0.06) & (along < 1.06) & (np.abs(across) <= half + 1.3) & ~inside
        up = across * (1 if dx < 0 else -1) > 0
        tone[rim] = 9
        tone[inside & up] = dark
        tone[inside & ~up] = dark + 1
        tone[inside & up & (np.abs(across) > half * 0.55) & (along > 0.25)] = max(0, dark - 1)
        tone[inside & (np.abs(across) < 0.6) & (along < 0.8)] = dark + 2

    steps = 12
    for side in (-1, 1):
        for step in range(steps):
            share = step / (steps - 1)
            # From the foot of the wreath up to a little over its middle, the leaves getting smaller.
            angle = math.radians(84 - share * 116)
            reach = 72 + 4 * math.sin(share * math.pi)
            x, y = middle + side * math.cos(angle) * reach, center + math.sin(angle) * reach
            for outward, dark in ((-1, 2), (1, 1)):
                turn = angle - math.pi / 2 + outward * (0.62 - share * 0.16)
                size = 1 - share * 0.28
                leaf(x, y, side * math.cos(turn), math.sin(turn), 25 * size, 5.4 * size, dark)
        # The last one ends the branch.
        angle = math.radians(84 - 122)
        leaf(
            middle + side * math.cos(angle) * 72,
            center + math.sin(angle) * 72,
            side * math.cos(angle - math.pi / 2),
            math.sin(angle - math.pi / 2),
            19,
            4.0,
            1,
        )
    tones = [*BRONZE]
    for y in range(height):
        for x in range(width):
            if tone[y, x] == 9:
                px[x, y] = INK
            elif tone[y, x] >= 0:
                px[x, y] = solid(tones[min(tone[y, x], len(tones) - 1)])
    return image


def make_awning(first: list[tuple[int, int, int]], second: list[tuple[int, int, int]]) -> Image.Image:
    """Two stripes of a stall's cloth, 28x22, to tile: a rolled top, the slope and round scallops."""
    width, height, stripe = 28, 22, 14
    image, px = grid(width, height)
    for x in range(width):
        tones = first if x < stripe else second
        inside = x % stripe
        for y in range(height):
            if y >= 14:
                away = math.hypot(inside - (stripe - 1) / 2, (y - 14) * 0.98)
                if away > 7.2:
                    continue
                if away > 6.1:
                    px[x, y] = INK
                    continue
            if y == 0 or y == 4:
                px[x, y] = INK
            elif y < 4:
                px[x, y] = solid(BRONZE[(1, 0, 2, 3)[y]])
            else:
                tone = 0 if y in (5, 6) else 1 if y < 13 else 2
                if inside in (0, stripe - 1):
                    tone = min(tone + 1, 3)
                px[x, y] = solid(tones[tone])
    return image


SHIELD = (
    "....................",
    "..oooooooooooooooo..",
    "..osssssssssssssdo..",
    "..osLLLLLLMMMMMMdo..",
    "..osLLLLLLMMMMMMdo..",
    "..osLLLLLLMMMMMMdo..",
    "..osLLLLLLMMMMMMdo..",
    "..osLLLLLLMMMMMMdo..",
    "..osLLLLLLMMMMMMdo..",
    "..osLLLLLLMMMMMMdo..",
    "..odLLLLLLMMMMMMdo..",
    "...osLLLLLMMMMMdo...",
    "...odLLLLLMMMMMdo...",
    "....osLLLLMMMMdo....",
    "....odLLLLMMMMdo....",
    ".....osLLLMMMdo.....",
    "......osLLMMdo......",
    ".......osLMdo.......",
    "........osdo........",
    ".........oo.........",
)


def make_shield(light: tuple[int, int, int], dark: tuple[int, int, int], broken: bool) -> Image.Image:
    """The LOG's endings, 20x20: a shield with a check, or one split in two."""
    size = 20
    image, px = grid(size, size)
    tones = {"o": INK, "s": solid(MARBLE[0]), "d": solid(MARBLE[3]), "L": solid(light), "M": solid(dark)}
    crack = {2: 10, 3: 9, 4: 9, 5: 10, 6: 11, 7: 10, 8: 9, 9: 8, 10: 9, 11: 10, 12: 11, 13: 10, 14: 9, 15: 9, 16: 10, 17: 9, 18: 10}
    for y, line in enumerate(SHIELD):
        for x, letter in enumerate(line):
            if letter == ".":
                continue
            if not broken:
                px[x, y] = tones[letter]
                continue
            # The halves lean apart along the crack.
            split = crack.get(y, 10)
            if x == split and y > 0:
                continue
            shift = -1 if x < split else 1
            to = x + shift
            if 0 <= to < size:
                px[to, y] = INK if abs(x - split) == 1 else tones[letter]
    if not broken:
        for x, y in ((6, 9), (7, 10), (8, 11), (9, 10), (10, 9), (11, 8), (12, 7), (13, 6)):
            for dy in range(2):
                px[x, y + dy] = solid(MARBLE[0])
            px[x, y + 2] = INK
    return image


def drawn() -> dict[str, Image.Image]:
    made = dict(make_banner())
    stone = [SAND[0], SAND[1], SAND[2], SAND[3], SAND[4]]
    made["frame_stone"] = enlarge(make_frame(stone, BRONZE, BRONZE[3]))
    made["frame_gold"] = enlarge(make_frame(BRONZE, [(255, 214, 200), (240, 74, 84), (190, 28, 50), (120, 12, 34)], BRONZE[1]))
    made["frame_pale"] = enlarge(make_frame(PALE, PALE, PALE[2]))
    made["pillar"] = enlarge(make_pillar())
    made["title"] = enlarge(make_title())
    made["edge"] = enlarge(make_edge())
    made["corner"] = enlarge(make_corner())
    made["btn_stone"] = enlarge(
        make_arcade_button(
            solid((226, 206, 182)),
            solid((156, 134, 118)),
            solid((120, 100, 92)),
            solid((88, 72, 70)),
            solid((62, 50, 52)),
            solid((40, 32, 36)),
        )
    )
    made["torch"] = enlarge(make_torch())
    made["portcullis"] = enlarge(make_portcullis())
    made["laurel"] = enlarge(make_laurel())
    made["laurel_large"] = enlarge(make_large_laurel())
    cream = [(255, 246, 222), (240, 222, 186), (206, 182, 144), (160, 134, 104)]
    made["awning_red"] = enlarge(make_awning([(244, 86, 88), (210, 40, 54), (158, 22, 42), (112, 14, 32)], cream))
    made["awning_violet"] = enlarge(
        make_awning(
            [(190, 112, 255), (140, 58, 220), (98, 34, 164), (64, 20, 112)],
            [(255, 240, 168), (250, 204, 78), (210, 150, 44), (150, 98, 30)],
        )
    )
    made["shield_held"] = enlarge(make_shield((72, 214, 126), (34, 156, 92), False))
    made["shield_broken"] = enlarge(make_shield((240, 84, 92), (170, 34, 54), True))
    return made


def preview(made: dict[str, Image.Image]) -> None:
    width, x, y, row = 1500, 10, 10, 0
    places = []
    for name, image in made.items():
        if x + image.width + 10 > width:
            x, y, row = 10, y + row + 26, 0
        places.append((name, image, x, y))
        x += image.width + 14
        row = max(row, image.height)
    sheet = Image.new("RGBA", (width, y + row + 30), (52, 60, 92, 255))
    draw = ImageDraw.Draw(sheet)
    for name, image, x, y in places:
        sheet.alpha_composite(image.convert("RGBA"), (x, y))
        draw.text((x, y + image.height + 2), name, fill=(255, 255, 255, 255))
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)
    sheet.convert("RGB").save(PREVIEW_PATH)


def main() -> None:
    made = {**cut_ranks(), **cut_gate(), **cut_props(), **drawn()}
    for name, image in made.items():
        image.save(OUT_DIR / f"{name}.png")
    preview(made)
    print(f"{len(made)} pictures -> {OUT_DIR}, preview {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
