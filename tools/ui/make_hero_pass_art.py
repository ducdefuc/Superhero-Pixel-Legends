"""Makes the HERO PASS page's own art (docs/HERO_PASS.md, "The look"): Masteros's trophy hall and what stands in it.

    python tools/ui/make_hero_pass_art.py [--keep]

Blender renders the hall, the stands and the dial (render_hero_pass_hall.py, without a window; `--keep` uses the last
renders), and this turns them into pixel art: a small palette, ordered dither, and ink lines where one thing ends and
another begins. The rest is drawn here. Everything goes to src/assets/UI/HeroPass, three screen pixels to one of the art's:

  hall.png           the page's whole background: the window over the dead city, the banners, the trophies, the floor
  stand.png, stand_stone.png, dais.png     a tier's stand, every fifth one's, and the one a figure stands on
  *_glow.png         their lights alone, in white to tint
  dial.png           the frame with six sockets and four studs before each, with its dark middle
  stud.png           one of those studs lit, in white to tint
  flame.png          the fire in the two bowls: 4 frames side by side
  beam.png           the light that goes up from a stand, in white to tint
  road.png           the road under the stands, to tile
  road_lit.png       the same, walked: gamma light, to tile
  badge.png          the dial with all its stones and the pass's hero in it, for the shop's card

After uploading, the ids go in UiIcons.HeroPass (src/ReplicatedStorage/Features/UI/UiIcons.luau), and
build/hero_pass/preview.png shows them together.
"""

from __future__ import annotations

import math
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "src" / "assets" / "UI" / "HeroPass"
RAW = ROOT / "build" / "hero_pass"
BLENDER = Path("C:/Program Files/Blender Foundation/Blender 5.2/blender.exe")
SCALE = 3
INK = np.array([9, 8, 20], dtype=float)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - 0.47
# render_hero_pass_hall.py's dial.
DIAL, SOCKETS, SOCKET = 84, 33, 7.0
STUDS = 4
GREENS = [(6, 40, 20), (14, 104, 34), (48, 190, 44), (150, 246, 80), (236, 255, 190)]


def read(name: str) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """A render's colors, what's there, and its objects' numbers."""
    pixels = np.asarray(Image.open(RAW / f"{name}.png").convert("RGBA")).astype(float)
    ids = np.asarray(Image.open(RAW / f"{name}_ids.png").convert("RGBA")).astype(int)
    solid = ids[..., 3] >= 128
    # Each channel is one of eight steps.
    ids = np.round(ids / 255 * 7).astype(int)
    return pixels[..., :3], solid, np.where(solid, (ids[..., 0] << 16) + (ids[..., 1] << 8) + ids[..., 2], -1)


def curve(rgb: np.ndarray, gain: float, contrast: float, vivid: float) -> np.ndarray:
    x = np.clip(rgb / 255 * gain, 0, 1)
    # Darks a little darker and lights lighter around a third, as the pictures are mostly dark.
    x = np.clip(x + contrast * (x - 0.33) * x * (1 - x), 0, 1)
    grey = x.mean(axis=2, keepdims=True)
    return np.clip(grey + (x - grey) * vivid, 0, 1) * 255


def lines(ids: np.ndarray) -> np.ndarray:
    """The pixels along an edge between two objects: on the one further down or right, one pixel wide."""
    edge = np.zeros(ids.shape, dtype=bool)
    edge[1:] |= ids[1:] != ids[:-1]
    edge[:, 1:] |= ids[:, 1:] != ids[:, :-1]
    return edge


AROUND = [(dy, dx) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx]


def smoothed(rgb: np.ndarray, ids: np.ndarray, near: float, times: int) -> np.ndarray:
    """The render's grain gone: each pixel the mean of those around it on the same object with a color `near` its own."""
    for _ in range(times):
        total, count = rgb.copy(), np.ones(ids.shape)
        for shift in AROUND:
            other = np.roll(rgb, shift, (0, 1))
            same = (np.roll(ids, shift, (0, 1)) == ids) & (np.abs(other - rgb).max(axis=2) < near)
            total += other * same[..., None]
            count += same
        rgb = total / count[..., None]
    return rgb


def tidied(rgb: np.ndarray, ids: np.ndarray, times: int) -> np.ndarray:
    """No pixel alone: one with fewer than two like it around it takes the color most of its neighbours have."""
    for _ in range(times):
        code = (rgb.astype(int) * (1 << 16, 1 << 8, 1)).sum(axis=2)
        around = np.stack([np.where(np.roll(ids, s, (0, 1)) == ids, np.roll(code, s, (0, 1)), -1) for s in AROUND])
        alike = (around == code).sum(axis=0)
        votes = np.stack([(around == one).sum(axis=0) * (one >= 0) for one in around])
        best = np.take_along_axis(around, votes.argmax(axis=0)[None], 0)[0]
        code = np.where((alike < 2) & (votes.max(axis=0) > alike + 1), best, code)
        rgb = np.stack([code >> 16, code >> 8 & 255, code & 255], axis=2).astype(float)
    return rgb


def paletted(rgb: np.ndarray, solid: np.ndarray, colors: int, dither: float) -> np.ndarray:
    high, wide = solid.shape
    noise = np.tile(BAYER, (high // 4 + 1, wide // 4 + 1))[:high, :wide, None] * dither
    base = np.clip(rgb, 0, 255).astype(np.uint8)
    used = Image.fromarray(base[solid][None])
    palette = used.quantize(colors, method=Image.Quantize.MEDIANCUT, kmeans=3)
    mixed = Image.fromarray(np.clip(rgb + noise, 0, 255).astype(np.uint8))
    return np.asarray(mixed.quantize(palette=palette, dither=Image.Dither.NONE).convert("RGB")).astype(float)


def picture(rgb: np.ndarray, alpha: np.ndarray) -> Image.Image:
    pixels = np.dstack([np.clip(rgb, 0, 255), np.clip(alpha, 0, 255)]).round().astype(np.uint8)
    return Image.fromarray(pixels, "RGBA")


def save(image: Image.Image, name: str) -> Image.Image:
    OUT.mkdir(parents=True, exist_ok=True)
    image.resize((image.width * SCALE, image.height * SCALE), Image.Resampling.NEAREST).save(OUT / f"{name}.png", optimize=True)
    return image


def hall() -> Image.Image:
    rgb, solid, ids = read("hall")
    rgb = curve(smoothed(rgb, ids, 26, 2), 1.2, 0.8, 1.15)
    high, wide = solid.shape
    y, x = np.mgrid[0:high, 0:wide]
    # Light falling in through the window, in steps, and darker corners and foreground, where the rewards are.
    middle = np.abs(x - wide / 2 + 0.5) / (wide / 2)
    fall = np.clip(1 - np.abs((x - wide / 2) / (52 + np.maximum(y - 78, 0) * 0.75)), 0, 1) * np.clip((y - 20) / 70, 0, 1)
    fall = np.floor(np.clip(fall * 1.6, 0, 1) * 5) / 5 * np.where(y < 100, 1, np.clip(1 - (y - 100) / 60, 0, 1))
    rgb = rgb + fall[..., None] * np.array([20, 46, 14])
    rgb = rgb * (1 - 0.3 * middle**3)[..., None]
    rgb = rgb * (1 - 0.45 * np.clip((y - 108) / 70, 0, 1))[..., None]
    rgb = tidied(paletted(rgb, solid, 72, 7), ids, 1)
    edge = lines(ids)
    # The dead city is soft in the storm: it has no lines.
    outside = (rgb[..., 1] > rgb[..., 0] * 1.5) & (rgb[..., 1] > rgb[..., 2] * 1.25) & (y < 80) & (middle < 0.36)
    edge &= ~outside
    rgb[edge] = rgb[edge] * 0.35 + INK * 0.65
    return save(picture(rgb, np.full(solid.shape, 255.0)), "hall")


def standing(name: str) -> tuple[Image.Image, Image.Image]:
    rgb, solid, ids = read(name)
    rgb = tidied(paletted(curve(smoothed(rgb, ids, 40, 2), 1.3, 0.8, 1.15), solid, 18, 0), ids, 2)
    edge = lines(ids) & solid
    rgb[edge] = rgb[edge] * 0.45 + INK * 0.55
    # A line of ink all around, on a border of one pixel.
    solid, rgb = np.pad(solid, 1), np.pad(rgb, ((1, 1), (1, 1), (0, 0)))
    around = np.zeros(solid.shape, dtype=bool)
    around[1:] |= solid[:-1]
    around[:-1] |= solid[1:]
    around[:, 1:] |= solid[:, :-1]
    around[:, :-1] |= solid[:, 1:]
    rgb[around & ~solid] = INK
    made = save(picture(rgb, np.where(around | solid, 255.0, 0)), name)

    glow, lit, _ = read(f"{name}_glow")
    alpha = np.asarray(Image.open(RAW / f"{name}_glow.png").convert("RGBA")).astype(float)[..., 3]
    core = np.pad(np.where((alpha > 90) & (glow.mean(axis=2) > 120), 1.0, 0), 1)
    soft = np.zeros_like(core)
    for dy in range(-2, 3):
        for dx in range(-2, 3):
            far = math.hypot(dx, dy)
            if far <= 2.3:
                soft = np.maximum(soft, np.roll(core, (dy, dx), (0, 1)) * (1 - far / 3))
    light = np.where(core > 0, 255, np.floor(soft * 4) / 4 * 150)
    return made, save(picture(np.full((*core.shape, 3), 255.0), light), f"{name}_glow")


def studs() -> list[tuple[float, float]]:
    """The studs' middles in the dial's pixels: four on the way from the top to each stone, clockwise."""
    places = []
    for index in range(6):
        a, b = math.pi / 3 * index, math.pi / 3 * (index + 1)
        x, y, nx, ny = math.sin(a), -math.cos(a), math.sin(b), -math.cos(b)
        for step in range(1, STUDS + 1):
            t = 0.5 + (step - (STUDS + 1) / 2) * 4.6 / SOCKETS
            places.append((DIAL / 2 + (x + (nx - x) * t) * SOCKETS, DIAL / 2 + (y + (ny - y) * t) * SOCKETS))
    return places


def dial() -> Image.Image:
    rgb, solid, ids = read("dial")
    rgb = tidied(paletted(curve(smoothed(rgb, ids, 40, 1), 1.5, 0.8, 1.2), solid, 20, 0), ids, 1)
    edge = lines(ids) & solid
    y, x = np.mgrid[0:DIAL, 0:DIAL] + 0.5
    angle = np.arctan2(x - DIAL / 2, y - DIAL / 2)
    out = np.hypot(x - DIAL / 2, y - DIAL / 2)
    face = np.cos((angle + math.pi / 6) % (math.pi / 3) - math.pi / 6)
    middle = out * np.cos((angle + math.pi / 3) % (math.pi / 3) - math.pi / 6) < SOCKETS * 0.866 - 4.6
    del face
    near = np.zeros(solid.shape, dtype=bool)
    for index in range(6):
        a = math.pi / 3 * index
        near |= np.hypot(x - DIAL / 2 - math.sin(a) * SOCKETS, y - DIAL / 2 + math.cos(a) * SOCKETS) < SOCKET + 0.6
    middle &= ~near
    rgb[edge & ~middle] = rgb[edge & ~middle] * 0.4 + INK * 0.6
    alpha = np.where(solid, 255.0, 0)
    # The middle, dark enough for the numbers on it, a little of the storm coming through.
    rgb[middle] = np.array([12, 14, 30]) + np.clip(1 - out[middle] / 26, 0, 1)[:, None] * np.array([8, 34, 18])
    alpha[middle] = 226
    for sx, sy in studs():
        rgb[(np.abs(x - sx) < 1.6) & (np.abs(y - sy) < 1.6)] = (46, 40, 74)
    return save(picture(rgb, alpha), "dial")


def stud() -> Image.Image:
    size = 9
    y, x = np.mgrid[0:size, 0:size] - size // 2
    core = (np.abs(x) <= 1) & (np.abs(y) <= 1)
    far = np.hypot(np.maximum(np.abs(x) - 1, 0), np.maximum(np.abs(y) - 1, 0))
    alpha = np.where(core, 255, np.where(far <= 1, 130, np.where(far <= 2, 60, 0)))
    return save(picture(np.full((size, size, 3), 255.0), alpha), "stud")


def flame() -> Image.Image:
    wide, high, frames = 24, 34, 4
    sheet = np.zeros((high, wide * frames, 4))
    y, x = np.mgrid[0:high, 0:wide].astype(float)
    up = (high - 1 - y) / high
    for frame in range(frames):
        phase = frame / frames * 2 * math.pi
        sway = np.sin(up * 7 - phase) * 2.6 * up + np.sin(up * 13 - phase + 1) * 1.1 * up
        away = np.abs(x - wide / 2 + 0.5 - sway)
        reach = 9.4 * (1 - up) ** 0.72 * (0.62 + 0.62 * np.sin(np.minimum(up * 3.4 + 0.45, math.pi)))
        ragged = 1.2 * np.sin(up * 22 - phase * 2 + x * 0.9)
        heat = 1 - away / np.maximum(reach + ragged * (up > 0.18), 0.1)
        heat = np.where(up > 0.93, -1, heat)
        level = np.where(heat < 0, -1, np.where(heat < 0.22, 1, np.where(heat < 0.48, 2, np.where(heat < 0.72 + up * 0.25, 3, 4))))
        for index in range(1, 5):
            sheet[:, wide * frame : wide * (frame + 1)][level == index] = (*GREENS[index], 255)
        # A spark on its way up.
        sx, sy = int(wide / 2 + 6 * math.sin(phase + 1)), int(high * (0.30 - 0.22 * frame / frames))
        sheet[sy : sy + 2, wide * frame + sx : wide * frame + sx + 2] = (*GREENS[3], 255)
    return save(Image.fromarray(sheet.astype(np.uint8), "RGBA"), "flame")


def beam() -> Image.Image:
    wide, high = 30, 44
    y, x = np.mgrid[0:high, 0:wide].astype(float)
    up = 1 - y / (high - 1)
    half = 9 + up * 5.5
    side = np.clip(1.25 - np.abs(x - wide / 2 + 0.5) / half, 0, 1)
    light = np.clip(side * 1.25, 0, 1) * (1 - up**1.6)
    alpha = np.floor(light * 7 + 0.35) / 7 * 225
    alpha[np.abs(x - wide / 2 + 0.5) > half] = 0
    return save(picture(np.full((high, wide, 3), 255.0), alpha), "beam")


def roads() -> tuple[Image.Image, Image.Image]:
    """Broken stone with a groove in it, which the gamma light fills. Both go on without a seam."""
    wide, high = 64, 14
    rng = np.random.default_rng(5)
    stone = np.zeros((high, wide, 3))
    tones = np.array([(58, 48, 84), (48, 40, 72), (68, 57, 97), (53, 44, 78)], dtype=float)
    x = 0
    for index, long in enumerate((11, 9, 13, 8, 12, 11)):
        for row, (top, bottom) in enumerate(((0, 4), (10, 14))):
            shift = (x + row * 5) % wide
            columns = [(shift + i) % wide for i in range(long)]
            tone = tones[(index + row) % 4]
            stone[top:bottom, columns] = tone
            stone[top, columns] = tone * 1.35
            stone[bottom - 1, columns] = tone * 0.6
            stone[top:bottom, columns[0]] = INK * 1.4
        x += long
    for _ in range(26):
        cy, cx = rng.integers(0, 14), rng.integers(0, wide)
        if cy < 4 or cy > 9:
            stone[cy, cx] *= 0.7
    # The groove's ragged edge.
    edge = [int(round(1.2 * math.sin(i / wide * 2 * math.pi * 3) + 0.8 * math.sin(i / wide * 2 * math.pi * 7 + 1))) for i in range(wide)]
    groove = np.zeros((high, wide), dtype=bool)
    for i in range(wide):
        groove[4 + max(edge[i], 0) * 0 + (edge[i] > 0) : 10 - (edge[(i + 9) % wide] > 0), i] = True
    dark = stone.copy()
    dark[groove] = (12, 11, 26)
    rim = groove & ~np.roll(groove, 1, 0)
    dark[rim] = INK
    lit = stone * np.array([0.75, 1.15, 0.7])
    y, xs = np.mgrid[0:high, 0:wide]
    wave = np.sin(xs / wide * 2 * math.pi * 4 + np.sin(y * 1.3) * 0.9) * 0.5 + np.sin(xs / wide * 2 * math.pi * 9 + y) * 0.3
    heat = 1 - np.abs(y - 6.5) / 3.6 + wave * 0.28
    for index, least in enumerate((-9, 0.15, 0.45, 0.8)):
        lit[groove & (heat > least)] = GREENS[index + 1]
    full = np.full((high, wide), 255.0)
    return save(picture(dark, full), "road"), save(picture(lit, full), "road_lit")


# The stones on the dial, clockwise from the one after the top (HeroPassMenu's CHAPTERS), and the hero in it.
STONES, HERO = (2, 5, 4, 3, 1, 6), "Masteros"


def badge(ring: Image.Image) -> None:
    # In the screen's pixels, as the sprites are.
    made = ring.resize((DIAL * SCALE, DIAL * SCALE), Image.Resampling.NEAREST)
    light = Image.new("RGBA", made.size, (255, 206, 70, 255))
    glow = Image.new("L", made.size, 0)
    lamp = Image.open(OUT / "stud.png").getchannel("A")
    for x, y in studs():
        spot = (round((x - 4.5) * SCALE), round((y - 4.5) * SCALE))
        glow.paste(lamp, spot, lamp)
    light.putalpha(glow)
    made.alpha_composite(light)
    sprites = ROOT / "build" / "sprites"
    for index, stone in enumerate(STONES):
        turn = math.pi / 3 * (index + 1)
        gem = Image.open(sprites / f"MasterosSecretUltGem{stone}.png").convert("RGBA")
        gem = gem.resize((round(gem.width * 0.62), round(gem.height * 0.62)), Image.Resampling.LANCZOS)
        x, y = (DIAL / 2 + math.sin(turn) * SOCKETS) * SCALE, (DIAL / 2 - math.cos(turn) * SOCKETS) * SCALE
        made.alpha_composite(gem, (round(x - gem.width / 2), round(y - gem.height / 2)))
    face = Image.open(sprites / f"{HERO}Icon.png").convert("RGBA")
    face = face.crop(face.getbbox())
    size = 132 / max(face.size)
    face = face.resize((round(face.width * size), round(face.height * size)), Image.Resampling.LANCZOS)
    made.alpha_composite(face, ((made.width - face.width) // 2, (made.height - face.height) // 2))
    made.save(OUT / "badge.png", optimize=True)


def main() -> None:
    if "--keep" not in sys.argv:
        run = [str(BLENDER), "-b", "--factory-startup", "-P", str(ROOT / "tools" / "ui" / "render_hero_pass_hall.py"), "--"]
        parts = [subprocess.Popen([*run, str(RAW), part], stdout=subprocess.DEVNULL) for part in ("hall", "stands", "dial")]
        assert all([part.wait() == 0 for part in parts]), "Blender failed"
    back = hall()
    pieces = {name: standing(name) for name in ("stand", "stand_stone", "dais")}
    ring, lamp, fire, light = dial(), stud(), flame(), beam()
    road, lit = roads()

    badge(ring)

    sheet = back.copy()
    for x in (52, 288):
        sheet.alpha_composite(pieces["dais"][0], (x - 49, 96))
    sheet.alpha_composite(ring, (170 - DIAL // 2, 10))
    gold = Image.new("RGBA", lamp.size, (255, 200, 60, 255))
    gold.putalpha(lamp.getchannel("A"))
    for index, (sx, sy) in enumerate(studs()):
        if index < 11:
            sheet.alpha_composite(gold, (int(170 - DIAL / 2 + sx - 4.5 + 0.5), int(10 + sy - 4.5 + 0.5)))
    for index in range(8):
        name = "stand_stone" if index % 5 == 4 else "stand"
        x = 10 + index * 41
        tint = Image.new("RGBA", light.size, (90, 255, 110, 255))
        tint.putalpha(light.getchannel("A"))
        if index < 4:
            sheet.alpha_composite(tint, (x + 5, 104))
        sheet.alpha_composite(pieces[name][0], (x - (3 if name != "stand" else 0), 142 - (4 if name != "stand" else 0)))
        if index < 4:
            glow = pieces[name][1]
            tint = Image.new("RGBA", glow.size, (90, 255, 110, 255))
            tint.putalpha(glow.getchannel("A"))
            sheet.alpha_composite(tint, (x - (3 if name != "stand" else 0), 142 - (4 if name != "stand" else 0)))
    for x in range(0, 340, 64):
        sheet.paste((lit if x < 170 else road).crop((0, 0, min(64, 340 - x), 14)), (x, 170))
    sheet.alpha_composite(fire.crop((0, 0, 24, 34)), (81, 40))
    sheet.alpha_composite(fire.crop((24, 0, 48, 34)), (236, 40))
    sheet.resize((sheet.width * 4, sheet.height * 4), Image.Resampling.NEAREST).save(RAW / "preview.png")


if __name__ == "__main__":
    main()
