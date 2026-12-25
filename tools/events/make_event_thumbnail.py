"""Makes the DOOMSDAY EVENT thumbnails for Roblox's "Create Event or Update" form, starring the Emperor God.

Roblox's docs (read 2026-12-25): 16:9, ideally 1920x1080, .jpg/.gif/.png/.tga/.bmp, under 3 MB, nothing
essential along the bottom edge (the player count can cover it), and the picture has to be true to the game.
https://create.roblox.com/docs/production/publishing/thumbnails
https://create.roblox.com/docs/production/promotion/experience-events

Everything on them is the game's own art, scaled by whole numbers with nearest-neighbor; only the light, the
sparks and the letters are made here. It reads the art and writes only to `thumbnail/`.

    python tools/events/make_event_thumbnail.py              all three
    python tools/events/make_event_thumbnail.py throne       one of them: throne, storm or mask
"""

from __future__ import annotations

import colorsys
import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "src" / "assets" / "Limited_Events"
CUT = ROOT / "build" / "sprites"
OUT = ART / "thumbnail"

W, H = 1920, 1080
MAX_BYTES = 3_000_000

GOLD = (255, 176, 48)
AMBER = (255, 122, 16)
CREAM = (255, 230, 168)
WHITE = (255, 255, 255)
NIGHT = (10, 7, 14)


# ---------------------------------------------------------------- sprites


def crisp(rgb: np.ndarray, passes: int = 1, least: float = 34) -> np.ndarray:
    """Snaps the soft pixels between two colors to the nearer one, so the sheet scales up with hard edges."""
    for _ in range(passes):
        light = rgb @ np.array([0.299, 0.587, 0.114])
        near = np.lib.stride_tricks.sliding_window_view(np.pad(light, 1, mode="edge"), (3, 3))
        near = near.reshape(*light.shape, 9)
        top, low = near.max(-1), near.min(-1)
        pick = np.where(light > (top + low) / 2, near.argmax(-1), near.argmin(-1))
        rows, cols = np.indices(light.shape)
        rows = np.clip(rows + pick // 3 - 1, 0, light.shape[0] - 1)
        cols = np.clip(cols + pick % 3 - 1, 0, light.shape[1] - 1)
        rgb = np.where((top - low > least)[..., None], rgb[rows, cols], rgb)
    return rgb


def shifted(mask: np.ndarray, dx: int, dy: int) -> np.ndarray:
    """The mask moved by (dx, dy), empty where it came from."""
    out = np.zeros_like(mask)
    h, w = mask.shape
    out[max(dy, 0) : h + min(dy, 0), max(dx, 0) : w + min(dx, 0)] = mask[
        max(-dy, 0) : h + min(-dy, 0), max(-dx, 0) : w + min(-dx, 0)
    ]
    return out


def grow(mask: np.ndarray, by: int) -> np.ndarray:
    for _ in range(by):
        mask = mask | shifted(mask, 1, 0) | shifted(mask, -1, 0) | shifted(mask, 0, 1) | shifted(mask, 0, -1)
    return mask


def filled(mask: np.ndarray) -> np.ndarray:
    """The mask with its holes closed (the insides of the D and the O)."""
    outside = np.zeros_like(np.pad(mask, 1))
    outside[0, :] = outside[-1, :] = outside[:, 0] = outside[:, -1] = True
    room = ~np.pad(mask, 1)
    while True:
        more = grow(outside, 1) & room | outside
        if (more == outside).all():
            return ~outside[1:-1, 1:-1]
        outside = more


def shrink(mask: np.ndarray, by: int) -> np.ndarray:
    return ~grow(~np.pad(mask, by), by)[by:-by, by:-by]


def biggest(mask: np.ndarray, least: int) -> np.ndarray:
    """Only the parts of the mask with at least `least` pixels."""
    seen = np.zeros_like(mask)
    keep = np.zeros_like(mask)
    h, w = mask.shape
    for y, x in zip(*np.nonzero(mask)):
        if seen[y, x]:
            continue
        seen[y, x] = True
        part, queue = [(y, x)], deque([(y, x)])
        while queue:
            cy, cx = queue.popleft()
            for ny in range(max(cy - 1, 0), min(cy + 2, h)):
                for nx in range(max(cx - 1, 0), min(cx + 2, w)):
                    if mask[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        part.append((ny, nx))
                        queue.append((ny, nx))
        if len(part) >= least:
            ys, xs = zip(*part)
            keep[ys, xs] = True
    return keep


class Sprite:
    def __init__(self, rgb: np.ndarray, mask: np.ndarray):
        self.rgb, self.mask = rgb.astype(float), mask

    def flip(self) -> "Sprite":
        return Sprite(self.rgb[:, ::-1], self.mask[:, ::-1])

    def turn(self, quarters: int) -> "Sprite":
        return Sprite(np.rot90(self.rgb, quarters), np.rot90(self.mask, quarters))

    def pad(self, by: int) -> "Sprite":
        return Sprite(np.pad(self.rgb, ((by, by), (by, by), (0, 0))), np.pad(self.mask, by))


def emperor(box: tuple[int, int, int, int], least: int = 400) -> Sprite:
    """A pose cut from his sheet: crisp, without its loose sparkles and without the pale fringe."""
    art = np.asarray(Image.open(ART / "emperor_god.webp").convert("RGBA").crop(box)).astype(float)
    mask = biggest(art[..., 3] >= 128, least)
    rgb = crisp(art[..., :3])
    return Sprite(rgb, without_fringe(rgb, mask))


def without_fringe(rgb: np.ndarray, mask: np.ndarray) -> np.ndarray:
    """The mask without the pale pixels outside a black outline."""
    light = rgb @ np.array([0.299, 0.587, 0.114])
    for _ in range(3):
        mask = mask & (shrink(mask, 1) | (light <= 60))
    return mask


def true_pixels(name: str, box, first: tuple[float, float], size: tuple[float, float]) -> Sprite:
    """Art drawn in big pixels, read back one pixel a square: `first` is where a square ends, `size` its size."""
    art = np.asarray(Image.open(ART / name).convert("RGBA").crop(box)).astype(float)
    (x0, y0), (w, h) = first, size
    cols, rows = np.arange(x0 - w, art.shape[1], w), np.arange(y0 - h, art.shape[0], h)
    out = np.zeros((len(rows), len(cols), 4))
    for j, y in enumerate(rows):
        for i, x in enumerate(cols):
            top, left = max(round(y + h / 4), 0), max(round(x + w / 4), 0)
            spot = art[top : max(round(y + h * 3 / 4), 0), left : max(round(x + w * 3 / 4), 0)].reshape(-1, 4)
            if len(spot) and np.median(spot[:, 3]) >= 128:
                out[j, i] = np.median(spot, 0)
    return Sprite(out[..., :3], out[..., 3] >= 128)


def piece(name: str, outlined: bool = False) -> Sprite:
    art = np.asarray(Image.open(CUT / f"EmperorGod{name}.png").convert("RGBA")).astype(float)
    rgb, mask = crisp(art[..., :3]), art[..., 3] >= 128
    return Sprite(rgb, without_fringe(rgb, mask) if outlined else mask)


def light_up(
    body: Sprite, sides: list[tuple[int, int, float]], color=GOLD, outline: int = 4, shade=None, steps=((1.0, 1.0), (1.8, 0.45))
) -> Sprite:
    """Darkens the body by `shade` (its rows from 0 to 1 -> brightness), then lays light along its edges:
    each side is the way the light comes from (dx, dy) and how strong it is. The black outline stays."""
    rgb = body.rgb.copy()
    h = rgb.shape[0]
    if shade is not None:
        rows = np.array([shade(y / h) for y in range(h)])[:, None, None]
        rgb = rgb * rows * (1 - (1 - rows) * np.array([0.05, 0.12, 0.0]))
    inside = shrink(body.mask, outline)
    skip = (rgb.sum(-1) < 90) | (rgb[..., 0] - rgb[..., 2] > 80)
    for dx, dy, strength in sides:
        for step, part in steps:
            edge = inside & ~shifted(inside, round(-dx * step), round(-dy * step))
            amount = (edge & ~skip)[..., None] * strength * part
            lit = np.array(color) * (0.62 + 0.5 * rgb.max(-1, keepdims=True) / 255)
            rgb = rgb * (1 - amount) + lit * amount
    return Sprite(np.clip(rgb, 0, 255), body.mask)


# ---------------------------------------------------------------- canvas


def box(line: np.ndarray, radius: int, axis: int) -> np.ndarray:
    """The average of 2 * radius + 1 neighbors along an axis, with black outside the picture."""
    room = [(0, 0)] * line.ndim
    room[axis] = (radius + 1, radius)
    total = np.pad(line, room).cumsum(axis)
    n, wide = line.shape[axis], 2 * radius + 1
    return (np.take(total, range(wide, n + wide), axis) - np.take(total, range(n), axis)) / wide


def blur(layer: np.ndarray, radius: float) -> np.ndarray:
    """A soft copy of a float picture (H, W, 3), worked out small because it is soft anyway."""
    small = 4 if radius >= 12 else 2
    soft = layer.reshape(H // small, small, W // small, small, -1).mean((1, 3))
    for _ in range(3):
        for axis in (0, 1):
            soft = box(soft, max(1, round(radius / small)), axis)
    bands = [Image.fromarray(soft[..., c].astype(np.float32)) for c in range(soft.shape[-1])]
    return np.clip(np.stack([np.asarray(b.resize((W, H), Image.Resampling.BICUBIC)) for b in bands], -1), 0, None)


class Canvas:
    def __init__(self, rgb: np.ndarray):
        self.rgb = rgb.astype(float)

    def screen(self, light: np.ndarray, strength: float = 1.0) -> None:
        """Adds light without burning out."""
        light = np.clip(light * strength, 0, 255)
        self.rgb = 255 - (255 - np.clip(self.rgb, 0, 255)) * (255 - light) / 255

    def tint(self, color, amount: np.ndarray | float) -> None:
        amount = np.asarray(amount, dtype=float)
        amount = amount[..., None] if amount.ndim == 2 else amount
        self.rgb = self.rgb * (1 - amount) + np.array(color, dtype=float) * amount

    def layer(self, sprite: Sprite, x: int, y: int, scale: int | tuple[int, int]) -> tuple[np.ndarray, np.ndarray]:
        """The sprite on an empty canvas with its top left corner at (x, y): its colors and its mask."""
        rgb = np.zeros((H, W, 3))
        mask = np.zeros((H, W), bool)
        across, down = scale if isinstance(scale, tuple) else (scale, scale)
        big = sprite.rgb.repeat(down, 0).repeat(across, 1)
        cover = sprite.mask.repeat(down, 0).repeat(across, 1)
        x0, y0 = max(x, 0), max(y, 0)
        x1, y1 = min(x + big.shape[1], W), min(y + big.shape[0], H)
        if x0 < x1 and y0 < y1:
            cut = np.s_[y0 - y : y1 - y, x0 - x : x1 - x]
            mask[y0:y1, x0:x1] = cover[cut]
            rgb[y0:y1, x0:x1] = big[cut] * cover[cut][..., None]
        return rgb, mask

    def put(self, sprite: Sprite, x: int, y: int, scale: int | tuple[int, int], alpha: float = 1.0) -> np.ndarray:
        rgb, mask = self.layer(sprite, x, y, scale)
        self.rgb = np.where(mask[..., None], self.rgb * (1 - alpha) + rgb * alpha, self.rgb)
        return mask

    def blaze(self, sprite: Sprite, x: int, y: int, scale: int, glow=((14, 0.9), (60, 0.8)), body=1.0) -> None:
        """An effect made of light: its glow, then itself without its black outline."""
        rgb, _ = self.layer(sprite, x, y, scale)
        gold = np.clip((rgb[..., 0] - rgb[..., 2]) / 160, 0, 1)[..., None]
        rgb = rgb * (1 - gold * (1 - np.array([1.0, 0.86, 0.45])))
        for radius, strength in glow:
            self.screen(blur(rgb, radius), strength)
        self.screen(rgb, body)

    def halo(self, mask: np.ndarray, color, radius: float, strength: float) -> None:
        self.screen(blur(mask[..., None] * np.array(color, dtype=float), radius), strength)

    def shadow(self, mask: np.ndarray, radius: float, strength: float, dy: int = 0) -> None:
        soft = blur(np.repeat(shifted(mask, 0, dy)[..., None], 3, -1) * 1.0, radius)[..., 0]
        self.tint((0, 0, 0), np.clip(soft * strength, 0, 1))


def backdrop(left: int, top: int, width: int, scale: int, bright: float, soft: float = 0) -> Canvas:
    """His arena, `width` map pixels wide from (left, top), in square pixels of `scale`."""
    small = (W // scale, H // scale)
    art = Image.open(ART / "emperor_god_map.png").convert("RGB")
    art = art.crop((left, top, left + width, top + width * H // W)).resize(small, Image.Resampling.LANCZOS)
    rgb = np.asarray(art).astype(float).repeat(scale, 0).repeat(scale, 1)
    if soft:
        rgb = blur(rgb, soft)
    shining = np.clip((rgb.min(-1) - 165) / 40, 0, 1) * (rgb[..., 0] > rgb[..., 2] + 8)
    gold = np.maximum(np.clip((rgb[..., 0] - rgb[..., 2] - 40) / 90, 0, 1), shining)[..., None]
    stone = rgb * bright * np.array([0.8, 0.8, 1.22])
    return Canvas(stone * (1 - gold) + np.clip(rgb * 1.05, 0, 255) * gold * max(bright, 0.75))


def radial(cx: float, cy: float, rx: float, ry: float) -> np.ndarray:
    """0 in the middle, 1 at the edge of the ellipse, more outside it."""
    y, x = np.mgrid[0:H, 0:W]
    return np.hypot((x - cx) / rx, (y - cy) / ry)


def rays(cx: int, cy: int, count: int, reach: float, seed: int, block: int = 4) -> np.ndarray:
    """Beams of light out of (cx, cy), in blocks like the rest of the picture."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0 : H // block, 0 : W // block] * block + block / 2
    angle = (np.arctan2(y - cy, x - cx) / (2 * np.pi)) % 1
    far = np.hypot(x - cx, y - cy) / reach
    out = np.zeros_like(far)
    for i in range(count):
        middle = (i + rng.uniform(-0.3, 0.3)) / count
        wide = rng.uniform(0.18, 0.42) / count
        off = np.abs((angle - middle + 0.5) % 1 - 0.5)
        out = np.maximum(out, (off < wide) * rng.uniform(0.45, 1.0))
    out = out * np.clip(1 - far, 0, 1) ** 1.3
    return out.repeat(block, 0).repeat(block, 1)


def sparks(canvas: Canvas, count: int, seed: int, sizes: tuple[int, ...], where, glow: float = 1.2) -> None:
    """Square embers; `where(rng)` says where each goes."""
    rng = np.random.default_rng(seed)
    layer = np.zeros((H, W, 3))
    colors = np.array([CREAM, GOLD, GOLD, AMBER, AMBER, (255, 96, 20)], dtype=float)
    for _ in range(count):
        x, y = where(rng)
        size = int(rng.choice(sizes))
        x, y = int(x) // 4 * 4, int(y) // 4 * 4
        if not (0 <= x < W - size * 3 and 0 <= y < H - size * 3):
            continue
        color = colors[rng.integers(len(colors))] * rng.uniform(0.6, 1)
        layer[y : y + size, x : x + size] = color
        if size >= 8 and rng.random() < 0.6:
            layer[y - size // 2 : y, x + size // 4 : x + size // 4 + size // 2] = color * 0.7
    canvas.screen(blur(layer, 9), glow * 2)
    canvas.screen(layer)


def bokeh(canvas: Canvas, spots: list[tuple[int, int, int]], strength: float = 0.5) -> None:
    """Big embers close to the camera, out of focus."""
    layer = np.zeros((H, W, 3))
    for x, y, size in spots:
        far = np.abs(np.arange(-size, size)[:, None]) + np.abs(np.arange(-size, size)[None])
        y0, y1, x0, x1 = max(y - size, 0), min(y + size, H), max(x - size, 0), min(x + size, W)
        cut = (far < size)[y0 - y + size : y1 - y + size, x0 - x + size : x1 - x + size]
        layer[y0:y1, x0:x1][cut] = AMBER
    canvas.screen(blur(layer, 12), strength)


# ---------------------------------------------------------------- letters

# Heavy letters, 14 rows each; the rows after `|` are the ones that repeat when a letter has to be taller.
LETTERS = {
    "D": "########... ##########. ####..##### ####...#### ####...#### ####...#### |####...#### ####...####"
    " ####...#### ####...#### ####...#### ####..##### ##########. ########...",
    "O": "..#######.. .#########. #####.##### ####...#### ####...#### ####...#### |####...#### ####...####"
    " ####...#### ####...#### ####...#### #####.##### .#########. ..#######..",
    "M": "####.......#### #####.....##### ######...###### #######.####### ############### ####.#####.####"
    " ####..###..#### ####...#...#### |####.......#### ####.......#### ####.......#### ####.......####"
    " ####.......#### ####.......####",
    "S": "..######### .########## #####..#### ####....### |####....... ######..... ##########. .##########"
    " .....###### |.......#### ###....#### ####..##### ##########. #########..",
    "A": "....###.... ...#####... ...#####... ..#######.. ..###.###.. .####.####. .####.####. .###...###."
    " |####...#### ########### ########### ####...#### ####...#### ####...####",
    "Y": "####...#### ####...#### ####...#### ####...#### .####.####. .#########. ..#######.. ..#######.."
    " ...#####... |...#####... ...#####... ...#####... ...#####... ...#####...",
    "E": "########### ########### ####....### ####.....## ####....... |########... ########... ########..."
    " ####....... ####....... ####.....## ####....### ########### ###########",
    "V": "####...#### ####...#### ####...#### ####...#### |####...#### ####...#### .###...###. .####.####."
    " .####.####. ..###.###.. ..#######.. ...#####... ...#####... ....###....",
    "N": "####....#### #####...#### ######..#### ######..#### #######.#### #######.#### ############"
    " |############ ####.####### ####.####### ####..###### ####..###### ####...##### ####....####",
    "T": "############ ############ ##..####..## #...####...# ....####.... |....####.... ....####...."
    " ....####.... ....####.... ....####.... ....####.... ....####.... ....####.... ....####....",
    "L": "####...... ####...... ####...... ####...... |####...... ####...... ####...... ####......"
    " ####...... ####...... ####.....# ####....## ########## ##########",
    "I": "#### #### #### #### |#### #### #### #### #### #### #### #### #### ####",
}


def letter(char: str, tall: int) -> np.ndarray:
    lines = LETTERS[char].split()
    marked = [i for i, line in enumerate(lines) if line.startswith("|")]
    rows: list[str] = []
    for i, line in enumerate(lines):
        extra = (tall - 14 + len(marked) - 1 - marked.index(i)) // len(marked) if i in marked else 0
        rows += [line.lstrip("|")] * (1 + extra)
    return np.array([[c == "#" for c in row] for row in rows])


def word(text: str, talls: list[int] | None = None, gap: int = 1, space: int = 7) -> np.ndarray:
    """The word in cells: 0 for none, else 1 + the number of its letter."""
    talls = talls or [14] * len(text)
    parts, x = [], 0
    for i, char in enumerate(text):
        if char == " ":
            x += space
            continue
        shape = letter(char, talls[i])
        parts.append((x, max(talls) - talls[i], i, shape))
        x += shape.shape[1] + gap
    grid = np.zeros((max(talls), x - gap), int)
    for x0, y0, i, shape in parts:
        grid[y0 : y0 + shape.shape[0], x0 : x0 + shape.shape[1]][shape] = i + 1
    return grid


def ramp(stops: list[tuple[float, tuple[int, int, int]]], at: np.ndarray) -> np.ndarray:
    where = [s[0] for s in stops]
    return np.stack([np.interp(at, where, [s[1][c] for s in stops]) for c in range(3)], -1)


FIRE = [
    (0.0, (255, 255, 255)),
    (0.22, (255, 248, 206)),
    (0.42, (255, 220, 98)),
    (0.62, (255, 184, 40)),
    (0.82, (244, 134, 18)),
    (1.0, (206, 78, 10)),
]
IVORY = [(0.0, (255, 255, 255)), (0.5, (250, 244, 232)), (0.78, (222, 212, 216)), (1.0, (176, 166, 184))]


def rainbow(along: np.ndarray, phase: float) -> np.ndarray:
    """The game's LIMITED colors (Client/UI/Rainbow.luau)."""
    flat = [
        colorsys.hsv_to_rgb((a * 0.8 - phase) % 1, 0.64, 1) for a in np.asarray(along, dtype=float).ravel()
    ]
    return np.array(flat).reshape(*np.shape(along), 3) * 255


def lettering(
    canvas: Canvas,
    grid: np.ndarray,
    x: int,
    y: int,
    cell: int,
    paint,
    depth: int = 2,
    outline: float = 1.0,
    stroke=None,
    glow=(GOLD, 40, 0.9),
    side=((120, 50, 8), (52, 18, 8)),
) -> None:
    """Block letters at (x, y): glow, dark outline, sides going down, then the face with lit and dark edges.
    `paint(u, v)` colors the face; u and v run from 0 to 1 over the word's width and height."""
    fine = 2  # half cells, for edges thinner than a cell
    unit = cell // fine
    rim = round(outline * fine)
    room = rim + 3
    face = np.pad((grid > 0).repeat(fine, 0).repeat(fine, 1), ((room, room + depth * fine), (room, room)))
    h, w = face.shape
    block = face.copy()
    for step in range(1, depth * fine + 1):
        block |= shifted(face, 0, step)
    square = block.copy()
    for dx in range(-rim, rim + 1):
        for dy in range(-rim, rim + 1):
            if abs(dx) + abs(dy) <= rim * 1.5:
                square |= shifted(block, dx, dy)
    square = filled(square)

    v, u = np.mgrid[0:h, 0:w].astype(float)
    u = np.clip((u - room) // fine / max(grid.shape[1] - 1, 1), 0, 1)
    v = np.clip((v - room) // fine / max(grid.shape[0] - 1, 1), 0, 1)
    rgb = np.zeros((h, w, 3)) + np.array(NIGHT) * 0.6
    down = np.zeros((h, w))
    for step in range(depth * fine, 0, -1):
        down[shifted(face, 0, step)] = step / (depth * fine)
    sides = np.array(side[0]) * (1 - down[..., None]) + np.array(side[1]) * down[..., None]
    rgb = np.where((block & ~face)[..., None], sides, rgb)
    color = paint(u, v)
    lit = face & (~shifted(face, 0, 1) | ~shifted(face, 1, 0))
    low = face & (~shifted(face, 0, -1) | ~shifted(face, -1, 0)) & ~lit
    color = np.where(lit[..., None], color + (255 - color) * 0.72, color)
    color = np.where(low[..., None], color * np.array([0.8, 0.66, 0.6]), color)
    rgb = np.where(face[..., None], color, rgb)

    left, top = x - room * unit, y - room * unit
    whole = Sprite(rgb, square)
    _, mask = canvas.layer(whole, left, top, unit)
    canvas.shadow(mask, 34, 0.85, dy=10)
    if glow:
        canvas.halo(mask, *glow)
    if stroke:
        edge = Sprite(np.zeros((h + 4, w + 4, 3)) + np.array(stroke, dtype=float), grow(np.pad(square, 2), 1))
        canvas.put(edge, left - 2 * unit, top - 2 * unit, unit)
    canvas.put(whole, left, top, unit)


def fire(u: np.ndarray, v: np.ndarray) -> np.ndarray:
    return ramp(FIRE, v)


def ivory(u: np.ndarray, v: np.ndarray) -> np.ndarray:
    return ramp(IVORY, v)


def limited_then_ivory(split: float, phase: float = 0.0):
    """LIMITED in the game's rainbow, the rest of the line in ivory."""

    def paint(u: np.ndarray, v: np.ndarray) -> np.ndarray:
        colors = rainbow(np.clip(u / split, 0, 1), phase)
        colors = colors + (255 - colors) * np.clip(0.55 - v, 0, 1)[..., None]
        return np.where((u < split)[..., None], colors, ivory(u, v))

    return paint


def limited_line(canvas: Canvas, x: int, y: int, cell: int, tall: int = 14) -> None:
    grid = word("LIMITED EVENT", [tall] * 13)
    split = (word("LIMITED").shape[1] + 3) / grid.shape[1]
    lettering(canvas, grid, x, y, cell, limited_then_ivory(split), depth=1, glow=(AMBER, 26, 0.5))


def width(text: str, cell: int, **how) -> int:
    return word(text, **how).shape[1] * cell


# The outer letters stand taller than the middle ones, like a gate, and leave him the room between them.
DOOMSDAY = [19, 17, 15, 14, 14, 15, 17, 19]


# ---------------------------------------------------------------- the three pictures


def finish(canvas: Canvas, dark: float = 0.8, middle=(960, 470), size=(1250, 800)) -> None:
    far = np.clip((radial(*middle, *size) - 0.62) / 0.75, 0, 1) ** 1.4
    canvas.tint(NIGHT, far * dark)


def fade_down(canvas: Canvas, start: int, reach: int, most: float) -> None:
    """Darker toward the bottom, for the title to stand on."""
    canvas.tint(NIGHT, np.clip((np.mgrid[0:H, 0:W][0] - start) / reach, 0, most))


def light(canvas: Canvas, cx: int, cy: int, rx: int, ry: int, color, strength: float, fall: float = 1.6) -> None:
    canvas.screen(np.clip(1 - radial(cx, cy, rx, ry), 0, 1)[..., None] ** fall * np.array(color), strength)


def eyes(canvas: Canvas, spots: list[tuple[int, int, float]], size: float = 1.0) -> None:
    for x, y, strength in spots:
        light(canvas, x, y, round(130 * size), round(30 * size), GOLD, strength, 2)
        light(canvas, x, y, round(60 * size), round(44 * size), GOLD, strength, 1.4)
        light(canvas, x, y, round(24 * size), round(16 * size), WHITE, strength, 1)


ULTIMATE = (686, 46, 962, 284)
SOFT = ((12, 0.45), (54, 0.5))


def throne() -> Canvas:
    """He fills the middle, the storm and his seal behind his head, the title across his cape."""
    c = backdrop(232, 0, 880, 4, 0.55)
    head = (930, 330)
    c.tint(NIGHT, np.clip(1.3 - radial(*head, 700, 600), 0, 0.6))
    fade_down(c, 430, 500, 0.75)
    c.screen(rays(*head, 26, 1150, 7)[..., None] * np.array(GOLD), 0.22)
    light(c, *head, 760, 560, AMBER, 0.6)
    ring = piece("UltSkyRune", outlined=True)
    ring.mask[:, :128] = ring.mask[:, 626:] = False  # the spears at its sides would cross the lightning
    c.blaze(ring, head[0] - 741, head[1] - 684, 2, glow=((10, 0.5), (46, 0.7)))
    c.blaze(piece("UltBoltB").turn(3).flip(), -150, -190, 3, glow=SOFT)
    c.blaze(piece("UltBoltA").turn(3).flip(), 1560, 40, 3, glow=SOFT)

    burst = (1548, 186)
    light(c, *burst, 480, 480, AMBER, 1.0, 1.7)
    c.blaze(piece("UltSparkle"), burst[0] - 252, burst[1] - 216, 4, glow=((12, 0.8), (60, 1.0)))
    light(c, *burst, 200, 200, CREAM, 0.7, 1.4)

    body = light_up(
        emperor(ULTIMATE),
        [(-4, -2, 0.85), (4, -2, 0.85), (0, -3, 0.6)],
        shade=lambda v: float(np.interp(v, [0, 0.42, 0.75, 1], [1.0, 0.95, 0.5, 0.3])),
    )
    x, y = 236, 6
    _, area = c.layer(body, x, y, 5)
    c.shadow(area, 22, 0.8)
    c.halo(area, GOLD, 16, 0.6)
    c.put(body, x, y, 5)
    eyes(c, [(x + 5 * 142, y + 5 * 46, 1.0), (x + 5 * 159, y + 5 * 47, 0.55)])

    fade_down(c, 560, 420, 0.75)
    sparks(c, 230, 3, (4, 4, 8, 8, 12), lambda r: (r.uniform(0, W), H - r.gamma(2.2, 190)))
    finish(c)
    title = word("DOOMSDAY", DOOMSDAY)
    lettering(c, title, (W - title.shape[1] * 16) // 2, 816 - 19 * 16, 16, fire, stroke=(255, 190, 60))
    limited_line(c, (W - width("LIMITED EVENT", 8)) // 2, 876, 8)
    bokeh(c, [(90, 900, 46), (1830, 760, 58), (1700, 1010, 34), (250, 1040, 30), (60, 420, 26)])
    return c


def storm() -> Canvas:
    """The whole of him on his seal at the right, calling the storm down; the title stacked at the left."""
    c = backdrop(0, 30, 940, 4, 0.62)
    c.tint(NIGHT, np.clip(1.1 - np.mgrid[0:H, 0:W][1] / 1150, 0, 0.68))
    light(c, 1430, 360, 700, 620, AMBER, 0.5)
    c.screen(rays(1430, 330, 22, 1200, 5)[..., None] * np.array(GOLD), 0.18)

    sky = (440, 226)
    light(c, *sky, 700, 420, AMBER, 0.65)
    c.blaze(piece("BossUltSealGrand", outlined=True), sky[0] - 287, sky[1] - 292, 1, glow=((10, 0.6), (50, 0.9)))
    c.blaze(piece("UltBoltA").flip(), 560, 60, 1, glow=SOFT)
    c.blaze(piece("UltBoltB"), 640, 130, 1, glow=SOFT)
    sparks(c, 170, 11, (4, 4, 8, 8, 12), lambda r: (r.uniform(0, W), H - r.gamma(2.4, 200)))

    body = light_up(
        emperor(ULTIMATE).flip(),
        [(-4, -2, 0.9), (4, -1, 0.55), (0, -3, 0.5)],
        shade=lambda v: float(np.interp(v, [0, 0.5, 1], [1.0, 0.92, 0.62])),
    )
    x, y = 866, 66
    body.mask[96:, : (1244 - x) // 4] &= np.arange(96, body.mask.shape[0])[:, None] > (520 - y) // 4  # cape scraps
    _, area = c.layer(body, x, y, 4)
    c.shadow(area, 24, 0.9)
    c.halo(area, GOLD, 16, 0.6)
    c.put(body, x, y, 4)
    palm = (x + 4 * 22, y + 4 * 50)
    light(c, *palm, 240, 240, GOLD, 0.75, 1.8)
    eyes(c, [(x + 4 * (275 - 142), y + 4 * 46, 1.0), (x + 4 * (275 - 159), y + 4 * 47, 0.55)], 0.8)
    sparks(c, 70, 12, (4, 8, 8, 12), lambda r: (r.uniform(0, W), H - r.gamma(1.6, 130)))
    finish(c, middle=(1050, 500))

    title = word("DOOMSDAY", [22] * 8)
    lettering(c, title, 52, 500, 12, fire, stroke=(255, 190, 60))
    limited_line(c, 70, 806, 8)
    bokeh(c, [(1850, 900, 52), (1290, 1040, 36), (60, 90, 30), (1800, 130, 28)])
    return c


def mask() -> Canvas:
    """The Mask of the Emperor God straight on, out of the dark with its eyes burning (the event's own icon)."""
    c = backdrop(232, 0, 880, 4, 0.34)
    c.tint(NIGHT, 0.4)
    face = (960, 370)
    c.screen(rays(*face, 30, 1250, 9)[..., None] * np.array(GOLD), 0.26)
    light(c, *face, 960, 680, AMBER, 0.6)
    c.blaze(piece("BossUltSealGrand", outlined=True), face[0] - 862, face[1] - 876, 3, glow=((10, 0.4), (46, 0.5)), body=0.9)

    helm = light_up(
        true_pixels("emperor_god_gear.png", (694, 118, 1032, 470), (8.0, 10.2), (11.87, 10.78)),
        [(-1, 0, 0.9), (1, 0, 0.9), (0, -1, 0.7)],
        outline=1,
        shade=lambda v: float(np.interp(v, [0, 0.45, 1], [1.0, 0.95, 0.5])),
        steps=((1, 1.0),),
    )
    cell = (30, 27)
    x, y = face[0] - 30 * 28 // 2, -30
    _, area = c.layer(helm, x, y, cell)
    c.shadow(area, 34, 1.0)
    c.halo(area, GOLD, 18, 0.7)
    c.put(helm, x, y, cell)
    fade_down(c, 600, 420, 0.8)
    sparks(c, 240, 21, (4, 4, 8, 8, 12), lambda r: (r.uniform(0, W), H - r.gamma(2.2, 200)))
    finish(c)
    for col, outer in EYES:
        left, top = x + col * cell[0], y + EYE_ROW * cell[1]
        c.rgb[top : top + cell[1], left : left + 2 * cell[0]] = WHITE
        c.rgb[top : top + cell[1], left + outer * cell[0] : left + (outer + 1) * cell[0]] = (255, 206, 84)
        eyes(c, [(left + cell[0], top + cell[1] // 2, 0.9)], 1.7)
    title = word("DOOMSDAY", DOOMSDAY)
    lettering(c, title, (W - title.shape[1] * 16) // 2, 816 - 19 * 16, 16, fire, stroke=(255, 190, 60))
    limited_line(c, (W - width("LIMITED EVENT", 8)) // 2, 876, 8)
    bokeh(c, [(100, 300, 40), (1840, 220, 48), (1760, 1000, 34), (170, 980, 36)])
    return c


# The mask's eyes in its own pixels: the first of two columns and which of them is the outer one; their row.
EYES, EYE_ROW = ((10, 0), (16, 1)), 16


PICTURES = {"throne": throne, "storm": storm, "mask": mask}


def save(canvas: Canvas, name: str) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    img = Image.fromarray(np.clip(canvas.rgb, 0, 255).round().astype(np.uint8))
    assert img.size == (W, H)
    path = OUT / f"doomsday_event_{name}.png"
    img.save(path, optimize=True)
    if path.stat().st_size >= MAX_BYTES:
        path.unlink()
        path = path.with_suffix(".jpg")
        for quality in (96, 94, 92, 90, 86):
            img.save(path, quality=quality, subsampling=0, optimize=True)
            if path.stat().st_size < MAX_BYTES:
                break
    print(f"{path.relative_to(ROOT)}  {img.size[0]}x{img.size[1]}  {path.stat().st_size / 1e6:.2f} MB")


def main() -> None:
    for name in sys.argv[1:] or PICTURES:
        save(PICTURES[name](), name)


if __name__ == "__main__":
    main()
