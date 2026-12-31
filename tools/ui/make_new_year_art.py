"""Makes the New Year event's own art (docs/NEW_YEAR_EVENT.md, "The look"): the city at midnight the fireworks go up
over, the fireworks themselves, the hall its skins are sold in, and the ring its hero is.

    python tools/ui/make_new_year_art.py

Everything is drawn here, in the art's own pixels, and goes to src/assets/UI/NewYear. The scenes are three screen pixels
to one, the fireworks two:

  sky.png             the night sky, behind the bursts
  city.png            the skyline, the river, the barge and the quay, in front of them (its sky is see-through)
  hall.png            the hall behind the skins: the clock at midnight over a stage
  ring.png            a boxing ring by the river, behind the LIMITED HERO (a retired boxer)
  midnight.png        sky and city with a sky full of fireworks, for the screen a skin is unlocked on (the background NewYearMap)
  dial.png            the clock's gold ring, which turns behind a skin there
  burst_<kind>.png    a firework opening, 4 x 4 frames, in white and greys to tint
  spark_<kind>.png    the white-hot part of the same frames, over it
  rocket.png          a rocket on its way up
  smoke.png           what a firework leaves behind
  pack_<n>.png        the four firework packs

and to src/assets/UI, four screen pixels to one, icon_firework.png and icon_new_year.png (its button).

After uploading, the ids go in UiIcons.NewYear (src/ReplicatedStorage/Features/UI/UiIcons.luau).
build/newyear/art_preview.png shows them together.
"""

from __future__ import annotations

import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
ICONS = ROOT / "src" / "assets" / "UI"
OUT = ICONS / "NewYear"
BUILD = ROOT / "build" / "newyear"
SCALE = 3
WIDE, HIGH = 340, 186
INK = (9, 10, 22, 255)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - 0.47
# Where the river begins and the quay, in the scene's pixels.
SHORE, QUAY = 118, 151


def dithered(rgb: np.ndarray, step: float) -> np.ndarray:
    """Few steps of each color, with an ordered dither between two."""
    high, wide = rgb.shape[:2]
    grid = np.tile(BAYER, (high // 4 + 1, wide // 4 + 1))[:high, :wide, None]
    return np.clip(np.round(rgb / step + grid * 0.9) * step, 0, 255)


def save(image: Image.Image, path: Path, scale: int = SCALE) -> Image.Image:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.resize((image.width * scale, image.height * scale), Image.NEAREST).save(path)
    return image


def tone(color, share: float):
    return tuple(int(max(0, min(255, c * share))) for c in color[:3]) + (255,)


def blend(a, b, t: float) -> np.ndarray:
    return np.array(a, float) * (1 - t) + np.array(b, float) * t


def solid(color) -> tuple:
    return tuple(int(max(0, min(255, c))) for c in color[:3]) + (255,)


def disk(draw: ImageDraw.ImageDraw, x: float, y: float, r: float, fill) -> None:
    draw.ellipse((x - r, y - r, x + r, y + r), fill=fill)


# --- The scene -------------------------------------------------------------------------------------------------------

def make_sky() -> Image.Image:
    rng = random.Random(11)
    stops = [(0.0, (8, 9, 34)), (0.3, (18, 16, 62)), (0.55, (46, 28, 98)), (0.78, (104, 48, 124)), (0.93, (186, 88, 122)), (1.0, (240, 150, 118))]
    sky = np.zeros((HIGH, WIDE, 3))
    for y in range(HIGH):
        t = min(y / 116, 1)
        for (a, one), (b, two) in zip(stops, stops[1:]):
            if t <= b:
                sky[y, :] = blend(one, two, (t - a) / (b - a))
                break
    # A band of the milky way across it.
    ys, xs = np.mgrid[0:HIGH, 0:WIDE]
    band = np.exp(-(((ys - 58 + xs * 0.16) / 17) ** 2)) * np.clip(1 - ys / 104, 0, 1)
    wave = 0.6 + 0.4 * np.sin(xs * 0.07 + np.sin(ys * 0.11) * 1.7)
    sky += (band * wave)[..., None] * np.array((34, 24, 62))
    image = Image.fromarray(dithered(sky, 11).astype(np.uint8)).convert("RGBA")
    draw = ImageDraw.Draw(image)
    for _ in range(330):
        x, y = rng.randrange(WIDE), int(rng.random() ** 1.35 * 104)
        light = rng.random()
        color = (255, 255, 255, 255) if light < 0.16 else (178, 176, 236, 255) if light < 0.5 else (104, 98, 176, 255)
        draw.point((x, y), fill=color)
    for x, y in ((48, 16), (128, 30), (206, 12), (252, 44), (92, 52), (168, 58)):
        for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            draw.point((x + dx, y + dy), fill=(255, 255, 255, 255) if dx == dy == 0 else (160, 168, 240, 255))
    # The moon, with its glow.
    glow = Image.new("RGBA", image.size)
    shine = ImageDraw.Draw(glow)
    for r, a in ((30, 16), (24, 24), (19, 36)):
        disk(shine, 296, 28, r, (196, 196, 255, a))
    image.alpha_composite(glow)
    disk(draw, 296, 28, 13, (206, 212, 250, 255))
    disk(draw, 295, 27, 11.4, (244, 246, 255, 255))
    for x, y, r in ((290, 22, 2.4), (299, 31, 3), (291, 33, 1.6), (301, 21, 1.4)):
        disk(draw, x, y, r, (212, 216, 246, 255))
        disk(draw, x + 0.6, y + 0.6, r * 0.6, (224, 228, 252, 255))
    # Thin clouds low over the roofs, lit from below.
    for cx, cy, wide in ((40, 92, 60), (120, 82, 44), (212, 94, 70), (300, 84, 56), (262, 72, 30)):
        for part in range(6):
            w = wide * (0.3 + 0.45 * rng.random())
            x = cx + (part - 2.5) * wide * 0.19
            y = cy + rng.uniform(-1.5, 1.5)
            draw.ellipse((x - w / 2, y - 1.6, x + w / 2, y + 1.4), fill=(150, 72, 138, 255))
            draw.line((x - w * 0.36, y + 1, x + w * 0.36, y + 1), fill=(214, 116, 142, 255))
    return image


WARM = ((255, 224, 132), (255, 190, 88), (255, 240, 190), (150, 214, 255))


def tower(draw: ImageDraw.ImageDraw, rng: random.Random, x: int, wide: int, top: int, body, lit: float, foot: int = SHORE) -> None:
    light, dark = tone(body, 1.32), tone(body, 0.68)
    draw.rectangle((x, top, x + wide - 1, foot), fill=solid(body))
    draw.rectangle((x, top, x, foot), fill=light)
    draw.rectangle((x + wide - 2, top, x + wide - 1, foot), fill=dark)
    draw.rectangle((x, top, x + wide - 1, top), fill=light)
    for wy in range(top + 3, foot - 2, 3):
        for wx in range(x + 2, x + wide - 3, 2):
            if rng.random() < lit:
                color = rng.choice(WARM[:3]) if rng.random() < 0.88 else WARM[3]
                draw.point((wx, wy), fill=tone(color, rng.choice((1, 0.86, 0.66))))
            elif rng.random() < 0.4:
                draw.point((wx, wy), fill=tone(body, 0.8))


def roof(draw: ImageDraw.ImageDraw, rng: random.Random, x: int, wide: int, top: int, body) -> None:
    kind = rng.random()
    if kind < 0.3:
        for step in range(1, 4):
            inset = step * max(1, wide // 8)
            if wide - inset * 2 > 2:
                draw.rectangle((x + inset, top - step * 3, x + wide - 1 - inset, top - (step - 1) * 3), fill=solid(body))
                draw.point((x + inset, top - step * 3), fill=tone(body, 1.4))
        mast = x + wide // 2
        draw.line((mast, top - 18, mast, top - 9), fill=solid(body))
        draw.point((mast, top - 19), fill=(255, 86, 96, 255))
    elif kind < 0.5:
        draw.polygon([(x, top), (x + wide - 1, top), (x + wide // 2, top - wide // 2 - 3)], fill=solid(body))
        draw.line((x, top, x + wide // 2, top - wide // 2 - 3), fill=tone(body, 1.4))
    elif kind < 0.68:
        draw.rectangle((x + 2, top - 4, x + wide // 2, top), fill=solid(body))
        draw.line((x + wide - 4, top - 9, x + wide - 4, top), fill=solid(body))
        draw.point((x + wide - 4, top - 10), fill=(255, 86, 96, 255))


def clock_tower(draw: ImageDraw.ImageDraw, cx: int, foot: int) -> None:
    """The city's great clock, a breath before midnight."""
    stone, light, dark = (112, 82, 96), (196, 150, 136), (70, 48, 74)
    left, right, top = cx - 9, cx + 9, 48
    draw.rectangle((left, top, right, foot), fill=solid(stone))
    draw.rectangle((left, top, left + 2, foot), fill=solid(light))
    draw.rectangle((right - 2, top, right, foot), fill=solid(dark))
    for y in range(top + 24, foot - 3, 7):
        for x in (cx - 4, cx, cx + 4):
            draw.rectangle((x, y, x, y + 3), fill=(255, 208, 112, 255))
        draw.line((left, y + 5, right, y + 5), fill=solid(dark))
    # The belfry's head, a little wider, and its spire.
    draw.rectangle((left - 2, top - 2, right + 2, top + 21), fill=INK)
    draw.rectangle((left - 1, top - 1, right + 1, top + 20), fill=solid(stone))
    draw.rectangle((left - 1, top - 1, left, top + 20), fill=solid(light))
    draw.rectangle((left - 1, top + 20, right + 1, top + 21), fill=(255, 206, 86, 255))
    draw.rectangle((left - 1, top - 2, right + 1, top - 2), fill=(255, 206, 86, 255))
    disk(draw, cx, top + 9.5, 9, (255, 190, 64, 255))
    disk(draw, cx, top + 9.5, 7.6, (255, 250, 222, 255))
    for step in range(12):
        angle = step / 12 * math.tau
        draw.point((round(cx + math.sin(angle) * 6.2), round(top + 9.5 - math.cos(angle) * 6.2)), fill=(150, 96, 60, 255))
    draw.line((cx, top + 10, cx, top + 5), fill=INK)
    draw.line((cx, top + 10, cx - 1, top + 4), fill=INK)
    draw.polygon([(left - 1, top - 3), (right + 1, top - 3), (cx, top - 28)], fill=(58, 74, 104, 255))
    draw.line((left - 1, top - 3, cx, top - 28), fill=(126, 156, 190, 255))
    for y in (top - 9, top - 15):
        draw.point((cx, y), fill=(255, 224, 140, 255))
        draw.point((cx, y + 1), fill=(255, 190, 80, 255))
    draw.line((cx, top - 33, cx, top - 28), fill=(255, 206, 86, 255))
    draw.point((cx, top - 34), fill=(255, 250, 214, 255))


def big_wheel(draw: ImageDraw.ImageDraw, cx: int, cy: int, r: int, foot: int) -> None:
    for side in (-1, 1):
        draw.line((cx, cy, cx + side * r * 0.62, foot), fill=(120, 112, 176, 255), width=2)
    for step in range(24):
        angle = step / 24 * math.tau
        draw.line((cx, cy, cx + math.cos(angle) * r, cy + math.sin(angle) * r), fill=(74, 66, 128, 255))
    draw.ellipse((cx - r, cy - r, cx + r, cy + r), outline=(206, 200, 250, 255))
    draw.ellipse((cx - r + 2, cy - r + 2, cx + r - 2, cy + r - 2), outline=(112, 102, 178, 255))
    colors = ((255, 96, 128), (255, 210, 84), (92, 226, 255), (150, 255, 150), (222, 130, 255))
    for step in range(24):
        angle = (step + 0.5) / 24 * math.tau
        x, y = cx + math.cos(angle) * (r + 1), cy + math.sin(angle) * (r + 1)
        color = colors[step % 5]
        draw.rectangle((round(x) - 1, round(y) - 1, round(x), round(y)), fill=solid(color))
        draw.point((round(x) - 1, round(y) - 1), fill=solid(blend(color, (255, 255, 255), 0.7)))
    disk(draw, cx, cy, 2.6, (255, 214, 96, 255))
    draw.point((cx, cy), fill=(255, 255, 255, 255))


def bridge(draw: ImageDraw.ImageDraw, x1: int, x2: int, y: int) -> None:
    steel, light = (92, 70, 126), (178, 140, 186)
    posts = (x1 + (x2 - x1) * 0.24, x1 + (x2 - x1) * 0.76)
    draw.rectangle((x1, y, x2, y + 2), fill=solid(steel))
    draw.line((x1, y, x2, y), fill=solid(light))
    for post in posts:
        px = round(post)
        draw.rectangle((px - 2, y - 25, px + 2, y + 8), fill=solid(steel))
        draw.line((px - 2, y - 25, px - 2, y + 8), fill=solid(light))
        draw.rectangle((px - 3, y - 26, px + 3, y - 24), fill=solid(light))
        draw.rectangle((px - 1, y - 18, px + 1, y - 12), fill=(46, 30, 82, 255))
    spans = ((x1 - 30, posts[0]), posts, (posts[1], x2 + 30))
    for a, b in spans:
        for x in range(max(x1, math.ceil(a)), min(x2, math.floor(b)) + 1):
            t = (x - a) / (b - a) * 2 - 1
            hang = round(y - 24 + (1 - t * t) * 20)
            draw.point((x, hang), fill=solid(light))
            if x % 4 == 0:
                draw.line((x, hang, x, y), fill=solid(steel))
                draw.point((x, hang), fill=(255, 226, 140, 255))


def river(image: Image.Image, rng: random.Random) -> None:
    """The city upside down in the water, broken into ripples."""
    pixels = np.asarray(image).astype(float)
    water = np.zeros((QUAY - SHORE, WIDE, 3))
    for y in range(QUAY - SHORE):
        t = y / (QUAY - SHORE)
        base = blend((92, 48, 112), (17, 18, 56), min(1, t * 1.25))
        source = max(0, SHORE - 1 - round(y * 2.1))
        shift = round(math.sin(y * 1.9) * (0.6 + t * 2.4))
        row = np.roll(pixels[source, :, :], shift, axis=0)
        there = (row[:, 3] > 128)[:, None]
        water[y] = np.where(there, blend(base, row[:, :3], 0.42 * (1 - t * 0.55)), base)
    done = Image.fromarray(dithered(water, 9).astype(np.uint8)).convert("RGBA")
    draw = ImageDraw.Draw(done)
    for _ in range(150):
        y = rng.randrange(1, QUAY - SHORE)
        t = y / (QUAY - SHORE)
        x, long = rng.randrange(WIDE), rng.randint(2, 4 + int(t * 9))
        color = (190, 110, 150) if rng.random() < 0.3 * (1 - t) else (74, 66, 142) if rng.random() < 0.6 else (12, 13, 42)
        draw.line((x, y, x + long, y), fill=solid(color))
    image.paste(done, (0, SHORE))
    ImageDraw.Draw(image).line((0, SHORE, WIDE, SHORE), fill=(228, 150, 160, 255))


def barge(image: Image.Image) -> None:
    """The boat the fireworks go up from, in the middle of the river."""
    draw = ImageDraw.Draw(image)
    cx, y = WIDE // 2, 141
    draw.polygon([(cx - 47, y - 5), (cx + 47, y - 5), (cx + 41, y + 5), (cx - 41, y + 5)], fill=INK)
    draw.polygon([(cx - 45, y - 4), (cx + 45, y - 4), (cx + 40, y + 4), (cx - 40, y + 4)], fill=(126, 34, 62, 255))
    draw.line((cx - 45, y - 4, cx + 45, y - 4), fill=(255, 206, 92, 255))
    draw.line((cx - 44, y - 3, cx + 44, y - 3), fill=(206, 134, 52, 255))
    draw.line((cx - 41, y + 3, cx + 41, y + 3), fill=(78, 18, 50, 255))
    for x in range(cx - 38, cx + 39, 7):
        disk(draw, x, y, 1.2, (255, 240, 180, 255))
    # The mortars, in a row of three racks.
    for rack in (-1, 0, 1):
        for tube in range(5):
            x = cx + rack * 27 + (tube - 2) * 4
            high = 8 if tube % 2 == 0 else 7
            draw.rectangle((x - 1, y - 5 - high, x + 2, y - 5), fill=INK)
            draw.rectangle((x, y - 4 - high, x + 1, y - 5), fill=(92, 104, 150, 255))
            draw.line((x, y - 4 - high, x, y - 5), fill=(176, 190, 232, 255))
            draw.line((x, y - 5 - high, x + 1, y - 5 - high), fill=(255, 176, 72, 255))
        draw.rectangle((cx + rack * 27 - 10, y - 8, cx + rack * 27 + 11, y - 7), fill=(255, 206, 92, 255))
    # Its light on the water.
    for step, wide in enumerate((34, 26, 30, 16)):
        draw.line((cx - wide, y + 6 + step, cx + wide, y + 6 + step), fill=((150, 66, 84), (92, 44, 84), (62, 36, 84), (44, 32, 80))[step] + (255,))


def quay(image: Image.Image, rng: random.Random) -> None:
    """The near bank: a railing with lamps, and the crowd in front of it."""
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, QUAY, WIDE, HIGH), fill=(18, 17, 44, 255))
    draw.line((0, QUAY, WIDE, QUAY), fill=INK)
    draw.line((0, QUAY + 1, WIDE, QUAY + 1), fill=(120, 88, 146, 255))
    draw.line((0, QUAY + 2, WIDE, QUAY + 2), fill=(70, 54, 108, 255))
    for x in range(2, WIDE, 7):
        draw.line((x, QUAY - 7, x, QUAY), fill=INK)
    draw.rectangle((0, QUAY - 8, WIDE, QUAY - 7), fill=INK)
    draw.line((0, QUAY - 8, WIDE, QUAY - 8), fill=(110, 84, 140, 255))
    for x in (20, 92, 248, 320):
        draw.rectangle((x - 1, QUAY - 27, x + 1, QUAY), fill=INK)
        draw.line((x, QUAY - 26, x, QUAY), fill=(96, 82, 136, 255))
        halo = Image.new("RGBA", image.size)
        shine = ImageDraw.Draw(halo)
        for r, a in ((11, 26), (8, 38), (5, 60)):
            disk(shine, x, QUAY - 30, r, (255, 220, 140, a))
        image.alpha_composite(halo)
        disk(draw, x, QUAY - 30, 3.4, INK)
        disk(draw, x, QUAY - 30, 2.5, (255, 226, 146, 255))
        draw.point((x - 1, QUAY - 31), fill=(255, 255, 255, 255))
    # The crowd: heads and shoulders against the river, a party hat here and there.
    hats = ((255, 92, 126), (255, 206, 84), (96, 214, 255), (176, 120, 255), (128, 236, 150))
    for row, (y, shade, gap) in enumerate(((HIGH - 24, (40, 32, 78), 9), (HIGH - 15, (28, 24, 60), 11), (HIGH - 5, (16, 14, 38), 13))):
        x = rng.randrange(6)
        while x < WIDE:
            high = y + rng.randint(-2, 2)
            r = 3.1 + row * 0.7
            body, edge = solid(shade), solid(blend(shade, (255, 170, 190), 0.3))
            draw.rounded_rectangle((x - r * 1.9, high + r, x + r * 1.9, high + 30), round(r), fill=body)
            draw.line((x - r, high + r, x + r, high + r), fill=edge)
            disk(draw, x, high, r, body)
            draw.arc((x - r, high - r, x + r, high + r), 200, 320, fill=edge)
            roll = rng.random()
            if roll < 0.24:
                color = rng.choice(hats)
                draw.polygon([(x - r * 0.8, high - r * 0.6), (x + r * 0.8, high - r * 0.6), (x + 0.4, high - r - 5)], fill=solid(color))
                draw.line((x - r * 0.4, high - r * 0.8, x, high - r - 4), fill=solid(blend(color, (255, 255, 255), 0.6)))
                draw.point((round(x), round(high - r - 6)), fill=(255, 255, 255, 255))
            elif roll < 0.36:
                side = rng.choice((-1, 1))
                draw.line((x + side * r * 1.5, high + r + 1, x + side * r * 1.9, high - r - 3), fill=body, width=2)
                tip = (round(x + side * r * 1.9), round(high - r - 6))
                for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
                    draw.point((tip[0] + dx, tip[1] + dy), fill=(255, 255, 255, 255) if dx == dy == 0 else (255, 214, 110, 255))
            x += gap + rng.randint(-2, 3)


def make_city() -> Image.Image:
    rng = random.Random(29)
    image = Image.new("RGBA", (WIDE, HIGH))
    draw = ImageDraw.Draw(image)
    rows = (((92, 52, 128), 46, 18, (8, 15), 0.2), ((62, 38, 104), 34, 12, (10, 18), 0.4), ((38, 28, 76), 20, 6, (12, 22), 0.55))
    for row, (body, tallest, least, wides, lit) in enumerate(rows):
        x = -rng.randrange(8)
        while x < WIDE:
            wide = rng.randint(*wides)
            # Lower in the middle, so the fireworks have the sky over the barge.
            away = min(1, abs(x + wide / 2 - WIDE / 2) / 120)
            high = int((least + (tallest - least) * rng.random() ** 1.3) * (0.5 + 0.7 * away))
            shade = blend(body, (255, 255, 255), rng.uniform(-0.03, 0.06))
            if wide > 8 and row < 2:
                roof(draw, rng, x, wide, SHORE - high, shade)
            tower(draw, rng, x, wide, SHORE - high, shade, lit)
            x += wide + rng.choice((0, 0, 1, 2))
        if row == 0:
            big_wheel(draw, 264, 82, 27, SHORE)
        elif row == 1:
            clock_tower(draw, 66, SHORE)
            bridge(draw, 108, 232, 112)
    river(image, rng)
    barge(image)
    quay(image, rng)
    return image


# --- The fireworks ---------------------------------------------------------------------------------------------------

FRAME, GRID = 100, 4
FRAMES = GRID * GRID
GLYPHS = {
    "2": ("1111", "0001", "0001", "1111", "1000", "1000", "1111"),
    "0": ("1111", "1001", "1001", "1001", "1001", "1001", "1111"),
    "7": ("1111", "0001", "0001", "0010", "0010", "0100", "0100"),
}


def sphere(count: int, rng: random.Random) -> list[tuple[float, float]]:
    """Even directions on a ball, seen from the side."""
    made = []
    turn = math.pi * (3 - math.sqrt(5))
    for index in range(count):
        z = 1 - 2 * (index + 0.5) / count
        r = math.sqrt(1 - z * z)
        angle = index * turn + rng.uniform(-0.1, 0.1)
        made.append((math.cos(angle) * r, z * 0.98 + rng.uniform(-0.03, 0.03)))
    return made


def sparks_of(kind: str, rng: random.Random) -> dict:
    """Where every spark flies (`to`, in pixels), its trail, how fast it slows down, how far it falls, and its life."""
    if kind == "peony":
        to = [(x * 43, y * 43) for x, y in sphere(110, rng)]
        return {"to": to, "trail": 0.13, "slow": 4.2, "fall": 9, "life": (0.72, 1)}
    if kind == "crown":
        # A full ball with long tails that end in crackle.
        to = [(x * 46, y * 46) for x, y in sphere(84, rng)]
        return {"to": to, "trail": 0.34, "slow": 3.4, "fall": 14, "life": (0.8, 1), "crackle": True}
    if kind == "ring":
        to = []
        for index in range(46):
            angle = index / 46 * math.tau
            x, y = math.cos(angle) * 46, math.sin(angle) * 17
            to.append((x * 0.94 + y * 0.34, y * 0.94 - x * 0.34))
        to += [(x * 21, y * 21) for x, y in sphere(46, rng)]
        return {"to": to, "trail": 0.12, "slow": 4.4, "fall": 7, "life": (0.74, 1)}
    if kind == "willow":
        to = []
        for index in range(58):
            angle = index / 58 * math.tau + rng.uniform(-0.05, 0.05)
            r = rng.uniform(0.35, 1)
            to.append((math.cos(angle) * 40 * r, math.sin(angle) * 34 * r - 9))
        return {"to": to, "trail": 0.62, "slow": 3.6, "fall": 44, "life": (0.86, 1)}
    if kind == "star":
        to = []
        for side in range(5):
            for step in range(9):
                t = step / 9
                a, b = side * math.tau * 2 / 5 - math.pi / 2, (side + 1) * math.tau * 2 / 5 - math.pi / 2
                to.append(((math.cos(a) * (1 - t) + math.cos(b) * t) * 46, (math.sin(a) * (1 - t) + math.sin(b) * t) * 46 + 3))
        return {"to": to, "trail": 0.08, "slow": 4.6, "fall": 6, "life": (0.8, 1), "bold": True}
    if kind == "year":
        to = []
        for place, digit in enumerate("2027"):
            for row, line in enumerate(GLYPHS[digit]):
                for column, on in enumerate(line):
                    if on == "1":
                        to.append(((place - 1.5) * 24.5 + (column - 1.5) * 4.2, (row - 3) * 5.6 - 3))
        return {"to": to, "trail": 0.05, "slow": 6.5, "fall": 7, "life": (0.86, 1), "bold": True}
    raise ValueError(kind)


def fly(spark: tuple[float, float], t: float, slow: float, fall: float) -> tuple[float, float]:
    out = (1 - math.exp(-slow * t)) / (1 - math.exp(-slow))
    return spark[0] * out, spark[1] * out + fall * t * t


def make_burst(kind: str, seed: int) -> tuple[Image.Image, Image.Image, list[tuple[np.ndarray, np.ndarray]]]:
    rng = random.Random(seed)
    plan = sparks_of(kind, rng)
    lives = [rng.uniform(*plan["life"]) for _ in plan["to"]]
    twinkle = [rng.random() for _ in plan["to"]]
    size = FRAME * GRID
    color, hot = Image.new("RGBA", (size, size)), Image.new("RGBA", (size, size))
    frames = []
    for frame in range(FRAMES):
        # Quick at first, slower at the end.
        t = ((frame + 0.6) / FRAMES) ** 1.35
        light = np.zeros((FRAME, FRAME))
        white = np.zeros((FRAME, FRAME))

        def dot(where: np.ndarray, x: float, y: float, value: float) -> None:
            px, py = round(FRAME / 2 + x), round(FRAME / 2 - 4 + y)
            if 1 <= px < FRAME - 1 and 1 <= py < FRAME - 1:
                where[py, px] = max(where[py, px], value)

        for index, spark in enumerate(plan["to"]):
            life = lives[index]
            fade = 1 if t < life * 0.62 else max(0, 1 - (t - life * 0.62) / (life * 0.38))
            if fade <= 0:
                continue
            # At the end they flicker out one by one.
            if fade < 0.75 and (twinkle[index] * 7 + frame * 0.61) % 1 > fade + 0.2:
                continue
            steps = max(2, round(plan["trail"] * 46))
            for step in range(steps, -1, -1):
                back = t - plan["trail"] * (0.35 + 0.65 * min(1, t * 2)) * step / steps
                if back <= 0:
                    continue
                x, y = fly(spark, back, plan["slow"], plan["fall"])
                dot(light, x, y, fade * (1 - step / (steps + 1)) ** 1.2)
            x, y = fly(spark, t, plan["slow"], plan["fall"])
            if plan.get("bold"):
                for dx, dy in ((1, 0), (0, 1), (1, 1)):
                    dot(light, x + dx, y + dy, fade * 0.8)
            if t < 0.36 or (twinkle[index] + frame * 0.37) % 1 < 0.3:
                dot(white, x, y, fade)
            if plan.get("crackle") and t > 0.5 and (twinkle[index] * 5 + frame * 0.53) % 1 < 0.45:
                for _ in range(2):
                    dot(white, x + rng.uniform(-3, 3), y + rng.uniform(-3, 3), 1)
        # The flash it opens with.
        if frame < 4:
            r = (7, 12, 9, 5)[frame]
            ys, xs = np.mgrid[0:FRAME, 0:FRAME]
            far = np.hypot(xs - FRAME / 2, ys - (FRAME / 2 - 4))
            light = np.maximum(light, np.clip(1.25 - far / (r * 1.7), 0, 1))
            white = np.maximum(white, np.where(far < r * (1.0, 0.85, 0.6, 0.35)[frame], 1, 0))

        # A few steps of light, each a whole pixel: no blur.
        shades = np.select([light > 0.78, light > 0.5, light > 0.27, light > 0.09], [255, 206, 146, 88], 0)
        picture = np.zeros((FRAME, FRAME, 4), np.uint8)
        picture[..., :3] = shades[..., None]
        picture[..., 3] = np.select([light > 0.5, light > 0.27, light > 0.09], [255, 225, 165], 0)
        core = np.zeros((FRAME, FRAME, 4), np.uint8)
        core[white > 0.25] = (255, 255, 255, 255)
        core[..., 3] = np.where(white > 0.6, 255, np.where(white > 0.25, 190, 0))
        place = (frame % GRID * FRAME, frame // GRID * FRAME)
        color.paste(Image.fromarray(picture), place)
        hot.paste(Image.fromarray(core), place)
        frames.append((picture, core))
    return color, hot, frames


KINDS = ("peony", "crown", "ring", "willow", "star", "year")


def make_smoke() -> Image.Image:
    rng = random.Random(5)
    size = 72
    puff = np.zeros((size, size))
    ys, xs = np.mgrid[0:size, 0:size]
    for _ in range(26):
        angle, out = rng.random() * math.tau, rng.random() ** 0.6 * 22
        x, y, r = size / 2 + math.cos(angle) * out, size / 2 + math.sin(angle) * out * 0.8, rng.uniform(6, 12)
        puff = np.maximum(puff, np.clip(1 - np.hypot(xs - x, ys - y) / r, 0, 1) * rng.uniform(0.5, 1))
    grid = np.tile(BAYER, (size // 4 + 1, size // 4 + 1))[:size, :size]
    level = np.clip(np.round(puff * 4 + grid * 0.8), 0, 4)
    picture = np.zeros((size, size, 4), np.uint8)
    picture[..., :3] = 255
    picture[..., 3] = level * 30
    return Image.fromarray(picture)


# --- Rockets, packs and icons ----------------------------------------------------------------------------------------

LOOKS = {
    "red": ((236, 52, 74), (150, 20, 52), (255, 156, 160)),
    "blue": ((52, 122, 244), (24, 58, 166), (156, 208, 255)),
    "purple": ((168, 76, 244), (92, 30, 168), (226, 176, 255)),
    "green": ((44, 190, 112), (16, 108, 72), (164, 250, 194)),
    "gold": ((255, 196, 56), (196, 114, 20), (255, 244, 170)),
}


def rocket(look: str, body: int = 12, wide: int = 7, stick: int = 9) -> Image.Image:
    """A rocket standing up: its nose, its striped body with a star's band, its fins and its stick."""
    mid, dark, light = LOOKS[look]
    nose = wide + 1
    image = Image.new("RGBA", (wide + 6, nose + body + stick + 2))
    draw = ImageDraw.Draw(image)
    left, right = 3, 3 + wide - 1
    cx = (left + right) / 2
    draw.rectangle((round(cx), nose + body, round(cx) + 1, nose + body + stick), fill=INK)
    draw.line((round(cx), nose + body, round(cx), nose + body + stick - 1), fill=(206, 152, 92, 255))
    foot = nose + body
    draw.polygon([(left, foot - 6), (left - 3, foot + 1), (left, foot + 1)], fill=INK)
    draw.polygon([(right, foot - 6), (right + 3, foot + 1), (right, foot + 1)], fill=INK)
    draw.line((left - 1, foot - 2, left - 1, foot), fill=(255, 206, 84, 255))
    draw.line((right + 1, foot - 2, right + 1, foot), fill=(206, 132, 34, 255))
    draw.rectangle((left - 1, nose, right + 1, foot), fill=INK)
    draw.polygon([(left - 1, nose), (right + 1, nose), (cx, 0)], fill=INK)
    draw.polygon([(left, nose), (right, nose), (cx, 2)], fill=(255, 206, 84, 255))
    draw.line((left + 1, nose - 1, round(cx) - 1, 4), fill=(255, 246, 186, 255))
    draw.rectangle((left, nose + 1, right, foot - 1), fill=solid(mid))
    for y in range(nose + 1, foot):
        for x in range(left, right + 1):
            if (x + y) % 6 < 2:
                draw.point((x, y), fill=(250, 246, 255, 255))
    draw.line((left, nose + 1, left, foot - 1), fill=solid(light))
    draw.line((right, nose + 1, right, foot - 1), fill=solid(dark))
    band = nose + body // 2 - 1
    draw.rectangle((left, band, right, band + 2), fill=(255, 206, 84, 255))
    draw.line((left, band, right, band), fill=(255, 246, 186, 255))
    draw.line((left, nose + 1, right, nose + 1), fill=solid(dark))
    return image


def flame_rocket() -> Image.Image:
    body = rocket("red", 10, 5, 0)
    image = Image.new("RGBA", (15, 34))
    image.alpha_composite(body, ((15 - body.width) // 2, 0))
    draw = ImageDraw.Draw(image)
    top = body.height - 2
    draw.polygon([(4, top), (10, top), (7, 33)], fill=(255, 132, 40, 255))
    draw.polygon([(5, top), (9, top), (7, 29)], fill=(255, 214, 92, 255))
    draw.polygon([(6, top), (8, top), (7, 25)], fill=(255, 255, 236, 255))
    return image


def turned(image: Image.Image, angle: float) -> Image.Image:
    """Turned with hard edges: from four times its size, by the pixel most of it falls on."""
    big = image.resize((image.width * 8, image.height * 8), Image.NEAREST).rotate(angle, Image.NEAREST, expand=True)
    return big.resize((round(big.width / 8), round(big.height / 8)), Image.NEAREST)


def crate(wide: int, high: int, body, trim) -> Image.Image:
    image = Image.new("RGBA", (wide, high))
    draw = ImageDraw.Draw(image)
    draw.rounded_rectangle((0, 0, wide - 1, high - 1), 2, fill=INK)
    draw.rectangle((1, 1, wide - 2, high - 2), fill=solid(body))
    for y in range(7, high - 4, 7):
        draw.line((2, y, wide - 3, y), fill=tone(body, 0.62))
        draw.line((2, y + 1, wide - 3, y + 1), fill=tone(body, 1.24))
    for box in ((1, 1, wide - 2, 4), (1, high - 5, wide - 2, high - 2), (1, 1, 4, high - 2), (wide - 5, 1, wide - 2, high - 2)):
        draw.rectangle(box, fill=solid(trim))
    draw.line((1, 1, wide - 2, 1), fill=tone(trim, 1.5))
    draw.line((1, 1, 1, high - 2), fill=tone(trim, 1.35))
    draw.line((1, high - 2, wide - 2, high - 2), fill=tone(trim, 0.6))
    draw.line((wide - 2, 1, wide - 2, high - 2), fill=tone(trim, 0.68))
    draw.line((5, 5, wide - 6, 5), fill=tone(body, 0.5))
    # A star in its middle.
    cx, cy = wide / 2 - 0.5, high / 2 + 0.5
    r = min(high * 0.3, 10)
    for scale, color in ((1.25, INK), (1, (255, 206, 84, 255)), (0.55, (255, 246, 186, 255))):
        points = []
        for step in range(10):
            angle = step / 10 * math.tau - math.pi / 2
            out = r * scale * (1 if step % 2 == 0 else 0.45)
            points.append((cx + math.cos(angle) * out, cy + math.sin(angle) * out))
        draw.polygon(points, fill=color)
    return image


def make_packs() -> list[Image.Image]:
    size = 72
    packs = []
    plans = (
        ((("red", 36, 12, 0), ("blue", 24, 18, 16), ("purple", 48, 18, -16)), None),
        ((("blue", 18, 8, 14), ("red", 29, 3, 6), ("gold", 42, 3, -6), ("green", 54, 8, -14)), (46, 28, (206, 48, 78), (255, 190, 72))),
        (
            (("purple", 12, 9, 20), ("green", 20, 4, 11), ("red", 30, 0, 4), ("blue", 42, 0, -4), ("gold", 52, 4, -11), ("purple", 60, 9, -20)),
            (58, 32, (52, 88, 196), (255, 200, 84)),
        ),
        (
            (
                ("green", 8, 12, 26), ("gold", 15, 6, 17), ("red", 24, 1, 9), ("purple", 32, -1, 3), ("blue", 41, -1, -3), ("gold", 49, 1, -9),
                ("red", 57, 6, -17), ("green", 64, 12, -26), ("blue", 20, 9, 12), ("gold", 36, 6, 0), ("purple", 52, 9, -12),
            ),
            (68, 34, (118, 46, 190), (255, 214, 92)),
        ),
    )
    # `sink`: how far they stand in their box.
    for (rockets, box), sink in zip(plans, (0, 13, 10, 7)):
        image = Image.new("RGBA", (size, size))
        for look, x, y, angle in rockets:
            one = turned(rocket(look, 18 if box else 22, 9, 14 if box is None else 8), angle)
            image.alpha_composite(one, (max(0, round(x - one.width / 2)), max(0, y + sink)))
        if box:
            wide, high, body, trim = box
            image.alpha_composite(crate(wide, high, body, trim), ((size - wide) // 2, size - high - 2))
        else:
            # The ribbon round the bundle.
            draw = ImageDraw.Draw(image)
            draw.rounded_rectangle((20, 40, 52, 48), 2, fill=INK)
            draw.rectangle((21, 41, 51, 47), fill=(255, 196, 56, 255))
            draw.line((21, 41, 51, 41), fill=(255, 246, 186, 255))
            draw.line((21, 47, 51, 47), fill=(196, 114, 20, 255))
            for side in (-1, 1):
                draw.polygon([(36, 44), (36 + side * 10, 38), (36 + side * 10, 50)], fill=INK)
                draw.polygon([(36 + side * 2, 44), (36 + side * 9, 40), (36 + side * 9, 48)], fill=(255, 90, 112, 255))
            disk(draw, 36, 44, 3, INK)
            disk(draw, 36, 44, 2, (255, 160, 170, 255))
        packs.append(image)
    return packs


def icon_burst(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float, color, light, arms: int, turn: float = 0) -> None:
    for wide, share, fill in ((3, 1, INK), (1, 1, solid(color))):
        for step in range(arms):
            angle = step / arms * math.tau + turn
            reach = r * (1 if step % 2 == 0 else 0.72) * share
            a = (cx + math.cos(angle) * r * 0.3, cy + math.sin(angle) * r * 0.3)
            b = (cx + math.cos(angle) * reach, cy + math.sin(angle) * reach)
            draw.line((*a, *b), fill=fill, width=wide)
            if wide == 3:
                disk(draw, *b, 2, INK)
            else:
                disk(draw, *b, 0.9, solid(light))
    disk(draw, cx, cy, r * 0.24, INK)
    disk(draw, cx, cy, r * 0.17, (255, 255, 240, 255))


def make_firework_icon() -> Image.Image:
    image = Image.new("RGBA", (32, 32))
    draw = ImageDraw.Draw(image)
    icon_burst(draw, 21.5, 9.5, 8.5, (255, 206, 72), (255, 252, 214), 10, 0.3)
    one = turned(rocket("red", 11, 7, 7), -34)
    image.alpha_composite(one, (1, 32 - one.height))
    return image


def make_event_icon() -> Image.Image:
    """The battle screen's button: three bursts and a rocket on its way."""
    image = Image.new("RGBA", (56, 50))
    draw = ImageDraw.Draw(image)
    icon_burst(draw, 13, 17, 11, (74, 196, 255), (216, 250, 255), 12, 0.2)
    icon_burst(draw, 45, 14, 10, (255, 96, 156), (255, 222, 236), 12, 0.1)
    icon_burst(draw, 29, 15, 14, (255, 206, 72), (255, 252, 214), 16)
    one = turned(rocket("purple", 13, 9, 7), -20)
    image.alpha_composite(one, (15, 50 - one.height))
    return image


# --- The hall --------------------------------------------------------------------------------------------------------

def make_hall() -> Image.Image:
    rng = random.Random(41)
    cx, floor = 82, 142
    ys, xs = np.mgrid[0:HIGH, 0:WIDE]
    wall = np.zeros((HIGH, WIDE, 3))
    far = np.hypot((xs - cx) / 1.25, ys - 70)
    for channel, (near, away) in enumerate(((96, 20), (52, 14), (128, 48))):
        wall[..., channel] = away + (near - away) * np.clip(1 - far / 150, 0, 1) ** 1.3
    # Velvet: soft folds down the whole wall.
    wall *= (0.86 + 0.2 * np.sin(xs * 0.42 + np.sin(xs * 0.11) * 2.2))[..., None]
    image = Image.fromarray(dithered(wall, 8).astype(np.uint8)).convert("RGBA")
    draw = ImageDraw.Draw(image)

    # The round window on the night, with the clock's face in it.
    disk(draw, cx, 70, 61, INK)
    disk(draw, cx, 70, 60, (176, 108, 30, 255))
    disk(draw, cx, 69, 59, (255, 206, 84, 255))
    disk(draw, cx, 70, 56, (150, 84, 26, 255))
    night = np.zeros((HIGH, WIDE, 3))
    for y in range(HIGH):
        night[y, :] = blend((22, 18, 74), (126, 58, 136), min(1, max(0, (y - 14) / 112)))
    sky = Image.fromarray(dithered(night, 10).astype(np.uint8)).convert("RGBA")
    dots = ImageDraw.Draw(sky)
    for _ in range(70):
        dots.point((rng.randrange(cx - 56, cx + 56), rng.randrange(14, 104)), fill=(214, 210, 255, 255) if rng.random() < 0.4 else (130, 116, 200, 255))
    mask = Image.new("L", image.size)
    disk(ImageDraw.Draw(mask), cx, 70, 54.5, 255)
    image.paste(sky, (0, 0), mask)
    draw.ellipse((cx - 40, 30, cx + 40, 110), outline=(214, 150, 60, 255))
    for step in range(60):
        angle = step / 60 * math.tau
        far = 50.5 if step % 5 else 47
        a = (cx + math.sin(angle) * 53, 70 - math.cos(angle) * 53)
        b = (cx + math.sin(angle) * far, 70 - math.cos(angle) * far)
        draw.line((*a, *b), fill=(255, 226, 132, 255) if step % 5 == 0 else (190, 130, 60, 255), width=2 if step % 5 == 0 else 1)

    # Both hands at twelve, as good as.
    for tip, wide, back in (((cx - 3, 24), 3, 12), ((cx, 38), 5, 9)):
        draw.line((cx, 70 + back, *tip), fill=INK, width=wide + 2)
        draw.line((cx, 70 + back, *tip), fill=(255, 214, 100, 255), width=wide)
        draw.line((cx - 1, 70 + back, tip[0] - 1, tip[1]), fill=(255, 248, 200, 255))
    disk(draw, cx, 70, 5, INK)
    disk(draw, cx, 70, 3.6, (255, 226, 132, 255))

    # Curtains either side of the window, tied back, and a swag over it all.
    for side in (-1, 1):
        for fold in range(7):
            edge = cx + side * (63 + fold * 4)
            shade = blend((190, 28, 62), (92, 8, 40), abs(fold - 2) / 4.4)
            for y in range(0, floor):
                pull = 13 * math.exp(-(((y - 92) / 26) ** 2))
                x = edge + side * pull * (1 - fold / 9)
                draw.line((x, y, x + side * 4, y), fill=solid(shade))
        tie = cx + side * 82
        draw.rectangle((tie - 12, 89, tie + 12, 93), fill=INK)
        draw.rectangle((tie - 11, 90, tie + 11, 92), fill=(255, 206, 84, 255))
        draw.line((tie - 11, 90, tie + 11, 90), fill=(255, 246, 186, 255))
    draw.rectangle((0, 0, WIDE, 7), fill=(120, 14, 48, 255))
    for x in range(0, WIDE, 34):
        draw.pieslice((x, -10, x + 34, 17), 0, 180, fill=(164, 22, 58, 255))
        draw.arc((x, -10, x + 34, 17), 0, 180, fill=(255, 206, 84, 255))
        draw.arc((x + 1, -13, x + 33, 14), 20, 120, fill=(214, 52, 84, 255))
        disk(draw, x, 6, 2.4, INK)
        disk(draw, x, 6, 1.6, (255, 226, 132, 255))

    # Strings of lights over the wall on the right.
    for start, end, low in ((176, 260, 22), (260, 340, 24)):
        for x in range(start, end):
            t = (x - start) / (end - start) * 2 - 1
            y = round(10 + (1 - t * t) * low)
            draw.point((x, y), fill=(70, 44, 104, 255))
            if (x - start) % 9 == 4:
                color = ((255, 214, 96), (255, 110, 140), (120, 216, 255), (180, 130, 255))[(x - start) // 9 % 4]
                disk(draw, x, y + 2, 1.6, solid(color))
                draw.point((x, y + 1), fill=(255, 255, 255, 255))

    # The floor, polished, and the stage he stands on.
    ground = np.zeros((HIGH, WIDE, 3))
    for y in range(floor, HIGH):
        t = (y - floor) / (HIGH - floor)
        ground[y, :] = blend((74, 34, 92), (18, 12, 40), t)
    shine = np.exp(-(((xs - cx) / 74) ** 2)) * np.clip(1 - (ys - floor) / 40, 0, 1)
    ground += shine[..., None] * np.array((120, 66, 60))
    slab = Image.fromarray(dithered(ground, 9).astype(np.uint8)).convert("RGBA")
    image.paste(slab.crop((0, floor, WIDE, HIGH)), (0, floor))
    draw = ImageDraw.Draw(image)
    draw.line((0, floor, WIDE, floor), fill=INK)
    draw.line((0, floor + 1, WIDE, floor + 1), fill=(178, 96, 128, 255))
    for step, (wide, y) in enumerate(((74, 151), (62, 145), (50, 139))):
        draw.ellipse((cx - wide - 1, y - 8, cx + wide + 1, y + 11), fill=INK)
        draw.ellipse((cx - wide, y - 5, cx + wide, y + 10), fill=(178, 108, 30, 255))
        draw.ellipse((cx - wide, y - 7, cx + wide, y + 7), fill=(255, 210, 96, 255))
        inner = ((96, 34, 92), (120, 42, 104), (150, 56, 116))[step]
        draw.ellipse((cx - wide + 2, y - 6, cx + wide - 2, y + 6), fill=solid(inner))
        for lamp in range(-5, 6):
            angle = lamp / 6 * math.pi / 2
            x, ly = cx + math.sin(angle) * wide * 0.99, y + 1 + math.cos(angle) * 7.4
            draw.rectangle((round(x), round(ly), round(x) + 1, round(ly) + 1), fill=(255, 252, 222, 255))
    return image


def make_ring(bursts: dict) -> Image.Image:
    """The ring he comes back to: three ropes, a crowd in party hats, the city and its fireworks behind it. He stands on the
    left, in both his looks; the right is dark for what's in his bundle."""
    rng = random.Random(77)
    back, front, crowd = 124, 163, 92
    image = make_sky()
    with_bursts(image, bursts, (
        ("crown", 138, 36, 9, (255, 206, 92)), ("ring", 26, 40, 8, (92, 214, 255)), ("peony", 196, 52, 8, (255, 92, 140)),
        ("willow", 292, 42, 10, (255, 196, 96)), ("peony", 246, 30, 7, (176, 120, 255)),
    ))
    city = make_city().crop((0, 0, WIDE, 134))
    image.alpha_composite(city, (0, 0), (0, SHORE - crowd))
    draw = ImageDraw.Draw(image)
    # The crowd, row by row to the ropes: heads, some in a hat, some with a light up.
    hats = ((255, 92, 120), (92, 214, 255), (255, 206, 92), (176, 120, 255), (128, 240, 160))
    draw.rectangle((0, crowd + 4, WIDE, front), fill=(24, 18, 52, 255))
    for row, y in enumerate((crowd + 5, crowd + 14, crowd + 24)):
        body = blend((44, 34, 84), (22, 16, 46), row / 2)
        for x in range(-4 + row * 4, WIDE + 8, 11):
            px, py = x + rng.randint(-1, 1), y + rng.randint(-1, 1)
            draw.ellipse((px - 7, py + 5, px + 7, py + 22), fill=solid(body * 0.86))
            disk(draw, px, py, 4.4, solid(body))
            draw.arc((px - 4.4, py - 4.4, px + 4.4, py + 4.4), 200, 330, fill=solid(body * 1.7))
            pick = rng.random()
            if pick < 0.3:
                hat = rng.choice(hats)
                draw.polygon(((px - 3, py - 3), (px + 3, py - 3), (px, py - 10)), fill=solid(np.array(hat) * 0.8))
                draw.line((px, py - 10, px - 2, py - 4), fill=solid(hat))
                draw.point((px, py - 11), fill=(255, 255, 255, 255))
            elif pick < 0.42:
                draw.line((px + 6, py + 6, px + 6, py - 6), fill=solid(body))
                draw.rectangle((px + 5, py - 8, px + 7, py - 6), fill=(255, 244, 190, 255))
    # The canvas, in perspective, with a clock's face on it in gold.
    middle = 88
    floor = np.array(image.convert("RGB"), float)
    ys, xs = np.mgrid[0:HIGH, 0:WIDE]
    deep = np.clip((ys - back) / (front - back), 0, 1)
    left, right = 24 - deep * 44, 316 + deep * 44
    on = (ys >= back) & (ys < front) & (xs >= left) & (xs <= right)
    shade = np.array((112.0, 88.0, 158.0)) + deep[..., None] * np.array((62, 58, 48))
    spot = np.exp(-(((xs - middle) / 84) ** 2) - ((ys - 146) / 19) ** 2)
    shade = shade * (0.62 + 0.62 * spot[..., None])
    floor[on] = shade[on]
    ground = Image.fromarray(dithered(floor, 9).astype(np.uint8)).convert("RGBA")
    image.paste(ground, (0, 0), Image.fromarray((on * 255).astype(np.uint8)))
    draw = ImageDraw.Draw(image)
    for wide, high, thick, color in ((66, 14, 3, (196, 128, 52, 255)), (65, 13, 2, (255, 208, 104, 255)), (44, 8, 1, (222, 156, 74, 255))):
        draw.ellipse((middle - wide, 146 - high, middle + wide, 146 + high), outline=color, width=thick)
    for hour in range(12):
        turn = hour * math.pi / 6
        x, y = middle + 54 * math.sin(turn), 146 - 10.4 * math.cos(turn)
        draw.rectangle((round(x) - (2 if hour % 3 else 4), round(y), round(x) + (2 if hour % 3 else 4), round(y) + (hour % 3 == 0)), fill=(255, 224, 138, 255))
    draw.line((24, back, 316, back), fill=INK)
    draw.line((24, back + 1, 316, back + 1), fill=(222, 196, 240, 255))
    # The ropes at the back: gold, white and red, held together by two bands.
    ropes = ((72, (255, 206, 92)), (89, (240, 236, 250)), (106, (232, 62, 84)))

    def sag(x: int) -> int:
        return round(2.2 * math.sin(math.pi * (x - 24) / 292))

    for y, color in ropes:
        for x in range(24, 317):
            top = y + sag(x)
            draw.line((x, top - 1, x, top + 3), fill=INK)
            draw.line((x, top, x, top + 2), fill=solid(np.array(color) * 0.62))
            draw.point((x, top), fill=solid(np.minimum(np.array(color) * 1.12, 255)))
            draw.point((x, top + 1), fill=solid(np.array(color) * (0.92 if (x // 3) % 2 else 0.78)))
    for x in (122, 220):
        draw.rectangle((x - 1, 71 + sag(x), x + 1, 111 + sag(x)), fill=INK)
        draw.line((x, 72 + sag(x), x, 110 + sag(x)), fill=(206, 200, 226, 255))
    # The posts, with a pad in the corner's color.
    for x, color in ((22, (214, 44, 62)), (318, (52, 98, 226))):
        draw.rectangle((x - 5, 60, x + 5, back + 5), fill=INK)
        draw.rectangle((x - 4, 61, x + 4, back + 4), fill=(92, 84, 122, 255))
        draw.rectangle((x - 3, 61, x - 2, back + 4), fill=(188, 180, 214, 255))
        draw.rectangle((x - 7, 67, x + 7, 113), fill=INK)
        draw.rectangle((x - 6, 68, x + 6, 112), fill=solid(np.array(color) * 0.8))
        draw.rectangle((x - 5, 69, x - 3, 111), fill=solid(np.minimum(np.array(color) * 1.35 + 18, 255)))
        draw.rectangle((x + 4, 69, x + 6, 111), fill=solid(np.array(color) * 0.52))
        for y in (82, 97):
            draw.line((x - 6, y, x + 6, y), fill=solid(np.array(color) * 0.42))
        disk(draw, x, 58, 5, INK)
        disk(draw, x, 58, 4, (222, 150, 44, 255))
        disk(draw, x - 1, 57, 2.4, (255, 226, 130, 255))
    # The ring's edge and its skirt, with bulbs along it.
    draw.rectangle((0, front, WIDE, front + 1), fill=(255, 214, 112, 255))
    draw.rectangle((0, front + 2, WIDE, front + 4), fill=(172, 108, 34, 255))
    draw.rectangle((0, front + 5, WIDE, HIGH), fill=(94, 18, 46, 255))
    for x in range(0, WIDE, 17):
        draw.line((x, front + 6, x, HIGH), fill=(64, 10, 34, 255))
        draw.line((x + 1, front + 6, x + 1, HIGH), fill=(134, 30, 58, 255))
    for x in range(6, WIDE, 12):
        disk(draw, x, front + 3, 1.6, (255, 250, 216, 255))
    # Two lights from above, one on each of him, and the dark on the right.
    lit = np.array(image.convert("RGB"), float)
    for x in (50, 124):
        reach = np.clip((ys + 6) / 152, 0, 1)
        wide = 6 + reach * 30
        beam = np.clip(1 - np.abs(xs - x) / wide, 0, 1) ** 0.8 * (ys < 154) * (0.36 - 0.17 * reach)
        lit += beam[..., None] * np.array((255, 232, 178))
    dark = np.clip((xs - 158) / 40, 0, 1)[..., None]
    lit = lit * (1 - 0.56 * dark) + np.array((10, 7, 26)) * 0.3 * dark
    image = Image.fromarray(dithered(np.clip(lit, 0, 255), 7).astype(np.uint8)).convert("RGBA")
    # The lamps they come from, on a beam along the top.
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, WIDE, 10), fill=INK)
    for x in range(-8, WIDE, 10):
        draw.line((x, 9, x + 5, 1), fill=(84, 76, 116, 255))
        draw.line((x + 5, 1, x + 10, 9), fill=(58, 52, 86, 255))
    draw.line((0, 1, WIDE, 1), fill=(150, 142, 184, 255))
    draw.line((0, 9, WIDE, 9), fill=(112, 104, 148, 255))
    for x in (50, 124, 214, 286):
        on_him = x < 158
        draw.polygon(((x - 5, 10), (x + 5, 10), (x + 8, 18), (x - 8, 18)), fill=INK)
        draw.polygon(((x - 4, 11), (x + 4, 11), (x + 6, 16), (x - 6, 16)), fill=(70, 62, 98, 255))
        draw.rectangle((x - 6, 17, x + 6, 18), fill=(255, 246, 204, 255) if on_him else (120, 108, 140, 255))
    return image


def make_dial() -> Image.Image:
    size = 130
    image = Image.new("RGBA", (size, size))
    draw = ImageDraw.Draw(image)
    c = size / 2 - 0.5
    for r, fill in ((64, INK), (63, (190, 116, 30, 255)), (61.5, (255, 212, 96, 255)), (59, INK), (58, (0, 0, 0, 0))):
        disk(draw, c, c, r, fill)
    for step in range(60):
        angle = step / 60 * math.tau
        big = step % 5 == 0
        far, wide = (46, 3) if big else (54, 1)
        a = (c + math.sin(angle) * 57, c - math.cos(angle) * 57)
        b = (c + math.sin(angle) * far, c - math.cos(angle) * far)
        draw.line((*a, *b), fill=(255, 226, 132, 255) if big else (206, 140, 54, 255), width=wide)
    draw.ellipse((c - 41, c - 41, c + 41, c + 41), outline=(255, 206, 84, 255))
    draw.ellipse((c - 39, c - 39, c + 39, c + 39), outline=(176, 108, 36, 255))
    return image


def with_bursts(page: Image.Image, bursts: dict, spots) -> None:
    for kind, x, y, frame, tint in spots:
        picture, core = bursts[kind][frame]
        tinted = picture.astype(float)
        tinted[..., :3] *= np.array(tint) / 255
        for layer in (Image.fromarray(tinted.astype(np.uint8)), Image.fromarray(core)):
            whole = Image.new("RGBA", page.size)
            whole.paste(layer, (x - FRAME // 2, y - FRAME // 2))
            page.alpha_composite(whole)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    BUILD.mkdir(parents=True, exist_ok=True)
    sky, city, hall = save(make_sky(), OUT / "sky.png"), save(make_city(), OUT / "city.png"), save(make_hall(), OUT / "hall.png")
    bursts = {}
    for index, kind in enumerate(KINDS):
        color, hot, frames = make_burst(kind, 100 + index)
        save(color, OUT / f"burst_{kind}.png", 2)
        save(hot, OUT / f"spark_{kind}.png", 2)
        bursts[kind] = frames
    ring = save(make_ring(bursts), OUT / "ring.png")
    save(make_smoke(), OUT / "smoke.png")
    save(make_dial(), OUT / "dial.png")
    midnight = sky.copy()
    with_bursts(midnight, bursts, (
        ("ring", 30, 58, 8, (92, 214, 255)), ("crown", 112, 44, 9, (255, 206, 92)), ("peony", 178, 34, 8, (255, 92, 140)),
        ("willow", 236, 56, 10, (255, 196, 96)), ("peony", 306, 74, 7, (176, 120, 255)), ("peony", 70, 88, 6, (128, 240, 160)),
    ))
    midnight.alpha_composite(city)
    save(midnight, OUT / "midnight.png")
    save(flame_rocket(), OUT / "rocket.png", 4)
    packs = [save(pack, OUT / f"pack_{index}.png", 4) for index, pack in enumerate(make_packs(), 1)]
    firework = save(make_firework_icon(), ICONS / "icon_firework.png", 4)
    event = save(make_event_icon(), ICONS / "icon_new_year.png", 4)

    # Together: the page with a sky full, the hall, every kind's frames and the small ones.
    page = sky.copy()
    colors = {"peony": (255, 92, 120), "crown": (255, 206, 92), "ring": (92, 214, 255), "willow": (255, 196, 96), "star": (190, 130, 255), "year": (255, 220, 110)}
    with_bursts(page, bursts, [(kind, x, y, frame, colors[kind]) for kind, x, y, frame in (
        ("peony", 86, 40, 8), ("crown", 232, 46, 9), ("ring", 34, 56, 9), ("willow", 304, 60, 10), ("year", 166, 46, 10), ("star", 138, 82, 8),
    )])
    page.alpha_composite(city)
    sheet = Image.new("RGBA", (WIDE * 6 + 30, HIGH * 3 + 20 + len(KINDS) * 0 + 320), (30, 32, 60, 255))
    sheet.paste(page.resize((WIDE * 3, HIGH * 3), Image.NEAREST), (0, 0))
    sheet.paste(hall.resize((WIDE * 3, HIGH * 3), Image.NEAREST), (WIDE * 3 + 10, 0))
    sheet.paste(ring.resize((WIDE, HIGH), Image.NEAREST), (WIDE * 5 + 20, HIGH * 3 + 20))
    x = 10
    for image in (*packs, firework, event):
        big = image.resize((image.width * 4, image.height * 4), Image.NEAREST)
        sheet.alpha_composite(big, (x, HIGH * 3 + 20))
        x += big.width + 14
    sheet.save(BUILD / "art_preview.png")
    strip = Image.new("RGBA", (FRAME * 8 * 2, FRAME * len(KINDS) * 2), (14, 12, 40, 255))
    for row, kind in enumerate(KINDS):
        for column in range(8):
            picture, core = bursts[kind][column * 2]
            tinted = picture.astype(float)
            tinted[..., :3] *= np.array(colors[kind]) / 255
            for layer in (tinted.astype(np.uint8), core):
                big = Image.fromarray(layer).resize((FRAME * 2, FRAME * 2), Image.NEAREST)
                strip.alpha_composite(big, (column * FRAME * 2, row * FRAME * 2))
    strip.save(BUILD / "bursts_preview.png")


if __name__ == "__main__":
    main()
