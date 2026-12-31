"""Makes the 512x512 icons of the HERO PASS's two developer products (docs/HERO_PASS.md), in the look of the skins'
(tools/skins): the pass's skin before his own ring of gems in green, with the pass's ticket from the MORE menu, and SKIP
TIER's, the fist that runs along the pass's road with a +1.

    python tools/ui/make_hero_pass_icon.py

It needs the hero and the skin cut (`python tools/sprites/build.py cut Masteros MasterosSecret`), and writes
`src/assets/HeroPass/product_icons/hero_pass_masteros.png`, `hero_pass_skip.png` beside it and
`build/hero_pass_icon_preview.png` (each at full size, and as the 150 and 60 pixel circles Roblox may show). They go on the
products with Open Cloud's `imageFile`. A later pass's skin takes its place in SKIN and RING, under a new name in OUT.
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "events"))
import make_product_icons as event  # noqa: E402

art = event.art
CUT = ROOT / "build" / "sprites"
OUT = ROOT / "src" / "assets" / "HeroPass" / "product_icons" / "hero_pass_masteros.png"
SKIP_OUT = OUT.with_name("hero_pass_skip.png")
PREVIEW = ROOT / "build" / "hero_pass_icon_preview.png"
MIDDLE, GOLD = event.MIDDLE, event.GOLD
SKIN, RING, WIDE = "MasterosSecret", "MasterosSecretUltGems", 460
# The background's dark edge, its lit middle, and the skin's green light.
COLORS = ((8, 26, 14), (40, 104, 40), (150, 250, 96))
# The skin's own art, and where its top is; the ticket's middle (inside the circle) and its pixels' size.
SCALE, TOP = 2, 6
TICKET, TICKET_SCALE = (372, 372), 6
# SKIP TIER's: the fist's width and middle, and the +1's middle and its pixels' size.
FIST, FIST_WIDE, FIST_AT = "MasterosUltFist", 430, (250, 196)
PLUS_AT, PLUS_SCALE = (MIDDLE, 398), 13
PLUS_ONE = [
    "..........###.",
    ".........####.",
    "..##....#####.",
    "..##......###.",
    "######....###.",
    "######....###.",
    "..##......###.",
    "..##......###.",
    "........######",
    "........######",
]


def sprite(name: str, width: int | None = None) -> art.Sprite:
    image = Image.open(CUT / f"{name}.png").convert("RGBA")
    if width:
        image = image.resize((width, round(image.height * width / image.width)), Image.Resampling.NEAREST)
    pixels = np.asarray(image).astype(float)
    return art.Sprite(pixels[..., :3], pixels[..., 3] >= 128)


def skip() -> event.art.Canvas:
    c = event.background(COLORS, 71)
    event.place(c, sprite(FIST, FIST_WIDE), *FIST_AT, 1, COLORS[2], 0.7)
    lit = np.pad(np.array([[cell == "#" for cell in row] for row in PLUS_ONE]), 1)
    mask = lit.copy()
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            mask |= art.shifted(lit, dx, dy)
    # Gold from top to bottom, with an ink edge.
    down = np.linspace(0, 1, lit.shape[0])[:, None, None]
    gold = np.array((255, 236, 120)) * (1 - down) + np.array((255, 158, 30)) * down
    ink = np.array(event.shop.INK[:3], dtype=float)
    event.place(c, art.Sprite(np.where(lit[..., None], gold, ink), mask), *PLUS_AT, PLUS_SCALE, GOLD[2], 0.5)
    return c


def hero_pass() -> event.art.Canvas:
    c = event.background(COLORS, 67)
    ring = sprite(RING, WIDE)
    high, wide = ring.mask.shape
    c.blaze(ring, MIDDLE - wide // 2, MIDDLE - high // 2, 1, ((8, 0.3), (30, 0.4)), 0.4)
    him = sprite(f"{SKIN}Card")
    x = MIDDLE - him.mask.shape[1] * SCALE // 2
    _, area = c.layer(him, x, TOP, SCALE)
    c.shadow(area, 16, 0.8)
    c.halo(area, COLORS[2], 12, 0.5)
    c.put(him, x, TOP, SCALE)
    ticket = event.small_art(event.UI / "icon_more_hero_pass.png")
    event.place(c, ticket, *TICKET, TICKET_SCALE, GOLD[2], 0.6)
    return c


def main() -> None:
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGBA", (740, 2 * 530), (36, 38, 46, 255))
    for index, (path, draw) in enumerate(((OUT, hero_pass), (SKIP_OUT, skip))):
        image = Image.fromarray(np.clip(draw().rgb, 0, 255).round().astype(np.uint8))
        assert image.size == (event.SIZE, event.SIZE)
        image.save(path, optimize=True)
        y = index * 530
        sheet.paste(image, (10, y + 9))
        sheet.alpha_composite(event.circle(image, 150), (545, y + 69))
        sheet.alpha_composite(event.circle(image, 60), (590, y + 269))
        print(path.relative_to(ROOT))
    sheet.convert("RGB").save(PREVIEW)
    print(f"preview {PREVIEW.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
