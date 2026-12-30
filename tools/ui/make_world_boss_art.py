"""Draws the World Boss mode's menu art (docs/WORLD_BOSS.md, batch W3):

- the three loot bags, cut from the first cell of each boss's gear sheet (src/assets/World_Boss/<boss>_gear.png,
  the cell the gear cut skips): the BAG's icon and the picture the OPEN reveal shows, one image each,
  centered in a 320x320 square as the gear pieces are (shrunk if too big, grown by whole pixels if small);
- the PLAY menu's WORLD BOSS banner: the three bosses' first idle poses (from their sheets, as the sprite cut
  finds them) before a ring in their three colors, 512x384 like the other mode banners.

Outputs:
  src/assets/UI/bag_<BagId>.png         the bags (320x320)
  src/assets/UI/banner_world_boss.png   the banner (512x384)
  build/world_boss_art_preview.png      all of it, for review

    python tools/ui/make_world_boss_art.py
"""

from __future__ import annotations

import json
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "ui"))
sys.path.insert(0, str(ROOT / "tools" / "sprites"))

from make_origin_boss_art import first_idle, mix  # noqa: E402
from sheetlib import cut, label_parts, load_rgba  # noqa: E402

OUT_DIR = ROOT / "src" / "assets" / "UI"
PREVIEW_PATH = ROOT / "build" / "world_boss_art_preview.png"
SPRITES = ROOT / "tools" / "sprites" / "heroes.json"

# The bags: their ids (WORLD_BOSS.md, "The gear") and the gear atlas whose sheet's first cell holds each.
BAGS = {
    "CosmicLootBag": "WorldGalaxus",
    "EternitysLootBag": "WorldInfinity",
    "CosmicCreatorsLootBag": "WorldTheAboveAll",
}
BAG_CELL = 320
BAG_PADDING = 8

# Each boss's light, from his sheet: Galaxus's purple, Infinity's blue, The Above All's gold.
COLORS = {"Galaxus": (176, 64, 255), "Infinity": (60, 150, 255), "TheAboveAll": (255, 196, 40)}

BANNER_W, BANNER_H = 512, 384
# Back to front: id, feet (x, y) on the banner, height (by the head, as make_origin_boss_art), mirrored.
# Galaxus stands in the middle of the ring, the other two in front, each facing the middle.
LINEUP = [
    ("Galaxus", 256, 300, 200, False),
    ("Infinity", 112, 378, 184, False),
    ("TheAboveAll", 400, 378, 184, True),
]


def cut_bag(atlas: str, gear: dict, column: int = 0, row: int = 0) -> Image.Image:
    """The parts in one cell of a gear sheet (as the gear cut finds them), in a BAG_CELL square. The World Bosses' bags
    are in the first; the guilds' own (make_guild_art.py) isn't."""
    sheet = next(s for s in gear["sheets"] if s["atlas"] == atlas)
    rgba = load_rgba(str(ROOT / sheet["source"]))
    labels, parts = label_parts(rgba, gear["alpha"], gear["dilate"])
    height, width = rgba.shape[:2]
    cell_w, cell_h = width / sheet["columns"], height / sheet["rows"]
    ids = [
        p.id
        for p in parts
        if p.pixels >= gear["minPixels"]
        and (p.x0 + p.x1) / 2 // cell_w == column
        and (p.y0 + p.y1) / 2 // cell_h == row
    ]
    art = cut(rgba, labels, ids)
    art[art[:, :, 3] < gear["alpha"]] = 0
    image = Image.fromarray(art, "RGBA")
    image = image.crop(image.getbbox())
    inner = BAG_CELL - 2 * BAG_PADDING
    longest = max(image.size)
    if longest > inner:
        scale = inner / longest
        size = (max(1, round(image.width * scale)), max(1, round(image.height * scale)))
        image = image.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")
    else:
        grow = inner // longest
        image = image.resize((image.width * grow, image.height * grow), Image.NEAREST)
    square = Image.new("RGBA", (BAG_CELL, BAG_CELL), (0, 0, 0, 0))
    square.alpha_composite(image, ((BAG_CELL - image.width) // 2, (BAG_CELL - image.height) // 2))
    return square


def banner_backdrop() -> Image.Image:
    """Deep space drawn at half size: a dithered gradient, stars, a ring in the three bosses' colors (a
    third each) and a dark floor with a glow, then doubled."""
    w, h = BANNER_W // 2, BANNER_H // 2
    image = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    px = image.load()
    bayer = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))
    top, bottom = (36, 14, 62), (6, 6, 20)
    steps = 7
    for y in range(h):
        t = y / (h - 1)
        for x in range(w):
            level = t * steps + (bayer[y & 3][x & 3] + 0.5) / 16 - 0.5
            band = min(steps, max(0, round(level))) / steps
            px[x, y] = (*mix(top, bottom, band), 255)
    rng = random.Random(11)
    for _ in range(80):
        x, y = rng.randrange(w), rng.randrange(int(h * 0.72))
        px[x, y] = (255, 255, 255, 255) if rng.random() < 0.3 else (150, 160, 230, 255)

    ring = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(ring)
    cx, cy, r = w // 2, int(h * 0.45), int(h * 0.42)
    for index, boss in enumerate(("Galaxus", "TheAboveAll", "Infinity")):
        start = -146 + index * 120 + 4  # Galaxus centered on top, The Above All right, Infinity left
        color = COLORS[boss]
        draw.arc((cx - r, cy - r, cx + r, cy + r), start, start + 112, fill=(*color, 255), width=5)
        draw.arc((cx - r + 2, cy - r + 2, cx + r - 2, cy + r - 2), start, start + 112, fill=(*mix(color, (255, 255, 255), 0.5), 255), width=1)
    glow = ring.filter(ImageFilter.GaussianBlur(4))
    image.alpha_composite(glow)
    image.alpha_composite(glow)
    image.alpha_composite(ring)

    floor = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    fdraw = ImageDraw.Draw(floor)
    fdraw.rectangle((0, int(h * 0.76), w, h), fill=(6, 4, 14, 235))
    fdraw.ellipse((int(w * 0.06), int(h * 0.7), int(w * 0.94), int(h * 1.02)), fill=(110, 70, 210, 90))
    image.alpha_composite(floor.filter(ImageFilter.GaussianBlur(3)))
    return image.resize((BANNER_W, BANNER_H), Image.NEAREST)


def make_banner(enemies: dict) -> Image.Image:
    banner = banner_backdrop()
    for boss_id, feet_x, feet_y, height, mirrored in LINEUP:
        enemy = enemies[boss_id]
        pose = first_idle(enemy)
        tall = height * enemy.get("displayScale", 1.55) / 1.55
        scale = tall / pose.height
        size = (max(1, round(pose.width * scale)), max(1, round(pose.height * scale)))
        pose = pose.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")
        if mirrored:
            pose = pose.transpose(Image.FLIP_LEFT_RIGHT)
        pad = 14
        roomy = Image.new("RGBA", (pose.width + 2 * pad, pose.height + 2 * pad), (0, 0, 0, 0))
        roomy.paste(pose, (pad, pad))
        pose = roomy
        alpha = pose.getchannel("A").point(lambda a: 255 if a > 100 else 0)
        aura = Image.new("RGBA", pose.size, (*COLORS[boss_id], 0))
        aura.putalpha(alpha.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(4)).point(lambda a: a * 3 // 4))
        x, y = feet_x - pose.width // 2, feet_y - pose.height + pad
        for art in (aura, pose):
            layer = Image.new("RGBA", banner.size, (0, 0, 0, 0))
            layer.paste(art, (x, y))
            banner.alpha_composite(layer)
    return banner


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)
    sprites = json.loads(SPRITES.read_text())
    bags = []
    for bag_id, atlas in BAGS.items():
        bag = cut_bag(atlas, sprites["gear"])
        bag.save(OUT_DIR / f"bag_{bag_id}.png")
        bags.append(bag)
        box = bag.getbbox()
        print(f"Wrote bag_{bag_id}.png ({bag.width}x{bag.height}, art {box[2] - box[0]}x{box[3] - box[1]})")
    banner = make_banner(sprites["enemies"])
    banner.save(OUT_DIR / "banner_world_boss.png")
    print(f"Wrote banner_world_boss.png ({banner.width}x{banner.height})")

    tile = 170
    preview = Image.new("RGBA", (max(BANNER_W, tile * 3), BANNER_H + tile + 8), (26, 38, 68, 255))
    for index, bag in enumerate(bags):
        preview.alpha_composite(bag.resize((tile, tile), Image.LANCZOS), (index * tile, 0))
    preview.alpha_composite(banner, (0, tile + 8))
    preview.save(PREVIEW_PATH)
    print(f"Wrote preview: {PREVIEW_PATH}")


if __name__ == "__main__":
    np.seterr(all="ignore")
    main()
