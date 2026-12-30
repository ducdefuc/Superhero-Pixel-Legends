"""Makes the ROUTINES page's own art (docs/ROUTINES.md, "The look"): a street through a whole day, dawn on the left and
night on the right, and what stands on it.

    python tools/ui/make_routines_art.py

Everything is drawn here, in the art's own pixels, and goes to src/assets/UI/Routines, three screen pixels to one:

  day.png            the page's background: the city's sky and skyline from dawn to night
  street.png         the pavement and the street under the stops, to tile
  route.png          the arrows on the street, in white to tint, to tile
  stop.png, stop_extra.png       a step's stop, and an extra step's
  stop_light.png, stop_extra_light.png   their rings alone, in white to tint
  board.png          the billboard with the step in front of the player
  prize.png          the billboard with the day's gems
  gems.png           the heap of gems on it

and to src/assets/UI, four screen pixels to one, the icons the other menus don't have:

  icon_routines.png, icon_step_story.png, icon_step_raids.png, icon_step_world.png

After uploading, the ids go in UiIcons.Routines (src/ReplicatedStorage/Features/UI/UiIcons.luau).
build/routines/preview.png shows them together.
"""

from __future__ import annotations

import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
ICONS = ROOT / "src" / "assets" / "UI"
OUT = ICONS / "Routines"
BUILD = ROOT / "build" / "routines"
SCALE = 3
WIDE, HIGH = 340, 186
INK = (9, 10, 22, 255)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - 0.47

# The day from left to right: where, the sky over the roofs, the sky at the top, and how much it's night.
DAY = [
    (0.00, (246, 152, 116), (70, 70, 146), 0.45),
    (0.16, (250, 200, 150), (76, 118, 196), 0.1),
    (0.36, (150, 208, 242), (44, 116, 206), 0.0),
    (0.54, (188, 206, 226), (60, 108, 190), 0.05),
    (0.68, (250, 150, 88), (112, 66, 142), 0.35),
    (0.80, (156, 70, 126), (44, 30, 92), 0.75),
    (1.00, (46, 40, 104), (12, 13, 40), 1.0),
]


def at_time(x: float) -> tuple[np.ndarray, np.ndarray, float]:
    for (a, low_a, top_a, night_a), (b, low_b, top_b, night_b) in zip(DAY, DAY[1:]):
        if x <= b:
            t = (x - a) / (b - a)
            low = np.array(low_a) * (1 - t) + np.array(low_b) * t
            top = np.array(top_a) * (1 - t) + np.array(top_b) * t
            return low, top, night_a * (1 - t) + night_b * t
    return np.array(DAY[-1][1], float), np.array(DAY[-1][2], float), 1.0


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


def disk(draw: ImageDraw.ImageDraw, x: float, y: float, r: float, fill) -> None:
    draw.ellipse((x - r, y - r, x + r, y + r), fill=fill)


def make_day() -> Image.Image:
    rng = random.Random(7)
    ground = 158
    sky = np.zeros((HIGH, WIDE, 3))
    for x in range(WIDE):
        low, top, _ = at_time(x / (WIDE - 1))
        for y in range(HIGH):
            t = min(y / (ground - 26), 1) ** 1.35
            sky[y, x] = top * (1 - t) + low * t
    image = Image.fromarray(dithered(sky, 17).astype(np.uint8)).convert("RGBA")
    draw = ImageDraw.Draw(image)

    # Stars, more of them the later it is.
    for _ in range(170):
        x, y = rng.randrange(WIDE), int(rng.random() ** 1.5 * 104)
        night = at_time(x / WIDE)[2]
        if rng.random() < (night - 0.55) * 1.9:
            draw.point((x, y), fill=(255, 255, 255, 255) if rng.random() < 0.35 else (168, 176, 226, 255))
    # The sun at noon and the moon at night.
    glow = Image.new("RGBA", image.size)
    shine = ImageDraw.Draw(glow)
    for r, a in ((25, 34), (20, 46), (16, 70)):
        disk(shine, 118, 25, r, (255, 246, 190, a))
        disk(shine, 311, 24, r - 3, (190, 200, 255, a // 2))
    image.alpha_composite(glow)
    disk(draw, 118, 25, 10, (255, 226, 112, 255))
    disk(draw, 117, 24, 8, (255, 246, 188, 255))
    disk(draw, 311, 24, 10, (206, 214, 250, 255))
    disk(draw, 310, 23, 8.4, (240, 244, 255, 255))
    for x, y, r in ((307, 20, 2), (313, 27, 1.6), (306, 28, 1)):
        disk(draw, x, y, r, (196, 204, 240, 255))

    # Clouds in the light of their hour.
    for cx, cy, wide in ((34, 36, 34), (82, 54, 26), (160, 34, 40), (196, 60, 28), (238, 38, 36), (276, 62, 30)):
        low, top, night = at_time(cx / WIDE)
        light = tuple(int(c) for c in blend(blend(low, (255, 255, 255), 0.55), top, night * 0.6)) + (255,)
        shade = tuple(int(c) for c in blend(blend(low, top, 0.35), (255, 255, 255), 0.18)) + (255,)
        for part in range(5):
            w = wide * (0.36 + 0.5 * rng.random())
            x = cx + (part - 2) * wide * 0.2
            h = 3 + rng.random() * 3 - abs(part - 2)
            draw.ellipse((x - w / 2, cy - h, x + w / 2, cy + 2), fill=light)
        draw.rectangle((cx - wide * 0.55, cy, cx + wide * 0.55, cy + 1), fill=shade)

    # Three rows of the city, the nearest the darkest, with lit windows once it's late.
    for row, (tallest, least, far, wides) in enumerate(((74, 30, 0.62, (9, 17)), (56, 20, 0.36, (12, 22)), (36, 10, 0.12, (15, 28)))):
        x = -rng.randrange(8)
        while x < WIDE:
            wide = rng.randint(*wides)
            high = int(least + (tallest - least) * rng.random() ** 1.4)
            low, top, night = at_time(min(max((x + wide / 2) / WIDE, 0), 1))
            body = blend((26, 28, 62), blend(low, top, 0.35), far)
            body = blend(body, (15, 15, 40), night * (0.62 - row * 0.05))
            face = tuple(int(c) for c in body) + (255,)
            side = tone(face, 0.8)
            edge = tuple(int(c) for c in blend(body, low, 0.32)) + (255,)
            y = ground - high
            draw.rectangle((x, y, x + wide - 1, ground), fill=face)
            draw.rectangle((x + wide - max(2, wide // 5), y, x + wide - 1, ground), fill=side)
            draw.line((x, y, x + wide - 1, y), fill=edge)
            kind = rng.random()
            if kind < 0.24:
                draw.rectangle((x + wide // 2 - 3, y - 4, x + wide // 2 + 2, y), fill=side)
                draw.line((x + wide // 2, y - 12, x + wide // 2, y - 4), fill=side)
                if night > 0.5:
                    draw.point((x + wide // 2, y - 12), fill=(255, 84, 84, 255))
            elif kind < 0.42 and wide > 14:
                for step in range(1, 4):
                    draw.rectangle((x + step * 2, y - step * 2, x + wide - 1 - step * 2, y - step * 2 + 2), fill=face)
            elif kind < 0.54:
                draw.rectangle((x + 2, y - 5, x + 7, y - 2), fill=side)
                draw.point([(x + 2, y - 1), (x + 7, y - 1)], fill=side)
            pane = tone(edge, 0.94)
            for wy in range(y + 4, ground - 2, 5):
                for wx in range(x + 2, x + wide - max(2, wide // 5) - 2, 4):
                    chance = rng.random()
                    if chance < night * 0.46:
                        draw.rectangle((wx, wy, wx + 1, wy + 1), fill=(255, 214, 112, 255) if chance > 0.08 else (255, 246, 196, 255))
                    elif chance > 0.45:
                        draw.rectangle((wx, wy, wx + 1, wy + 1), fill=pane if night < 0.6 else side)
            x += wide + (1 if rng.random() < 0.25 else 0)
    draw.rectangle((0, ground, WIDE, HIGH), fill=(22, 24, 48, 255))
    return image


def make_street() -> Image.Image:
    image = Image.new("RGBA", (64, 30), (38, 42, 70, 255))
    draw = ImageDraw.Draw(image)
    # The pavement the stops stand on, its curb, and the road.
    draw.rectangle((0, 0, 63, 0), fill=INK)
    draw.rectangle((0, 1, 63, 10), fill=(104, 112, 152, 255))
    draw.rectangle((0, 1, 63, 2), fill=(158, 168, 208, 255))
    for x in (0, 16, 32, 48):
        draw.line((x + 5, 3, x, 10), fill=(82, 88, 126, 255))
        draw.line((x + 6, 3, x + 1, 10), fill=(122, 131, 172, 255))
    draw.rectangle((0, 11, 63, 12), fill=(66, 72, 108, 255))
    draw.rectangle((0, 13, 63, 13), fill=INK)
    draw.rectangle((0, 14, 63, 29), fill=(34, 36, 60, 255))
    rng = random.Random(3)
    for _ in range(46):
        x, y = rng.randrange(64), rng.randrange(15, 30)
        draw.point((x, y), fill=(44, 47, 76, 255) if rng.random() < 0.6 else (27, 29, 50, 255))
    return image


def make_route() -> Image.Image:
    image = Image.new("RGBA", (16, 9))
    pixels = image.load()
    for y in range(9):
        out = 4 - abs(y - 4)
        for x in range(3 + out, 9 + out):
            pixels[x, y] = (255, 255, 255, 255) if x < 8 + out else (255, 255, 255, 150)
    return image


def ring(shape, size: tuple[int, int], extra: bool) -> tuple[Image.Image, Image.Image]:
    """A stop: its medallion on a post, and the medallion's ring in white."""
    wide, high = size
    image, light = Image.new("RGBA", size), Image.new("RGBA", size)
    draw, shine = ImageDraw.Draw(image), ImageDraw.Draw(light)
    cx, cy = (wide - 1) / 2, 16.5
    # The post and its foot.
    left = int(cx) - 2
    draw.rectangle((left, 30, left + 5, high - 3), fill=INK)
    draw.rectangle((left + 1, 30, left + 4, high - 3), fill=(92, 102, 142, 255))
    draw.rectangle((left + 1, 30, left + 1, high - 3), fill=(166, 178, 218, 255))
    draw.rectangle((left + 4, 30, left + 4, high - 3), fill=(58, 64, 100, 255))
    draw.rectangle((left - 5, high - 5, left + 10, high - 1), fill=INK)
    draw.rectangle((left - 4, high - 4, left + 9, high - 2), fill=(76, 84, 122, 255))
    draw.rectangle((left - 4, high - 4, left + 9, high - 4), fill=(150, 162, 204, 255))
    shape(draw, cx, cy, 16, INK)
    metal = (255, 206, 72, 255) if extra else (150, 162, 200, 255)
    shape(draw, cx, cy, 15, tone(metal, 0.66))
    shape(draw, cx, cy - 0.6, 14.4, metal)
    shape(draw, cx, cy, 12.6, INK)
    shape(draw, cx, cy, 11.6, (28, 32, 66, 255))
    shape(draw, cx - 1, cy - 1.5, 9.5, (40, 46, 90, 255))
    shape(shine, cx, cy, 15, (255, 255, 255, 255))
    shape(shine, cx, cy, 12.6, (0, 0, 0, 0))
    haze = Image.new("RGBA", size)
    shape(ImageDraw.Draw(haze), cx, cy, 11.6, (255, 255, 255, 46))
    light.alpha_composite(haze)
    return image, light


def hexagon(draw: ImageDraw.ImageDraw, x: float, y: float, r: float, fill) -> None:
    draw.polygon([(x, y - r * 1.04), (x + r, y - r * 0.5), (x + r, y + r * 0.5), (x, y + r * 1.04), (x - r, y + r * 0.5), (x - r, y - r * 0.5)], fill=fill)


def make_board(wide: int, high: int, trim) -> Image.Image:
    """A billboard: its lamps on top, its frame, a dark face, and its two legs."""
    lamps, legs = 9, 12
    image = Image.new("RGBA", (wide, lamps + high + legs))
    draw = ImageDraw.Draw(image)
    top, bottom = lamps, lamps + high - 1
    for x in (round(wide * 0.16), round(wide * 0.84) - 7):
        draw.rectangle((x, bottom, x + 7, bottom + legs), fill=INK)
        draw.rectangle((x + 1, bottom, x + 6, bottom + legs), fill=(62, 70, 108, 255))
        draw.rectangle((x + 1, bottom, x + 2, bottom + legs), fill=(112, 124, 168, 255))
    draw.rounded_rectangle((0, top, wide - 1, bottom), 3, fill=INK)
    draw.rounded_rectangle((1, top + 1, wide - 2, bottom - 1), 2, fill=trim)
    draw.rectangle((2, top + 1, wide - 3, top + 1), fill=tone(blend(trim[:3], (255, 255, 255), 0.55), 1))
    draw.rectangle((2, bottom - 2, wide - 3, bottom - 1), fill=tone(trim, 0.6))
    draw.rectangle((4, top + 4, wide - 5, bottom - 4), fill=INK)
    face = np.zeros((high - 10, wide - 10, 3))
    for y in range(high - 10):
        face[y, :] = blend((44, 54, 108), (18, 21, 50), y / (high - 11))
    image.paste(Image.fromarray(dithered(face, 7).astype(np.uint8)).convert("RGBA"), (5, top + 5))
    for x in (2, wide - 3):
        for y in (top + 2, bottom - 2):
            draw.point((x, y), fill=(255, 255, 255, 255))
    # The lamps, and their light on the face.
    count = max(2, round(wide / 46))
    shine = Image.new("RGBA", image.size)
    cone = ImageDraw.Draw(shine)
    for index in range(count):
        x = round(wide * (index + 0.5) / count)
        cone.polygon([(x - 3, top + 5), (x + 3, top + 5), (x + 15, top + 24), (x - 15, top + 24)], fill=(255, 240, 190, 20))
        cone.polygon([(x - 2, top + 5), (x + 2, top + 5), (x + 8, top + 14), (x - 8, top + 14)], fill=(255, 240, 190, 30))
        draw.rectangle((x - 1, 3, x, top), fill=INK)
        draw.rectangle((x - 5, 1, x + 4, 5), fill=INK)
        draw.rectangle((x - 4, 2, x + 3, 3), fill=(112, 124, 168, 255))
        draw.rectangle((x - 3, 4, x + 2, 5), fill=(255, 240, 180, 255))
    image.alpha_composite(shine)
    return image


def native(name: str) -> Image.Image:
    icon = Image.open(ICONS / name).convert("RGBA")
    return icon.resize((icon.width // 4, icon.height // 4), Image.NEAREST)


def make_gems() -> Image.Image:
    rng = random.Random(21)
    image = Image.new("RGBA", (92, 46))
    gem = native("icon_gem.png")
    gem = gem.crop(gem.getbbox())
    spots = []
    for row, count in enumerate((7, 6, 5, 3, 1)):
        for index in range(count):
            spots.append((46 + (index - (count - 1) / 2) * 12.2 + rng.uniform(-1.6, 1.6), 38 - row * 7 + rng.uniform(-1.2, 1.2), row))
    # The back ones first.
    for x, y, row in sorted(spots, key=lambda spot: (-spot[2] % 5, spot[0] % 3)):
        one = gem.rotate(rng.choice((0, 0, 14, -14, 24, -24)), Image.NEAREST, expand=True)
        image.alpha_composite(one, (round(x - one.width / 2), round(max(y - one.height / 2, 0))))
    return image


PALETTE = {
    ".": (0, 0, 0, 0), "k": (10, 13, 22), "W": (255, 255, 255), "s": (214, 232, 252), "S": (136, 158, 194),
    "d": (72, 88, 122), "Y": (255, 246, 168), "y": (255, 206, 52), "g": (232, 146, 24), "o": (162, 78, 16),
    "R": (255, 128, 128), "r": (234, 50, 68), "m": (158, 22, 42), "M": (94, 12, 28), "C": (205, 252, 255),
    "c": (64, 222, 255), "b": (36, 138, 236), "B": (18, 72, 162), "P": (244, 198, 255), "p": (186, 92, 255),
    "v": (116, 42, 208), "E": (188, 255, 214), "e": (58, 224, 124), "f": (22, 148, 78),
}

# A checklist: two done, and the next. A gold star goes over its corner (main).
ROUTINES = [
    "........................",
    ".........kkkkkk.........",
    "........kYyyyygk........",
    "....kkkkkyyWWyyokkkkk...",
    "...kbbbkYyyWyyygokbbBk..",
    "...kbCCkggggggggokCCBk..",
    "...kbCWWkkkkkkkkWWsSBk..",
    "...kbCWWWWWWWWWWWWsSBk..",
    "...kbCkkkkWWWWWWWWsSBk..",
    "...kbCkEekWdddddddsSBk..",
    "...kbCkefkWWWWWWWWsSBk..",
    "...kbCkkkkWWWWWWWWsSBk..",
    "...kbCkkkkWWWWWWWWsSBk..",
    "...kbCkEekWddddddWsSBk..",
    "...kbCkefkWWWWWWWWsSBk..",
    "...kbCkkkkWWWWWWWWsSBk..",
    "...kbCkkkkWWWWWWWWsSBk..",
    "...kbCkYykWdddWWWWsSBk..",
    "...kbCkygkWWWWWWWWsSBk..",
    "...kbCkkkkWWWWWWWWsSBk..",
    "...kbCssssssssssssSSBk..",
    "...kBSSSSSSSSSSSSSSSBk..",
    "....kkkkkkkkkkkkkkkkk...",
    "........................",
]

# A comic book: a hero's star on the cover, its pages behind.
STORY = [
    "........................",
    "........................",
    "...kkkkkkkkkkkkkkkk.....",
    "..kRrrrrrrrrrrrrrrmk....",
    "..krYYYYYYYYYYYYYYmkk...",
    "..krYkkYkYkYkkYkkYmksk..",
    "..krYYYYYYYYYYYYYYmkWk..",
    "..krccccccWccccccbmksk..",
    "..krcccccWyWcccccbmkWk..",
    "..krccccWyyyWccccbmksk..",
    "..krcWWWWyyyWWWWcbmkWk..",
    "..krccWyyyyyyyWccbmksk..",
    "..krcccWyyyyyWcccbmkWk..",
    "..krccccWyyyWccccbmksk..",
    "..krcccWyygyyWcccbmkWk..",
    "..krcccWygWgyWcccbmksk..",
    "..krccWWWcccWWWccbmkWk..",
    "..krbbbbbbbbbbbbbBmksk..",
    "..krmmmmmmmmmmmmmmMkWk..",
    "..kkkkkkkkkkkkkkkkkksk..",
    "...kWsWsWsWsWsWsWsWssk..",
    "....kkkkkkkkkkkkkkkkk...",
    "........................",
    "........................",
]

# A horned mask.
RAIDS = [
    "........................",
    "..kk................kk..",
    ".kYgk..............kYgk.",
    ".kYygk............kYygk.",
    ".kYyygk..........kYyygk.",
    ".kgYyygkkkkkkkkkkYyygok.",
    "..kgyyygkppppppkgyygok..",
    "...kggyykpPppvpkyygok...",
    "....kkggkpPppvpkggkk....",
    "....kpkkkpPppvpkkkvk....",
    "....kpPppppppvpppvvk....",
    "....kpkkkppppppkkkvk....",
    "....kpkYrkkppkkrYkvk....",
    "....kpkkRYrkkrYRkkvk....",
    "....kppkkkkppkkkkvvk....",
    "....kppppppPvpppppvk....",
    ".....kppppkPvkpppvk.....",
    ".....kpppkkkkkkppvk.....",
    "......kpkWkWWkWkvk......",
    "......kpkkWkkWkkvk......",
    ".......kvpkkkkvvk.......",
    "........kvvvvvvk........",
    ".........kkkkkk.........",
    "........................",
]

# The planet with a crack of fire through it.
WORLD = [
    "........................",
    "........kkkkkkkk........",
    "......kkccccbbbbkk......",
    ".....kcccEecbbbbbbk.....",
    "....kccEeeeecbkkbbbk....",
    "...kccEeeeefbkYrkebBk...",
    "...kcEeeeefbkYrkeefBk...",
    "..kcceeeefbbkYrkeefbBk..",
    "..kccceefbbkYyrkefbbBk..",
    "..kcccbbbbkYyrkbbbbbBk..",
    "..kccbbbbkYyyrkkkbbbBk..",
    "..kccbbbbkkYyyYrkbebBk..",
    "..kcbbebbbbkkYyrkeefBk..",
    "..kcbEeebbbkYyrkeeefBk..",
    "..kcbeeeebkYyrkbeefbBk..",
    "..kbbeeefbkYrkbbbfbBBk..",
    "...kbbeefkYyrkbbbbbBk...",
    "...kbbbfbkYrkbbbbbBBk...",
    "....kbbbbkYrkbbbbBBk....",
    ".....kBbbkrkbbbBBBk.....",
    "......kkBkkBBBBBkk......",
    "........kkkkkkkk........",
    "........................",
    "........................",
]


def from_rows(rows: list[str]) -> Image.Image:
    assert len(rows) == 24 and all(len(row) == 24 for row in rows), [len(row) for row in rows]
    image = Image.new("RGBA", (24, 24))
    for y, row in enumerate(rows):
        for x, key in enumerate(row):
            color = PALETTE[key]
            image.putpixel((x, y), color if len(color) == 4 else color + (255,))
    return image


def main() -> None:
    BUILD.mkdir(parents=True, exist_ok=True)
    day = save(make_day(), OUT / "day.png")
    street = save(make_street(), OUT / "street.png")
    route = save(make_route(), OUT / "route.png")
    stop, stop_light = ring(disk, (34, 48), False)
    extra, extra_light = ring(hexagon, (34, 48), True)
    for name, image in (("stop", stop), ("stop_light", stop_light), ("stop_extra", extra), ("stop_extra_light", extra_light)):
        save(image, OUT / f"{name}.png")
    board = save(make_board(208, 84, (118, 132, 180, 255)), OUT / "board.png")
    prize = save(make_board(108, 84, (236, 176, 48, 255)), OUT / "prize.png")
    gems = save(make_gems(), OUT / "gems.png")
    icons = {"routines": ROUTINES, "step_story": STORY, "step_raids": RAIDS, "step_world": WORLD}
    drawn = {name: from_rows(rows) for name, rows in icons.items()}
    drawn["routines"].alpha_composite(native("icon_star.png"), (10, 10))
    made = {name: save(image, ICONS / f"icon_{name}.png", 4) for name, image in drawn.items()}

    # All of it together, as the page puts it.
    preview = day.copy()
    for x in range(0, WIDE, 64):
        preview.alpha_composite(street.crop((0, 0, min(64, WIDE - x), 30)), (x, 156))
    preview.alpha_composite(board, (8, 12))
    preview.alpha_composite(prize, (224, 12))
    preview.alpha_composite(gems, (232, 26))
    order = ["step_story", "step_raids", "sigil_science", "star_divine", "arena_token", "summon", "nav_pets", "board_wave", "more_guild", "step_world"]
    for index, name in enumerate(order):
        x = round(4 + index * (WIDE - 8) / 10)
        post, light = (extra, extra_light) if index > 7 else (stop, stop_light)
        preview.alpha_composite(post, (x, 112))
        tint = (80, 240, 140) if index < 3 else (255, 214, 84) if index == 3 else None
        if tint:
            alpha = light.getchannel("A")
            preview.alpha_composite(Image.merge("RGBA", (*[Image.new("L", light.size, c) for c in tint], alpha)), (x, 112))
        icon = Image.open(ICONS / f"icon_{name}.png").convert("RGBA")
        icon = icon.resize((19, 19), Image.BOX)
        preview.alpha_composite(icon, (x + 7, 119))
    for index in range(20):
        preview.alpha_composite(route, (index * 17, 173))
    preview = preview.resize((WIDE * 4, HIGH * 4), Image.NEAREST)
    sheet = Image.new("RGBA", (WIDE * 4, HIGH * 4 + 210), (40, 44, 70, 255))
    sheet.paste(preview, (0, 0))
    for index, image in enumerate(made.values()):
        sheet.alpha_composite(image.resize((192, 192), Image.NEAREST), (10 + index * 210, HIGH * 4 + 10))
    sheet.save(BUILD / "preview.png")


if __name__ == "__main__":
    main()
