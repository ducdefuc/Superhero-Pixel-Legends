"""Draws the Raids mode's PLAY banner (docs/RAIDS.md, "The art", batch RD3): the four raid bosses'
first idle poses (from their sheets, as the sprite cut finds them), each before a pillar of light in
his color under a red storm sky, 512x384 like the other mode banners.

The owner picked it over the UI overhaul's painted RAIDS banner (src/assets/UI/banner_raids.png, kept
as it is) on 2026-12-15: it's UiIcons.Banners.Raids.

Outputs:
  src/assets/UI/banner_raids_bosses.png   the banner (512x384)
  build/raid_art_preview.png              it next to the painted one, for review

    python tools/ui/make_raid_art.py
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

OUT_DIR = ROOT / "src" / "assets" / "UI"
OUT_NAME = "banner_raids_bosses.png"
PAINTED = OUT_DIR / "banner_raids.png"
PREVIEW_PATH = ROOT / "build" / "raid_art_preview.png"
SPRITES = ROOT / "tools" / "sprites" / "heroes.json"

# Each boss's light, from his sheet: Deceptive God's blue bolts, Mad Robot's red, Gauntlet Titan's
# purple, Dr Demise's green.
COLORS = {
    "RaidDeceptiveGod": (70, 200, 255),
    "RaidMadRobot": (240, 40, 70),
    "RaidGauntletTitan": (176, 80, 255),
    "RaidDrDemise": (40, 230, 110),
}

BANNER_W, BANNER_H = 512, 384
# Back to front: id, feet (x, y) on the banner, height at the Celestials' 1.55 (scaled by each
# boss's displayScale, as make_world_boss_art), mirrored. The two strongest stand at the back, the
# other two in front, each pair facing the middle.
LINEUP = [
    ("RaidGauntletTitan", 188, 294, 160, False),
    ("RaidDrDemise", 328, 294, 160, True),
    ("RaidDeceptiveGod", 84, 380, 150, False),
    ("RaidMadRobot", 432, 380, 150, True),
]


def banner_backdrop() -> Image.Image:
    """A storm sky drawn at half size: a dithered crimson-to-black gradient, a red glow on the horizon,
    a ruined skyline, a pillar of light behind each boss and a dark floor, then doubled."""
    w, h = BANNER_W // 2, BANNER_H // 2
    image = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    px = image.load()
    bayer = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))
    top, middle, bottom = (14, 6, 26), (70, 12, 30), (10, 4, 12)
    steps = 7
    horizon = int(h * 0.62)
    for y in range(h):
        if y <= horizon:
            a, b, t = top, middle, y / horizon
        else:
            a, b, t = middle, bottom, (y - horizon) / (h - 1 - horizon)
        for x in range(w):
            level = t * steps + (bayer[y & 3][x & 3] + 0.5) / 16 - 0.5
            band = min(steps, max(0, round(level))) / steps
            px[x, y] = (*mix(a, b, band), 255)

    # A blood moon high in the middle, with darker seas and a red halo.
    moon = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(moon)
    mx, my, mr = w // 2, int(h * 0.26), 34
    draw.ellipse((mx - mr - 10, my - mr - 10, mx + mr + 10, my + mr + 10), fill=(200, 30, 40, 90))
    image.alpha_composite(moon.filter(ImageFilter.GaussianBlur(8)))
    moon = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(moon)
    draw.ellipse((mx - mr, my - mr, mx + mr, my + mr), fill=(156, 34, 40, 255))
    draw.ellipse((mx - mr + 6, my - mr + 4, mx + mr - 2, my + mr - 6), fill=(186, 52, 52, 255))
    for sx, sy, sr in ((-12, -8, 9), (10, 6, 7), (-4, 16, 5), (16, -14, 4), (-20, 10, 4)):
        draw.ellipse((mx + sx - sr, my + sy - sr, mx + sx + sr, my + sy + sr), fill=(166, 40, 46, 255))
    image.alpha_composite(moon)

    # Storm clouds: dark lumps across the top, with lit undersides.
    rng = random.Random(7)
    clouds = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(clouds)
    for _ in range(34):
        cx, cy = rng.randrange(-10, w + 10), rng.randrange(-4, int(h * 0.42))
        if abs(cx - mx) < mr and my - mr < cy < my + mr * 0.5:
            continue  # leave the moon's face clear, but let clouds cross its foot
        rx, ry = rng.randrange(12, 30), rng.randrange(4, 9)
        for lump in range(3):
            ox = (lump - 1) * rx // 2
            draw.ellipse((cx + ox - rx // 2 - 2, cy - ry - lump % 2 * 3, cx + ox + rx // 2 + 2, cy + ry), fill=(44, 12, 34, 235))
        draw.rectangle((cx - rx + 3, cy + ry - 2, cx + rx - 3, cy + ry), fill=(112, 28, 50, 200))
    image.alpha_composite(clouds)

    # A forked bolt of lightning on each side, far off.
    bolts = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(bolts)
    for start_x, seed in ((26, 3), (232, 5)):
        rng = random.Random(seed)
        x, y = start_x, 6
        while y < int(h * 0.5):
            nx, ny = x + rng.randrange(-5, 6), y + rng.randrange(5, 10)
            draw.line((x, y, nx, ny), fill=(255, 200, 220, 255), width=1)
            if rng.random() < 0.25:
                draw.line((nx, ny, nx + rng.choice((-8, 8)), ny + 7), fill=(220, 120, 160, 200), width=1)
            x, y = nx, ny
    image.alpha_composite(bolts.filter(ImageFilter.GaussianBlur(2)))
    image.alpha_composite(bolts)

    # A red glow on the horizon, behind the city.
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse((-20, horizon - 30, w + 20, horizon + 26), fill=(255, 60, 60, 110))
    image.alpha_composite(glow.filter(ImageFilter.GaussianBlur(10)))

    # The ruined skyline: blocks of towers, some broken off, with a few lit windows.
    city = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(city)
    rng = random.Random(21)
    x = -4
    while x < w:
        width = rng.randrange(8, 20)
        tall = rng.randrange(16, 46)
        top_y = horizon - tall
        draw.rectangle((x, top_y, x + width, horizon + 6), fill=(18, 6, 16, 255))
        if rng.random() < 0.4:  # a broken top
            draw.polygon([(x, top_y), (x + width // 2, top_y - rng.randrange(3, 9)), (x + width, top_y + 4)], fill=(18, 6, 16, 255))
        for wy in range(top_y + 4, horizon, 5):
            for wx in range(x + 2, x + width - 1, 4):
                if rng.random() < 0.12:
                    draw.point((wx, wy), fill=(255, 150, 70, 255))
        x += width + rng.randrange(0, 4)
    image.alpha_composite(city)

    # A pillar of light behind each boss, in his color, rising out of the floor.
    for boss_id, feet_x, feet_y, _, _ in LINEUP:
        color = COLORS[boss_id]
        pillar = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        draw = ImageDraw.Draw(pillar)
        cx, base = feet_x // 2, feet_y // 2
        draw.rectangle((cx - 14, 0, cx + 14, base), fill=(*color, 70))
        draw.rectangle((cx - 6, 0, cx + 6, base), fill=(*mix(color, (255, 255, 255), 0.4), 90))
        draw.ellipse((cx - 26, base - 7, cx + 26, base + 5), fill=(*color, 140))
        image.alpha_composite(pillar.filter(ImageFilter.GaussianBlur(5)))

    floor = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(floor)
    draw.rectangle((0, int(h * 0.8), w, h), fill=(8, 2, 8, 230))
    draw.ellipse((int(w * 0.04), int(h * 0.74), int(w * 0.96), int(h * 1.04)), fill=(150, 30, 50, 80))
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
    banner = make_banner(sprites["enemies"])
    banner.save(OUT_DIR / OUT_NAME)
    print(f"Wrote {OUT_NAME} ({banner.width}x{banner.height})")

    preview = Image.new("RGBA", (BANNER_W * 2 + 8, BANNER_H), (26, 38, 68, 255))
    preview.alpha_composite(banner, (0, 0))
    if PAINTED.exists():
        preview.alpha_composite(Image.open(PAINTED).convert("RGBA").resize((BANNER_W, BANNER_H)), (BANNER_W + 8, 0))
    preview.save(PREVIEW_PATH)
    print(f"Wrote preview: {PREVIEW_PATH}")


if __name__ == "__main__":
    np.seterr(all="ignore")
    main()
