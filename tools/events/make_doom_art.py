"""Draws the Doom Token and the Doom Crystal of the Emperor God event (docs/EMPEROR_GOD.md, "Doom Tokens").

Drawn by Claude (2026-12-25) as pixel art like `tools/ui/make_hud_icons.py`: a comic-ink outline, tones lit from the
top left, and whole-pixel upscaling so it stays sharp with `ResampleMode = Pixelated`.

  - icon_doom_token: a coin in Dr Demise's green with a gold rim and his hooded iron mask, so it can't be mistaken for the
    gold Emblem token or the pink Mythic token.
  - doom_crystal, doom_crystal_1, doom_crystal_2: the crystal whole, cracked and about to burst. The same size, so
    the screen swaps one for the next.
  - doom_shard_1 to 3: what flies out of it.
  - doom_tokens_1 to 4: the piles on the Robux packs.

    python tools/events/make_doom_art.py

Writes them to src/assets/Limited_Events and a preview to build/doom_art_preview.png. Their ids are in
UiIcons.Doom after uploading.
"""

from __future__ import annotations

import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "src" / "assets" / "Limited_Events"
PREVIEW = ROOT / "build" / "doom_art_preview.png"

INK = (10, 13, 22, 255)
CLEAR = (0, 0, 0, 0)
GOLD = [(255, 245, 178), (255, 214, 74), (236, 160, 32), (178, 98, 18), (112, 56, 12)]
GREEN = [(198, 255, 206), (104, 240, 138), (40, 196, 100), (18, 138, 80), (10, 88, 62), (6, 52, 44)]
STEEL = {"H": (238, 240, 246), "s": (176, 184, 198), "S": (120, 128, 148), "d": (70, 76, 98), "k": (14, 18, 26)}
STEEL |= {"G": GREEN[1], "g": GREEN[2], "Y": GOLD[1]}

MASK = [
    "......GGG......",
    "....GGGGGgg....",
    "...GGkkkkkgg...",
    "..GGkHHssSkgg..",
    "..GkHHssssSkg..",
    ".GGkkkHsSkkkgg.",
    ".GkHYkkskkYSkg.",
    ".GkHsssHSsSSkg.",
    ".GkHsssHSsSSkg.",
    ".GkssskkksSSkg.",
    ".GGksHHssSSkgg.",
    "..GksksksksSg..",
    "..GgkskskSkgg..",
    "...ggSSSSSgg...",
]


def rgba(color: tuple[int, int, int]) -> tuple[int, int, int, int]:
    return (*color, 255)


def outline(img: Image.Image) -> Image.Image:
    """The ink line around everything drawn."""
    src, out = img.load(), img.copy()
    put = out.load()
    for y in range(img.height):
        for x in range(img.width):
            if src[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < img.width and 0 <= ny < img.height and src[nx, ny][3]:
                    put[x, y] = INK
                    break
    return out


def coin() -> Image.Image:
    size = 26
    img = Image.new("RGBA", (size, size), CLEAR)
    put = img.load()
    middle = (size - 1) / 2
    for y in range(size):
        for x in range(size):
            dx, dy = x - middle, y - middle
            far = math.hypot(dx, dy)
            lit = -(dx + dy) / (middle * 1.42)
            if far <= 11.9:
                if far > 9.0:
                    tone = 0 if lit > 0.62 else 1 if lit > 0.05 else 2 if lit > -0.55 else 3
                    # The milled edge.
                    if far > 10.9 and int((math.atan2(dy, dx) + math.pi) / math.pi * 14) % 2 == 0:
                        tone = min(tone + 1, 4)
                    put[x, y] = rgba(GOLD[tone])
                elif far > 8.2:
                    put[x, y] = rgba(GREEN[5])
                else:
                    put[x, y] = rgba(GREEN[4])
    for y, row in enumerate(MASK):
        for x, key in enumerate(row):
            if key != ".":
                put[x + 5, y + 5] = rgba(STEEL[key])
    return outline(img)


# The crystal's facets, on a 64 x 80 grid: points, and the tone they're filled with.
FACETS = [
    # The left shard behind.
    ([(8, 38), (15, 27), (17, 60), (12, 63)], 3),
    ([(15, 27), (21, 37), (22, 62), (17, 60)], 4),
    ([(8, 38), (15, 27), (14, 43)], 1),
    # The right shard behind.
    ([(45, 34), (51, 22), (50, 61), (43, 62)], 3),
    ([(51, 22), (57, 35), (54, 62), (50, 61)], 5),
    ([(45, 34), (51, 22), (50, 40)], 2),
    # The big one: its crown, then its body.
    ([(20, 21), (30, 3), (28, 24)], 0),
    ([(30, 3), (28, 24), (38, 25)], 1),
    ([(30, 3), (38, 25), (45, 19)], 3),
    ([(20, 21), (28, 24), (27, 66), (20, 60)], 1),
    ([(28, 24), (38, 25), (38, 67), (27, 66)], 2),
    ([(38, 25), (45, 19), (45, 60), (38, 67)], 4),
]
LIGHTS = [
    [(22, 26), (22, 50)],
    [(23, 27), (23, 40)],
    [(30, 30), (30, 44)],
    [(12, 40), (12, 52)],
    [(47, 37), (47, 50)],
]
CRACKS = [
    [(33, 14), (30, 22), (34, 29), (29, 36), (33, 42)],
    [(34, 29), (40, 33), (39, 39), (43, 44)],
    [(29, 36), (24, 38), (25, 45), (21, 49)],
]
MORE_CRACKS = [
    [(33, 42), (28, 49), (32, 56), (30, 64)],
    [(33, 42), (38, 48), (36, 54), (41, 60)],
    [(24, 38), (21, 33), (24, 28), (22, 22)],
    [(40, 33), (43, 28), (41, 23)],
    [(12, 36), (15, 43), (12, 49), (16, 56)],
    [(51, 28), (48, 37), (52, 44), (49, 53)],
    [(29, 36), (34, 36), (38, 41)],
]


def crystal(stage: int) -> Image.Image:
    img = Image.new("RGBA", (64, 80), CLEAR)
    draw = ImageDraw.Draw(img)
    for points, tone in FACETS:
        draw.polygon(points, fill=rgba(GREEN[tone]))
    # The edges between the big one's faces catch the light.
    draw.line([(28, 24), (27, 65)], fill=rgba(GREEN[0]))
    draw.line([(20, 21), (28, 24), (38, 25), (45, 19)], fill=rgba(GREEN[0]))
    draw.line([(30, 4), (28, 24)], fill=rgba((255, 255, 255)))
    draw.line([(38, 26), (38, 66)], fill=rgba(GREEN[3]))
    for line in LIGHTS:
        draw.line(line, fill=rgba(GREEN[0]))
    # Deeper toward the foot, in a checker so it stays pixel art.
    put = img.load()
    for y in range(48, 68):
        for x in range(64):
            if put[x, y][3] and ((x + y) % 2 == 0 or y > 58):
                r, g, b, _ = put[x, y]
                put[x, y] = (int(r * 0.72), int(g * 0.76), int(b * 0.82), 255)
    lines = CRACKS if stage == 1 else CRACKS + MORE_CRACKS if stage == 2 else []
    for line in lines:
        if stage == 2:
            draw.line(line, fill=rgba(GOLD[1]), width=3)
        else:
            draw.line([(x + 1, y) for x, y in line], fill=rgba(GREEN[5]))
    for line in lines:
        draw.line(line, fill=rgba((255, 255, 255) if stage == 2 else GOLD[0]))
    # Keep the cracks on the crystal.
    whole = Image.new("L", img.size, 0)
    mask = ImageDraw.Draw(whole)
    for points, _ in FACETS:
        mask.polygon(points, fill=255)
    img = Image.composite(img, Image.new("RGBA", img.size, CLEAR), whole)
    img = outline(img)

    # The foot: iron claws on a gold band.
    foot = Image.new("RGBA", img.size, CLEAR)
    draw = ImageDraw.Draw(foot)
    steel, deep, light = rgba(STEEL["s"]), rgba(STEEL["d"]), rgba(STEEL["H"])
    draw.polygon([(6, 52), (10, 58), (14, 66), (52, 66), (55, 58), (58, 51), (60, 62), (54, 72), (10, 72), (4, 62)], fill=deep)
    draw.polygon([(6, 52), (10, 59), (15, 67), (30, 69), (12, 71), (5, 62)], fill=steel)
    draw.line([(6, 53), (6, 61), (11, 69)], fill=light)
    draw.polygon([(26, 60), (32, 56), (38, 60), (37, 70), (27, 70)], fill=steel)
    draw.line([(27, 61), (31, 57)], fill=light)
    draw.line([(27, 61), (27, 68)], fill=light)
    draw.rectangle([10, 70, 54, 75], fill=rgba(GOLD[2]))
    draw.line([(10, 70), (54, 70)], fill=rgba(GOLD[0]))
    draw.line([(10, 71), (40, 71)], fill=rgba(GOLD[1]))
    draw.line([(10, 75), (54, 75)], fill=rgba(GOLD[4]))
    draw.line([(10, 74), (54, 74)], fill=rgba(GOLD[3]))
    draw.polygon([(29, 65), (32, 61), (35, 65), (32, 69)], fill=rgba(GOLD[1]))
    draw.point((31, 64), fill=rgba(GOLD[0]))
    for x in (17, 24, 40, 47):
        draw.rectangle([x, 72, x + 1, 73], fill=rgba(GREEN[1]))
    img.alpha_composite(outline(foot))
    return img


SHARDS = [
    [([(4, 12), (10, 2), (11, 18)], 1), ([(10, 2), (16, 9), (11, 18)], 3)],
    [([(3, 8), (13, 4), (10, 14)], 0), ([(13, 4), (17, 13), (10, 14)], 2)],
    [([(6, 4), (12, 6), (9, 17)], 2), ([(6, 4), (9, 17), (4, 13)], 0)],
]


def shard(facets: list) -> Image.Image:
    img = Image.new("RGBA", (20, 20), CLEAR)
    draw = ImageDraw.Draw(img)
    for points, tone in facets:
        draw.polygon(points, fill=rgba(GREEN[tone]))
    return outline(img)


def darker(img: Image.Image, by: float) -> Image.Image:
    out = img.copy()
    put = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = put[x, y]
            put[x, y] = (int(r * by), int(g * by), int(b * by), a)
    return out


# Each pile's rows, from the back: how many coins, how far down, and how dark.
PILES = [
    [(1, 8, 0.86), (2, 17, 1)],
    [(1, 2, 0.74), (2, 8, 0.86), (3, 17, 1)],
    [(2, 0, 0.66), (3, 5, 0.78), (4, 11, 0.9), (4, 18, 1)],
    [(1, -6, 0.6), (3, -2, 0.68), (4, 3, 0.78), (5, 10, 0.9), (6, 18, 1)],
]


def pile(rows: list, seed: int) -> Image.Image:
    rng = random.Random(seed)
    img = Image.new("RGBA", (104, 58), CLEAR)
    one = coin()
    for count, down, tone in rows:
        step = 15
        left = (104 - (count - 1) * step - one.width) // 2
        order = list(range(count))
        rng.shuffle(order)
        for index in order:
            turned = one if rng.random() < 0.6 else one.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            img.alpha_composite(darker(turned, tone), (left + index * step, max(0, 13 + down + rng.randint(-1, 1))))
    return img


def main() -> None:
    PREVIEW.parent.mkdir(parents=True, exist_ok=True)
    art = {"icon_doom_token": (coin(), 4)}
    for stage in range(3):
        art["doom_crystal" + (f"_{stage}" if stage else "")] = (crystal(stage), 6)
    for index, facets in enumerate(SHARDS, 1):
        art[f"doom_shard_{index}"] = (shard(facets), 4)
    for index, rows in enumerate(PILES, 1):
        art[f"doom_tokens_{index}"] = (pile(rows, index), 4)
    sheet = Image.new("RGBA", (1500, 1000), (34, 38, 56, 255))
    x, y, tall = 10, 10, 0
    for name, (img, times) in art.items():
        big = img.resize((img.width * times, img.height * times), Image.Resampling.NEAREST)
        big.save(OUT / f"{name}.png")
        if x + big.width > sheet.width:
            x, y, tall = 10, y + tall + 10, 0
        sheet.alpha_composite(big, (x, y))
        x, tall = x + big.width + 14, max(tall, big.height)
        print(f"{name}.png {big.width}x{big.height}")
    # The coin at the sizes the game shows it.
    for size in (20, 28, 44, 64):
        sheet.alpha_composite(coin().resize((size, size), Image.Resampling.NEAREST), (x, y))
        x += size + 10
    sheet.save(PREVIEW)


if __name__ == "__main__":
    main()
