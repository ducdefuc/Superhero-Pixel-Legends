"""Draws the Origin Boss mode's menu art (docs/ORIGIN_BOSS.md, batch O3):

- the six Origin Sigils, one per origin: the origin's icon (make_icons.py's ORIGIN_ICONS) on a
  hexagonal token in the origin's color (Origins.luau COLORS), 32x32 drawn, 8x for upload;
- the PLAY menu's ORIGIN BOSS banner: the six bosses' first idle poses (from their sheets in
  src/assets/Origin_Mode/, as the sprite cut finds them) in front of the origin ring, 512x384 like
  the other mode banners.

Outputs:
  src/assets/UI/icon_sigil_<origin>.png   the sigils (256x256)
  src/assets/UI/banner_origin_boss.png    the banner (512x384)
  build/origin_boss_art_preview.png       both, for review

    python tools/ui/make_origin_boss_art.py
"""

from __future__ import annotations

import json
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "ui"))
sys.path.insert(0, str(ROOT / "tools" / "sprites"))

from make_icons import ORIGIN_ICONS, add_outline, render_icon  # noqa: E402
from sheetlib import cut, label_parts, load_rgba  # noqa: E402

OUT_DIR = ROOT / "src" / "assets" / "UI"
PREVIEW_PATH = ROOT / "build" / "origin_boss_art_preview.png"
SPRITES = ROOT / "tools" / "sprites" / "heroes.json"

# Origins.luau COLORS, and the ring's order (each beats the next).
COLORS: dict[str, tuple[int, int, int]] = {
    "Tech": (48, 156, 255),
    "Mutant": (255, 202, 42),
    "Skill": (238, 52, 68),
    "Science": (108, 236, 48),
    "Mystic": (214, 78, 255),
    "Cosmic": (54, 228, 255),
}
RING = ["Tech", "Mutant", "Skill", "Science", "Mystic", "Cosmic"]
INK = (10, 13, 22, 255)

SIGIL_SIZE = 32
SIGIL_SCALE = 8


def mix(a: tuple[int, int, int], b: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    return (round(a[0] + (b[0] - a[0]) * t), round(a[1] + (b[1] - a[1]) * t), round(a[2] + (b[2] - a[2]) * t))


def shade(color: tuple[int, int, int], t: float) -> tuple[int, int, int, int]:
    """t > 0 lightens toward white, t < 0 darkens toward black."""
    target = (255, 255, 255) if t > 0 else (0, 0, 0)
    return (*mix(color, target, abs(t)), 255)


def in_hex(x: float, y: float, radius: float) -> bool:
    """Inside a pointy-top hexagon of this circumradius, centred on the origin."""
    ax, ay = abs(x), abs(y)
    return ax <= radius * math.sqrt(3) / 2 and ax / math.sqrt(3) + ay <= radius


def make_sigil(origin: str) -> Image.Image:
    """A hex token: ink edge, a bevelled rim in the origin's color (lit from the top left), a deep
    field glowing toward the middle, and the origin's icon on it."""
    color = COLORS[origin]
    size = SIGIL_SIZE
    image = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = image.load()
    c = (size - 1) / 2
    outer = size / 2
    for y in range(size):
        for x in range(size):
            dx, dy = x - c, y - c
            if not in_hex(dx, dy, outer):
                continue
            if not in_hex(dx, dy, outer - 1.2):
                px[x, y] = INK
            elif not in_hex(dx, dy, outer - 4.2):
                # The rim: light on the upper-left faces, dark on the lower-right.
                light = -(dx + dy) / (outer * 1.4)
                px[x, y] = shade(color, 0.45 * light) if light > 0 else shade(color, 0.5 * light)
            elif not in_hex(dx, dy, outer - 5.2):
                px[x, y] = shade(color, -0.72)
            else:
                glow = max(0.0, 1 - math.hypot(dx, dy) / (outer - 5))
                px[x, y] = shade(color, -0.82 + 0.5 * glow)
    # Rim studs at the six corners.
    for k in range(6):
        angle = math.pi / 2 + k * math.pi / 3
        sx = round(c + (outer - 2.7) * math.cos(angle))
        sy = round(c - (outer - 2.7) * math.sin(angle))
        if 0 <= sx < size and 0 <= sy < size:
            px[sx, sy] = (255, 246, 200, 255)
    icon = render_icon(f"icon_origin_{origin.lower()}", add_outline(ORIGIN_ICONS[f"icon_origin_{origin.lower()}"]))
    image.alpha_composite(icon, ((size - icon.width) // 2, (size - icon.height) // 2))
    return image


# The bosses on the banner, back to front: id in heroes.json's enemies, origin, where its feet go
# (x, y) on the 512x384 banner, its height there, and whether it faces left (mirrored). Odin stands
# in the ring, two in its gaps, three in front; each faces the middle.
BANNER_W, BANNER_H = 512, 384
LINEUP = [
    ("Odin", "Cosmic", 256, 226, 128, False),
    ("Dormama", "Mystic", 166, 300, 146, False),
    ("ElevatedEvolusionary", "Science", 346, 300, 146, True),
    ("XuWenxu", "Skill", 82, 378, 166, False),
    ("MisterWicked", "Mutant", 256, 380, 166, False),
    ("TheCreator", "Tech", 430, 378, 166, True),
]


def first_idle(enemy: dict) -> Image.Image:
    """The boss's first idle pose as drawn on its sheet (the parts heroes.json lists), facing right,
    without the sheet's faint haze (pixels at or under the cut's alpha)."""
    rgba = load_rgba(str(ROOT / enemy["source"]))
    labels, _ = label_parts(rgba, enemy["alpha"], enemy["dilate"])
    ids = enemy["idle"][0] if isinstance(enemy["idle"][0], list) else [enemy["idle"][0]]
    art = cut(rgba, labels, ids)
    art[art[:, :, 3] <= enemy["alpha"]] = 0
    image = Image.fromarray(art, "RGBA")
    return image.crop(image.getbbox())


def banner_backdrop() -> Image.Image:
    """A night sky drawn at half size: a dithered indigo gradient, stars, the origin ring (six arcs
    in the origins' colors) and a dark floor with a glow, then doubled."""
    w, h = BANNER_W // 2, BANNER_H // 2
    image = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    px = image.load()
    bayer = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))
    top, bottom = (30, 16, 58), (8, 6, 18)
    steps = 7
    for y in range(h):
        t = y / (h - 1)
        for x in range(w):
            level = t * steps + (bayer[y & 3][x & 3] + 0.5) / 16 - 0.5
            band = min(steps, max(0, round(level))) / steps
            px[x, y] = (*mix(top, bottom, band), 255)
    rng = random.Random(7)
    for _ in range(70):
        x, y = rng.randrange(w), rng.randrange(int(h * 0.7))
        px[x, y] = (255, 255, 255, 255) if rng.random() < 0.3 else (150, 140, 210, 255)

    # The origin ring behind the bosses: a thick circle in six arcs, each in its origin's color.
    ring = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(ring)
    cx, cy, r = w // 2, int(h * 0.47), int(h * 0.42)
    for index, origin in enumerate(RING):
        start = -90 + index * 60 + 3
        draw.arc((cx - r, cy - r, cx + r, cy + r), start, start + 54, fill=(*COLORS[origin], 255), width=5)
        draw.arc((cx - r + 2, cy - r + 2, cx + r - 2, cy + r - 2), start, start + 54, fill=(*mix(COLORS[origin], (255, 255, 255), 0.5), 255), width=1)
    glow = ring.filter(ImageFilter.GaussianBlur(4))
    image.alpha_composite(glow)
    image.alpha_composite(glow)
    image.alpha_composite(ring)

    # The floor: a dark band with a soft glow where the bosses stand.
    floor = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    fdraw = ImageDraw.Draw(floor)
    fdraw.rectangle((0, int(h * 0.74), w, h), fill=(6, 4, 12, 235))
    fdraw.ellipse((int(w * 0.08), int(h * 0.68), int(w * 0.92), int(h * 1.02)), fill=(120, 60, 200, 90))
    image.alpha_composite(floor.filter(ImageFilter.GaussianBlur(3)))
    return image.resize((BANNER_W, BANNER_H), Image.NEAREST)


def make_banner() -> Image.Image:
    enemies = json.loads(SPRITES.read_text())["enemies"]
    banner = banner_backdrop()
    for boss_id, origin, feet_x, feet_y, height, mirrored in LINEUP:
        enemy = enemies[boss_id]
        pose = first_idle(enemy)
        # Sized by the head (heroes.json's displayScale against the Celestials' 1.55), so a spear or
        # a flame above the head doesn't shrink the boss.
        tall = height * enemy.get("displayScale", 1.55) / 1.55
        scale = tall / pose.height
        size = (max(1, round(pose.width * scale)), max(1, round(pose.height * scale)))
        pose = pose.convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")
        if mirrored:
            pose = pose.transpose(Image.FLIP_LEFT_RIGHT)
        # Room round it for the glow, so the glow isn't clipped to a box.
        pad = 14
        roomy = Image.new("RGBA", (pose.width + 2 * pad, pose.height + 2 * pad), (0, 0, 0, 0))
        roomy.paste(pose, (pad, pad))
        pose = roomy
        # A rim of its origin's light behind it.
        alpha = pose.getchannel("A").point(lambda a: 255 if a > 100 else 0)
        aura = Image.new("RGBA", pose.size, (*COLORS[origin], 0))
        aura.putalpha(alpha.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(4)).point(lambda a: a * 3 // 4))
        # On empty layers, so a boss may hang past the banner's edge (paste allows that).
        x, y = feet_x - pose.width // 2, feet_y - pose.height + pad
        for art in (aura, pose):
            layer = Image.new("RGBA", banner.size, (0, 0, 0, 0))
            layer.paste(art, (x, y))
            banner.alpha_composite(layer)
    return banner


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)
    sigils = []
    for origin in RING:
        sigil = make_sigil(origin)
        big = sigil.resize((SIGIL_SIZE * SIGIL_SCALE, SIGIL_SIZE * SIGIL_SCALE), Image.NEAREST)
        big.save(OUT_DIR / f"icon_sigil_{origin.lower()}.png")
        sigils.append(big)
        print(f"Wrote icon_sigil_{origin.lower()}.png ({big.width}x{big.height})")
    banner = make_banner()
    banner.save(OUT_DIR / "banner_origin_boss.png")
    print(f"Wrote banner_origin_boss.png ({banner.width}x{banner.height})")

    tile = 128
    preview = Image.new("RGBA", (max(BANNER_W, tile * 6), BANNER_H + tile + 8), (26, 38, 68, 255))
    for index, sigil in enumerate(sigils):
        preview.alpha_composite(sigil.resize((tile, tile), Image.NEAREST), (index * tile, 0))
    preview.alpha_composite(banner, (0, tile + 8))
    preview.save(PREVIEW_PATH)
    print(f"Wrote preview: {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
